extends RefCounted
## La baja pertenece a la persona. El recorrido pertenece a la unidad.
const Teams = preload("res://scripts/world/companies.gd")
var fallen := {}
var treaties := {}
var stores := {}


func save() -> Dictionary:
	return {
		"fallen": fallen.duplicate(true),
		"treaties": treaties.duplicate(true),
		"stores": stores.duplicate()
	}


func restore(data: Dictionary) -> void:
	fallen = data.get("fallen", {}).duplicate(true)
	treaties = data.get("treaties", {}).duplicate(true)
	stores = data.get("stores", {}).duplicate()


func relation(a: Dictionary, b: Dictionary, tick: int) -> String:
	var pact: Dictionary = treaties.get(Teams.pair(a.faction, b.faction), {})
	if pact.get("until", -1) > tick:
		return "neutral"
	return Teams.relation(a.faction, b.faction)


func grudge(a: Dictionary, b: Dictionary, tick: int) -> float:
	for p: Dictionary in a.members:
		if p.get("remember_until", -1) > tick:
			for enemy: Dictionary in b.get("members", []):
				if enemy.name == p.get("enemy", ""):
					return 7.
	return 0.


func wound(sim, a: Dictionary, b: Dictionary, sender: String, patient: Dictionary) -> void:
	if grudge(a, b, sim.tick) > 0:
		sim.count("represalias")
	for person: Dictionary in b.members:
		person.enemy = sender
		person.remember_until = sim.tick + 2880
		if person != patient:
			person.story = (
				"Vi caer a %s en %s. Disparó %s."
				% [patient.name, Teams.place(sim.point(b)), sender]
			)
	if a.kind != "saqueadores":
		return
	var pair := Teams.pair(a.faction, b.faction)
	var pact: Dictionary = treaties.get(pair, {})
	var repeated: bool = sim.tick - pact.get("last", -3000) <= 1440
	var hits: int = int(pact.get("hits", 0)) + 1 if repeated else 1
	var expiry := 0
	if hits >= 3 and b.kind == "saqueadores":
		hits = 0
		expiry = sim.tick + 480
		var words := "%s y %s acordaron ocho horas de tregua" % [a.faction, b.faction]
		sim.record(words, sim.point(b))
		sim.count("treguas")
		sim.rumor(words + ".")
	treaties[pair] = {"last": sim.tick, "hits": hits, "until": expiry}


func fall(sim, key: String, victim: int, killer: String, at: Vector2) -> String:
	var unit: Dictionary = sim.actors[key]
	var lost: Dictionary = unit.members.pop_at(victim)
	var body := at
	if victim == 1 and unit.has("buddy") and sim.local.has(key):
		body += Vector2(unit.buddy[0], unit.buddy[1])
	var loadout := mini(unit.cargo, 1) if not unit.members.is_empty() else int(unit.cargo)
	unit.cargo -= loadout
	fallen[lost.name] = {
		"key": key,
		"time": sim.tick,
		"x": body.x,
		"y": body.y,
		"killer": killer,
		"ammo": lost.ammo,
		"cargo": loadout,
		"job": unit.job,
		"faction": unit.faction,
		"looter": "",
		"food": mini(unit.reserve, 1)
	}
	unit.reserve -= fallen[lost.name].food
	unit.erase("aid")
	unit.erase("buddy")
	unit.erase("visit")
	if unit.members.is_empty():
		unit.mode = "extinta"
	else:
		var survivor: Dictionary = unit.members[0]
		survivor.loss = lost.name
		survivor.story = (
			"Volví sin %s. Se quedó en %s. No pude traer el cuerpo."
			% [lost.name, Teams.place(body)]
		)
	sim.count("bajas")
	return "%s murió en el encuentro con %s" % [Teams.alias_for(lost.name), killer]


## Hay que llegar al cuerpo y esperar dos minutos antes de retirar la mochila.
func scavenge(sim, key: String, a: Dictionary) -> bool:
	if (
		fallen.is_empty()
		or a.kind != "saqueadores"
		or a.mode == "descanso"
		or a.get("withdraw", false)
	):
		return false
	for dead: String in fallen:
		var body: Dictionary = fallen[dead]
		if body.looter != "" or sim.tick - body.time > 4320:
			continue
		var gap: float = sim.point(a).distance_to(sim.point(body))
		# Un tirador recuerda dónde vio caer a su víctima durante una hora.
		# Las demás patrullas tienen que descubrir la mochila al pasar.
		var witnessed: bool = (
			sim.tick - body.time <= 60 and a.members.any(func(p): return p.name == body.killer)
		)
		var radius := 36. if witnessed else 14.
		if (
			gap > radius
			or (
				sim.local.has(key)
				and sim.loot_visible.is_valid()
				and not sim.loot_visible.call(key, sim.point(body))
			)
		):
			continue
		if body.get("search", key) != key and sim.tick - body.get("last", 0) <= 1:
			continue
		if gap > 1.12:
			a.mode = "recoger"
			a.pick = [body.x, body.y]
			if not sim.local.has(key):
				var end: Vector2 = sim.point(body).move_toward(sim.point(a), .84)
				sim.relocate(a, sim.point(a).move_toward(end, 2.35))
			return true
		if body.get("search", "") != key or sim.tick - body.get("last", 0) > 1:
			body.search = key
			body.since = sim.tick
		body.last = sim.tick
		a.mode = "saqueo"
		a.pick = [body.x, body.y]
		if sim.tick - body.since < 2:
			return true
		body.looter = Teams.label(a)
		for person: Dictionary in a.members:
			var take := mini(6 - int(person.ammo), int(body.ammo))
			person.ammo += take
			body.ammo -= take
		a.reserve += body.get("food", 0)
		body.food = 0
		a.cargo += body.cargo
		body.cargo = 0
		sim.count("saqueos")
		var note := "%s registró la mochila de %s" % [body.looter, dead]
		Teams.remember(a, note, sim.tick)
		sim.record(note, sim.point(body), "restos")
		return true
	return false


func deposit(job: String, quantity: int) -> int:
	var added := mini(6 - int(stores.get(job, 0)), quantity)
	stores[job] = int(stores.get(job, 0)) + added
	return added


## Una venda personal viaja con quien la recibió. Se emplea antes de
## calcular si una herida acumulada resulta mortal.
func dress(sim, person: Dictionary, at: Vector2) -> bool:
	if not person.get("bandage", false):
		return false
	person.erase("bandage")
	person.erase("unattended")
	person.erase("strikes")
	person.helped = true
	person.aid_place = Teams.place(at)
	sim.count("vendas usadas")
	sim.record("%s usó tu venda" % Teams.alias_for(person.name), at)
	return true


func offer(sim, who: String) -> bool:
	var key: String = "savia" if who == "Zoya" else Teams.VISITORS.get(who, [""])[0]
	var unit: Dictionary = sim.actors.get(key, {})
	if unit.get("mode", "") != "descanso" or unit.until <= sim.tick or not unit.has("visit"):
		return false
	for person: Dictionary in unit.members:
		if Teams.alias_for(person.name) != who or person.get("bandage", false):
			continue
		person.bandage = true
		sim.count("vendas entregadas")
		return true
	return false


func report_trip(person: Dictionary, fallback: String) -> String:
	if person.erase("helped"):
		var place: String = person.get("aid_place", "la calle")
		person.erase("aid_place")
		return "En %s usé la venda que me diste. Pude seguir andando." % place
	return person.get("story", fallback)

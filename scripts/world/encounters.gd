extends RefCounted
## Un solo árbitro para encuentros remotos y cercanos. Los segundos usan
## posiciones de los cuerpos y visibilidad del nivel. El anfitrión guarda
## los enfrentamientos en curso, incluso en medio de una salva.
const Teams = preload("res://scripts/world/companies.gd")
var fights := {}
var orders := {}
## rivals dirige la marcha. Cada arma puede elegir entre todos los contactos.
var rivals := {}
var links := {}
var _volley := {}


func reset() -> void:
	fights.clear()
	orders.clear()
	rivals.clear()
	links.clear()
	_volley.clear()


func enemies(key: String) -> Array:
	return links.get(key, {}).keys()


func _link(id: String, a: String, b: String) -> void:
	for k: String in [a, b]:
		var other := b if k == a else a
		if not links.has(k):
			links[k] = {}
			rivals[k] = other
		links[k][other] = id


func _can_join(sim, a: String, b: String) -> bool:
	if links.get(a, {}).has(b):
		return false
	if not rivals.has(a) and not rivals.has(b):
		return true
	# Las cacerías conservan una sola presa. Una tregua no abre un frente.
	for k: String in [a, b]:
		if sim.actors[k].kind != "saqueadores":
			return false
		if rivals.has(k) and sim.actors[rivals[k]].kind != "saqueadores":
			return false
	return sim.history.relation(sim.actors[a], sim.actors[b], sim.tick) == "hostil"


func save() -> Dictionary:
	var out := {}
	for id: String in fights:
		var row: Dictionary = fights[id].duplicate()
		for key: String in [row.a, row.b]:
			var pos: Vector2 = orders[key]
			row[key] = [pos.x, pos.y]
		out[id] = row
	return out


func restore(data: Dictionary, actors: Dictionary) -> void:
	reset()
	for id: String in data:
		var row: Dictionary = data[id].duplicate()
		if not actors.has(row.a) or not actors.has(row.b):
			continue
		for key: String in [row.a, row.b]:
			orders[key] = Vector2(row[key][0], row[key][1])
			row.erase(key)
		_link(id, row.a, row.b)
		fights[id] = row


func advance(sim) -> void:
	for id: String in fights.keys():
		if fights.has(id):
			_resolve(sim, id, fights[id])
	var reinforce: bool = sim.tick % 3 != 0
	if reinforce and fights.is_empty():
		return
	var free := []
	for key: String in sim.actors:
		var a: Dictionary = sim.actors[key]
		if (
			key == "cuervos"
			or a.mode == "extinta"
			or (rivals.has(key) and a.kind != "saqueadores")
			or a.mode == "descanso"
			or a.has("aid")
			or (a.has("members") and a.get("withdraw", false) and Teams.injuries(a) >= 2)
			or a.get("truce", 0) > sim.tick
		):
			continue
		if not rivals.has(key) and a.until > sim.tick and a.mode != "registro":
			continue
		if reinforce and a.kind != "saqueadores":
			continue
		if a.kind == "llamador" and sim.phase(fmod(sim.tick, 1440) / 60.) not in ["ocaso", "noche"]:
			continue
		if a.kind == "jauría" and a.hunger > 30 and sim._scavenge(a):
			continue
		free.append(key)
	var candidates := []
	for i in free.size():
		var ka: String = free[i]
		var a: Dictionary = sim.actors[ka]
		var at := Vector2(a.x, a.y)
		for j in range(i + 1, free.size()):
			var kb: String = free[j]
			if reinforce and not (rivals.has(ka) or rivals.has(kb)):
				continue
			var b: Dictionary = sim.actors[kb]
			var gap := at.distance_squared_to(Vector2(b.x, b.y))
			if gap > 36 * 36:
				continue
			var rank := _priority(sim, a, b, sqrt(gap))
			if rank > 0:
				candidates.append([rank - gap * .0005, ka, kb])
	candidates.sort_custom(func(x, y): return x[0] > y[0])
	for pair: Array in candidates:
		var a: String = pair[1]
		var b: String = pair[2]
		if not _can_join(sim, a, b) or not _visible(sim, a, b):
			continue
		if sim.actors[a].get("truce", 0) > sim.tick or sim.actors[b].get("truce", 0) > sim.tick:
			continue
		_begin(sim, a, b)


func _priority(sim, a: Dictionary, b: Dictionary, d: float) -> int:
	if a.has("members") and b.has("members"):
		match sim.history.relation(a, b, sim.tick):
			"hostil":
				# Tras una emboscada, los viajeros rodean el tramo peligroso
				# en la simulación lejana. Cerca se exige cobertura real.
				var civilian: Dictionary = a if a.kind == "viajeros" else b
				var threat: Dictionary = b if a.kind == "viajeros" else a
				if (
					civilian.kind == "viajeros"
					and sim.history.grudge(civilian, threat, sim.tick) > 0
					and d > 12
					and not sim.local.has(civilian.get("unit", ""))
					and not sim.local.has(threat.get("unit", ""))
				):
					return 0
				return 5 if d < 32 else 0
			"aliada", "propia":
				return 1 if d < 10 else 0
		return 0
	if a.has("members") or a.kind == "fauna":
		var swap := a
		a = b
		b = swap
	if b.kind != "fauna" and not b.has("members"):
		return 0
	return _predator(a, b, d)


func _predator(a: Dictionary, b: Dictionary, d: float) -> int:
	match a.kind:
		"jauría":
			if b.kind == "fauna":
				return 3 if a.hunger > 20 else 0
			if b.members.size() == 1:
				return 7 if (a.hunger > 20 and d < 25) or (a.hunger > 5 and d < 12) else 0
			return 4 if a.hunger > 65 or d < 9 else 0
		"llamador":
			return 4 if d < 18 and b.has("members") and Teams.strength(b) < 2 else 0
		"inquilino":
			return 6 if d < 8 else 0
	return 0


func _visible(sim, key: String, other: String) -> bool:
	if sim.visibility.is_valid() and (sim.local.has(key) or sim.local.has(other)):
		return sim.visibility.call(key, other)
	return true


func _begin(sim, ka: String, kb: String) -> void:
	var a: Dictionary = sim.actors[ka]
	var b: Dictionary = sim.actors[kb]
	if a.has("members") and b.has("members") and sim.history.relation(a, b, sim.tick) != "hostil":
		var gift := Teams.share(a, b)
		if gift == "":
			gift = Teams.share(b, a)
		if gift != "":
			sim.count("ayudas")
			sim.record(gift, sim.point(a))
			Teams.remember(a, gift, sim.tick)
			Teams.remember(b, gift, sim.tick)
			sim.rumor(gift + " en " + Teams.place(sim.point(a)) + ".")
			a.truce = sim.tick + 24
			b.truce = sim.tick + 24
		return
	if (
		a.kind == "fauna"
		or (
			a.has("members")
			and (not b.has("members") or (a.kind == "viajeros" and b.kind == "saqueadores"))
		)
	):
		_begin(sim, kb, ka)
		return
	var hunt := not a.has("members")
	var row := {"a": ka, "b": kb, "start": sim.tick, "hunt": hunt, "round": 0}
	# Una persona que recuerda una persecución sale con un señuelo preparado.
	if hunt and a.kind == "jauría" and b.has("members"):
		var alarm: bool = b.get("warned", false)
		if alarm and b.reserve > 0 and b.members[0].hurt < 2:
			row["bait"] = true
		b.warned = true
	var id := Teams.pair(ka, kb)
	if rivals.has(ka) or rivals.has(kb):
		sim.count("frentes cruzados")
	_link(id, ka, kb)
	fights[id] = row
	sim.encounters += 1
	sim.count("cacerías" if hunt else "disputas")
	if hunt and a.kind == "jauría" and b.has("members") and b.members.size() == 1:
		sim.count("solitarios")
	sim.record("%s encara a %s" % [Teams.label(a), Teams.label(b)], sim.point(a))
	_direct(sim, row)
	sim.action.emit("aviso", ka, kb, sim.point(a))


func _direct(sim, row: Dictionary) -> void:
	var a: Dictionary = sim.actors[row.a]
	var b: Dictionary = sim.actors[row.b]
	var p := Vector2(a.x, a.y)
	var q := Vector2(b.x, b.y)
	var dir := p.direction_to(q)
	if dir.is_zero_approx():
		dir = Vector2.RIGHT
	var armed: bool = Teams.armed(b)
	a.mode = "acecho" if row.hunt else "apuntar"
	b.mode = "apuntar" if armed else "huida"
	orders[row.a] = q + dir * 2.6 if row.hunt and a.kind != "inquilino" and not armed else p
	if row.hunt and armed:
		orders[row.a] = q if a.kind != "inquilino" else p
	orders[row.b] = (
		q
		if armed
		else (q + dir * (2.55 if row.hunt else 3.15)).clamp(Vector2.ONE, Vector2(1598, 1198))
	)
	if a.has("members") and not Teams.armed(a):
		a.mode = "huida"
		orders[row.a] = (p - dir * 3.15).clamp(Vector2.ONE, Vector2(1598, 1198))


func _resolve(sim, id: String, row: Dictionary) -> void:
	var a: Dictionary = sim.actors[row.a]
	var b: Dictionary = sim.actors[row.b]
	var gap := Vector2(a.x, a.y).distance_to(Vector2(b.x, b.y))
	var age: int = sim.tick - row.start
	if not row.hunt and sim.history.relation(a, b, sim.tick) != "hostil":
		_end(sim, id, row)
		return
	if age > 12 or gap > 39 or not _visible(sim, row.a, row.b):
		if row.hunt:
			sim.count("escapes")
		_end(sim, id, row)
		return
	if row.get("bait", false) and gap > 2. and b.reserve > 0:
		_end(sim, id, row)
		b.reserve -= 1
		a.hunger = 0
		a.mode = "comiendo"
		a.until = sim.tick + 16
		b.warned = false
		sim.count("señuelos")
		sim.count("escapes")
		b.story = (
			"Solté la carne en "
			+ Teams.place(sim.point(b))
			+ ". Los perros se quedaron a comer. Yo seguí corriendo."
		)
		b.members[0].story = b.story
		Teams.remember(b, b.story, sim.tick)
		sim.record(Teams.label(b) + " deja un cebo", sim.point(a), "restos")
		return
	_direct(sim, row)
	if row.hunt and gap < (7. if a.kind == "inquilino" else 1.85):
		sim.action.emit("morder", row.a, row.b, sim.point(a))
		sim.count("capturas")
		_finish(sim, id, row, row.a, row.b, "mordida")
		return
	if age % 2 == 0:
		return
	row.round += 1
	var first: String = row.a if (int(row.start) + int(row.round)) % 2 else row.b
	for shooter: String in [first, row.b if first == row.a else row.a]:
		var unit: Dictionary = sim.actors[shooter]
		# En escena cada arma decide por separado en el reloj de física.
		if unit.kind != "saqueadores" or (sim.local_fire and sim.local.has(shooter)):
			continue
		var foe: String = row.b if shooter == row.a else row.a
		if _volley.get(shooter, -1) == sim.tick or not _visible(sim, shooter, foe):
			continue
		if links[shooter].size() > 1 and foe != _focus(sim, shooter):
			continue
		var slot := _relay(unit, row.round, sim.tick)
		if slot < 0:
			continue
		_volley[shooter] = sim.tick
		var person: Dictionary = unit.members[slot]
		sim.count("disparos")
		if slot == 1:
			sim.count("disparos de vigía")
		sim.action.emit("disparo", shooter, foe, sim.point(unit))
		if row.round == 1:
			sim.record("Disparos en " + Teams.place(sim.point(unit)), sim.point(unit), "casquillos")
		var chance: float = 36. + row.round * 9. - person.hurt * 9. - gap * .55
		var claim: Dictionary = sim.claims.get(Teams.place(sim.point(unit)), {})
		if claim.get("owner", "") == unit.faction:
			chance += 12.
		var defense: Dictionary = sim.claims.get(Teams.place(sim.point(sim.actors[foe])), {})
		if defense.get("owner", "") == sim.actors[foe].get("faction", "-"):
			if sim.point(defense).distance_to(sim.point(sim.actors[foe])) < 16:
				chance -= 6. * defense.get("level", 1)
		if (
			posmod(hash("%s/%d/%d" % [shooter, int(row.start) + sim.world_seed, row.round]), 100)
			< chance
		):
			var target: Dictionary = sim.actors[foe]
			var victim := 0
			if target.get("members", []).size() > 1:
				victim = posmod(hash("%s/%d" % [person.name, sim.tick + sim.world_seed]), 2)
			_finish(sim, id, row, shooter, foe, "disparo", slot, victim)
			return
	if not row.hunt and a.mode == "huida" and b.mode == "huida":
		_end(sim, id, row)
	elif not row.hunt and (a.mode == "huida" or b.mode == "huida") and b.kind == "saqueadores":
		var loser: String = row.a if a.mode == "huida" else row.b
		_finish(sim, id, row, row.b if loser == row.a else row.a, loser, "retirada")


func _focus(sim, key: String) -> String:
	var unit: Dictionary = sim.actors[key]
	var best := INF
	var choice := ""
	for other: String in enemies(key):
		var foe: Dictionary = sim.actors[other]
		var row: Dictionary = fights[links[key][other]]
		if (int(sim.tick) - int(row.start)) % 2 == 0 or not _visible(sim, key, other):
			continue
		var cost: float = sim.point(unit).distance_to(sim.point(foe))
		cost -= sim.history.grudge(unit, foe, sim.tick)
		if cost < best or (cost == best and other < choice):
			choice = other
			best = cost
	return choice


func _relay(unit: Dictionary, volley: int, tick: int) -> int:
	for i in unit.members.size():
		var slot := posmod(volley - 1 + i, unit.members.size())
		if Teams.shoot(unit.members[slot], tick):
			return slot
	return -1


func hit(sim, shooter: String, slot: int, enemy: String, victim: int) -> void:
	if (
		not links.get(shooter, {}).has(enemy)
		or slot < 0
		or slot >= sim.actors[shooter].members.size()
		or victim < 0
		or victim >= sim.actors[enemy].get("members", [null]).size()
	):
		return
	var id: String = links[shooter][enemy]
	_finish(sim, id, fights[id], shooter, enemy, "disparo", slot, victim)


func _end(sim, id: String, row: Dictionary) -> void:
	for key: String in [row.a, row.b]:
		links[key].erase(row.b if key == row.a else row.a)
		if not links[key].is_empty():
			rivals[key] = links[key].keys()[0]
			continue
		links.erase(key)
		orders.erase(key)
		rivals.erase(key)
		var unit: Dictionary = sim.actors[key]
		unit.truce = sim.tick + 88
		unit.mode = "ronda"
		unit.until = 0
		unit.erase("road")
	fights.erase(id)


func _finish(
	sim,
	id: String,
	row: Dictionary,
	winner: String,
	loser: String,
	cause: String,
	slot := 0,
	victim := 0
) -> void:
	_end(sim, id, row)
	# La unidad que se retira abandona todos sus frentes. Los demás continúan.
	for other: String in enemies(loser):
		var edge: String = links[loser][other]
		_end(sim, edge, fights[edge])
	var a: Dictionary = sim.actors[winner]
	var b: Dictionary = sim.actors[loser]
	var at := Vector2(b.x, b.y)
	var zone := Teams.place(at)
	var sender: String = a.members[slot].name if a.has("members") else Teams.label(a)
	var fatal := false
	var note := "%s ahuyentó a %s" % [sender, Teams.label(b)]
	if b.has("members"):
		if cause != "retirada":
			var patient: Dictionary = b.members[victim]
			if sim.history.dress(sim, patient, at):
				note = "%s se vendó tras el ataque de %s" % [Teams.alias_for(patient.name), sender]
				if a.has("members"):
					sim.history.wound(sim, a, b, sender, patient)
			else:
				# Volver a caer el mismo día sin haber recibido auxilio puede ser fatal.
				if sim.tick - patient.get("unattended", -2000) >= 720:
					patient.strikes = 0
				patient.strikes = int(patient.get("strikes", 0)) + 1
				var risk: int = posmod(
					hash("%s/%d" % [patient.name, sim.tick + sim.world_seed]), 100
				)
				if patient.strikes >= 2 and risk < 2:
					patient.hurt = 2
				patient.unattended = sim.tick
				patient.hurt = mini(3, int(patient.hurt) + 1)
				note = "%s hirió a %s" % [sender, Teams.alias_for(patient.name)]
				b.story = (
					(
						"Me alcanzaron los perros en "
						if cause == "mordida" and a.kind == "jauría"
						else "Me hirieron en "
					)
					+ zone
					+ ". Aún me tiemblan las manos."
				)
				patient.story = b.story
				if a.has("members"):
					sim.history.wound(sim, a, b, sender, patient)
				if patient.hurt >= 3:
					fatal = true
					note = sim.history.fall(sim, loser, victim, sender, at)
				elif b.members.size() == 2 and b.medic > 0 and b.members[1 - victim].hurt < 2:
					b.aid = {"index": victim, "limit": sim.tick + 10, "arrive": sim.tick + 2}
			sim.count("heridas")
		b.withdraw = true
		if b.cargo > 0 and not fatal:
			b.cargo -= 1
			if a.has("members"):
				a.cargo += 1
			sim.count("pérdidas")
		Teams.remember(b, note, sim.tick)
		Teams.remember(a, note, sim.tick)
		var news := note.left(1).to_upper() + note.substr(1) + " en " + zone + "."
		if a.has("members") and sim.history.relation(a, b, sim.tick) == "neutral":
			news += " Han pactado una tregua de ocho horas."
		sim.rumor(news)
	if a.kind == "saqueadores":
		sim.claim(a, at)
		if not rivals.has(winner):
			a.mode = "registro"
	else:
		a.hunger = 0 if b.kind == "fauna" else maxf(0., a.hunger - 12.)
		a.mode = "comiendo" if b.kind == "fauna" else "vigilar"
	if not rivals.has(winner):
		a.until = sim.tick + 8
	if b.mode == "extinta":
		sim.record(note, at)
		return
	b.mode = "huida"
	b.direction = -1
	b.goal = maxi(0, int(b.goal) - 1)
	var away := Vector2(a.x, a.y).direction_to(at)
	if away.is_zero_approx():
		away = Vector2.LEFT
	var to := (at + away * 18.).clamp(Vector2.ONE, Vector2(1598, 1198))
	b.escape = [to.x, to.y]
	b.until = sim.tick + (12 if b.has("aid") else 7)
	sim.record(note, at, "carroña" if b.kind == "fauna" else "restos")

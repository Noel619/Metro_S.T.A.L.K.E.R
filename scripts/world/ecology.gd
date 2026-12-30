class_name Ecology
extends RefCounted
signal action(kind: String, key: String, target: String, position: Vector2)
## Posiciones en metros del plano. El mismo estado avanza al dormir y al caminar.
## Solo se serializan números, cadenas y matrices para conservarlo en el JSON.

const ROUTES := {
	"volga": [[96, 96], [200, 135], [300, 175], [320, 285], [260, 320], [170, 250], [130, 190]],
	"norte": [[190, 1136], [224, 1042], [451, 952], [379, 766], [255, 884]],
	"relevo":
	[
		[1160, 610],
		[862, 615],
		[694, 598],
		[612, 465],
		[575, 330],
		[442, 324],
		[357, 317],
		[292, 326],
		[237, 330]
	],
	"planta": [[1160, 610], [1297, 607], [1294, 814], [1172, 826], [1050, 828]],
	"centro": [[819, 1106], [847, 1018], [988, 962], [1044, 1042]],
	"mercado": [[585, 502], [551, 473], [494, 432], [473, 351], [490, 433]],
	"barranco": [[690, 1120], [597, 1084], [545, 1031], [627, 1099]],
	"liebre": [[165, 205], [240, 162], [305, 182], [300, 285], [277, 318], [190, 246]],
	"cuervos": [[454, 372], [366, 307], [312, 281], [275, 328], [357, 317]],
	"ratas": [[694, 598], [560, 458], [480, 357], [580, 471]],
	"madriguera": [[194, 375]],
	"clinica": [[500, 1010]],
	"hotel": [[1077, 918]],
	"peaje": [[620, 468], [575, 330], [442, 324], [357, 317], [292, 326]],
	"ceniza": [[245, 350], [292, 326], [357, 317], [442, 324], [575, 330]],
	"correo": [[330, 295], [357, 317], [442, 324], [494, 432], [585, 502]],
	"savia": [[334, 290], [300, 285], [277, 318], [237, 330], [170, 250]],
	"hollin": [[585, 502], [694, 598], [862, 615], [1160, 610]],
	"niebla": [[237, 330], [260, 320], [320, 285], [442, 324]],
	"torre": [[1032, 918], [988, 962], [847, 1018], [797, 1084]],
	"abedul": [[190, 1136], [224, 1042], [451, 952], [379, 766]],
	"tiza": [[694, 598], [607, 470], [575, 330], [442, 324]]
}
const SPECIES := [
	"jauría",
	"jauría",
	"saqueadores",
	"saqueadores",
	"saqueadores",
	"llamador",
	"llamador",
	"fauna",
	"fauna",
	"fauna",
	"inquilino",
	"inquilino",
	"inquilino",
	"saqueadores",
	"saqueadores",
	"viajeros",
	"viajeros",
	"viajeros",
	"viajeros",
	"saqueadores",
	"viajeros",
	"saqueadores"
]
const Companies = preload("res://scripts/world/companies.gd")
const LIMIT := 60
const GRAPH := "res://data/ciudad/recorridos.json"
var actors: Dictionary = {}
var roads: Dictionary = {}
var local: Dictionary = {}
var journal: Array = []
var traces: Array = []
var tick := -1
var encounters := 0
var world_seed := 0
var conflict := preload("res://scripts/world/encounters.gd").new()
var supplies := {}
var claims := {}
var news := []
var totals := {}
var visibility: Callable
var local_fire := false
var medicine := 0
var history := preload("res://scripts/world/aftermath.gd").new()
var loot_visible: Callable


static func phase(hour: float) -> String:
	if hour < 5 or hour >= 20:
		return "noche"
	if hour < 8:
		return "amanecer"
	return "día" if hour < 16.5 else "ocaso"


func reset(new_seed := 0) -> void:
	world_seed = new_seed
	medicine = 0
	history.restore({})
	local.clear()
	supplies.clear()
	claims.clear()
	news.clear()
	totals.clear()
	conflict.reset()
	if roads.is_empty() and FileAccess.file_exists(GRAPH):
		roads = JSON.parse_string(FileAccess.get_file_as_string(GRAPH))
	tick = -1
	actors.clear()
	journal.clear()
	traces.clear()
	encounters = 0
	var i := 0
	for key: String in ROUTES:
		var home: Array = station(key, 0)
		actors[key] = {
			"x": home[0],
			"y": home[1],
			"kind": SPECIES[i],
			"goal": 1,
			"mode": "reposo",
			"hunger": i * 3,
			"fatigue": 0,
			"until": 0,
			"food": 0,
			"direction": 1
		}
		Companies.enlist(key, actors[key])
		i += 1


static func point(actor: Dictionary) -> Vector2:
	return Vector2(actor.x, actor.y)


static func relocate(actor: Dictionary, p: Vector2) -> void:
	actor.x = p.x
	actor.y = p.y


func station(key: String, index: int) -> Array:
	if not roads.has(key) or key == "cuervos":
		return ROUTES[key][index]
	return roads[key][0][0] if index == 0 else roads[key][index - 1][-1]


## El mismo tramo en ambos sentidos. El índice de curva se conserva en el guardado.
func waypoint(key: String, actor: Dictionary) -> Vector2:
	var goal := clampi(actor.goal, 0, ROUTES[key].size() - 1)
	var node := station(key, goal)
	var end := Vector2(node[0], node[1])
	if not roads.has(key) or key == "cuervos":
		return end
	var way := 1 if goal > 0 and (actor.direction > 0 or goal == ROUTES[key].size() - 1) else -1
	var edge := goal - 1 if way == 1 else goal
	var points: Array = roads[key][edge]
	var cursor := int(actor.get("curve", 0))
	if actor.get("road", -1) != edge or actor.get("way", 0) != way:
		var best := INF
		for i in points.size() - 1:
			var a := Vector2(points[i][0], points[i][1])
			var b := Vector2(points[i + 1][0], points[i + 1][1])
			var gap := Geometry2D.get_closest_point_to_segment(point(actor), a, b).distance_to(
				point(actor)
			)
			if gap < best:
				best = gap
				cursor = i + 1 if way == 1 else i
		actor["road"] = edge
		actor["way"] = way
	while cursor >= 0 and cursor < points.size():
		var target := Vector2(points[cursor][0], points[cursor][1])
		if point(actor).distance_to(target) > .18:
			actor["curve"] = cursor
			return target
		cursor += way
	return end


func destination(key: String) -> Vector2:
	var a: Dictionary = actors[key]
	if a.has("aid") or a.mode in ["saqueo", "extinta"]:
		return point(a)
	if conflict.orders.has(key):
		return conflict.orders[key]
	if a.mode == "recoger":
		return Vector2(a.pick[0], a.pick[1]).move_toward(point(a), .84)
	if a.until > tick or a.mode == "descanso":
		if a.mode == "huida" and a.has("escape"):
			return Vector2(a.escape[0], a.escape[1])
		return point(a)
	return waypoint(key, a)


func enter(key: String) -> void:
	local[key] = true


func update_local(key: String, at: Vector2, mate: Vector2 = Vector2.INF) -> void:
	var a: Dictionary = actors[key]
	relocate(a, at)
	if mate.is_finite():
		var offset := (mate - at).limit_length(12.0)
		a["buddy"] = [offset.x, offset.y]


func leave(key: String) -> void:
	local.erase(key)
	actors[key].erase("local_mode")
	actors[key].erase("road")


func advance(day: int, minute: float) -> void:
	if actors.is_empty():
		reset()
	var finish := (day - 1) * 1440 + int(minute)
	if tick < 0:
		tick = (day - 1) * 1440
	while tick < finish:
		tick += 1
		var hour := fmod(tick, 1440) / 60.0
		for key: String in actors:
			if actors[key].mode == "extinta":
				continue
			if not actors[key].has("aid") or not _treat(key, actors[key]):
				_step(key, actors[key], hour)
		conflict.advance(self)
		for zone: String in claims.keys():
			if claims[zone].until <= tick:
				claims.erase(zone)
		while not traces.is_empty() and int(traces.front().time) + 1440 < tick:
			traces.pop_front()


func _step(key: String, a: Dictionary, hour: float) -> void:
	if conflict.orders.has(key):
		if not local.has(key):
			var chase := point(a).move_toward(conflict.orders[key], 5.8)
			relocate(a, chase.clamp(Vector2.ONE, Vector2(1598, 1198)))
		return
	if a.until > tick:
		if not local.has(key) and a.mode == "huida" and a.has("escape"):
			relocate(a, point(a).move_toward(Vector2(a.escape[0], a.escape[1]), 3.8))
		return
	if not history.scavenge(self, key, a):
		_follow_route(key, a, hour)


func _follow_route(key: String, a: Dictionary, hour: float) -> void:
	var route: Array = ROUTES[key]
	var night := phase(hour) == "noche"
	var den := station(key, 0)
	var home := Vector2(den[0], den[1])
	var away := point(a).distance_to(home) > 1
	var active: bool = (night or hour >= 16.5) if a.kind == "llamador" else not night
	if a.kind == "inquilino":
		a.mode = "acecho" if night or a.hunger > 65 else "escucha"
		a.hunger = (int(a.hunger) + 1) % 100
		return
	var retiring: bool = not active or a.fatigue >= 93 or a.get("withdraw", false)
	if a.has("members") and not away and a.get("withdraw", false):
		a.erase("withdraw")
		_return_home(a)
		a.until = tick + 90
		a.mode = "descanso"
		a.direction = 1
		a.goal = 1
		return
	if retiring and not away:
		a.mode = "descanso"
		a.fatigue = maxf(0, a.fatigue - .75)
		a.hunger = maxf(0, a.hunger - .38)
		a.goal = 1
		a.direction = 1
		return
	var index := clampi(int(a.goal), 0, route.size() - 1)
	a.mode = "regreso" if retiring else ("caza" if a.hunger > 50 else "ronda")
	if retiring and a.direction > 0:
		a.direction = -1
		index = maxi(0, index - 1)
		a.goal = index
	var node := station(key, index)
	var target := Vector2(node[0], node[1])
	var speed := 2.35 if a.has("members") else 3.4
	if a.has("members") and Companies.injuries(a) > 0:
		speed *= .76
	if a.mode == "caza":
		speed *= 1.25
	if not local.has(key):
		var left := speed
		while left > .001 and point(a).distance_to(target) > .1:
			var next := waypoint(key, a)
			var travel := point(a).distance_to(next)
			if travel < .001:
				break
			relocate(a, point(a).move_toward(next, left))
			left -= travel
	a.fatigue = minf(100, a.fatigue + .056)
	a.hunger = minf(100, a.hunger + .11)
	if point(a).distance_to(target) > (.95 if local.has(key) else .1):
		return
	if index == route.size() - 1 or retiring:
		a.direction = -1
	if index == 0:
		a.direction = 1
		a.fatigue = 0
		a.hunger = 0
		a.mode = "descanso"
		a.until = tick + 48
		if a.has("members"):
			_return_home(a)
			a.erase("withdraw")
		record(Companies.label(a) + " vuelve al refugio", target)
	elif a.has("members") and not retiring:
		a.until = tick + 14
		a.mode = "registro"
		_collect(a, target)
		if index == route.size() - 1:
			a.hunger = 0
	a.goal = maxi(0, index + int(a.direction))


## El herido espera a que llegue su compañero. Si la ruta está cortada
## abandonan el intento. Fuera de escena el tiempo de aproximación es estimado.
func _treat(key: String, a: Dictionary) -> bool:
	var aid: Dictionary = a.aid
	var victim: int = aid.index
	var helper: Dictionary = a.members[1 - victim]
	var patient: Dictionary = a.members[victim]
	if tick > aid.limit or helper.hurt >= 2 or a.medic <= 0 or patient.hurt == 0:
		a.erase("aid")
		return false
	if local.has(key):
		if not aid.get("together", false):
			aid.erase("since")
			return true
	elif tick < aid.arrive:
		return true
	if not aid.has("since"):
		aid.since = tick
	if tick - aid.since < 2:
		return true
	a.medic -= 1
	patient.hurt -= 1
	patient.erase("unattended")
	patient.friend = helper.name
	patient.story = "%s me apretó la venda con los dientes. Aún se ven las marcas." % helper.name
	helper.story = "Gasté la última venda en %s. Me pagará el té." % patient.name
	var words := "%s vendó a %s" % [helper.name, patient.name]
	Companies.remember(a, words, tick)
	record(words, point(a))
	count("curas de pareja")
	a.erase("aid")
	return false


func _return_home(a: Dictionary) -> void:
	if is_same(a, actors.savia):
		var doses := mini(4 - medicine, int(a.cargo))
		medicine += doses
		a.visit = {
			"time": tick,
			"hurt": a.members[0].hurt,
			"cargo": a.cargo,
			"doses": doses,
			"story": history.report_trip(a.members[0], a.get("story", ""))
		}
		a.erase("story")
		a.members[0].erase("story")
		var note := (
			"Zoya ha vuelto herida. Está con Lidia."
			if a.visit.hurt > 0
			else "Zoya está abajo. La última vez que la vi iba a por un té."
		)
		rumor(note)
		count("regresos de Zoya")
	elif a.kind == "viajeros" and not a.members.is_empty():
		var arrivals := {}
		var delivered := history.deposit(a.job, a.cargo)
		for p: Dictionary in a.members:
			arrivals[p.name] = {
				"time": tick,
				"hurt": p.hurt,
				"cargo": a.cargo,
				"delivered": delivered,
				"job": a.job,
				"story": history.report_trip(p, ""),
				"loss": p.get("loss", ""),
				"friend": p.get("friend", "")
			}
			p.erase("story")
			count("regresos de " + p.name)
		a.visit = arrivals
		a.erase("story")
	if a.cargo > 0:
		count("entregas")
		if a.faction == "Ferroviarios":
			rumor(
				(
					"%s volvió con %s. Llegaron a tiempo para la cura de hoy."
					% [Companies.label(a), a.job]
				)
			)
	Companies.recover(a)


func _collect(a: Dictionary, at: Vector2) -> void:
	var slot := "%d/%d" % [roundi(at.x / 12), roundi(at.y / 12)]
	var stock: Dictionary = supplies.get(slot, {})
	if stock.is_empty() or tick >= stock.refill:
		stock = {"left": 2, "refill": tick + 900}
		supplies[slot] = stock
	if stock.left <= 0:
		count("agotados")
		Companies.remember(a, "Encontramos el almacén vacío.", tick)
		return
	stock.left -= 1
	a.cargo += 1
	a.food = mini(4, int(a.food) + 1)
	count("registros")
	record(
		"%s recoge %s" % [Companies.label(a), a.job],
		at,
		"campamento" if a.kind == "saqueadores" else "restos"
	)
	if a.kind == "saqueadores":
		claim(a, at)


func claim(a: Dictionary, at: Vector2) -> void:
	var zone := Companies.place(at)
	var old: Dictionary = claims.get(zone, {})
	if old.get("owner", a.faction) != a.faction and old.until > tick:
		count("relevos")
		var band: String = "los del Puente" if a.faction == "Puente" else "los " + a.faction
		rumor("Han cambiado los colores en %s. Ahora mandan %s." % [zone, band])
	var rank := 1
	if old.get("owner", "") == a.faction and old.until > tick and point(old).distance_to(at) < 32.:
		rank = mini(3, int(old.get("level", 1)) + 1)
		if rank == 2:
			count("fortificaciones")
		at = point(old)
	claims[zone] = {"owner": a.faction, "until": tick + 480, "x": at.x, "y": at.y, "level": rank}


func rumor(words: String) -> void:
	news.append({"tick": tick, "words": words})
	if news.size() > 12:
		news.pop_front()


func report() -> String:
	if news.is_empty() or tick - news.back().tick > 720:
		return "Hace horas que nadie llama por radio. No te sabría decir."
	return news.back().words


func count(event: String) -> void:
	totals[event] = int(totals.get(event, 0)) + 1


func _scavenge(pack: Dictionary) -> bool:
	for trace: Dictionary in traces:
		if trace.kind == "carroña" and point(pack).distance_to(point(trace)) < 30:
			trace.kind = "restos"
			pack.hunger = 0
			pack.food += 1
			pack.until = tick + 11
			pack.mode = "comiendo"
			record("La jauría encuentra carroña", point(trace))
			return true
	return false


func record(message: String, p: Vector2, trace: String = "") -> void:
	journal.append(
		(
			"D%d  %02d:%02d   %s  ·  %d / %d"
			% [1 + floori(tick / 1440.0), floori(tick / 60.0) % 24, tick % 60, message, p.x, p.y]
		)
	)
	if journal.size() > LIMIT:
		journal.pop_front()
	if trace != "":
		traces.append({"x": p.x, "y": p.y, "time": tick, "kind": trace})
		if traces.size() > LIMIT:
			traces.pop_front()


func save() -> Dictionary:
	return {
		"actors": actors.duplicate(true),
		"traces": traces.duplicate(true),
		"journal": journal.duplicate(),
		"tick": tick,
		"encounters": encounters,
		"world_seed": world_seed,
		"medicine": medicine,
		"history": history.save(),
		"conflict": conflict.save(),
		"news": news.duplicate(true),
		"claims": claims.duplicate(true),
		"supplies": supplies.duplicate(true),
		"totals": totals.duplicate()
	}


func restore(data: Dictionary) -> void:
	reset()
	if data.is_empty():
		return
	tick = int(data.tick)
	world_seed = int(data.get("world_seed", 0))
	history.restore(data.get("history", {}))
	medicine = clampi(data.get("medicine", 0), 0, 4)
	encounters = int(data.encounters)
	for key: String in data.actors:
		if actors.has(key):
			actors[key].merge(data.actors[key].duplicate(true), true)
	conflict.restore(data.get("conflict", {}), actors)
	news = data.get("news", []).duplicate(true)
	claims = data.get("claims", {}).duplicate(true)
	supplies = data.get("supplies", {}).duplicate(true)
	totals = data.get("totals", {}).duplicate()
	for event: String in totals:
		totals[event] = int(totals[event])
	traces = data.traces.duplicate(true)
	journal = data.journal.duplicate()

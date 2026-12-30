extends RefCounted
## Sólo el anfitrión. Un canal por persona y una única ventana de disparo
## para todos los blancos. Nunca se conserva un Player al dejar la escena.
const Teams = preload("res://scripts/world/companies.gd")
const SIGHT := 36.
const MUZZLE := 1.31
const SPEED := 360.
const GRAVITY := Vector3(0., -9.81, 0.)
var flight := []
var locks := {}
var safe := {}
var last_warning := {}
var _shelter := {}


static func member(key: String, slot: int) -> String:
	return key if slot == 0 else key + "_vigia"


func forget(key: String) -> void:
	for i in 2:
		var id := member(key, i)
		locks.erase(id)
		_shelter.erase(id)


static func _point(d, key: String, slot: int) -> Vector3:
	var pos: Vector3 = d._at(key)
	return pos if slot == 0 else d._partner.get(key, pos)


static func sight(d, crouch: float) -> float:
	var reach: float = SIGHT * (1. - .5 * crouch) * d.level.env.weather.sight_factor()
	return reach * (.38 if GameState.hour() < 6 or GameState.hour() >= 19 else 1.)


static func sees(
	d, id: String, origin: Vector3, to: Vector3, low: float, lit: bool, alert: bool
) -> bool:
	return (
		origin.distance_squared_to(to) <= 41. * 41.
		and ScoutPlan.can_spot(
			d._facing(id), CityPlan.to_plan(to - origin), sight(d, low), lit, alert
		)
		and d._clear(origin, to)
	)


## Una pared puede tapar al jefe y dejar al compañero a la vista.
static func contact(d, a: String, b: String) -> bool:
	var sim := GameState.ecology
	var current: bool = b in sim.conflict.enemies(a)
	for i in sim.actors[a].get("members", [null]).size():
		for j in sim.actors[b].get("members", [null]).size():
			var p := _point(d, a, i) + Vector3.UP * float(d._eye(a))
			var q := _point(d, b, j) + Vector3.UP * float(d._eye(b))
			if not d._clear(p, q):
				continue
			if current or p.distance_to(q) < 6.:
				return true
			var delta := CityPlan.to_plan(q - p)
			var reach := sight(d, 0.)
			if (
				ScoutPlan.can_spot(d._facing(member(a, i)), delta, reach, false, false)
				or ScoutPlan.can_spot(d._facing(member(b, j)), -delta, reach, false, false)
			):
				return true
	return false


## Se ponderan distancia, riesgo y continuidad. No importa el orden de conexión.
static func choose(options: Array, current: String) -> Dictionary:
	var best := {}
	var score := INF
	for option: Dictionary in options:
		var cost: float = (
			option.range - option.get("grudge", 0.) - (2.5 if option.id == current else 0.)
		)
		if option.armed:
			cost -= 5.
		if cost < score or (cost == score and option.id < best.id):
			best = option
			score = cost
	return best


func _target(d, key: String, id: String, origin: Vector3, players: Array[Player]) -> Dictionary:
	var sim := GameState.ecology
	var rivals: Array = sim.conflict.enemies(key)
	var options := []
	var alert: bool = d._plans[key].alerted(d._now()) or not rivals.is_empty()
	for rival: String in rivals:
		var other: Dictionary = sim.actors[rival]
		if (
			other.has("members")
			and sim.history.relation(sim.actors[key], other, sim.tick) != "hostil"
		):
			continue
		for j in other.get("members", [null]).size():
			var p := _point(d, rival, j) + Vector3.UP * float(d._eye(rival))
			if sees(d, id, origin, p, 0., false, alert):
				options.append(
					{
						"id": member(rival, j),
						"at": p,
						"key": rival,
						"grudge": sim.history.grudge(sim.actors[key], other, sim.tick),
						"slot": j,
						"range": origin.distance_to(p),
						"armed": Teams.armed(other) or other.kind == "jauría"
					}
				)
	for player in players:
		if player.condition.dead or player.position.y < -30:
			continue
		var gap := origin.distance_to(player.eye_position())
		# Sólo los Cuervos cazan a desconocidos. El resto protege un perímetro.
		var territory: float = 31. if sim.actors[key].faction == "Cuervos" else 12.
		if (
			gap > territory
			or not sees(
				d, id, origin, player.eye_position(), player.crouch, player.flashlight_on, alert
			)
		):
			continue
		var at := player.position.lerp(player.eye_position(), .76)
		if not d._clear(origin, at):
			continue
		options.append(
			{
				"id": "viajero_%d" % player.peer_id,
				"at": at,
				"player": player,
				"range": gap,
				"armed": false
			}
		)
	return choose(options, locks.get(id, {}).get("id", ""))


## El ayudante se acerca al herido. No se aplica la venda a través de tabiques.
static func assist(d, key: String, slot: int, here: Vector3, other: Vector3) -> Dictionary:
	var aid: Dictionary = GameState.ecology.actors[key].aid
	var close: bool = (
		here.distance_to(other) < .96 and d._clear(here + Vector3.UP, other + Vector3.UP)
	)
	aid.together = close
	var patient: bool = aid.index == slot
	var dest := here if patient or close else other.move_toward(here, .73)
	var mode := "herido" if patient else ("vendar" if close else "auxilio")
	if close:
		d._turn(member(key, slot), here, other)
	return {"dest": dest, "mode": mode}


func decide(d, key: String, slot: int, here: Vector3, players: Array[Player]) -> Dictionary:
	var sim := GameState.ecology
	var a: Dictionary = sim.actors[key]
	var id := member(key, slot)
	var person: Dictionary = a.members[slot]
	if a.has("aid") or a.mode in ["huida", "descanso"] or a.get("withdraw", false):
		locks.erase(id)
		return {}
	var now: float = d._now()
	var start := here + Vector3.UP * MUZZLE
	var target := _target(d, key, id, start, players)
	var previous: Dictionary = locks.get(id, {})
	if not Teams.ready(person, sim.tick):
		locks.erase(id)
		var reload: bool = person.get("reload", 0) > sim.tick
		if target.is_empty() and not reload:
			return {}
		var threat: Vector3 = target.get("at", previous.get("at", start))
		var hide := _cover(d, id, here, threat)
		return {"dest": hide, "mode": "recargar" if reload else "retirada"}
	_shelter.erase(id)
	if target.is_empty():
		locks.erase(id)
		return {}
	d._turn(id, here, target.at)
	var human := target.has("player")
	var change: bool = previous.get("id", "") != target.id
	var delay := (1.85 if human else .95) + slot * .38
	var since: float = now if change else previous.since
	if human:
		d._plans[key].observe("vista", CityPlan.to_plan(target.at), now)
		var tag: String = key + "/" + target.id
		if change and now >= last_warning.get(tag, -INF):
			d._transmit(here, "¡Alto! ¡Fuera de la calle!", id)
			last_warning[tag] = now + 3.
	var aim: Vector3 = target.at if change else previous.at
	locks[id] = {"id": target.id, "since": since, "at": target.at}
	var blocked := _crossing(d, key, slot, start, target.at, players, target)
	if blocked:
		locks[id].since = now
		var side := here.direction_to(target.at).cross(Vector3.UP)
		return {"mode": "flanco", "dest": here + side * (1.8 if slot else -1.8)}
	if now >= since + delay and now >= safe.get(id, -INF):
		if Teams.shoot(person, sim.tick):
			safe[id] = now + (1.65 if Teams.carbine(person.name) else 2.15)
			_fire(d, key, slot, start, aim, target, person)
	return {"mode": "apuntar", "dest": here, "pitch": start.direction_to(target.at).y}


## La dispersión se aplica al eje del fusil. La referencia de puntería
## procede de la muestra anterior, para que moverse tenga efecto.
func _fire(
	d, key: String, slot: int, start: Vector3, aim: Vector3, target: Dictionary, person: Dictionary
) -> void:
	var sim := GameState.ecology
	var id := member(key, slot)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([id, sim.world_seed, sim.tick, int(person.ammo)])
	var side := start.direction_to(aim).cross(Vector3.UP).normalized()
	var short := Teams.carbine(person.name)
	var speed := 295. if short else SPEED
	var spread: float = ((.016 if short else .012) + person.hurt * .009) * target.range
	var end := aim + side * rng.randfn(0., spread) + Vector3.UP * rng.randfn(0., spread * .8)
	sim.count("disparos")
	if slot:
		sim.count("disparos de vigía")
	sim.record(
		"Disparos en " + Teams.place(CityPlan.to_plan(start)), CityPlan.to_plan(start), "casquillos"
	)
	d.level.stimuli.make_noise(start, 230., &"disparo", 0, false)
	d._shot.rpc(id, start)
	var axis := start.direction_to(end)
	flight.append(
		{
			"key": key,
			"slot": slot,
			"at": start,
			"start": start,
			"v": axis * speed,
			"left": (start.distance_to(end) + .65) / speed,
			"target": target
		}
	)


## El anfitrión barre el tramo recorrido en cada paso de física. Volvemos
## a consultar la posición del blanco y los obstáculos durante el vuelo.
func advance(d, delta: float) -> void:
	if flight.is_empty():
		return
	var players: Array[Player] = d.level.players()
	for i in range(flight.size() - 1, -1, -1):
		var shot: Dictionary = flight[i]
		var dt := minf(delta, shot.left)
		var end: Vector3 = shot.at + shot.v * dt + GRAVITY * (.5 * dt * dt)
		shot.left -= dt
		if _impact(d, shot, end, players) or shot.left <= 0.:
			flight.remove_at(i)
		else:
			shot.at = end
			shot.v += GRAVITY * dt


func _impact(d, shot: Dictionary, end: Vector3, players: Array[Player]) -> bool:
	var sim := GameState.ecology
	var target: Dictionary = shot.target
	var center: Vector3
	var half := .25
	if target.has("player"):
		if not is_instance_valid(target.player) or target.player.condition.dead:
			return true
		center = target.player.position.lerp(target.player.eye_position(), .76)
	else:
		if target.key not in sim.conflict.enemies(shot.key):
			return true
		if not Teams.ROSTER.has(target.key):
			half = .12
		center = _point(d, target.key, target.slot) + Vector3.UP * float(d._eye(target.key))
	var near := Geometry3D.get_closest_points_between_segments(
		shot.at, end, center - Vector3.UP * half, center + Vector3.UP * half
	)
	var hit := near[0].distance_to(near[1]) <= .28
	var stop: Vector3 = near[0] if hit else end
	if (
		not d._clear(shot.at, stop)
		or _crossing(d, shot.key, shot.slot, shot.at, stop, players, target)
	):
		return true
	if not hit:
		return false
	if target.has("player"):
		d.level.wounds.gunshot(target.player, shot.start)
		sim.count("impactos en jugadores")
	else:
		sim.conflict.hit(sim, shot.key, shot.slot, target.key, target.slot)
	return true


static func _crossing(
	d,
	key: String,
	slot: int,
	start: Vector3,
	end: Vector3,
	players: Array[Player],
	target: Dictionary
) -> bool:
	for player in players:
		if player == target.get("player") or player.condition.dead:
			continue
		if blocks(start, end, player.position, player.body_height()):
			return true
	for group: String in d._positions:
		if not Teams.ROSTER.has(group):
			continue
		for j in GameState.ecology.actors[group].members.size():
			if (key == group and slot == j) or target.id == member(group, j):
				continue
			if blocks(start, end, _point(d, group, j), 1.76):
				return true
	return false


static func blocks(start: Vector3, end: Vector3, feet: Vector3, height: float) -> bool:
	var near := Geometry3D.get_closest_points_between_segments(
		start, end, feet, feet + Vector3.UP * height
	)
	return near[0].distance_squared_to(near[1]) < .38 * .38


func _cover(d, id: String, here: Vector3, danger: Vector3) -> Vector3:
	var now: float = d._now()
	if _shelter.has(id) and _shelter[id].until > now:
		return _shelter[id].pos
	var away := (here - danger).slide(Vector3.UP).normalized()
	if away.is_zero_approx():
		return here
	var nav: CityNav = d._grid(id, here)
	var dest := here + away * 3.
	for dist: float in [1.75, 3.5, 5.]:
		for yaw: float in [1.35, -1.35, .62, -.62, 0.]:
			var goal := here + away.rotated(Vector3.UP, yaw) * dist
			if (
				nav.line_free(CityPlan.to_plan(here), CityPlan.to_plan(goal))
				and not d._clear(danger, goal + Vector3.UP * 1.25)
			):
				_shelter[id] = {"pos": goal, "until": now + 2.5}
				return goal
	return dest

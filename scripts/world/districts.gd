class_name Districts
extends Node3D
## Presencia local de las patrullas. El anfitrión toma las decisiones y solo envía
## las siluetas y rastros que caen en el radio de cada equipo.
const REACH := 115.0
const WAKE := 148.0
const RATE := .25
const Remains = preload("res://scripts/world/remains.gd")
const Arms = preload("res://scripts/world/rifle.gd")
const Teams = preload("res://scripts/world/companies.gd")
var level: SurfaceLevel
var _plans: Dictionary = {}
var _positions: Dictionary = {}
var _models: Dictionary = {}
var _targets: Dictionary = {}
var _remaining := 0.
var _gap := 0.
var _warnings: Dictionary = {}
var _cool: Dictionary = {}
var _routes: Dictionary = {}
var _last_seen: Dictionary = {}
var _headings := {}
var _last_step := {}
var _echo_due := {}
var _clock := 0.0
var _seconds := 0.0
var _quarrel: Dictionary = {}
var _orders: Dictionary = {}
var _tunnel: Dictionary = {}
var _voice: Dictionary = {}
var _partner: Dictionary = {}
var _nav: Dictionary = {}
var _corners: Dictionary = {}
var _map: WorldObserver
var _defenses := {}
var _fire := preload("res://scripts/world/fire_control.gd").new()


func _ready() -> void:
	level = get_parent() as SurfaceLevel
	level.stimuli.noise_made.connect(_listen)
	if multiplayer.is_server():
		GameState.ecology.advance(GameState.day, GameState.minute)
		GameState.ecology.visibility = _contact
		GameState.ecology.loot_visible = _loot_visible
		GameState.ecology.local_fire = true
		GameState.ecology.action.connect(_incident)
		_seconds = ((GameState.day - 1) * 1440 + GameState.minute) * 2
		for key: String in GameState.ecology.actors:
			var brain := ScoutPlan.new()
			var actor: Dictionary = GameState.ecology.actors[key]
			brain.memory = actor.get("memory", {})
			brain.recall(actor.get("clues", []), _seconds)
			if actor.has("voice"):
				_voice[key] = actor.voice
			GameState.ecology.actors[key]["memory"] = brain.memory
			_plans[key] = brain


func _exit_tree() -> void:
	if multiplayer.is_server():
		if GameState.ecology.visibility == _contact:
			GameState.ecology.visibility = Callable()
			GameState.ecology.loot_visible = Callable()
			GameState.ecology.local_fire = false
		if GameState.ecology.action.is_connected(_incident):
			GameState.ecology.action.disconnect(_incident)
		for key: String in GameState.ecology.local.keys():
			GameState.ecology.leave(key)


func _unhandled_key_input(event: InputEvent) -> void:
	if (
		event.is_pressed()
		and not event.is_echo()
		and (event as InputEventKey).keycode == KEY_F4
		and multiplayer.is_server()
	):
		if _map == null:
			_map = WorldObserver.new()
			add_child(_map)
		else:
			_map.visible = not _map.visible


func _listen(noise: NoiseEvent) -> void:
	if noise.position.y < -30:
		for key: String in _tunnel:
			var state: Dictionary = _tunnel[key]
			var gap: float = noise.position.distance_to(state.pos)
			if absf(noise.position.x - state.pos.x) > 3.0 or gap > noise.radius * 2.2:
				continue
			if noise.kind == &"paso":
				var space := get_world_3d().direct_space_state
				var below := Ground.below(space, noise.position, .42)
				var wet := not below.is_empty() and Ground.material_of(space, below) == &"agua"
				_voice[key] = "charco0" if wet else "grava0"
			elif noise.kind == &"tos":
				_voice[key] = "tos"
			elif noise.kind == &"jadeo":
				_voice[key] = "aliento"
			else:
				_voice[key] = "golpe"
			GameState.ecology.actors[key]["voice"] = _voice[key]
			state.aim = noise.position
			state.time = _now()
			_listen_first(key + "call")
		return
	for key: String in _positions:
		var pos: Vector3 = _positions[key]
		if noise.kind == &"disparo" and CityPlan.to_plan(pos - noise.position).length() < .45:
			continue
		if noise.kind == &"radio" and GameState.ecology.actors[key].kind == "saqueadores":
			continue
		if pos.distance_to(noise.position) < .4 or pos.distance_to(noise.position) > noise.radius:
			continue
		var wall := int(not _clear(pos + Vector3.UP, noise.position + Vector3.UP * .2))
		if (
			pos.distance_to(noise.position)
			< NoiseRules.heard_radius(noise.radius, level.env.weather.wind, wall)
		):
			if (
				GameState.ecology.actors[key].kind == "viajeros"
				and noise.kind not in [&"disparo", &"ladrido", &"alarma"]
			):
				continue
			var clue := "señuelo" if noise.kind == &"alarma" else "ruido"
			_plans[key].observe(clue, CityPlan.to_plan(noise.position), _now())
			if GameState.ecology.actors[key].kind == "llamador":
				match noise.kind:
					&"ladrido", &"radio", &"aliento", &"tos":
						_voice[key] = String(noise.kind)
					&"paso":
						_voice[key] = "grava0"
					&"compuerta", &"palanca", &"cizalla", &"alarma":
						_voice[key] = "metal"
					_:
						continue
				_listen_first(key)


func _listen_first(key: String) -> void:
	_echo_due[key] = _now() + 1.6 + fmod(_now(), 1.6)
	_cool[key] = minf(float(_cool.get(key, 0)), _now() + 5.)


func _will_call(key: String, afraid: bool) -> bool:
	if afraid or _now() <= float(_cool.get(key, 0)) or _now() < float(_echo_due.get(key, 0)):
		return false
	_echo_due.erase(key)
	_cool[key] = _now() + 12. + sin(_now() * .7) * 3.
	return true


func _now() -> float:
	return _seconds


func _clear(a: Vector3, b: Vector3) -> bool:
	var ray := PhysicsRayQueryParameters3D.create(a, b, 1)
	return get_world_3d().direct_space_state.intersect_ray(ray).is_empty()


func _loot_visible(key: String, body: Vector2) -> bool:
	return _clear(_at(key) + Vector3.UP, level.plan.ground_point(body, .34))


func _physics_process(delta: float) -> void:
	_seconds += delta
	_clock -= delta
	if not multiplayer.is_server():
		return
	_fire.advance(self, delta)
	if _clock > 0:
		return
	_clock = RATE
	var crowd := level.players()
	var sim := GameState.ecology
	var report: Dictionary = {}
	for key: String in sim.actors:
		var a: Dictionary = sim.actors[key]
		if key == "volga":
			if not level.jauria.dogs.is_empty():
				sim.enter(key)
				var pack := level.jauria.pack
				_pack_order(pack, a)
				a["local_mode"] = (
					a.mode if pack.district_goal.is_finite() else Pack.MODE_NAMES[pack.mode]
				)
				sim.update_local(key, CityPlan.to_plan(level.jauria.dogs[0].position))
			continue
		if a.kind == "llamador" and _passage(key, crowd, report):
			sim.enter(key)
			_positions.erase(key)
			continue
		if key == "cuervos":
			report[key] = [level.plan.ground_point(Ecology.point(a), 31.0), "bandada", a.mode]
			continue
		if a.kind == "inquilino":
			continue
		var goal := level.plan.ground_point(Ecology.point(a), .13)
		var nearest := _nearest(_positions.get(key, goal), crowd)
		var near_dogs := (
			not level.jauria.dogs.is_empty()
			and goal.distance_to(level.jauria.dogs[0].position) < 65.
		)
		if (
			(nearest == null and not near_dogs)
			or a.mode == "extinta"
			or (a.kind == "viajeros" and a.mode == "descanso" and a.has("visit"))
		):
			if sim.local.has(key):
				sim.leave(key)
				_fire.forget(key)
			_partner.erase(key)
			_nav.erase(key)
			_positions.erase(key)
			continue
		sim.enter(key)
		if a.get("members", []).size() == 1 and _partner.has(key):
			if a.members[0].name == Teams.ROSTER[key][2]:
				_positions[key] = _partner[key]
			_partner.erase(key)
			_fire.forget(key)
		var here: Vector3 = _positions.get(key, goal)
		if not _positions.has(key):
			var nav := _grid(key, here)
			here = level.plan.ground_point(nav.nearest_walkable(CityPlan.to_plan(here), 24), .12)
			if a.has("buddy"):
				var buddy := CityPlan.to_plan(here) + Vector2(a.buddy[0], a.buddy[1])
				_partner[key] = level.plan.ground_point(nav.nearest_walkable(buddy, 12), .12)
		goal = level.plan.ground_point(sim.destination(key), .12)
		_orders.erase(key)
		if not _headings.has(key):
			_turn(key, here, goal)
		var role := _role(key, 0, here, _partner.get(key, here), crowd)
		var destination: Vector3 = role.dest if role else _think(key, a, here, goal, crowd)
		var speed := 3.3 if destination != goal or a.mode in ["huida", "acecho"] else 1.8
		if (
			a.kind == "viajeros"
			and not role
			and not sim.conflict.rivals.has(key)
			and a.mode not in ["huida", "descanso"]
		):
			var away: Vector2 = _plans[key].escape(CityPlan.to_plan(here), _now())
			if away.is_finite():
				destination = level.plan.ground_point(away, .12)
				speed = 3.6
		if a.has("members") and a.members[0].hurt > 0:
			speed *= .75
		if a.mode == "apuntar" and not role:
			var foe: String = sim.conflict.rivals.get(key, "")
			if foe != "":
				_turn(key, here, _at(foe))
		var step := _travel(key, here, destination, speed * RATE)
		step.y = (
			_height(step)
			if a.has("members")
			else level.plan.height_at(CityPlan.to_plan(step)) + .12
		)
		_positions[key] = step
		report[key] = [step, a.kind, a.mode]
		if _warnings.erase(key):
			report[key].append(true)
		if a.has("members"):
			report[key] = [
				step,
				a.kind,
				role.get("mode", "vigía" if a.mode == "apuntar" else a.mode),
				false,
				_facing(key),
				role.get("pitch", 0.),
				a.members[0].hurt,
				a.members[0].name
			]
			if a.members.size() > 1:
				_watchman(key, step, crowd, report)
		var mate := CityPlan.to_plan(_partner[key]) if _partner.has(key) else Vector2.INF
		sim.update_local(key, CityPlan.to_plan(step), mate)
		a["clues"] = _plans[key].remember(_now())
		if _voice.has(key):
			a["voice"] = _voice[key]
	_run_traps(crowd, report)
	Remains.report(self, sim, report)
	Remains.sync_cover(self, report, _defenses)
	for trace: Dictionary in sim.traces:
		var spot := level.plan.ground_point(
			Ecology.point(trace), .018 if trace.kind == "casquillos" else .18
		)
		if trace.kind in ["restos", "casquillos"]:
			spot.y = _height(spot)
		report["%s%d%d" % [trace.kind, trace.time, int(trace.x)]] = [spot, trace.kind, ""]
	for zone: String in sim.claims:
		var flag: Dictionary = sim.claims[zone]
		var pos := level.plan.ground_point(Ecology.point(flag), .02)
		report["marca_" + zone + "_" + flag.owner] = [pos, "marca", ""]
	for p: Player in crowd:
		var local: Dictionary = {}
		for id: String in report:
			if p.position.distance_to(report[id][0]) < (258 if id == "cuervos" else REACH):
				local[id] = report[id]
		if p.is_local():
			_receive(local)
		elif multiplayer.get_peers().has(p.peer_id):
			_receive.rpc_id(p.peer_id, local)


func _nearest(at: Vector3, players: Array[Player]) -> Player:
	var result: Player
	var limit := WAKE
	for p: Player in players:
		var d := at.distance_to(p.position)
		if not p.condition.dead and p.position.y > -30 and d < limit:
			limit = d
			result = p
	return result


func _think(
	key: String, a: Dictionary, here: Vector3, goal: Vector3, crowd: Array[Player]
) -> Vector3:
	if (
		a.mode in ["descanso", "huida", "comiendo", "pelea"]
		or a.mode == "recoger"
		or GameState.ecology.conflict.orders.has(key)
		or a.kind == "viajeros"
		or (a.kind == "llamador" and Ecology.phase(GameState.hour()) not in ["noche", "ocaso"])
	):
		return goal
	var brain: ScoutPlan = _plans[key]
	var now := _now()
	var fear := 0.0
	var eye := here + Vector3.UP * (.23 if a.kind == "fauna" else 1.6)
	# Primero se valora el grupo completo. El orden de conexión no debe decidir
	# si el Llamador ataca antes de ver la linterna del segundo viajero.
	if a.kind == "llamador":
		var seen: Array[Vector2] = []
		var lit := false
		for other: Player in crowd:
			if other.condition.dead or here.distance_to(other.position) > 15:
				continue
			if _clear(eye, other.eye_position()):
				seen.append(CityPlan.to_plan(other.position))
				lit = lit or other.flashlight_on
		if lit or seen.size() > 1:
			fear = 1.0
			for spot: Vector2 in seen:
				brain.observe("vista", spot, now)
	for p: Player in crowd:
		if a.kind == "saqueadores":
			break
		var d := p.position.distance_to(here)
		if d > 38 or p.condition.dead or not _clear(eye, p.eye_position()):
			brain.contact(key, p.peer_id, Vector2.ZERO, now, d, false, 0)
			continue
		if a.kind == "fauna":
			if d < 12:
				return here + (here - p.position).normalized() * 6
			continue
		if a.kind == "llamador":
			if p.flashlight_on or fear > .7:
				fear = 1
				brain.observe("vista", CityPlan.to_plan(p.position), now)
			elif d > 2.5:
				continue
		var sight: float = (32 - 16 * p.crouch) * level.env.weather.sight_factor()
		if GameState.hour() > 19 or GameState.hour() < 6:
			sight *= .38
		var visible := d < sight or p.flashlight_on
		if not visible:
			brain.contact(key, p.peer_id, Vector2.ZERO, now, d, false, 0)
			continue
		brain.observe("vista", CityPlan.to_plan(p.position), now)
		var tag := key + "bite" + str(p.peer_id)
		if now >= float(_cool.get(tag, 0)):
			match brain.contact(
				key, p.peer_id, CityPlan.to_plan(p.position), now, d, fear < .7, 1.85
			):
				"atacar":
					level.wounds.bite(p, here)
					_cool[tag] = now + 5
				"avisar":
					var warning := &"ladrido" if a.kind == "jauría" else &"aliento"
					level.stimuli.make_noise(here, 38, warning)
					if a.kind == "llamador":
						_warnings[key] = true
	if a.kind == "fauna":
		for dog: Dog in level.jauria.dogs:
			if dog.position.distance_to(here) < 16 and _clear(eye, dog.position + Vector3.UP * .5):
				return here + (here - dog.position).normalized() * 12
		var escape := brain.escape(CityPlan.to_plan(here), now)
		return level.plan.ground_point(escape, .12) if escape.is_finite() else goal
	if a.kind == "saqueadores":
		for dog: Dog in level.jauria.dogs:
			if dog.position.distance_to(here) < 14 and _clear(eye, dog.position + Vector3.UP * .5):
				fear = 1
				brain.observe("rastro", CityPlan.to_plan(dog.position), now)
		_missing(key, here, brain, now)
		var mark := level.tracks.freshest_near(here, 7)
		if not mark.is_empty() and _clear(eye, mark.position + Vector3.UP * .15):
			brain.observe("huellas", CityPlan.to_plan(mark.position), now)
		for m: Dictionary in level.chalk.marks():
			var pos := Vector3(m.p[0], m.p[1], m.p[2])
			if pos.distance_to(here) < 9 and _clear(eye, pos + Vector3.UP * .05):
				brain.observe("tiza", CityPlan.to_plan(pos), now)
		for door: SurfaceDoor in level.sites.doors:
			if (
				door.global_position.distance_to(here) < 10
				and door.is_open()
				and _clear(eye, door.global_position + Vector3.UP)
			):
				brain.observe("puerta", CityPlan.to_plan(door.global_position), now)
	if a.kind == "llamador" and _will_call(key, fear >= .7):
		var imitation: String = _voice.get(key, "tos" if key == "barranco" else "radio")
		_repeat.rpc(here, imitation)
		level.stimuli.make_noise(here, 54, &"imitacion", 0, false)
	elif a.kind not in ["llamador", "fauna"] and now > float(_cool.get(key, 0)):
		_cool[key] = now + 17
		level.stimuli.make_noise(here, 48, &"radio" if a.kind != "jauría" else &"ladrido")
	if (
		a.kind == "saqueadores"
		and a.fatigue > 78
		and fear == 0
		and not brain.remember(now).is_empty()
	):
		if not _quarrel.has(key):
			_quarrel[key] = now + 14
			_exchange(key, "discusión", here)
			_cool["orders" + key] = now + 8
		elif now >= float(_quarrel[key]):
			fear = .82
	else:
		_quarrel.erase(key)
	var task := brain.decide(now, a.fatigue, fear)
	if task.is_empty() or not brain.justified(task):
		return goal
	return _execute(key, a.kind, here, task, now)


func _execute(key: String, kind: String, here: Vector3, task: Dictionary, now: float) -> Vector3:
	var target := level.plan.ground_point(task.where, .12)
	if kind == "saqueadores":
		return _patrol(key, here, task, now)
	if task.mode == "retirada":
		return here + (here - target).normalized() * 10
	if kind == "llamador" and here.distance_to(target) > 9 and task.kind != "ruido":
		return here
	if task.mode == "emboscada":
		return target + Vector3(3, 0, 2)
	return target


@rpc("authority", "call_remote", "unreliable_ordered")
func _receive(report: Dictionary) -> void:
	if not multiplayer.is_server():
		Remains.sync_cover(self, report, _defenses)
	if DisplayServer.get_name() == "headless":
		return
	level.winter.flock_target = report.cuervos[0] if report.has("cuervos") else Vector3.INF
	report.erase("cuervos")
	for key: String in _models.keys():
		if not report.has(key):
			_models[key].queue_free()
			_models.erase(key)
	_targets = report
	_remaining = RATE
	_gap = 0.
	for key: String in report:
		var sample: Array = report[key]
		var identity: String = sample[7] if sample.size() > 7 else ""
		if _models.has(key) and _models[key].get_meta("identity", "") != identity:
			_models[key].queue_free()
			_models.erase(key)
		if not _models.has(key):
			var model := _model(sample[1], key, identity)
			model.set_meta("identity", identity)
			add_child(model)
			model.position = sample[0]
			if sample[1] == "puesto":
				model.rotation.y = atan2(-sample[4].x, sample[4].y)
			_models[key] = model
		if sample.size() > 3 and sample[3] and sample[1] == "llamador":
			_models[key].get_child(0).lunge()


func _model(kind: String, key: String, identity := "") -> Node3D:
	if kind in ["caído", "puesto"]:
		return Remains.make(kind, key)
	var root := Node3D.new()
	if kind in ["casquillos", "marca", "carroña", "campamento", "alarma"]:
		if kind in ["casquillos", "marca"]:
			Arms.trace(root, key, kind)
		else:
			Remains.trace(root, kind)
		return root
	if kind in ["saqueadores", "viajeros"]:
		var guard := key.ends_with("_vigia")
		var who := key.trim_suffix("_vigia")
		var row: Array = Teams.ROSTER.get(who, ["Remachadores", "", ""])
		if identity != "":
			guard = identity == row[2]
		var actor := PlayerAvatar.patrol(guard)
		var person := Teams.alias_for(row[2 if guard else 1])
		if kind == "viajeros":
			actor.variant = Teams.VISITORS.get(person, ["", "chica"])[1]
		actor.cloth_color = Color(Teams.VISITORS.get(person, ["", "", Teams.COLORS[row[0]]])[2])
		actor.mask_visible = who == "savia"
		root.add_child(actor)
		actor.ready.connect(_dress_person.bind(actor, person), CONNECT_ONE_SHOT)
		if kind == "saqueadores":
			var gun := Arms.new()
			gun.name = "Fusil"
			gun.carbine = Teams.carbine(person)
			actor.add_child(gun)
		return root
	if kind == "llamador":
		root.add_child(Caller.new())
		return root
	if kind == "fauna":
		var animal := Wildlife.new()
		animal.rabbit = key != "ratas"
		root.add_child(animal)
		return root
	var asset: String = {"restos": "papeles", "jauría": "jauria_pardo"}.get(kind, "caja_madera")
	var model := load("res://assets/models/" + asset + ".glb").instantiate() as Node3D
	for collider: CollisionObject3D in model.find_children("*", "CollisionObject3D", true, false):
		collider.collision_layer = 0
		collider.collision_mask = 0
		if collider is RigidBody3D:
			collider.freeze = true
	if kind == "jauría":
		model.rotation.y = PI
		root.set_meta("dog", model.find_child("AnimationPlayer", true, false))
	root.add_child(model)
	return root


func _dress_person(actor: PlayerAvatar, who: String) -> void:
	var gesture := preload("res://scripts/depot/metro/gestures.gd").new()
	gesture.name = "Auxilio"
	var rig := actor.get_skeleton()
	rig.add_child(gesture)
	rig.move_child(gesture, 0)
	var wrap := BoneAttachment3D.new()
	wrap.name = "Venda"
	wrap.bone_name = "RightHand"
	rig.add_child(wrap)
	wrap.visible = false
	var bandage = preload("res://scripts/world/quarters/detail.gd").new(wrap, "Gasa")
	bandage.prop("vendas", Vector3(0, -.045, 0), .22, .74)
	if who == "Zoya":
		Teams.satchel(actor)
	elif Teams.VISITORS.has(who):
		Teams.dispatch_bag(actor, who)


func _process(delta: float) -> void:
	# Interpola cada tramo a velocidad constante hasta la siguiente muestra.
	var fraction := minf(1., delta / _remaining) if _remaining > 0 else 1.
	# Conserva la marcha si el siguiente paquete se retrasa un fotograma.
	if _remaining < .00001:
		_gap += delta
		if _gap < .055:
			return
	_remaining = maxf(0., _remaining - delta)
	for key: String in _models:
		var model: Node3D = _models[key]
		var to: Vector3 = _targets[key][0]
		var step := (to - model.position) * fraction
		model.position += step
		var pace := Vector2(step.x, step.z).length() / maxf(.00001, delta)
		if pace > .08 and _targets[key][2] != "apuntar":
			model.rotation.y = lerp_angle(
				model.rotation.y, atan2(-step.x, -step.z), 1 - exp(-delta * 10)
			)
		elif _targets[key].size() > 4:
			var dir: Vector2 = _targets[key][4]
			model.rotation.y = lerp_angle(
				model.rotation.y, atan2(-dir.x, dir.y), 1 - exp(-delta * 8)
			)
		if model.has_meta("dog"):
			var player := model.get_meta("dog") as AnimationPlayer
			var clip := &"vigilar" if pace < .15 else (&"andar" if pace < 1.45 else &"trote")
			if player.current_animation != clip:
				player.play(clip, .16)
			var distance := 1.1 if clip == &"andar" else 1.6
			player.speed_scale = (
				1. if clip == &"vigilar" else pace * player.get_animation(clip).length / distance
			)
		for body: Node in model.get_children():
			if body is Caller:
				body.moving = pace > .1
				body.speed = pace
			elif body is Wildlife:
				body.speed = pace
			elif body is PlayerAvatar:
				body.speed = pace
				var sample: Array = _targets[key]
				var mode: String = sample[2]
				var hurt: bool = sample.size() > 6 and sample[6] > 0
				var action := "aid" if mode == "vendar" else ("cough" if mode == "herido" else "")
				body.crouch = .85 if mode == "saqueo" else 0.
				if mode == "saqueo":
					action = "lift"
				var pose = body.get_skeleton().get_node("Auxilio")
				body.get_skeleton().get_node("Venda").visible = mode == "vendar"
				pose.advance(delta, action, false, 0., -.4 if mode == "vendar" else 0.)
				var face := &"dolor" if hurt else &"neutro"
				if body.expression != face:
					body.expression = face
				if body.has_node("Fusil"):
					var gun = body.get_node("Fusil")
					gun.aiming = mode == "apuntar"
					gun.pitch = sample[5] if sample.size() > 5 else 0.
					gun.treating = action != ""
					gun.reloading = mode == "recargar"
					body.exhibition = gun.aiming or gun.reloading or gun.treating


func _walk(here: Vector3, target: Vector3, distance: float) -> Vector3:
	var to := target - here
	if to.length() < .05:
		return here
	for rotation_offset in [0, .65, -.65, 1.22, -1.22]:
		var heading := to.normalized().rotated(Vector3.UP, rotation_offset)
		var forward := here + heading * (distance + .37)
		if _clear(here + Vector3.UP * .63, forward + Vector3.UP * .63):
			return here + heading * minf(distance, to.length())
	return here


func _missing(key: String, at: Vector3, brain: ScoutPlan, now: float) -> void:
	if now < float(_cool.get(key + "registro", 0)):
		return
	_cool[key + "registro"] = now + 2
	var known: Dictionary = _last_seen.get(key, {})
	for id: int in known.keys():
		var pos: Vector3 = known[id]
		if at.distance_to(pos) < 7 and _clear(at + Vector3.UP, pos + Vector3.UP * .1):
			var item := level.items.find_item(id)
			if item == null or item.body().global_position.distance_to(pos) > 1.2:
				brain.observe("ausencia", CityPlan.to_plan(pos), now)
				known.erase(id)
	for item: Carryable in level.items.items():
		if item.is_held() or item.state.data.trash:
			continue
		var pos := item.body().global_position
		if at.distance_squared_to(pos) < 49 and _clear(at + Vector3.UP, pos + Vector3.UP * .1):
			known[item.state.uid] = pos
			if at.distance_to(pos) < 1.45 and Dispatches.pending(item.state.data.id).is_empty():
				GameState.ecology.record(
					"Se llevan " + item.state.data.display_name, CityPlan.to_plan(pos), "restos"
				)
				level.items.remove_item(item)
				known.erase(item.state.uid)
				break
	_last_seen[key] = known


func _snare(key: String, target: Vector3, now: float, bait: bool) -> void:
	if _positions.get(key, Vector3.INF).distance_to(target) > 5 or _routes.has(key):
		return
	if now < float(_cool.get("alarma_" + key, 0)):
		return
	for player: Player in level.players():
		if (
			player.position.distance_to(target) < 8
			and _clear(target + Vector3.UP, player.eye_position())
		):
			return
	_routes[key] = target
	_cool["alarma_" + key] = now + 120
	level.stimuli.make_noise(target, 20, &"radio")
	if bait and GameState.ecology.actors[key].food > 0:
		GameState.ecology.actors[key].food -= 1
		level.items.spawn_item(&"lata_conserva", Transform3D(Basis(), target + Vector3.UP * .36))
	GameState.ecology.record("Alarma de latas", CityPlan.to_plan(target))


func _run_traps(crowd: Array[Player], report: Dictionary) -> void:
	for key: String in _routes.keys():
		var at: Vector3 = _routes[key]
		if _now() > float(_cool["alarma_" + key]):
			_routes.erase(key)
			continue
		report["alarma_" + key] = [at, "alarma", ""]
		for p in crowd:
			var d: Vector3 = p.position - at
			if absf(d.x) > 1.52 or absf(d.z) > .58 or absf(d.y) > .45:
				continue
			if p.held_item() != null and p.held_item().state.data.id == &"navaja":
				GameState.ecology.record("Alambre cortado", CityPlan.to_plan(at))
			else:
				level.stimuli.make_noise(at, 55, &"alarma", p.peer_id)
			_routes.erase(key)
			break


@rpc("authority", "call_local", "unreliable")
func _repeat(at: Vector3, sound: StringName, warning := false) -> void:
	Soundscape.sound(get_tree(), at, 54, &"imitacion", sound)
	for model: Node3D in _models.values():
		if (
			model.position.distance_squared_to(at) < 9.0
			and model.get_child_count() > 0
			and model.get_child(0) is Caller
		):
			if warning:
				model.get_child(0).lunge()
			else:
				model.get_child(0).imitate()


func _role(
	key: String, slot: int, here: Vector3, other: Vector3, crowd: Array[Player]
) -> Dictionary:
	var a: Dictionary = GameState.ecology.actors[key]
	if a.mode == "saqueo":
		_fire.forget(key)
		if slot == 0:
			_turn(key, here, CityPlan.to_world(Vector2(a.pick[0], a.pick[1]), here.y))
		return {"mode": "saqueo" if slot == 0 else "vigía", "dest": here}
	if a.has("aid"):
		_fire.forget(key)
		return _fire.assist(self, key, slot, here, other)
	if a.kind == "saqueadores":
		return _fire.decide(self, key, slot, here, crowd)
	return {}


func _watchman(key: String, lead: Vector3, crowd: Array[Player], report: Dictionary) -> void:
	var a: Dictionary = GameState.ecology.actors[key]
	var id := key + "_vigia"
	var origin: Vector3 = _partner.get(key, lead)
	var offset := Vector3(-1.8, 0, 1.25) if a.kind == "viajeros" else Vector3(2.7, 0, 2.2)
	var destination: Vector3 = _orders.get(key, lead + offset)
	var role := _role(key, 1, origin, lead, crowd)
	if role:
		destination = role.dest
	elif a.mode == "apuntar":
		var foe: String = GameState.ecology.conflict.rivals.get(key, "")
		if foe != "":
			if origin.distance_to(lead) > 1.4:
				destination = origin
			_turn(id, origin, _at(foe))
	var speed := 2.5 if a.members[1].hurt else 3.4
	var step := _travel(id, origin, destination, RATE * speed)
	step.y = _height(step)
	_partner[key] = step
	report[id] = [
		step,
		a.kind,
		role.get("mode", "vigía"),
		false,
		_facing(id),
		role.get("pitch", 0.),
		a.members[1].hurt
	]


## La cota del plano aproxima la calle. Las botas y los casquillos
## deben descansar sobre el pavimento real cuando está cargado.
func _height(spot: Vector3) -> float:
	var base := level.plan.ground_point(CityPlan.to_plan(spot), .1)
	var floor_hit := Ground.below(get_world_3d().direct_space_state, base, .6)
	return float(floor_hit.position.y) + .008 if floor_hit else base.y - .09


func _grid(key: String, origin: Vector3) -> CityNav:
	var point := CityPlan.to_plan(origin)
	if not _nav.has(key) or point.distance_to(_nav[key].center) > 42:
		var bounds := Rect2i(Vector2i(point) - Vector2i(72, 72), Vector2i(144, 144))
		_nav[key] = {"center": point, "map": CityNav.from_plan(level.plan, bounds)}
		_corners.erase(key)
	return _nav[key].map


func _travel(key: String, here: Vector3, goal: Vector3, distance: float) -> Vector3:
	var grid := _grid(key, here)
	var start := CityPlan.to_plan(here)
	var target := CityPlan.to_plan(goal)
	target = start + (target - start).limit_length(27)
	if not grid.line_free(start, target):
		if not _corners.has(key) or _now() > float(_corners[key].expires):
			_corners[key] = {"path": grid.path(start, target), "expires": _now() + 1.7}
		var path: PackedVector2Array = _corners[key].path
		while not path.is_empty() and path[0].distance_to(start) < .62:
			path.remove_at(0)
		_corners[key].path = path
		if not path.is_empty():
			goal = level.plan.ground_point(path[0], .12)
	var step := _walk(here, goal, distance)
	if not grid.is_walkable(CityPlan.to_plan(step)):
		return here
	_turn(key, here, step)
	return step


func _turn(key: String, here: Vector3, step: Vector3) -> void:
	var travel := CityPlan.to_plan(step - here)
	if travel.length_squared() > .0004:
		_headings[key] = travel.normalized()
		_last_step[key] = _now()


func _facing(key: String) -> Vector2:
	var heading: Vector2 = _headings.get(key, Vector2.UP)
	var still := _now() - float(_last_step.get(key, 0.))
	var sweep := sin(_now() * .89 + key.length()) * smoothstep(.2, 1.8, still)
	return heading.rotated(sweep * .94)


## Las frases de la radio se presentan como texto al alcance del receptor.
func _exchange(key: String, mode: String, here: Vector3) -> void:
	var phrases := {
		"rodear": ["¡Contacto! A la izquierda.", "Voy por detrás."],
		"investigar": ["Algo se movió. Ve a mirar.", "Cúbreme desde la puerta."],
		"emboscada": ["Por aquí ya pasaron antes.", "Deja una lata. Yo espero."],
		"retirada": ["¡Atrás! Nos han visto.", "No te separes."],
		"discusión": ["Basta. Llevo horas sin dormir.", "¡Una casa más y nos vamos!"]
	}
	var lines: Array = phrases[mode]
	_transmit(here, lines[0], key)
	await get_tree().create_timer(2.6).timeout
	if _partner.has(key) and _partner[key].distance_to(here) < 26:
		_transmit(_partner[key], lines[1], key + "_vigia")


func _transmit(here: Vector3, words: String, key: String) -> void:
	var reach := 55. if words.begins_with("¡Alto") else 23.
	level.stimuli.make_noise(here, reach, &"radio")
	for p in level.players():
		var walls := int(not _clear(here + Vector3.UP, p.eye_position()))
		if (
			p.position.distance_to(here)
			< NoiseRules.heard_radius(reach, level.env.weather.wind, walls)
		):
			_phrase.rpc_id(p.peer_id, here, words, key)


@rpc("authority", "call_local", "unreliable")
func _phrase(at: Vector3, words: String, key: String) -> void:
	if _models.has(key):
		_models[key].get_child(0).signal_patrol()
	var mixer := get_tree().get_first_node_in_group(Soundscape.GROUP) as Soundscape
	var cam := get_viewport().get_camera_3d()
	if Settings.ambient_lines and mixer != null and cam != null:
		mixer.radio_line(cam, at, words)


func _patrol(key: String, here: Vector3, task: Dictionary, now: float) -> Vector3:
	var plan: ScoutPlan = _plans[key]
	var bait: bool = GameState.ecology.actors[key].food > 0
	var relay := int(now / 12) % 2 == 1
	var orders := plan.tactics(task, CityPlan.to_plan(here), relay, _routes.has(key), bait)
	if task.time != now or orders.is_empty():
		return here
	_orders[key] = level.plan.ground_point(orders[-1].pos, .12)
	if now > float(_cool.get("orders" + key, 0)):
		_exchange(key, task.mode, here)
		_cool["orders" + key] = now + 8
	if orders[0].verb == "acercarse":
		var at := level.plan.ground_point(orders[0].pos, .12)
		if here.distance_to(at) > 2.1:
			return at
		_snare(key, at, now, orders[2].verb == "cebar")
	return level.plan.ground_point(orders[-2].pos, .12)


func _passage(key: String, crowd: Array[Player], report: Dictionary) -> bool:
	var code := "via_paso_mercado_0" if key == "mercado" else "via_colector_centro_0"
	var access := level.interiors
	if access == null or not access.rooms.has(code):
		return false
	var visitors: Array[Player] = []
	for p: Player in crowd:
		if access.inside.get(p.peer_id) == code and not p.condition.dead:
			visitors.append(p)
	if visitors.is_empty():
		_tunnel.erase(key)
		return false
	var start: Vector3 = access.areas["salir_" + code].global_position
	var finish: Vector3 = access.areas["salir_" + code.trim_suffix("_0") + "_1"].global_position
	var den := start.lerp(finish, .56) - Vector3.UP * 1.2
	if not _tunnel.has(key):
		_tunnel[key] = {"pos": den, "aim": den, "time": -100.0}
	var state: Dictionary = _tunnel[key]
	var here: Vector3 = state.pos
	var now := _now()
	var night := Ecology.phase(GameState.hour()) in ["ocaso", "noche"]
	var goal := den
	if night and now - state.time < 5:
		goal = state.aim
	var nearest: Player = visitors[0]
	var fear := visitors.size() > 1
	for p in visitors:
		if p.position.distance_to(here) < nearest.position.distance_to(here):
			nearest = p
		if p.flashlight_on and p.position.distance_to(here) < 14:
			fear = true
	if night and _will_call(key + "call", fear):
		_repeat.rpc(here, _voice.get(key, "tos" if key == "barranco" else "radio"))
	if fear:
		goal.z = finish.z + 1.8 if nearest.position.z > here.z else start.z - 1.8
	var gap := here.distance_to(nearest.position)
	var warn_id := key + "alarm" + str(nearest.peer_id)
	if night and not fear and gap < 2.25 and now > float(_cool.get(key + "scratch", 0)):
		if now < float(_cool.get(warn_id, 0)):
			level.wounds.bite(nearest, here)
			_cool[key + "scratch"] = now + 7
		else:
			_repeat.rpc(here, "aliento", true)
			_cool[warn_id] = now + 2
			_cool[key + "scratch"] = now + 1.0
	goal.z = clampf(goal.z, finish.z + 1.8, start.z - 1.8)
	goal.x = den.x - .79
	goal.y = den.y
	state.pos = here.move_toward(goal, RATE * (3.7 if fear else 2.8))
	report[key + "_tunel"] = [state.pos, "llamador", "acecho"]
	return true


func _at(key: String) -> Vector3:
	if key == "volga" and not level.jauria.dogs.is_empty():
		return level.jauria.dogs[0].position
	if _positions.has(key):
		return _positions[key]
	return level.plan.ground_point(Ecology.point(GameState.ecology.actors[key]), .12)


func _contact(key: String, other: String) -> bool:
	if _tunnel.has(key) or _tunnel.has(other):
		return false
	var sim := GameState.ecology
	if key == "volga" or other == "volga":
		var pack := level.jauria.pack
		if not pack.prefers_quarry(_at(other if key == "volga" else key)):
			return false
	if sim.actors[key].kind == "saqueadores" or sim.actors[other].kind == "saqueadores":
		return _fire.contact(self, key, other)
	return _clear(_at(key) + Vector3.UP * _eye(key), _at(other) + Vector3.UP * _eye(other))


func _eye(key: String) -> float:
	var kind: String = GameState.ecology.actors[key].kind
	return .23 if kind == "fauna" else (.65 if kind == "jauría" else 1.33)


func _pack_order(pack: Pack, a: Dictionary) -> void:
	var sim := GameState.ecology
	var other: String = sim.conflict.rivals.get("volga", "")
	pack.district_goal = Vector3.INF
	pack.feeding = false
	if other != "" and _contact("volga", other):
		pack.district_goal = _at(other)
		pack.fleeing = false
	elif a.mode == "comiendo" and a.until > sim.tick:
		pack.district_goal = _at("volga")
		pack.feeding = true
	elif a.mode == "huida" and a.until > sim.tick:
		pack.district_goal = level.plan.ground_point(sim.destination("volga"), .12)
		pack.fleeing = true


func _incident(kind: String, key: String, target: String, at: Vector2) -> void:
	var pos := level.plan.ground_point(at, _eye(key))
	if kind == "disparo":
		level.stimuli.make_noise(pos, 230., &"disparo", 0, false)
		_shot.rpc(key, pos)
	elif kind == "aviso" and GameState.ecology.local.has(key):
		var voice: StringName = (
			&"radio"
			if Teams.ROSTER.has(key)
			else (&"ladrido" if key in ["volga", "norte"] else &"aliento")
		)
		level.stimuli.make_noise(pos, 32., voice)
	elif kind == "morder" and key == "volga" and not level.jauria.dogs.is_empty():
		var dog: Dog = level.jauria.dogs[0]
		dog.face(_at(target))
		dog.stop(&"morder")
		level.stimuli.make_noise(pos, 34., &"ladrido", 0, true, dog)


@rpc("authority", "call_local", "unreliable")
func _shot(key: String, pos: Vector3) -> void:
	Soundscape.sound(get_tree(), pos, 230., &"disparo")
	if _models.has(key):
		var gun: Node = _models[key].get_child(0).get_node_or_null("Fusil")
		if gun != null:
			gun.fire()

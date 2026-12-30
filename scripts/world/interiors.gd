class_name Interiors
extends Node3D
## Portales de fachada y galerías. Se monta una estancia al entrar por primera vez.
## El sótano, la planta baja y el piso superior se recorren andando.
const Halls := preload("res://scripts/world/quarters/halls.gd")
const Traces := preload("res://scripts/world/quarters/traces.gd")
const Frontage := preload("res://scripts/world/quarters/frontage.gd")
const FLOOR_Y := -135.0
const HALL_Y := -191.0
const STOREY := 3.25
const CURATED := {
	"BLQ-07": ["estetoscopio", "antiseptico", "vendas", "filtro"],
	"BLQ-ESC": ["libreta", "estuche", "tiza", "pan"],
	"AVM-01": ["copa", "salo", "filtro", "chispero"],
	"OBR-10": ["reloj_oficial", "martillo", "clavos", "mascara"],
	"IND-18": ["mascara_militar", "filtro_carbon", "acumulador", "pastillas_antirradiacion"],
	"HOS-01": ["suero", "pastillas_antirradiacion", "filtro_carbon", "botiquin"],
	"CEN-HOT": ["filtro_carbon", "filtro", "pastillas_antirradiacion", "filtro_carbon"],
	"ZC-01": ["reloj_bolsillo", "filtro", "carta", "medallon"]
}
const DISTRICT_LOOT := {
	"PLZ": ["cafe", "sal", "billete"],
	"BLQ": ["miel", "diario", "calcetines"],
	"AVM": ["mermelada", "avena", "sardinas"],
	"OBR": ["cable", "remaches", "registro"],
	"IND": ["oscilador", "bobinado", "manual"],
	"HOS": ["muestra", "sutura", "guantes"],
	"CEN": ["joyero", "album", "relicario"],
	"ZC": ["negativos", "acta", "rele"]
}
const Letters := preload("res://scripts/world/letters.gd")
const RECORDS := Letters.RECORDS
const MATERIAL := preload("res://assets/shaders/interior.gdshader")
const POOL := Letters.POOL
const Lockers := preload("res://scripts/world/lockers.gd")
const Footprint := preload("res://scripts/world/quarters/footprint.gd")
const SIDE_DOORS := Footprint.SIDE_DOORS
const RESIDENTS := ["BLQ-07", "HOS-01", "CEN-HOT"]
const WOOD := Color("#564030")
const PLASTER := Color("#b2a588")
const PATINA := Color("#335357")
const FLOOR := Color("#62574c")
var level: SurfaceLevel
var doors: Dictionary = {}
var rooms: Dictionary = {}
var areas: Dictionary = {}
var inside: Dictionary = {}
var _pace := 0.0
var _vibration: Dictionary = {}
var _lamps: Array[OmniLight3D] = []
var _age := 0.0
var _glass: ShaderMaterial
var _window_lights: Array[OmniLight3D] = []
var _paint: Dictionary = {}
var _brightness := -1.0
var _next_knock: Dictionary = {}
var _warnings: Dictionary = {}
var _source: Dictionary = {}
var _shaft: Dictionary = {}
var _moved: Dictionary = {}
var _active_floors: Dictionary = {}
var _anchors: Dictionary = {}
var _last_raid := -1


func _ready() -> void:
	level = get_parent() as SurfaceLevel
	for b: Dictionary in level.plan.data.edificios:
		var id: String = b.id
		if id == "PLZ-06" or b.huella.is_empty() or b.huella[0].size() < 4:
			continue
		if (
			not CURATED.has(id)
			and (
				int(b.pisos) < 1
				or float(b.superficie) < 95
				or int(b.dano) >= 4
				or str(b.get("interior", "")) in ["ninguno", "no", "menor"]
			)
		):
			continue
		var point := Footprint.front(b)
		var pos := level.plan.ground_point(point[0], .18)
		if SIDE_DOORS.has(id):
			pos.y = SIDE_DOORS[id][2] + .18
		var face: Vector3 = point[1]
		doors[id] = {"pos": pos, "face": face, "data": b}
		if CURATED.has(id) or id == "BLQ-GA1" or Frontage.TITLES.has(id):
			_portal(id)
	for tunnel: Dictionary in level.plan.data.subsuelo:
		var line := CityPlan.line(tunnel.puntos)
		if line.size() < 2:
			continue
		for end in 2:
			var p := line[0] if end == 0 else line[-1]
			if p.y < 1:
				p.y = 2
			var key := "via_" + str(tunnel.id) + "_" + str(end)
			doors[key] = {
				"pos": level.plan.ground_point(p, .24),
				"face": Vector3.BACK,
				"line": line,
				"data": tunnel
			}
			_portal(key)
	level.world.state_changed.connect(_sync_rooms)
	level.stimuli.noise_made.connect(_hear)


func _portal(code: String) -> void:
	var d: Dictionary = doors[code]
	if d.has("built"):
		return
	d.built = true
	var post := Node3D.new()
	add_child(post)
	post.position = d.pos
	post.rotation.y = atan2(d.face.x, d.face.z)
	var tunnel := code.begins_with("via_")
	if not tunnel and level.winter.fabric:
		Frontage.new(post, code).build(d.data, level.winter.fabric)
		if Frontage.TITLES.has(code):
			level.winter.air.illuminate(post, code)
	var width := 1.42 if not tunnel else 1.08
	var height := 2.52 if not tunnel else 1.32
	_box(post, Vector3(0, height * .5, 0), Vector3(width, height, .19), WOOD, false)
	var paint: Color = PATINA if tunnel else Frontage.PAINT[code.get_slice("-", 0)]
	_box(post, Vector3(0, height * .48, .1), Vector3(width - .2, height - .25, .08), paint, false)
	_box(post, Vector3(.36, 1, .17), Vector3(.04, .22, .08), Color("#ad9467"), false)
	_box(post, Vector3(0, height + .04, 0), Vector3(width + .21, .13, .51), PLASTER, false)
	var label: String = str(d.data.get("nombre", "Portal")).split(":")[0].left(26)
	if code == "BLQ-07":
		label = "АПТЕКА    /    МИНЕРОВ  7"
	_text(post, Vector3(0, height - .33, .16), label, .00235)
	_text(post, Vector3(0, height * .48, .16), "↓   F" if tunnel else "F    ·    ENTRAR", .0026)
	_action(post, Vector3(0, height * .5, .18), Vector3(width, height, .28), code)
	if CURATED.has(code):
		_box(post, Vector3(-.41, 1.23, .18), Vector3(.18, .25, .02), Color("#eddebc"), false)
		_text(post, Vector3(-.41, 1.24, .2), "✕", .003, Color("#802d23"))
		_light(post, Vector3(0, 2.62, .42), Color("#ffcc77"), 1.5, 3.3)


func _action(parent: Node3D, at: Vector3, size: Vector3, code: String) -> void:
	var area := Area3D.new()
	area.collision_layer = Fixture.REACH_LAYER
	area.collision_mask = 0
	area.monitoring = false
	area.position = at
	parent.add_child(area)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	area.add_child(shape)
	var use := Interactable.new()
	use.verb = &"usar"
	use.interacted.connect(func(_p: Node) -> void: use_door.rpc_id(1, code))
	area.add_child(use)
	areas[code] = area


func _process(delta: float) -> void:
	_age += delta
	var camera := get_viewport().get_camera_3d()
	if camera != null:
		var environment: Environment = level.get_node("Ambiente").environment
		environment.fog_height_density = 0.0 if camera.global_position.y < -30 else .04
	for i in _lamps.size():
		_lamps[i].light_energy = (
			float(_lamps[i].get_meta("base"))
			* (1.0 + .052 * sin(_age * 3 + i) + .032 * sin(7 * _age))
		)
	_pace -= delta
	if _pace > 0:
		return
	_pace = .58
	if _glass != null:
		var sun := (
			smoothstep(4.8, 8.2, GameState.hour())
			* (1.0 - smoothstep(16.2, 20.5, GameState.hour()))
		)
		var sky := sun * (.4 + .6 * level.env.weather.sight_factor())
		if absf(sky - _brightness) > .002:
			_brightness = sky
			_glass.set_shader_parameter("daylight", sky)
			for window in _window_lights:
				window.light_energy = .25 + 2.35 * sky
	if camera != null:
		var eye := camera.global_position
		for room: Node3D in rooms.values():
			var relative := eye - room.global_position
			room.visible = (
				eye.y < -30
				and (absf(relative.x) < 9 if room.position.y == HALL_Y else Halls.fits(room, eye))
			)
	if multiplayer.is_server() and GameState.ecology.tick > _last_raid + 4:
		_last_raid = GameState.ecology.tick
		_raids()
	for player: Player in level.players():
		for id: String in doors:
			var door: Dictionary = doors[id]
			if not door.has("built") and player.position.distance_squared_to(door.pos) < 62 * 62:
				_portal(id)
		if player.position.y < -30:
			for id: String in rooms:
				var relative: Vector3 = player.position - rooms[id].position
				if absf(relative.x) < 9 and absf(relative.z) < 9 and _active_floors.has(id):
					_extend(id, roundi(relative.y / STOREY))
		if multiplayer.is_server():
			_occupant(player)


## Un portal con provisiones puede ser forzado durante una ronda de registro.
## Queda la puerta marcada y solo se pierde una pieza por edificio y día.
func _raids() -> void:
	for id: String in level.world.state_of("escondites"):
		if not doors.has(id) or inside.values().has(id):
			continue
		var stash: Array = level.world.value("escondites", id, []).duplicate(true)
		if stash.is_empty() or level.world.value("sellos", id, false):
			continue
		if int(level.world.value("forzado", id, 0)) >= GameState.day:
			continue
		var spot := CityPlan.to_plan(doors[id].pos)
		for actor: Dictionary in GameState.ecology.actors.values():
			if actor.kind != "saqueadores" or actor.mode != "registro":
				continue
			if spot.distance_to(Ecology.point(actor)) > 25:
				continue
			var stolen: Dictionary = stash.pop_front()
			var label := ItemState.from_dict(stolen).data.display_name
			level.world.set_value("forzado", id, GameState.day)
			level.world.set_value("escondites", id, stash)
			GameState.record("robo", id + " · " + label, 0)
			GameState.ecology.record("Portal forzado · " + id, spot, "restos")
			break


func _sync_rooms(id: String) -> void:
	if id != "estancias":
		return
	for key: String in level.world.state_of(id):
		_build(key)


func restore() -> void:
	_sync_rooms("estancias")
	if multiplayer.is_server():
		var migrate: bool = not level.world.value("arquitectura", "alas", false)
		if migrate:
			for id: String in Halls.WINGS:
				if not rooms.has(id):
					continue
				var old := _origin(id, true)
				for item in level.items.items():
					var diff: Vector3 = item.body().position - old
					if absf(diff.x) < 7 and absf(diff.z) < 7 and diff.y >= -4. and diff.y < 60.:
						item.body().position = _origin(id) + diff
			level.world.set_value("arquitectura", "alas", true)
		for p: Player in level.players():
			var info: Dictionary = GameState.flags.get("reanudar", {})
			if p.slot == 0 and info.has("pos"):
				var at: Array = info.pos
				inside[p.peer_id] = str(info.get("room", ""))
				p.position = Vector3(at[0], at[1], at[2])
				if migrate and Halls.WINGS.has(inside[p.peer_id]):
					p.position += _origin(inside[p.peer_id]) - _origin(inside[p.peer_id], true)
				if _active_floors.has(inside[p.peer_id]):
					_extend(inside[p.peer_id], roundi((p.position.y - FLOOR_Y) / STOREY))
				p.rotation.y = float(info.yaw)
				p.head_pitch = float(info.pitch)
				p.condition.load_state(info.condition)
				GameState.flags.erase("reanudar")


@rpc("any_peer", "call_local", "reliable")
func use_door(code: String) -> void:
	if not multiplayer.is_server() or not areas.has(code):
		return
	var peer := multiplayer.get_remote_sender_id()
	if peer == 0:
		peer = 1
	var p := Player.find(get_tree(), peer)
	if (
		p == null
		or p.condition.dead
		or p.eye_position().distance_to(areas[code].global_position) > 3.5
	):
		return
	if code.begins_with("balcon_") or code.begins_with("ventana_"):
		_window(p, peer, code)
	elif code.begins_with("taquilla_"):
		var room_id := code.trim_prefix("taquilla_")
		if inside.get(peer, "") == room_id:
			var result := Lockers.claim(level, p, room_id)
			_show.rpc_id(peer, result, room_id)
	elif code.begins_with("nota_"):
		var room_id := code.trim_prefix("nota_")
		if inside.get(peer, "") == room_id:
			var district := room_id.get_slice("-", 0)
			level.world.set_value("cartas", district, true)
			_show.rpc_id(peer, "carta", room_id)
	elif code.begins_with("pista_"):
		var id := code.trim_prefix("pista_")
		var found := Archive.recover(id)
		_show.rpc_id(peer, "archivo" if found else "recuerdo", id)
	elif code.begins_with("salir_"):
		var exit_id := code.trim_prefix("salir_")
		var door: Dictionary = doors[exit_id]
		var at: Vector3 = door.pos + door.face * 1.6 + Vector3.UP * .64
		_jump.rpc_id(peer, at, atan2(-door.face.x, -door.face.z), "")
		inside.erase(peer)
		_vibration.erase(peer)
	else:
		_enter_door(code, peer)


func _enter_door(code: String, peer: int) -> void:
	if not doors.has(code):
		return
	var key := (
		code.trim_suffix("_1") + "_0" if code.begins_with("via_") and code.ends_with("_1") else code
	)
	level.world.set_value("estancias", key, true)
	_build(key)
	var room: Node3D = rooms[key]
	var spawn := room.position + Vector3(-1.1, .18, 4.68)
	var turn := .84 if Halls.side(key) else .16
	if key.begins_with("via_"):
		spawn = areas["salir_" + code].global_position - Vector3.UP * .78
		turn = PI if code != key else 0.0
		spawn.z += -1.6 if code == key else 1.6
	inside[peer] = key
	_jump.rpc_id(peer, spawn, turn, key)
	if int(level.world.value("forzado", key, 0)) > int(level.world.value("avisado", key, 0)):
		level.world.set_value("avisado", key, GameState.day)
		_show.rpc_id(peer, "robo", key)
	elif RESIDENTS.has(key):
		_show.rpc_id(peer, "aviso", key)


func _window(p: Player, peer: int, code: String) -> void:
	if code.begins_with("balcon_"):
		var id := code.trim_prefix("balcon_")
		var anchor: RopeAnchor = _anchors[id]
		if not anchor.is_tied():
			var bag := GameState.pack(p.slot)
			var slot := Exposure.locate(bag, "cuerda")
			if slot < 0:
				_show.rpc_id(peer, "balcon", id)
				return
			bag.take(slot)
			GameState.set_pack(p.slot, bag)
			anchor.set_value("atada", true)
		var face: Vector3 = doors[id].face
		var spot := anchor.global_position - face * .84 + Vector3.UP * .14
		_jump.rpc_id(peer, spot, atan2(-face.x, -face.z), "")
		inside.erase(peer)
		_vibration.erase(peer)
		return
	if code.begins_with("ventana_"):
		var id := code.trim_prefix("ventana_")
		if not _anchors[id].is_tied():
			return
		inside[peer] = id
		_jump.rpc_id(peer, rooms[id].position + Vector3(0, STOREY + .2, 4.6), 0, id)
		return


@rpc("authority", "call_local", "reliable")
func _jump(at: Vector3, yaw: float, room: String) -> void:
	var p := level.local_player()
	if p == null:
		return
	inside[p.peer_id] = room
	if rooms.has(room):
		rooms[room].show()
	p.position = at
	p.velocity = Vector3.ZERO
	p.rotation.y = yaw
	p.head_pitch = -.11
	p.reset_physics_interpolation()
	Soundscape.sound(get_tree(), at, 9, &"compuerta")


@rpc("authority", "call_local", "reliable")
func _show(kind: String, id: String) -> void:
	if kind == "archivo":
		Archive.read(get_tree())
		return
	var body := (
		"El polvo está intacto. Ninguna de las firmas me resulta "
		+ "familiar. Revisaré el expediente antes de seguir."
	)
	if kind == "carta":
		var record: Array = RECORDS.get(id.get_slice("-", 0), RECORDS.PLZ)
		body = str(Traces.LETTERS.get(id, record[3])) + Lockers.clue(doors[id].data)
	if kind == "llena":
		body = "No cabe en la mochila. Haré sitio y volveré a abrir la taquilla."
	elif kind == "vacia":
		body = "La taquilla ya está vacía."
	elif kind.begins_with("botin_"):
		body = "En la mochila guardo lo último que quedaba aquí.  ·  " + kind.trim_prefix("botin_")
	if kind == "robo":
		body = "La puerta está forzada. Han registrado el escondite. Anotaré la pérdida en el libro."
	if kind == "balcon":
		body = "Aquí puedo anudar una cuerda de la mochila y salir sin usar la planta baja."
	if kind == "aviso":
		body = (
			"Algo araña las bajantes. Toca el suelo con suavidad. Si oyes "
			+ "golpes, agáchate y espera. Con martillo y clavos puedes sellar"
			+ " la trampilla con V."
		)
	CloseUp.open(
		get_tree(),
		[
			Archive.sheet(
				str(doors[id].data.nombre).left(24), body, "F   ·   CERRAR          P   ·   ARCHIVO"
			)
		]
	)


func _origin(id: String, legacy := false) -> Vector3:
	if not legacy and Halls.WINGS.has(id):
		return Halls.slot(Halls.WINGS.keys().find(id), FLOOR_Y)
	var index := doors.keys().find(id)
	return Vector3(index % 40 * 30, FLOOR_Y, -floori(index / 40.) * 32)


func _build(id: String) -> void:
	if rooms.has(id) or not doors.has(id):
		return
	var door: Dictionary = doors[id]
	var room := Node3D.new()
	room.name = id.validate_node_name()
	add_child(room)
	rooms[id] = room
	if id.begins_with("via_"):
		_gallery(room, id)
		return
	room.position = _origin(id)
	_active_floors[id] = {}
	_extend(id, 0)
	if Halls.WINGS.has(id):
		var wing := Node3D.new()
		room.add_child(wing)
		Halls.new(wing, id).build(self, id)
	if int(door.data.pisos) > 1:
		_balcony(room, id)
	_action(room, Vector3(0, 1.2, 5.78), Vector3(1.8, 2.6, .3), "salir_" + id)
	_text(room, Vector3(0, 1.65, 5.72), "SALIDA   /   F", .005, Color("#eaddb5"), PI)
	if CURATED.has(id):
		var at := Vector3(-2.4, 1.48, -5.78)
		_box(room, at, Vector3(1.7, 1.26, .09), WOOD, false)
		for i in 4:
			var p := at + Vector3(-.54 + i * .35, .17 * sin(i * 3.7), .07)
			_box(room, p, Vector3(.29, .42, .025), PLASTER, false).rotation.z = .12 * cos(i * 2.4)
		_text(room, at + Vector3(0, .45, .1), "F    /    ARCHIVO", .003)
		_action(room, at + Vector3(0, 0, .17), Vector3(1.96, 1.67, .35), "pista_" + id)
		_light(room, at + Vector3(0, .78, .74), Color("#ffcf86"), 1.15, 3)
	if multiplayer.is_server() and not level.world.value("registro", id, false):
		var loot: Array = CURATED.get(id, [])
		if loot.is_empty():
			for i in 3:
				loot.append(POOL[absi(hash(id + str(i) + "/" + str(GameState.day))) % POOL.size()])
			var region := id.get_slice("-", 0)
			var local: Array = DISTRICT_LOOT.get(
				"HOS" if region == "PHO" else region, DISTRICT_LOOT.PLZ
			)
			loot.append(local[absi(hash(id)) % local.size()])
		for i in loot.size():
			var location := Halls.supply(room, id, i)
			level.items.spawn_item(StringName(loot[i]), Transform3D(Basis(), location))
		level.world.set_value("registro", id, true)


func _balcony(room: Node3D, id: String) -> void:
	var d: Dictionary = doors[id]
	var post := Node3D.new()
	add_child(post)
	post.position = d.pos + d.face.cross(Vector3.UP) * 2.65 + Vector3.UP * STOREY
	post.rotation.y = atan2(d.face.x, d.face.z)
	_box(post, Vector3(0, -.09, .64), Vector3(2.1, .18, 2.1), FLOOR)
	for side in [-1, 1]:
		_box(post, Vector3(side, .5, .67), Vector3(.05, 1, 1.94), PATINA)
	var anchor := RopeAnchor.new()
	anchor.setup("balcon_" + id, Transform3D(Basis(), Vector3(0, 0, 1.7)))
	anchor.offset = .35
	post.add_child(anchor)
	_anchors[id] = anchor
	_action(post, Vector3(0, 1.15, 0), Vector3(1.64, 2.3, .3), "ventana_" + id)
	_text(post, Vector3(0, 1.24, .17), "F  /  ENTRAR", .004)
	_action(room, Vector3(0, STOREY + 1.1, 5.7), Vector3(1.55, 2.3, .3), "balcon_" + id)
	_text(room, Vector3(0, STOREY + 1.48, 5.66), "F   /   CUERDA", .004, PLASTER, PI)


func _extend(id: String, index: int) -> void:
	var data: Dictionary = doors[id].data
	var cellar := bool(data.get("sotano", false)) or RESIDENTS.has(id)
	var last := maxi(0, int(data.pisos) - 1)
	for n in range(maxi(-1 if cellar else 0, index - 1), mini(last, index + 1) + 1):
		if not _active_floors[id].has(n):
			_active_floors[id][n] = true
			_floor(rooms[id], id, n, cellar, n == last)


func _surface(parent: Node3D, at: Vector3, size: Vector3, color: Color, solid := true) -> void:
	var part := _box(parent, at, size, color, solid)
	if not _paint.has(color):
		var mat := ShaderMaterial.new()
		mat.shader = MATERIAL
		mat.set_shader_parameter("pigment", color)
		_paint[color] = mat
	part.material_override = _paint[color]


func _glazing(base: Node3D, glass: MeshInstance3D, seed_value: int) -> void:
	if _glass == null:
		_glass = ShaderMaterial.new()
		_glass.shader = MATERIAL
		_glass.set_shader_parameter("pane", true)
		_pace = 0
	glass.material_override = _glass
	var center := glass.position
	for h in [-.83, .42, .83]:
		_box(base, center + Vector3(.09, h, 0), Vector3(.095, .063, 2.36), WOOD, false)
	_box(base, center + Vector3(.145, -.90, 0), Vector3(.37, .09, 2.61), PLASTER, false)
	for i in seed_value % 3:
		var slat := _box(
			base,
			center + Vector3(.16 + i * .036, -.41 + i * .5, 0),
			Vector3(.033, .164, 2.64),
			WOOD,
			false
		)
		slat.rotation.x = .15 * cos(seed_value % 43 + i * 2.4)
	var lamp := OmniLight3D.new()
	lamp.light_color = Color("#a7cde9")
	lamp.omni_range = 6.8
	lamp.light_energy = .25 + 2.35 * maxf(0, _brightness)
	lamp.position = center + Vector3(.65, 0, 0)
	base.add_child(lamp)
	_window_lights.append(lamp)


func _open_wall(base: Node3D, lateral: bool, color: Color) -> void:
	var wall := Node3D.new()
	base.add_child(wall)
	wall.position = Vector3(-6, 0, 0) if lateral else Vector3(0, 0, -6)
	wall.rotation.y = -PI * .5 if lateral else 0.
	var center := 2.55 if lateral else -.38
	for s in [-1, 1]:
		var w: float = 6. - 1.12 - center * s
		var x: float = s * (6. - w * .5)
		_surface(wall, Vector3(x, 1.62, 0), Vector3(w, 3.25, .18), PLASTER)
		_surface(wall, Vector3(x, .59, .12), Vector3(w, 1.18, .062), color, false)
	_surface(wall, Vector3(center, 2.85, 0), Vector3(2.24, .8, .16), color)


func _floor(room: Node3D, id: String, index: int, cellar: bool, top: bool) -> void:
	var base := Node3D.new()
	room.add_child(base)
	base.position.y = index * STOREY
	var color: Color = (
		Color("#547060")
		if id == "BLQ-07" or id == "HOS-01"
		else Color("#70493f") if index == -1 else PATINA
	)
	var blueprint := layout(doors[id].data, index)
	if index >= 0 and id not in ["BLQ-07", "HOS-01"]:
		var tones: Array[Color] = [
			PATINA, Color("#7a5140"), Color("#435a4e"), Color("#43576c"), Color("#856b44")
		]
		color = tones[blueprint]
	if index == 0:
		color = Frontage.PAINT[id.get_slice("-", 0)].lightened(.09)
	var bottom := index == -1 or (index == 0 and not cellar)
	_surface(base, Vector3(-1, -.12, 0), Vector3(10, .24, 12), FLOOR)
	for i in [-1, 1]:
		_surface(base, Vector3(5, -.12, i * 4.5), Vector3(2, .24, 3), FLOOR)
		var expanded := index == 0 and Halls.WINGS.has(id)
		if expanded and i == -1:
			_open_wall(base, Halls.side(id), color)
		if not expanded or i == 1 or not Halls.side(id):
			_surface(base, Vector3(i * 6, 1.62, 0), Vector3(.2, 3.25, 12), PLASTER)
			_surface(base, Vector3(i * 5.88, .59, 0), Vector3(.06, 1.18, 12), color, false)
		if not expanded or i == 1 or Halls.side(id):
			_surface(base, Vector3(0, 1.62, i * 6), Vector3(12, 3.25, .2), PLASTER)
			_surface(base, Vector3(0, .59, i * 5.88), Vector3(12, 1.18, .06), color, false)
		_divider(base, blueprint, i, color)
		if index >= 0 and not (expanded and Halls.side(id) and i == 1):
			var glass := _box(
				base,
				Vector3(-5.84, 1.94, i * 3.47),
				Vector3(.1, 1.64, 2.32),
				Color("#718390"),
				false
			)
			for j in [-1, 0, 1]:
				_box(
					base,
					glass.position + Vector3(.08, 0, j * 1.12),
					Vector3(.1, 1.88, .08),
					WOOD,
					false
				)
			_glazing(base, glass, absi(hash(id + str(i) + str(index))))
	if not (top and bottom):
		_surface(base, Vector3(4.01, 1.56, 0), Vector3(.12, 3.12, 5.97), color)
		_box(base, Vector3(4.22, 2.24, 3), Vector3(.86, .4, .06), WOOD, false)
		_text(base, Vector3(4.22, 2.24, 3.04), "↑   %02d" % (index + 2) if not top else "FIN", .005)
	if bottom:
		_surface(base, Vector3(5, -.12, 0), Vector3(2, .24, 6), FLOOR)
	if top:
		_surface(base, Vector3(0, 3.34, 0), Vector3(12, .2, 12), FLOOR)
	else:
		_stairs(base)
	_prop(base, "estanteria_metalica", Vector3(1.4, .02, -5.31))
	if index != 0 or not Halls.side(id):
		_prop(base, "silla_vieja", Vector3(-3.7, .02, 2.5), 1.2 + index)
	_prop(base, "papeles", Vector3(-2.4, .08, 1.63))
	_prop(base, "cascotes_a", Vector3(1.7, .04, -1.7))
	_prop(
		base,
		"catre" if index != 0 or id in ["BLQ-07", "HOS-01"] else "mesa_planificacion",
		Vector3(-4.82, .01, -2.35),
		1.57
	)
	_prop(base, "caja_madera", Vector3(1.2, .05, 2.3))
	_prop(base, "caja_carton", Vector3(1.85, .05, 2.46), .2)
	_prop(base, "papeles", Vector3(2.15, .08, -4.3), 1.5)
	_light(
		base,
		Vector3(-1, 2.76, 2.2),
		Traces.BULBS.get(id.get_slice("-", 0), Color("#f3bd72")),
		.85,
		6
	)
	_box(base, Vector3(0, 1.17, 5.81), Vector3(1.53, 2.34, .13), WOOD, false)
	var title := str(doors[id].data.nombre).left(29)
	if index > 0:
		title = "ПОДЪЕЗД   /   %02d" % (index + 1)
	elif index < 0:
		title = "ПОДВАЛ   /   −1"
	elif Halls.WINGS.has(id):
		title = ("←   " if Halls.side(id) else "↑   ") + str(Halls.WINGS[id][5])
	_box(base, Vector3(-1.66, 2.79, .60), Vector3(4.37, .79, .16), WOOD, false)
	_box(base, Vector3(-1.66, 2.79, .70), Vector3(4.15, .62, .07), color, false)
	_text(base, Vector3(-1.7, 2.76, .76), title, .005)
	if index == 0:
		Traces.new(base, id).build(id)
	else:
		Traces.new(base, id + str(index)).notices()
	for n in 11:
		_box(base, Vector3(-5 + n, .003, 0), Vector3(.014, .008, 11.92), WOOD, false)
	for n in 5:
		_box(base, Vector3(0, .004, -4 + n * 2), Vector3(11.9, .008, .016), WOOD, false)
	for n in 2:
		_box(base, Vector3(0, 3.02, 2.25 + n * .13), Vector3(11.85, .08, .08), PATINA, false)
	_box(base, Vector3(-1, 2.95, 2.2), Vector3(.78, .13, .43), WOOD, false)
	_box(base, Vector3(-1, 2.88, 2.2), Vector3(.66, .04, .29), PLASTER, false)
	if index != 0 or not Halls.side(id):
		_prop(base, "planta_muerta", Vector3(-4.55, .04, 3.44))
	_prop(base, "caja_carton", Vector3(2.16, .03, 2.92), -.4)
	_prop(base, "cascotes_b", Vector3(-3.15, .03, 3.46), .22)
	if index == 0 and id in ["BLQ-07", "HOS-01"]:
		for dims in [Vector3(.29, .97, .09), Vector3(.97, .29, .08)]:
			_box(base, Vector3(-4.64, 1.86, .73), dims, Color("#a43c2f"), false)
		_prop(base, "silla_vieja", Vector3(2.4, .015, -2.7), -1.34)
		_prop(base, "botiquin_militar", Vector3(1.25, .82, 2.3), -.44)
	_text(base, Vector3(3, 2.0, -5.82), "−1" if index < 0 else "0%d" % (index + 1), .014)
	_dress(base, id, index)
	if index != 0 and index == Lockers.storey(doors[id].data):
		Lockers.build(self, base, id)
	if index == 0:
		_counter(base, id)
	elif index < 0:
		_prop(base, "lena", Vector3(-2.4, .01, -2.5))
		for k in 2:
			_box(base, Vector3(-5.56 + k * .31, 2.68, 0), Vector3(.22, .24, 11.73), PATINA, false)
		_prop(base, "cubo", Vector3(-4.62, .02, 1.51))
	elif blueprint == 2 or blueprint == 4:
		_prop(base, "estufa", Vector3(-5.05, .02, 1.42))
		_prop(base, "lena", Vector3(-4.21, .03, 1.72))
	if RESIDENTS.has(id):
		for x in [-4.1, 3.2]:
			_box(base, Vector3(x, 1.6, -5.65), Vector3(.31, 3.2, .32), PATINA, false)
			for i in 6:
				_box(base, Vector3(x, 1.1 + i * .085, -5.46), Vector3(.33, .04, .12), WOOD, false)
		for i in 5:
			var mark := _box(
				base,
				Vector3(2.5 + i * .1, .61, 5.83),
				Vector3(.017, .82 - i * .065, .026),
				WOOD,
				false
			)
			mark.rotation.z = -.22
		_box(base, Vector3(2.67, .014, 3.86), Vector3(1.46, .03, 1.6), WOOD, false)
		for j in 6:
			_box(base, Vector3(2.16 + j * .21, .036, 3.86), Vector3(.13, .03, 1.4), FLOOR, false)


## Las variantes dejan libres la salida, los dos descansillos, el archivo y la bajante.
static func layout(data: Dictionary, index: int) -> int:
	if index < 0:
		return 1
	if index == 0:
		if data.id in ["BLQ-07", "HOS-01"]:
			return 0
		if data.tipo in ["industrial", "almacen", "nave", "garajes"] or data.id.begins_with("IND-"):
			return 1
		if (
			data.tipo in ["comercio", "pabellon"]
			or "comerci" in data.uso
			or data.id.begins_with("AVM-")
		):
			return 4
		if data.tipo in ["monumental", "estalinka", "prerrevolucion"]:
			return 3
	return 2 if data.tipo == "casa_madera" else absi(hash(str(data.id) + "/" + str(index))) % 5


func _divider(base: Node3D, style: int, side: int, paint: Color) -> void:
	var z := side * .6
	match style:
		1:
			for x in [-4.21, .66, 2.68]:
				_surface(base, Vector3(x, 1.58, z), Vector3(.33, 3.16, .31), paint)
			_surface(base, Vector3(1.6, 2.8, z), Vector3(3.2, .63, .26), paint)
			_surface(base, Vector3(1.6, .43, z), Vector3(2.36, .86, .26), paint)
		2:
			_surface(base, Vector3(-4.9, 1.58, z), Vector3(2.2, 3.16, .16), paint)
			_surface(base, Vector3(1.44, 1.58, z), Vector3(2.1, 3.16, .16), paint)
			_surface(base, Vector3(-3.88, 1.58, side * 1.35), Vector3(.16, 3.16, 1.51), paint)
		3:
			for x in [-4.38, .42, 2.68]:
				_surface(base, Vector3(x, 1.56, z), Vector3(.41, 3.12, .39), paint)
				for h in [.17, 2.85]:
					_box(base, Vector3(x, h, z), Vector3(.58, .32, .55), PLASTER, false)
			_surface(base, Vector3(-1.53, 2.98, z), Vector3(8.74, .51, .3), paint)
		4:
			_surface(base, Vector3(-4.81, 1.58, z), Vector3(2.1, 3.16, .12), paint)
			_surface(base, Vector3(1.6, .48, z), Vector3(2.36, .96, .18), paint)
			_box(base, Vector3(1.6, .99, z), Vector3(2.47, .063, .62), WOOD, false)
			for x in [.54, 2.68]:
				_surface(base, Vector3(x, 2, z), Vector3(.17, 2.1, .18), paint)
		_:
			_surface(base, Vector3(-4.88, 1.58, z), Vector3(2.24, 3.16, .12), paint)
			_surface(base, Vector3(1.6, 1.58, z), Vector3(2.36, 3.16, .12), paint)


func _counter(base: Node3D, id: String) -> void:
	var district := id.get_slice("-", 0)
	var record: Array = RECORDS.get(district, RECORDS.PLZ)
	var center := Vector3(-4.42, 0, -5.26)
	_surface(base, center + Vector3.UP * .4, Vector3(1.86, .8, .74), PATINA)
	_box(base, center + Vector3.UP * .83, Vector3(1.98, .07, .81), WOOD, false)
	for i in 2:
		_prop(base, record[i + 1], center + Vector3(-.64 + i * .44, .88, 0), .23 - .45 * i)
	_box(base, center + Vector3(0, 1.97, -.16), Vector3(2.05, .47, .1), PATINA, false)
	_text(base, center + Vector3(0, 1.98, -.096), record[0], .005)
	_light(base, center + Vector3(0, 1.88, .34), Color("#ffd591"), .58, 2.5)
	var at := center + Vector3(.52, 1.09, .07)
	_box(base, at, Vector3(.36, .45, .025), PLASTER, false)
	_text(base, at + Vector3(0, 0, .023), "F   /   LEER", .00165, WOOD)
	_action(base, at, Vector3(.63, .62, .19), "nota_" + id)


func _dress(base: Node3D, id: String, index: int) -> void:
	var seed_value := absi(hash(id + str(index)))
	if index != 0:
		_prop(
			base,
			["maletas", "perchero", "bidon", "estufa"][seed_value % 4],
			Vector3(-3.8, .015, 4.7),
			seed_value % 6
		)
		if seed_value % 3 == 0:
			_prop(base, "alfombra", Vector3(-1, .018, -2))
		if index > 1:
			_box(base, Vector3(-1.6, 1.6, 5.7), Vector3(1, .52, .07), PATINA, false)
			_text(base, Vector3(-1.6, 1.6, 5.63), "↓   %02d" % (index + 1), .007, PLASTER, PI)
	elif id == "BLQ-ESC":
		for i in 3:
			_prop(base, "silla_vieja", Vector3(-4.8 + i * .85, .02, 4.3), .18 * i)
		_box(base, Vector3(1.64, 1.45, -5.75), Vector3(3.1, 1.35, .09), PATINA, false)
		_text(base, Vector3(1.5, 1.5, -5.68), "2 + 2 = 4    /   12 мая", .005)
	elif id == "AVM-01":
		for i in 3:
			_prop(base, "caja_madera", Vector3(-4.9 + i * .81, .02, 4.4))
			_prop(
				base,
				["tarro_pepinillos", "samovar", "botella_verde"][i],
				Vector3(-4.9 + i * .81, .71, 4.4)
			)
	elif id == "CEN-HOT":
		_prop(base, "maletas", Vector3(-4.4, .01, 4.3))
		_prop(base, "perchero", Vector3(2.21, .01, 5.28))
	elif id in ["IND-18", "OBR-10", "ZC-01"]:
		for i in 3:
			_prop(base, "bidon", Vector3(-5 + i * .78, .01, 4.65))
		_prop(base, "radio", Vector3(1.23, .82, 2.25))
		if id == "ZC-01":
			_prop(base, "escombros", Vector3(-4.4, .01, 3.4))
			_light(base, Vector3(2.67, 1.9, -2.13), Color("#83e7a9"), 1.4, 5)


func _stairs(base: Node3D) -> void:
	# Tramos paralelos en altura. Invertir uno cerraría el paso al de abajo.
	var angle := atan(STOREY / 6.0)
	for i in 18:
		var y := float(i + 1) * STOREY / 18.0
		_box(base, Vector3(5, y - .095, 3 - (i + .5) / 3.0), Vector3(2, .19, .34), WOOD, false)
	var ramp := _box(
		base,
		Vector3(5, STOREY * .5 - .095 * cos(angle), -.095 * sin(angle)),
		Vector3(2, .19, Vector2(6, STOREY).length()),
		WOOD
	)
	ramp.rotation.x = angle
	ramp.visible = false


func _gallery(room: Node3D, id: String) -> void:
	var line: PackedVector2Array = doors[id].line
	var length := clampf(line[0].distance_to(line[-1]) * .23, 32, 168)
	room.position = Vector3(doors.keys().find(id) * 10, HALL_Y, 0)
	var passage := preload("res://scripts/world/underground.gd").new()
	room.add_child(passage)
	passage.build(self, id, ceili(length / 4))
	for end in 2:
		var z := 1.8 if end == 0 else -ceili(length / 4) * 4 + 2.2
		var dest := id.trim_suffix("_0") + "_" + str(end)
		_box(room, Vector3(0, 1.5, z), Vector3(4, 3, .2), WOOD)
		var edge := Vector3(0, 1.3, z + (.25 if end == 1 else -.25))
		_action(room, edge, Vector3(3, 2.6, .24), "salir_" + dest)
		_text(room, edge, "↑   SALIDA   /   F", .006, PLASTER, 0 if end == 1 else PI)


static func _box(
	parent: Node3D, at: Vector3, size: Vector3, tint: Color, solid := true
) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	var mat := StandardMaterial3D.new()
	mat.albedo_color = tint
	part.material_override = mat
	part.mesh = mesh
	part.position = at
	parent.add_child(part)
	if solid:
		var body := StaticBody3D.new()
		var col := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = size
		col.shape = shape
		body.add_child(col)
		part.add_child(body)
	return part


static func _text(
	parent: Node3D, at: Vector3, words: String, size: float, tint := Color("#f6e7b9"), yaw := 0.0
) -> void:
	var label := Label3D.new()
	label.text = words
	label.position = at
	label.pixel_size = size
	label.font_size = 33
	label.rotation.y = yaw
	label.modulate = tint
	label.outline_size = 3
	label.visibility_range_end = 34
	parent.add_child(label)


func _light(parent: Node3D, at: Vector3, tint: Color, power: float, radius: float) -> void:
	var lamp := OmniLight3D.new()
	lamp.light_color = tint
	lamp.light_energy = power
	lamp.omni_range = radius
	lamp.position = at
	parent.add_child(lamp)
	if tint.r > tint.b:
		lamp.set_meta("base", power * 1.17)
		_lamps.append(lamp)


static func _prop(parent: Node3D, id: String, at: Vector3, yaw := 0.0) -> void:
	var model := load("res://assets/models/" + id + ".glb").instantiate() as Node3D
	model.position = at
	model.rotation.y = yaw
	for body: RigidBody3D in model.find_children("*", "RigidBody3D", true, false):
		body.freeze = true
	parent.add_child(model)


func _hear(noise: NoiseEvent) -> void:
	if noise.position.y > -40 or noise.kind == &"eco":
		return
	for peer: int in inside:
		var id: String = inside[peer]
		if not RESIDENTS.has(id) or not rooms.has(id) or not Halls.fits(rooms[id], noise.position):
			continue
		if not level.world.value("sellos", id, false):
			if noise.radius > 5:
				_source[id] = noise.position
			_vibration[peer] = minf(
				120, float(_vibration.get(peer, 0)) + maxf(0, noise.radius - 4.0) * .93
			)


func _occupant(p: Player) -> void:
	var peer := p.peer_id
	var id: String = inside.get(peer, "")
	if not RESIDENTS.has(id) or p.condition.dead:
		return
	var stress := maxf(0, float(_vibration.get(peer, 0)) - 2.2)
	_vibration[peer] = stress
	if level.world.value("sellos", id, false):
		_warnings.erase(id)
		return
	var base: Vector3 = rooms[id].position
	if _warnings.has(id):
		var warning: Dictionary = _warnings[id]
		if _age - warning.time >= 4.6:
			_warnings.erase(id)
			return
		if _age - warning.time >= 1.3 and not warning.hit.has(peer):
			var danger: Vector3 = warning.at
			if p.position.distance_to(danger) < 3.15:
				warning.hit.append(peer)
				level.wounds.bite(p, danger)
		return
	var top := int(doors[id].data.pisos) - 1
	var night := Ecology.phase(GameState.hour()) == "noche"
	if stress < 28 and not night:
		return
	if stress < 28:
		# Ronda nocturna entre los sótanos y la última planta.
		var floor_index := int(_age / 8) % (top + 2) - 1
		_source[id] = base + Vector3(-3.8, floor_index * STOREY, -4)

	var source: Vector3 = _source.get(id, base)
	var floor_y := clampi(roundi((source.y - base.y) / STOREY), -1, top) * STOREY
	var at := base + Vector3(2.67, floor_y, 3.86)
	if source.z < base.z:
		at = base + Vector3(-4.1 if source.x < base.x else 3.2, floor_y, -4.28)
	if Vector2(source.x - base.x, source.z - base.z).length() > 9. and rooms[id].has_node("Nave"):
		at = Halls.nearest_vent(rooms[id].get_node("Nave"), id, source)
	var current: Vector3 = _shaft.get(id, base + Vector3(2.67, -STOREY, 3.86))
	if float(_moved.get(id, -1)) != _age:
		_moved[id] = _age
		current = shaft_step(current, at, 2.95 if stress >= 28 else 1.36)
		_shaft[id] = current
	if _age < float(_next_knock.get(id, 0)):
		return
	var arrived := current.is_equal_approx(at)
	_next_knock[id] = _age + (1.65 if stress >= 28 else 6.0)
	level.stimuli.make_noise(current + Vector3.UP, 35, &"eco")
	if arrived and stress >= 74:
		_warnings[id] = {"at": at, "time": _age, "hit": []}
		_next_knock[id] = _age + 7
		for other: int in inside:
			if inside[other] == id:
				_vibration[other] = 10
				_emerge.rpc_id(other, at, at.direction_to(source))


## Primero sube por la bajante. Luego recorre los conductos del forjado en L.
static func shaft_step(start: Vector3, end: Vector3, travel: float) -> Vector3:
	var p := start
	for axis in [Vector3.AXIS_Y, Vector3.AXIS_Z, Vector3.AXIS_X]:
		var before := p[axis]
		p[axis] = move_toward(before, end[axis], travel)
		travel = maxf(0.0, travel - absf(p[axis] - before))
	return p


@rpc("authority", "call_local", "reliable")
func _emerge(at: Vector3, heading: Vector3) -> void:
	var shadow := Tenant.new()
	add_child(shadow)
	shadow.position = at
	shadow.rotation.y = atan2(-heading.x, -heading.z)


func vibration(peer: int) -> float:
	return float(_vibration.get(peer, 0))

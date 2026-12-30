extends Node3D
## El reloj es común. Sólo se replican las pausas por conversación y los recuerdos.
const Detail = preload("res://scripts/world/quarters/detail.gd")
const Gesture = preload("res://scripts/depot/metro/gestures.gd")
const Shifts = preload("res://scripts/depot/metro/shifts.gd")
const Teams = preload("res://scripts/world/companies.gd")
const PEOPLE = [
	["Sasha", "vigia", "4c6653"],
	["Lev", "vigia", "a37746"],
	["Elena", "vendedora", "8a462f"],
	["Piotr", "chatarrero", "485943"],
	["Lidia", "chica", "ced3bc"],
	["Yuri", "relojero", "445860"],
	["Mila", "vecina", "99482f"],
	["Kolya", "chico", "cb9b47"],
	["Galina", "chica", "836092"],
	["Raisa", "vecina", "8f7548"],
	["Nikolai", "chatarrero", "335964"],
	["Antón", "chico", "a46741"],
	["Ilya", "relojero", "997042"],
	["Vera", "vendedora", "9e5046"],
	["Dina", "vecina", "6b8163"],
	["Luka", "chico", "49608f"]
]
const CHATS = [
	[
		"Matvéi",
		"Yegor",
		"¿Quién ha abierto la carta de mi hermana?",
		"Olía a pan. Hasta los perros querían leerla."
	],
	[
		"Yegor",
		"Matvéi",
		"Sigue en hora. Escucha.",
		"Tu reloj va bien. Es el tren el que lleva años de retraso."
	],
	["Semyón", "Klim", "No sacudas eso aquí dentro.", "Mira cómo cae. Parece nieve negra."],
	["Román", "Yuri", "¿Sigue encendiendo?", "Sí, pero ahora capta a los del puente."],
	[
		"Galina del Norte",
		"Vera",
		"¿Aún se atasca la ventana?",
		"Desde que la arreglaste, sólo cuando llueve."
	],
	["Zoya", "Lidia", "Solo me he sentado un momento.", "Y yo solo voy a mirar esa venda."],
	["Elena", "Zoya", "Te he guardado el vaso azul.", "Tenía una grieta. ¿Lo has remendado?"],
	[
		"Zoya",
		"Boris",
		"¿Has encontrado el cruce?",
		"Dos postes torcidos y un nido. Tal como dijiste."
	],
	["Dina", "Luka", "Dime que has vuelto a contarlas.", "¿Cuentan las que ya están vacías?"],
	["Elena", "Mila", "¿Ya has cenado?", "Dos veces. La segunda por el calor."],
	["Galina", "Kolya", "¿Cómo escribirías el ruido del hielo?", "Con el lápiz roto."],
	["Lidia", "Antón", "Otra vez. Inspira despacio.", "Es que tienes las manos heladas."],
	["Vera", "Antón", "Mañana hasta el banco, ¿vale?", "Hasta el banco y vuelta."],
	["Piotr", "Nikolai", "Dime dónde dejo el vidrio.", "Donde no llegue la escoba de Raisa."],
	["Yuri", "Kolya", "¿El rojo?", "El rojo. Lo comprobé dos veces."],
	["Lev", "Sasha", "Sin novedad en la escalera.", "Eso mismo dijiste cuando entró la cabra."],
	["Ania", "Boris", "Aún tienes hielo en las cejas.", "Y tú aún dibujas el norte torcido."],
	["Olga", "Timur", "El sobre pequeño era para mí.", "Entonces ya sabes que te echo de menos."],
	["Nina", "Arsen", "Han vuelto a dar dos golpes.", "Déjales terminar, Nina."],
	["Ania", "Boris", "¿Cuánto te debo por la cuerda?", "Una orilla seca."],
	["Timur", "Olga", "No me quedan sellos.", "Dibuja un pájaro. Lo aceptan en el sur."],
	["Arsen", "Nina", "¿Quieres que te mire la mano?", "Espero una llamada. La otra sí."],
	["Kolya", "Mila", "¿Te sobra algún botón?", "Depende del color que te falte."],
	["Nikolai", "Piotr", "¿Han llegado las naranjas?", "Sólo la caja. Huele un poco todavía."],
	["Vera", "Lidia", "¿Puedo quedarme esta noche?", "Te he dejado una silla."],
	["Mila", "Ilya", "¿Hoy toca una de miedo?", "Hoy toca una en la que comemos bien."],
	["Raisa", "Sasha", "Te falta picar un billete.", "El día que pase un tren, te lo prometo."],
	["Dina", "Luka", "¿Vas a acabar hoy?", "Depende. ¿A qué hora se apaga la luz?"],
	["Elena", "Olga", "¿Cuántas cartas quedan?", "Sólo ésta. Me da miedo abrirla."],
	["Boris", "Elena", "¿Hay algo caliente?", "Si te quitas esas botas, hasta dos platos."],
	[
		"Nina",
		"Elena",
		"¿Te importa si uso el enchufe?",
		"A ver si esta vez nos sacas algo de música."
	]
]
var people: Array[PlayerAvatar] = []
var actors: Dictionary = {}
var jobs: Dictionary = {}
var gestures: Array = []
var bowls: Array[Node3D] = []
var parcel: Node3D
var quilt := Node3D.new()
var overheard := ""
var station: Node
var shifts := Shifts.new()
var talking := ""
var target: Player
var _ticks := 0.
var _until := 0.
var _pair := []
var _history: Dictionary = {}
var _arrival := -2
var _mugs: Dictionary = {}
var _speaker := ""
var _partner := ""


func _ready() -> void:
	station = get_parent()
	var members := PEOPLE + Shifts.CREW + [["Zoya", "chica", "9c927f"]]
	for person: String in Teams.VISITORS:
		var row: Array = Teams.VISITORS[person]
		members.append([person, row[1], row[2]])
	for i in members.size():
		var spec: Array = members[i]
		var a := PlayerAvatar.new()
		a.variant = spec[1]
		a.name = spec[0]
		a.cloth_color = Color(spec[2])
		a.mask_visible = false
		a.exhibition = true
		a.backpack_visible = i in [0, 1, 11] or i >= 16
		a.bag_visible = i >= 16
		a.scale = Vector3.ONE * (.94 + .032 * (i % 4))
		add_child(a)
		actors[spec[0]] = a
		people.append(a)
		var pose = Gesture.new()
		pose.name = "Oficio"
		pose.time = i * 2.47
		a.get_skeleton().add_child(pose)
		gestures.append(pose)
		if Teams.VISITORS.has(spec[0]):
			a.scale = Vector3.ONE
			Teams.dispatch_bag(a, spec[0])
		if spec[0] == "Zoya":
			a.mask_visible = true
			a.scale = Vector3.ONE
			Teams.satchel(a)
		if i in [6, 7, 11] or i >= 16:
			_gear(a, i)
	for i in 3:
		var bowl := Node3D.new()
		add_child(bowl)
		bowls.append(bowl)
		var dish = Detail.new(bowl, "Cuenco")
		dish.prop("sopa", Vector3.ZERO)
	add_child(quilt)
	quilt.position = Vector3(-17.00, .605, 11.31)
	_blanket()
	parcel = Node3D.new()
	add_child(parcel)
	var cargo = Detail.new(parcel, "Carga")
	cargo.box(Vector3.ZERO, Vector3(.57, .33, .37), cargo.WOOD)
	for x in [-.19, .19]:
		cargo.box(Vector3(x, 0, 0), Vector3(.042, .35, .39), cargo.GOLD)
	cargo.finish()
	update_people()


func _fold(x: float, z: float) -> Vector3:
	var slope := sqrt(maxf(0., 1. - z * z / .143))
	var crease := .015 * sin(21. * x + 6. * z) + .009 * sin(35. * x - 8. * z)
	return Vector3(x, .009 + slope * (.309 + crease + .042 * x), z)


func _blanket() -> void:
	var blanket = Detail.new(quilt, "Manta")
	var cloth: MeshBuffer = blanket.solid
	var red := Color("#823834").srgb_to_linear()
	var cream := Color("#e3cfa1").srgb_to_linear()
	for i in 32:
		var x := -.486 + .038 * i
		var ink := PackedColorArray([cream if i in [1, 3, 27, 28] else red])
		for j in 14:
			var z := -.378 + .054 * j
			var a := _fold(x, z)
			var b := _fold(x, z + .054)
			var c := _fold(x + .038, z + .054)
			var d := _fold(x + .038, z)
			cloth.add_face([a, b, c, d], Vector3.UP, ink)
			if i == 0 or i == 31:
				var edge := a if i == 0 else d
				var next := b if i == 0 else c
				cloth.add_face(
					[edge, next, Vector3(next.x, 0, next.z), Vector3(edge.x, 0, edge.z)],
					Vector3.LEFT if i == 0 else Vector3.RIGHT,
					ink
				)
	blanket.finish()


func _gear(a: PlayerAvatar, i: int) -> void:
	var hand := BoneAttachment3D.new()
	a.get_skeleton().add_child(hand)
	hand.bone_name = "RightHand"
	var mug := Node3D.new()
	hand.add_child(mug)
	_mugs[i] = mug
	var d = Detail.new(mug, "Vaso")
	d.box(Vector3.ZERO, Vector3(.105, .132, .105), d.PAPER)
	d.box(Vector3(0, .064, 0), Vector3(.108, .012, .108), d.BLUE)
	d.box(Vector3(0, .072, 0), Vector3(.084, .005, .084), d.WOOD)
	d.finish()
	if i < 16 or a.name == &"Zoya" or Teams.VISITORS.has(String(a.name)):
		return
	var pack = Detail.new(a, "Equipo")
	var hue := a.cloth_color
	pack.box(Vector3(0, 1.13, .224), Vector3(.41, .57, .28), Color("#514f37"))
	pack.box(Vector3(0, 1.28, .384), Vector3(.39, .085, .042), hue)
	for x in [-.135, .135]:
		pack.box(Vector3(x, 1.1, .376), Vector3(.046, .56, .049), pack.INK)
		pack.box(Vector3(x, 1.22, .41), Vector3(.053, .062, .028), pack.GOLD)
	match i:
		16, 18:
			pack.box(Vector3(-.23, 1.21, .28), Vector3(.13, .72, .13), pack.PAPER, .13)
			for y in [.99, 1.41]:
				pack.box(Vector3(-.23, y, .28), Vector3(.141, .05, .142), hue)
		17, 19:
			pack.box(Vector3(0, 1.47, .26), Vector3(.64, .19, .21), hue)
			for x in [-.16, .16]:
				pack.box(Vector3(x, 1.47, .26), Vector3(.058, .2, .22), pack.INK)
		20:
			pack.rod(Vector3(.2, 1.23, .29), Vector3(.27, 1.97, .26), .019, pack.METAL)
			pack.box(Vector3(.27, 1.97, .26), Vector3(.04, .049, .043), pack.RED)
		21:
			pack.box(Vector3(0, 1.04, .391), Vector3(.23, .19, .049), pack.PAPER)
			for size in [Vector3(.16, .047, .03), Vector3(.05, .16, .03)]:
				pack.box(Vector3(0, 1.04, .42), size, pack.RED)
	pack.finish()


func _process(delta: float) -> void:
	_ticks += delta
	if _ticks < .04:
		return
	update_people(_ticks)
	_ticks = 0.


func update_people(delta := .065) -> void:
	var day := GameState.day
	var minute := GameState.minute
	shifts.plan(
		day,
		station.has_changed("rescate"),
		station.value("luz", false),
		station.has_changed("abrigo")
	)
	var turn := Shifts.visitors(day, minute)
	if _arrival != turn and _arrival != -2 and turn >= 0:
		Soundscape.sound(get_tree(), Vector3(23, 1.6, 20), 35, &"chapa")
	_arrival = turn
	parcel.visible = false
	for b in bowls:
		b.visible = false
	for i in people.size():
		var a := people[i]
		var m := minute
		var wait: Dictionary = (
			station.world.state_of("pausa_" + String(a.name)) if station.world else {}
		)
		if int(wait.get("dia", 0)) == day:
			m -= delay(wait, minute)
		var pos: Array
		if a.name == &"Zoya":
			var visit: Dictionary = station.value("zoya", {})
			pos = shifts.courier(visit, (day - 1) * 1440. + minute)
			quilt.visible = not pos.is_empty() and pos[3] == "sick"
			if a.backpack_visible == quilt.visible:
				a.backpack_visible = not quilt.visible
				a.bag_visible = not quilt.visible
				a.mask_visible = not quilt.visible
		elif Teams.VISITORS.has(String(a.name)):
			var visits: Dictionary = station.value("viajes", {})
			var trip: Dictionary = visits.get(String(a.name), {})
			pos = shifts.courier(trip, (day - 1) * 1440. + minute)
		elif i < 16:
			pos = shifts.activity(i, m)
		else:
			pos = shifts.guest(i - 16, m, day, Shifts.visitors(day, m))
		a.visible = not pos.is_empty()
		a.process_mode = Node.PROCESS_MODE_INHERIT if a.visible else Node.PROCESS_MODE_DISABLED
		if a.visible:
			_pose(a, i, pos, delta)
	_talk(minute * 2.)


func _pose(a: PlayerAvatar, i: int, pos: Array, dt: float) -> void:
	var task: String = pos[3]
	var first := not jobs.has(String(a.name))
	var previous: String = jobs.get(String(a.name), "")
	jobs[String(a.name)] = task
	var here := Vector3(pos[0], 0, pos[1])
	var pose = gestures[i]
	var yaw: float = pos[2]
	var asleep := task in ["sleep", "sick"]
	var listen := talking == String(a.name) and is_instance_valid(target)
	var acting := _speaker == String(a.name) or _partner == String(a.name)
	var gesture := listen or _speaker == String(a.name)
	var gaze := 0.
	var pitch := 0.
	var head: Vector3 = here + Vector3.UP * (1.41 - .35 * pose.seated)
	var to: Vector3 = target.eye_position() - head if is_instance_valid(target) else Vector3.ZERO
	if acting and not listen:
		var other: Node3D = actors[_speaker if _partner == String(a.name) else _partner]
		to = other.position - a.position
	if not asleep and (acting or listen or (to.length() < 2.7 and to.length() > .1)):
		gaze = wrapf(atan2(-to.x, -to.z) - yaw, -PI, PI)
		if listen and task not in ["sit", "drink", "haul", "soup"]:
			yaw += gaze
			gaze = 0.
		elif acting and task in ["sit", "drink"]:
			yaw += gaze * .19
			gaze *= .81
		elif absf(gaze) > 1.71:
			gaze = 0.
		pitch = atan2(to.y, Vector2(to.x, to.z).length())
	pose.advance(dt, task, gesture, gaze, pitch)
	var old_yaw := a.rotation.y
	a.position = here
	if asleep:
		a.rotation = Vector3(PI * .5, -PI * .5, 0)
		a.position.y = .705 + .008 * sin(pose.time * 2.)
		if task == "sick":
			a.position.z = 11.34
	else:
		a.position.y = -(.865 * a.scale.x - .48) * pose.seated
		a.rotation = Vector3(
			0,
			(
				yaw
				if first or previous in ["sleep", "sick"]
				else lerp_angle(old_yaw, yaw, minf(dt * 7.5, 1))
			),
			0
		)
	a.speed = float(pos[4]) if pos.size() > 4 and not listen else 0.
	a.crouch = .65 if task in ["lift", "fix"] and fmod(pose.time, 9.) < 3. else 0.
	a.look_pitch = (
		-.34 if task in ["check", "write", "fold", "fix", "stir"] else .036 * sin(pose.time)
	)
	a.carrying = task in ["haul", "soup"]
	var face := &"neutro"
	if task == "sleep":
		face = &"parpadeo"
	elif task in ["sick", "cough"] or (i == 11 and not station.has_changed("rescate")):
		face = &"dolor"
	elif gesture or task == "drink":
		face = &"sonrisa"
	elif task in ["haul", "fix", "argue", "lift"]:
		face = &"esfuerzo"
	elif GameState.hour() > 20:
		face = &"cansado"
	if a.expression != face:
		a.expression = face
	if task == "haul":
		parcel.visible = true
		parcel.position = here + a.basis * Vector3(0, 1.04, -.43)
		parcel.rotation.y = a.rotation.y
	if task == "soup" and i in [6, 7, 8]:
		bowls[i - 6].visible = true
		bowls[i - 6].position = here + a.basis * Vector3(0, 1.03, -.43)
	if _mugs.has(i):
		_mugs[i].visible = task in ["drink", "drink_standing"]
	if task == "watch" and i < 2 and int(pose.time / 16.) != int((pose.time - dt) / 16.):
		a.signal_patrol()


func _talk(now: float) -> void:
	var camera := get_viewport().get_camera_3d()
	overheard = ""
	_speaker = ""
	_partner = ""
	if not camera or talking != "" or FrontDesk.inspecting:
		return
	if now < _until - 18.:
		_until = 0.
		_history.clear()
	if now >= _until:
		_pair = []
		_until = now + 3.
		var seed_idx := int(now / 5) + GameState.day
		for n in CHATS.size():
			var k := posmod(seed_idx + n, CHATS.size())
			var chat: Array = CHATS[k]
			var a: Node3D = actors[chat[0]]
			var b: Node3D = actors[chat[1]]
			if not a.visible or not b.visible or a.position.distance_to(b.position) > 4.3:
				continue
			if camera.global_position.distance_to(a.position) > 7.4:
				continue
			if jobs[chat[0]] in ["sleep", "walk"] or jobs[chat[1]] in ["sleep", "walk"]:
				continue
			if now - float(_history.get(k, -999)) < 93.:
				continue
			_history[k] = now
			_pair = chat
			_until = now + 16.
			break
	if _pair.is_empty() or _until - now < 8.:
		return
	var j := 0 if _until - now > 12. else 1
	var who: Node3D = actors[_pair[j]]
	if (
		not who.visible
		or not actors[_pair[1 - j]].visible
		or who.position.distance_to(actors[_pair[1 - j]].position) > 4.65
	):
		return
	_speaker = _pair[j]
	_partner = _pair[1 - j]
	# También conversan cuando se desactivan los subtítulos.
	var place := who.global_position + Vector3.UP * 1.28
	if jobs[_speaker] == "sick":
		place = who.global_position + Vector3(-1.25, .16, 0)
	var eye := camera.global_position
	if (
		Settings.ambient_lines
		and eye.distance_to(place) < 5.8
		and camera.is_position_in_frustum(place)
	):
		var ray := PhysicsRayQueryParameters3D.create(eye, place, 1)
		if get_world_3d().direct_space_state.intersect_ray(ray).is_empty():
			overheard = _speaker + "  —  " + _pair[j + 2]


# Al despedirse recuperan poco a poco el tiempo perdido, sin saltos de posición.
static func delay(wait: Dictionary, minute: float) -> float:
	var held := clampf(minute - float(wait.inicio), 0., float(wait.hasta) - float(wait.inicio))
	return maxf(0., float(wait.retraso) + held - maxf(0., minute - float(wait.hasta)) * .25)

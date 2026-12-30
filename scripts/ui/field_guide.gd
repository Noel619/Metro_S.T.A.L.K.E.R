extends Control
## Inspección de los mismos modelos que salen en las expediciones.
signal closed
const Room := preload("res://scripts/ui/field_room.gd")
const Ink = preload("res://scripts/ui/ink.gd")
const INK := Color("#141c21")
const PAPER := Color("#f3e4c7")
const GOLD := Color("#e8ab67")
const RECORDS := [
	[
		"El Llamador",
		"COLECTORES   /   ANOCHECER",
		(
			"La garganta se hincha antes de la llamada. Si el mismo "
			+ "chapoteo se repite a tus espaldas, enciende la linterna."
		),
		.74,
		4.62,
		.85
	],
	[
		"El Inquilino",
		"BLOQUES   /   BAJANTES",
		(
			"Primero tiemblan los tubos. Luego asoman los dedos. "
			+ "Pisa despacio y aléjate de la rejilla cuando oigas el golpe."
		),
		1.16,
		5.95,
		.43
	],
	[
		"La Vieja",
		"JAURÍA   /   HEMBRA GUÍA",
		(
			"Lleva la oreja partida y una vieja placa al cuello. "
			+ "Si te mira de frente, busca a los demás por los flancos."
		),
		.63,
		3.38,
		.92
	],
	[
		"El Pardo",
		"JAURÍA   /   PATIOS",
		(
			"Reconocerás los bultos del lomo. Su olfato le permite "
			+ "seguirte en la nieve. Cruza el agua para cortar el rastro."
		),
		.59,
		3.2,
		1.03
	],
	[
		"El Negro",
		"JAURÍA   /   GARAJES",
		(
			"Tiene calvas en el costado y el pelo oscuro como el "
			+ "hollín. Una lata de comida puede apartarlo de tu ruta."
		),
		.57,
		3.13,
		.87
	],
	[
		"El Saqueador",
		"PATRULLA   /   REGISTRO",
		(
			"El respirador amortigua la voz, pero la radio lo delata. "
			+ "Mira dónde pisas. A veces deja un hilo de latas junto a la puerta."
		),
		.88,
		4.18,
		.38
	],
	[
		"El Vigía",
		"PATRULLA   /   COBERTURA",
		(
			"Lleva los prismáticos al pecho y cubre las salidas. "
			+ "Aunque pierdas de vista al compañero, él puede seguir ahí."
		),
		.89,
		4.18,
		-.49
	],
]
const COATS := ["vieja", "pardo", "negro"]
const DOG_ACTIONS := [
	"Morder",
	"Acechar",
	"Andar",
	"Trote",
	"Galope",
	"Olfatear",
	"Aullar",
	"Gruñir",
	"Vigilar",
	"Comer",
	"Echado"
]
const ACTIONS := [
	["Embestida", "Imitación", "Carrera"],
	["Aparición"],
	DOG_ACTIONS,
	DOG_ACTIONS,
	DOG_ACTIONS,
	["Radio", "Caminar", "Correr"],
	["Prismáticos", "Caminar", "Correr"]
]
var _choice := 0
var _motion: Label
var _arrows: Array[Button] = []
var _room: Room
var _pivot: Node3D
var _actor: Node3D
var _buttons: Array[Button] = []
var _text: Label
var _place: Label
var _count: Label
var _toggle: Button
var _index := 0
var _yaw := 0.0
var _zoom := 1.0
var _pitch := .143
var _elapsed := 0.0
var _drag := false
var _paused := false
var _action: Button
var _active := false
var _hatch: Node3D


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var back := ColorRect.new()
	back.color = INK
	add_child(back)
	back.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var container := SubViewportContainer.new()
	add_child(container)
	container.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	container.offset_left = 420
	container.stretch = true
	container.mouse_filter = MOUSE_FILTER_IGNORE
	var view := SubViewport.new()
	view.own_world_3d = true
	view.msaa_3d = Viewport.MSAA_2X
	container.add_child(view)
	view.size_changed.connect(_resize_view)
	_room = Room.new()
	view.add_child(_room)
	_pivot = Node3D.new()
	_room.add_child(_pivot)
	_hatch = _room.hatch()
	_action = _button("Ver en acción", 0, 0, 254, 61)
	_action.set_anchors_and_offsets_preset(PRESET_TOP_RIGHT)
	_action.offset_top = 26
	_action.offset_right = -42
	_action.offset_left = -296
	_action.offset_bottom = 87
	_action.pressed.connect(_act)
	_motion = _label("", 0, 0, 27, &"texto_negrita", GOLD)
	_motion.set_anchors_and_offsets_preset(PRESET_TOP_RIGHT)
	_motion.offset_left = -618
	_motion.offset_right = -374
	_motion.offset_top = 26
	_motion.offset_bottom = 87
	_motion.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_motion.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_motion.add_theme_constant_override("outline_size", 6)
	_motion.add_theme_color_override("font_outline_color", INK)
	for side in [-1, 1]:
		var arrow := _button("‹" if side < 0 else "›", 0, 0, 61, 61)
		arrow.set_anchors_and_offsets_preset(PRESET_TOP_RIGHT)
		arrow.offset_left = -679 if side < 0 else -374
		arrow.offset_right = arrow.offset_left + 61
		arrow.offset_top = 26
		arrow.offset_bottom = 87
		arrow.pressed.connect(_cycle.bind(side))
		_arrows.append(arrow)
	var shade := Ink.shade(self, true)
	shade.offset_right = -805
	# Los mandos del modelo siguen por encima de la sombra.
	move_child(shade, 2)
	_label("TUMANSK    /    ANDÉN  07", 55, 46, 24, &"maquina", GOLD)
	_label("Amenazas", 52, 78, 72, &"rotulo", PAPER)
	_rule(55, 196, 454, 2, Color("#565448"))
	for i in RECORDS.size():
		var btn := _button("   %02d      %s" % [i + 1, RECORDS[i][0]], 54, 220 + i * 69, 456, 62)
		btn.pressed.connect(select.bind(i))
		_buttons.append(btn)
	_place = _label("", 56, 747, 22, &"maquina", GOLD)
	_text = _label("", 56, 794, 28, &"texto", PAPER)
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.custom_minimum_size.x = 455
	_rule(55, 971, 454, 2, Color("#565448"))
	_button("Volver     [Esc]", 54, 991, 228, 60).pressed.connect(_leave)
	_toggle = _button("Pausar", 310, 991, 200, 60)
	_toggle.pressed.connect(_pause)
	_count = _label("", 609, 42, 24, &"maquina", PAPER)
	_count.add_theme_color_override("font_outline_color", INK)
	_count.add_theme_constant_override("outline_size", 7)
	var guide := Ink.caption(self, 34, 23)
	guide.text = "Arrastrar para girar     ·     Rueda para acercar     ·     R para centrar"
	guide.offset_left = -424
	guide.offset_right = 924
	guide.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	guide.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	select(0)


func _label(words: String, x: int, y: int, point: int, font: StringName, ink: Color) -> Label:
	var caption := UiFonts.make_label(words, font, point, ink)
	add_child(caption)
	caption.position = Vector2(x, y)
	return caption


func _rule(x: int, y: int, width: int, height: int, ink: Color) -> void:
	var bar := ColorRect.new()
	bar.position = Vector2(x, y)
	bar.size = Vector2(width, height)
	bar.color = ink
	add_child(bar)


func _button(words: String, x: int, y: int, width: int, height: int) -> Button:
	var button := Button.new()
	button.text = words
	button.position = Vector2(x, y)
	button.size = Vector2(width, height)
	button.add_theme_font_override("font", UiFonts.get_font(&"texto_negrita"))
	button.add_theme_font_size_override("font_size", 30)
	button.add_theme_color_override("font_color", PAPER)
	button.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	if width > 300:
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	Ink.button(button, &"texto_negrita", 30, PAPER)
	add_child(button)
	return button


func select(index: int) -> void:
	if _actor != null:
		_actor.free()
	_index = wrapi(index, 0, RECORDS.size())
	for i in _buttons.size():
		var mark := "›" if i == _index else " "
		_buttons[i].text = "%s   %02d      %s" % [mark, i + 1, RECORDS[i][0]]
		_buttons[i].add_theme_color_override("font_color", GOLD if i == _index else PAPER)
	_active = false
	_hatch.visible = _index == 1
	_action.text = "Ver en acción"
	_choice = [0, 0, 0, 5, 4, 0, 0][_index]
	_motion.text = ACTIONS[_index][_choice]
	for arrow in _arrows:
		arrow.visible = ACTIONS[_index].size() > 1
	_place.text = RECORDS[_index][1]
	_text.text = RECORDS[_index][2]
	_count.text = "FICHA    %02d  /  %02d" % [_index + 1, RECORDS.size()]
	if _index == 0:
		_actor = Caller.new()
	elif _index == 1:
		var tenant := Tenant.new()
		tenant.exhibition = true
		_actor = tenant
	elif _index <= 4:
		var dog := load(Dog.MODELS[COATS[_index - 2]]).instantiate() as Node3D
		dog.rotation.y = PI
		_actor = Node3D.new()
		_actor.add_child(dog)
		var player := dog.find_child("AnimationPlayer", true, false) as AnimationPlayer
		player.play("grunir" if _index == 2 else "vigilar")
	else:
		_actor = PlayerAvatar.patrol(_index == 6)
		_actor.exhibition = true
	_pivot.process_mode = PROCESS_MODE_INHERIT
	_pivot.add_child(_actor)
	_elapsed = 0
	_paused = false
	_toggle.text = "Pausar"
	_reset()


func _reset() -> void:
	_zoom = 1
	_pitch = .116
	_yaw = PI + float(RECORDS[_index][5])
	_frame()


func _resize_view() -> void:
	if is_instance_valid(_actor) and is_inside_tree():
		_frame()


func _frame() -> void:
	_pivot.rotation.y = _yaw
	var height: float = RECORDS[_index][3]
	var close := 1 - _zoom
	var center := Vector3(0, height - .092 + close * height * 1.22, 0)
	if _index == 0:
		center += _pivot.basis * Vector3(0, -.32 * close, -.12 - .95 * close)
	elif _index == 1:
		center += _pivot.basis * Vector3(0, .15 * close, -.59 * close)
	elif _index <= 4 and _index >= 2:
		center += _pivot.basis * Vector3(0, -.12 * close, -.68 * close)
	var distance: float = RECORDS[_index][4] * _zoom
	var view_size := _room.get_viewport().get_visible_rect().size
	distance *= maxf(1.0, 1.13 * view_size.y / maxf(view_size.x, 1.0))
	_room.camera.position = center + Vector3(0, sin(_pitch), cos(_pitch)) * distance
	_room.camera.look_at(center)


func _cycle(direction: int) -> void:
	_choice = wrapi(_choice + direction, 0, ACTIONS[_index].size())
	_motion.text = ACTIONS[_index][_choice]
	_active = false
	_act()


func _act() -> void:
	if _paused:
		_pause()
	_active = not _active
	_action.text = "En reposo" if _active else "Ver en acción"
	_elapsed = 0
	if _actor is Caller:
		_actor.moving = _active and _choice == 2
		_actor.relax()
		if _active and _choice == 0:
			_actor.lunge()
		elif _active and _choice == 1:
			_actor.imitate()
	elif _actor is Tenant:
		_actor.emerge_demo(_active)
	elif _actor is PlayerAvatar:
		_actor.speed = [0., 1.27, 3.3][_choice] if _active else 0.
		if _active and _choice == 0:
			_actor.signal_patrol()
		else:
			_actor.end_signal()
	else:
		var player := _actor.find_child("AnimationPlayer", true, false) as AnimationPlayer
		var rest := "grunir" if _index == 2 else "vigilar"
		var clip := _motion.text.to_lower().replace("ñ", "n") if _active else rest
		player.play(clip, .08 if clip == "morder" else .19)


func _pause() -> void:
	_paused = not _paused
	_pivot.process_mode = PROCESS_MODE_DISABLED if _paused else PROCESS_MODE_INHERIT
	_toggle.text = "Reanudar" if _paused else "Pausar"


func _leave() -> void:
	closed.emit()
	queue_free()


func _process(delta: float) -> void:
	if _paused:
		return
	if not _active:
		return
	_elapsed += delta
	if _actor is Caller and _choice != 2 and _elapsed > 2.75:
		if _choice == 0:
			_actor.lunge()
		else:
			_actor.imitate()
		_elapsed = 0
	elif _actor is PlayerAvatar and _choice == 0 and _elapsed > 4.6:
		_actor.signal_patrol()
		_elapsed = 0
	elif _index in [2, 3, 4] and _choice in [0, 6]:
		var player := _actor.find_child("AnimationPlayer", true, false) as AnimationPlayer
		var clip := _motion.text.to_lower()
		var duration := player.get_animation(clip).length
		if _elapsed > duration + .86:
			player.play(clip, .08)
			_elapsed = 0
		elif _elapsed > duration - .14 and player.assigned_animation == clip:
			player.play("vigilar", .24)


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed:
		match event.keycode:
			KEY_ESCAPE:
				_leave()
			KEY_A, KEY_LEFT:
				select(_index - 1)
			KEY_D, KEY_RIGHT:
				select(_index + 1)
			KEY_UP:
				_cycle(-1)
			KEY_DOWN:
				_cycle(1)
			KEY_R:
				_reset()
			KEY_SPACE:
				_pause()
			KEY_F:
				_act()
			KEY_Q:
				_yaw -= .125
			KEY_E:
				_yaw += .125
			KEY_EQUAL, KEY_KP_ADD:
				_zoom = clampf(_zoom - .08, .32, 1.25)
			KEY_MINUS, KEY_KP_SUBTRACT:
				_zoom = clampf(_zoom + .08, .32, 1.25)
			_:
				return
		_frame()
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			_drag = event.pressed and event.position.x > 564
		elif event.position.x > 564:
			if event.button_index == MOUSE_BUTTON_WHEEL_UP:
				_zoom = maxf(.32, _zoom * .90)
			elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
				_zoom = minf(1.25, _zoom / .90)
			_frame()
	elif event is InputEventMouseMotion and _drag:
		_yaw += event.relative.x * .006
		_pitch = clampf(_pitch + event.relative.y * .004, .015, .86)
		_frame()

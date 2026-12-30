class_name FrontDesk
extends CanvasLayer
## Portada. En partida, F2 abre el mismo dial de ajustes.
const IVORY := Color("#f3e5c8")
const OCHRE := Color("#e7af70")
const Ink = preload("res://scripts/ui/ink.gd")
static var inspecting := false
static var _lost := false
var _box: VBoxContainer
var _in_game := false
var _deed: LineEdit
var _address: LineEdit
var _start := false
var _root: Control
var _backdrop: TextureRect
var _tune: AudioStreamPlayer
var _label: Label
var _binding := ""
var _guide: Control


static func connection_lost(tree: SceneTree) -> void:
	_lost = true
	if CloseUp.is_open():
		CloseUp.active.close()
	Sortie.carried.clear()
	Sortie.arrived()
	tree.change_scene_to_file.call_deferred("res://scenes/portada.tscn")


func _ready() -> void:
	layer = 44
	_in_game = get_parent() is SurfaceLevel or get_parent() is DepotLevel
	if not _in_game and not _lost and (DisplayServer.get_name() == "headless" or _quick()):
		_open.call_deferred(Sortie.DEPOT_SCENE)
		return
	_root = Control.new()
	add_child(_root)
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if not _in_game:
		_backdrop = TextureRect.new()
		_backdrop.texture = preload("res://assets/ui/estacion_invierno.jpg")
		_backdrop.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_backdrop.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		_root.add_child(_backdrop)
		_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_backdrop.offset_left = -36
		_backdrop.offset_right = 216
		var t := create_tween().set_loops()
		t.tween_property(_backdrop, "offset_left", -146.0, 45).set_trans(Tween.TRANS_SINE)
		t.tween_property(_backdrop, "offset_left", -36.0, 45).set_trans(Tween.TRANS_SINE)
		_sound("aire", "Ambiente", -23)
		_tune = _sound("tema", "Musica", -18)
	var shade := Ink.shade(_root, true)
	shade.offset_right = 170 if _in_game else -125
	var stack := VBoxContainer.new()
	stack.position = Vector2(126, 61 if _in_game else 70)
	stack.size = Vector2(566, 921)
	stack.add_theme_constant_override("separation", 11)
	_root.add_child(stack)
	var sign := UiFonts.make_label("Т У М А Н С К      /      0 7", &"maquina", 23, OCHRE)
	stack.add_child(sign)
	var title := UiFonts.make_label(
		"TUMANSK" if not _in_game else "RADIO", &"rotulo", 108 if not _in_game else 69, IVORY
	)
	stack.add_child(title)
	_label = UiFonts.make_label("", &"maquina", 23, OCHRE)
	stack.add_child(_label)
	_box = VBoxContainer.new()
	_box.add_theme_constant_override("separation", 8)
	stack.add_child(_box)
	if _in_game:
		get_parent().add_child.call_deferred(preload("res://scripts/ui/field_meter.gd").new())
		hide()
	else:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		_main()
		if _lost:
			_label.text = "SIN CONEXIÓN AL ANFITRIÓN"
			_lost = false


func _quick() -> bool:
	for arg: String in OS.get_cmdline_user_args():
		if arg in ["--nueva", "--host", "--chica", "--sin-ayuda"] or arg.begins_with("--join="):
			return true
	return false


func _sound(id: String, bus: String, db: float) -> AudioStreamPlayer:
	var audio := AudioStreamPlayer.new()
	audio.stream = load("res://assets/audio/" + id + ".ogg")
	audio.bus = bus
	audio.volume_db = db
	add_child(audio)
	audio.play()
	return audio


func _input(event: InputEvent) -> void:
	if is_instance_valid(_guide):
		return
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo or _start or _box == null:
		return
	if not _binding.is_empty():
		var chosen := _binding
		_binding = ""
		if key.keycode == KEY_ESCAPE:
			_keys()
		elif Settings.rebind(chosen, key.physical_keycode):
			Settings.save_settings()
			_keys()
		else:
			_keys()
			_label.text = "TECLA RESERVADA"
		get_viewport().set_input_as_handled()
		return
	if _in_game and key.keycode == KEY_F2:
		if visible:
			_close()
		elif (
			not inspecting
			and not CloseUp.is_open()
			and not NotebookView.is_open()
			and not LockpickView.is_open()
		):
			inspecting = true
			show()
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
			_options()
		get_viewport().set_input_as_handled()
	elif key.keycode == KEY_ESCAPE and visible:
		_close()
		get_viewport().set_input_as_handled()


func _exit_tree() -> void:
	inspecting = false


func _unhandled_input(_event: InputEvent) -> void:
	if visible and _in_game:
		get_viewport().set_input_as_handled()


func _close() -> void:
	inspecting = false
	if _in_game:
		hide()
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	else:
		_main()


func _clear(heading: String) -> void:
	_label.text = heading
	for child in _box.get_children():
		_box.remove_child(child)
		child.queue_free()


func _main() -> void:
	_clear("S I E T E    N O M B R E S")
	_gap()
	if SaveSystem.has_save():
		_button("Continuar", _continue)
	_button("Firmar la escritura", _new)
	_button("Unirse por red", _join)
	_button("Amenazas en 3D", _field_guide)
	_button("Radio y ajustes", _options)
	_button("Salir", func() -> void: get_tree().quit())
	_gap()
	_words("Tu padre subió una última vez.\nEn su lugar volvió la llave del depósito.", 26)
	_words("F1    Controles durante la partida", 21)


func _field_guide() -> void:
	_guide = preload("res://scripts/ui/field_guide.gd").new()
	_root.hide()
	add_child(_guide)
	_guide.closed.connect(_root.show)


func _new() -> void:
	_clear("ESCRITURA DE LA CONSIGNA")
	_words(
		(
			"Recibo el local con lo que contiene. La tasa es de 20 ₽ por "
			+ "día. Dormir guarda la partida. Si muere el grupo, se pierde "
			+ "todo."
		),
		27
	)
	if SaveSystem.has_save():
		_words("Al firmar sustituirás tu partida anterior.", 25)
	_deed = _field("Tu firma")
	_button("Firmar como hija", _sign.bind("chica"))
	_button("Firmar como hijo", _sign.bind("chico"))
	_button("Volver", _main)
	_deed.grab_focus()


func _sign(variant: String) -> void:
	if _deed.text.strip_edges().is_empty():
		_deed.placeholder_text = "Escribe tu nombre para firmar"
		_deed.grab_focus()
		return
	SaveSystem.delete_save()
	GameState.reset_for_new_game(_deed.text, variant)
	_open(Sortie.DEPOT_SCENE)


func _continue() -> void:
	if SaveSystem.load_game() != OK:
		_label.text = "No se pudo abrir el guardado"
		return
	if GameState.flags.has("reanudar"):
		Sortie.arriving = Sortie.UP
		Sortie.local_variant = GameState.protagonist
		_open(Sortie.SURFACE_SCENE)
	else:
		_open(Sortie.DEPOT_SCENE)


func _join() -> void:
	_clear("RED LOCAL   /   UDP   24680")
	_words("El anfitrión abre su depósito con F9. Escribe la dirección IP de su equipo.")
	_address = _field("127.0.0.1")
	_button("Entrar al depósito", _connect_game)
	_button("Volver", _main)
	_address.grab_focus()


func _connect_game() -> void:
	var ip := _address.text.strip_edges()
	if ip == "":
		ip = "127.0.0.1"
	if not ip.is_valid_ip_address():
		_label.text = "Comprueba la dirección IP"
		return
	DepotLevel.join_from_menu = ip
	_open(Sortie.DEPOT_SCENE)


func _open(scene: String) -> void:
	if _start:
		return
	_start = true
	if _box != null:
		_clear("ABRIENDO LA ESTACIÓN…")
		await get_tree().process_frame
		await get_tree().process_frame
	get_tree().change_scene_to_file(scene)


func _options() -> void:
	_clear("RADIO   /   AJUSTES")
	for item: Array in [
		["Master", "Volumen general"],
		["Musica", "Música"],
		["Ambiente", "Ambiente"],
		["Efectos", "Efectos"],
		["render_scale", "Escala 3D"],
		["mouse_sensitivity", "Ratón"]
	]:
		_dial(item[0], item[1])
	for item: Array in [
		["fullscreen", "Pantalla completa"],
		["vsync", "Sincronización vertical"],
		["invert_y", "Invertir eje vertical"]
	]:
		var key: String = item[0]
		var check := CheckButton.new()
		_style(check, 24)
		check.text = item[1]
		check.button_pressed = Settings.get(key)
		check.toggled.connect(_check.bind(key))
		_box.add_child(check)
	_button("Lectura y gráficos", _accessibility)
	_button("Volver", _close)
	if _in_game:
		_button("Guardar y salir" if multiplayer.is_server() else "Salir de la partida", _quit)


func _accessibility() -> void:
	_clear("LECTURA Y GRÁFICOS")
	_button("Cambiar teclas", _keys)
	_dial("paper_scale", "Tamaño del papel")
	for item: Array in [
		["reduce_line_boil", "Suavizar el trazo"],
		["steady_view", "Cámara y linterna estables"],
		["sound_ripples", "Ondas de sonido"],
		["clean_text", "Letra de imprenta en los papeles"],
		["interaction_cues", "Indicaciones al acercarse"],
		["ambient_lines", "Conversaciones cercanas y radio"],
		["captions", "Subtítulos de sonidos y su dirección"]
	]:
		var check := CheckButton.new()
		_style(check, 24)
		check.text = item[1]
		check.button_pressed = Settings.get(item[0])
		check.toggled.connect(_check.bind(item[0]))
		_box.add_child(check)
	_words("Reconstrucción de imagen", 24)
	for mode: String in ["nativo", "fsr", "fsr2"]:
		var mark := "   ✓" if Settings.scaling_mode == mode else ""
		_button(mode.to_upper() + mark, _scaling.bind(mode))
	_button("Volver", _options)


func _keys() -> void:
	_clear("TECLAS   /   ASIGNAR")
	var names := [
		"Avanzar",
		"Retroceder",
		"Izquierda",
		"Derecha",
		"Asomarse izq.",
		"Asomarse der.",
		"Correr",
		"Saltar",
		"Agacharse",
		"Linterna",
		"Interactuar",
		"Reloj"
	]
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 10)
	_box.add_child(grid)
	for i in Settings.bindings.size():
		var action: String = Settings.bindings.keys()[i]
		var button := Button.new()
		Ink.button(button, &"texto", 24)
		button.text = names[i] + " · " + OS.get_keycode_string(Settings.bindings[action])
		button.custom_minimum_size = Vector2(258, 58)
		button.pressed.connect(_capture.bind(action))
		grid.add_child(button)
	_words(
		"Una tecla ocupada intercambia acciones. Los rótulos impresos conservan la tecla original.",
		23
	)
	_button("Restablecer teclas", _defaults)
	_button("Volver", _accessibility)


func _capture(action: String) -> void:
	_binding = action
	_clear("PULSA UNA TECLA")
	_words("Esc para cancelar")


func _defaults() -> void:
	for action: String in Settings.original_keys:
		Settings.rebind(action, Settings.original_keys[action])
	Settings.save_settings()
	_keys()


func _scaling(mode: String) -> void:
	Settings.scaling_mode = mode
	Settings.apply()
	Settings.save_settings()
	_accessibility()


func _quit() -> void:
	if multiplayer.is_server():
		var level := get_parent()
		var p: Player = level.local_player()
		if p == null or p.condition.dead or not GameState.clock_running:
			_label.text = "Espera a poder moverte"
			return
		if level is SurfaceLevel:
			GameState.flags["reanudar"] = {
				"pos": [p.position.x, p.position.y, p.position.z],
				"yaw": p.rotation.y,
				"pitch": p.head_pitch,
				"room": level.interiors.inside.get(p.peer_id, ""),
				"condition": p.condition.save_state(),
				"armed": level.has_opened(),
				"hatch": level.hatch.is_open()
			}
		if SaveSystem.save_game() != OK:
			GameState.flags.erase("reanudar")
			_label.text = "No se pudo guardar"
			return
	get_tree().quit()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and _in_game and get_parent() is SurfaceLevel:
		_quit()


func _dial(key: String, title: String) -> void:
	var row := HBoxContainer.new()
	_box.add_child(row)
	var desc := UiFonts.make_label(title, &"texto", 25, IVORY)
	desc.custom_minimum_size.x = 231
	row.add_child(desc)
	var slider := HSlider.new()
	slider.custom_minimum_size.x = 270
	slider.max_value = 1
	slider.min_value = .5 if key == "render_scale" else .05 if key == "mouse_sensitivity" else 0.0
	slider.step = .05
	if key == "paper_scale":
		slider.min_value = .82
		slider.max_value = 1.1
		slider.step = .02
	for mode in ["slider", "grabber_area", "grabber_area_highlight"]:
		var gauge := StyleBoxFlat.new()
		gauge.bg_color = Color("#76695c") if mode == "slider" else OCHRE
		gauge.set_content_margin_all(2)
		slider.add_theme_stylebox_override(mode, gauge)
	slider.value = Settings.volumes[key] if Settings.volumes.has(key) else Settings.get(key)
	row.add_child(slider)
	slider.value_changed.connect(_adjust.bind(key))


func _adjust(value: float, key: String) -> void:
	if Settings.volumes.has(key):
		Settings.volumes[key] = value
	else:
		Settings.set(key, value)
	Settings.apply()
	Settings.save_settings()


func _check(value: bool, key: String) -> void:
	Settings.set(key, value)
	if key == "fullscreen" and not value:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	Settings.apply()
	Settings.save_settings()


func _field(hint: String) -> LineEdit:
	var field := LineEdit.new()
	field.placeholder_text = hint
	field.max_length = 48
	_style(field, 34)
	for state in ["normal", "focus"]:
		var paper := StyleBoxFlat.new()
		paper.bg_color = Color.TRANSPARENT
		paper.border_color = OCHRE
		paper.border_width_bottom = 2
		field.add_theme_stylebox_override(state, paper)
	field.add_theme_color_override("font_placeholder_color", Color("#cdbca2"))
	field.add_theme_color_override("caret_color", OCHRE)
	field.custom_minimum_size.y = 70
	_box.add_child(field)
	return field


func _words(message: String, font_size: int = 30) -> void:
	var words := UiFonts.make_label(message, &"texto", font_size, IVORY)
	words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.custom_minimum_size.x = 526
	_box.add_child(words)


func _gap() -> void:
	var gap := Control.new()
	gap.custom_minimum_size.y = 25
	_box.add_child(gap)


func _style(node: Control, size: int) -> void:
	node.add_theme_font_override("font", UiFonts.get_font(&"texto_negrita"))
	node.add_theme_font_size_override("font_size", size)
	node.add_theme_color_override("font_color", IVORY)


func _button(words: String, callback: Callable) -> void:
	var button := Button.new()
	button.text = words
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.custom_minimum_size.y = 49
	Ink.button(button, &"rotulo_fino", 32, IVORY)
	button.mouse_entered.connect(func() -> void: button.grab_focus())
	button.focus_entered.connect(func() -> void: button.text = "›  " + words)
	button.focus_exited.connect(func() -> void: button.text = words)
	button.pressed.connect(callback)
	_box.add_child(button)

class_name FieldHelp
extends CanvasLayer
## Sólo al solicitarla. Las teclas se leen de la configuración del jugador.
const Ink = preload("res://scripts/ui/ink.gd")
static var active: FieldHelp
var _surface := false


static func is_open() -> bool:
	return is_instance_valid(active) and active.visible


func _exit_tree() -> void:
	if active == self:
		active = null


func setup(surface: bool) -> void:
	name = "Ayuda"
	layer = 19
	_surface = surface
	hide()
	active = self


func _process(_delta: float) -> void:
	if (
		visible
		and (
			FrontDesk.inspecting
			or Input.mouse_mode != Input.MOUSE_MODE_CAPTURED
			or CloseUp.is_open()
			or NotebookView.is_open()
			or LockpickView.is_open()
		)
	):
		hide()


func _input(event: InputEvent) -> void:
	if visible and event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		hide()
		get_viewport().set_input_as_handled()


func toggle() -> void:
	if visible:
		hide()
		return
	if (
		FrontDesk.inspecting
		or CloseUp.is_open()
		or NotebookView.is_open()
		or LockpickView.is_open()
	):
		return
	for old in get_children():
		remove_child(old)
		old.queue_free()
	show()
	var shade := Ink.shade(self, true)
	shade.offset_right = 450
	_line("SUPERFICIE" if _surface else "EN LA ESTACIÓN", 114, 88, 49, Ink.MILK, &"rotulo")
	var rows := [
		["move_forward move_left move_back move_right", "Caminar"],
		["interact", "Usar, coger o soltar"],
		["Izquierdo", "Trabajar con la mano o la herramienta"],
		["Derecho", "Examinar de cerca"],
		["Rueda", "Ajustar billetes y precios"],
		["I    1  2  3", "Mochila y cinturón. Arrastra y gira con el derecho"],
		["Tab", "Dibujar en el cuaderno"],
		["J    P", "Recados y archivo"],
		[
			"watch flashlight",
			"Reloj (F filtro, D dosis) y linterna" if _surface else "Reloj y linterna"
		]
	]
	if _surface:
		rows.append_array(
			[
				["sprint crouch jump", "Correr, agacharse y saltar"],
				["lean_left lean_right", "Asomarse"],
				["M    G", "Máscara y pastillas"],
				["V    H", "Escuchar u ocultar provisiones"],
				["Volante", "Trazar círculos con el botón izquierdo"],
				["Regreso", "Cerrar la compuerta con todos dentro"]
			]
		)
	else:
		rows.append_array(
			[
				["H", "Hablar con quien tienes delante"],
				["F7", "Libreta del andén"],
				["B", "Reformas y tablero"],
				["F6", "Primer turno"],
				["F9    F10", "Abrir partida y unirse en red"]
			]
		)
	rows.append(["F2", "Radio, ajustes y guardado"])
	for i in rows.size():
		var key: String = rows[i][0]
		var labels := PackedStringArray()
		for term in key.split(" ", false):
			if Settings.bindings.has(term):
				labels.append(OS.get_keycode_string(Settings.bindings[term]))
		if not labels.is_empty():
			key = "  ".join(labels)
		_line(key, 114, 191 + i * 49, 26, Ink.BRASS, &"maquina")
		_line(rows[i][1], 413, 187 + i * 49, 29, Ink.MILK, &"texto")
	_line("F1   ·   Volver", 114, 995, 25, Ink.BRASS, &"texto")


func _line(words: String, x: int, y: int, points: int, tint: Color, font: StringName) -> void:
	var line := UiFonts.make_label(words, font, points, tint)
	Ink.text(line, font, points, tint)
	line.position = Vector2(x, y)
	add_child(line)

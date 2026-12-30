class_name Improvements
extends CanvasLayer
## Libro de reformas y copias de campo compartidas por la consigna.
const CATALOG := [
	["Cepillo de banco", "Descontamina un 50 % más rápido.", 45],
	["Revestimiento de plomo", "Reduce a la mitad la exposición al limpiar.", 80],
	["Toldo de ventas", "Los clientes esperan veinte segundos más.", 55],
	["Timbre del andén", "Reduce en un tercio la espera entre visitas.", 90],
	["Vitrina", "Sube el precio de compra de piezas raras un 12 %.", 125],
	["Carro de carga", "Reduce el peso efectivo un 20 % en la consigna.", 70],
	["Despensa", "Cada ración alimenta un 25 % más.", 135],
	["Aislamiento", "La tasa diaria baja en 5 ₽.", 55],
	["Catres limpios", "Dormir rebaja la dosis personal en 12 puntos.", 140],
	["Botiquín de pared", "Una venda al empezar cada día.", 165],
	["Acuerdo de suministros", "Un filtro cada dos días.", 205],
	["Lámpara de lectura", "Ilumina la pared del archivo.", 45],
	["Luces de servicio", "Nueva luz junto a la pila.", 55],
	["Alfombra del andén", "Una alfombra junto al banco.", 35],
	["Recuerdo familiar", "Un retrato y velas junto al cuaderno.", 35]
]
const Ink = preload("res://scripts/ui/ink.gd")
const PAPER = preload("res://assets/textures/papel.png")
const INK := Color("#31363c")
var _book: Control
var _pages: Control
var _level: DepotLevel
var _visible_upgrades: Dictionary = {}
var _row: int = 0
var _preview := false
var _pins: String = ""


static func owns(i: int) -> bool:
	return GameState.flags.has("mejora_" + str(i))


func _ready() -> void:
	layer = 28
	_level = get_parent() as DepotLevel
	name = "Reformas"
	_book = Control.new()
	add_child(_book)
	_book.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_book.offset_left = -748
	_book.offset_top = -468
	_book.offset_right = 748
	_book.offset_bottom = 468
	_book.pivot_offset = Vector2(748, 468)
	_book.draw.connect(_paper)
	_pages = Control.new()
	_book.add_child(_pages)
	EventBus.day_started.connect(_morning)
	GameState.changed.connect(_refresh)
	hide()


func _input(event: InputEvent) -> void:
	var k := event as InputEventKey
	if FrontDesk.inspecting and not visible:
		return
	if k == null or not k.pressed or k.echo or NotebookView.is_open() or CloseUp.is_open():
		return
	if k.keycode == KEY_B and (visible or Input.mouse_mode == Input.MOUSE_MODE_CAPTURED):
		if visible:
			_close()
		else:
			Soundscape.page(get_tree())
			FrontDesk.inspecting = true
			show()
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
			_redraw()
	elif visible:
		match k.keycode:
			KEY_ESCAPE:
				_close()
			KEY_LEFT, KEY_RIGHT, KEY_TAB:
				_tab(not _preview)
			KEY_UP, KEY_DOWN:
				_row = posmod(_row + (1 if k.keycode == KEY_DOWN else -1), CATALOG.size())
				_redraw()
			KEY_ENTER:
				if not _preview:
					_buy(_row)
	else:
		return
	get_viewport().set_input_as_handled()


func _exit_tree() -> void:
	if visible:
		FrontDesk.inspecting = false


func _close() -> void:
	FrontDesk.inspecting = false
	hide()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _buy(i: int) -> void:
	if not multiplayer.is_server() or owns(i) or not GameState.try_spend(CATALOG[i][2]):
		return
	GameState.flags["mejora_" + str(i)] = true
	GameState.record("reforma", CATALOG[i][0], -int(CATALOG[i][2]))
	GameState.push()
	Soundscape.page(get_tree())
	_redraw()


func _morning(day: int) -> void:
	if not multiplayer.is_server():
		return
	for i in [9, 10]:
		if owns(i) and (i == 9 or day % 2 == 0):
			var pos := DepotRoom.PLANNING_CENTER + Vector3(.32, .94, .1 + (i - 9) * .12)
			_level.items.spawn_item(&"vendas" if i == 9 else &"filtro", Transform3D(Basis(), pos))


func _refresh() -> void:
	if not is_node_ready():
		return
	for i in _visible_upgrades.keys():
		if not owns(i):
			_visible_upgrades[i].queue_free()
			_visible_upgrades.erase(i)
	for i in range(11, 15):
		if not owns(i) or _visible_upgrades.has(i):
			continue
		var node := Node3D.new()
		add_child(node)
		_visible_upgrades[i] = node
		if i <= 12:
			var light := OmniLight3D.new()
			light.position = Vector3(2.28, 2.3, -2.89) if i == 11 else Vector3(3.6, 2.1, 1.85)
			light.light_color = Color("#ffd19d") if i == 11 else Color("#c3e2ed")
			light.light_energy = 1.6
			light.omni_range = 3.4
			node.add_child(light)
		elif i == 13:
			Interiors._prop(node, "alfombra", Vector3(2.6, .01, -.3), 1.57)
		else:
			Interiors._prop(node, "marco_foto", Vector3(2.99, .80, -3.38))
			Interiors._prop(node, "velas", Vector3(2.86, .8, -3.37))
	if visible and not _preview:
		_redraw()


func _paper() -> void:
	_book.draw_rect(Rect2(6, 19, 1502, 932), Color("#0a07077a"))
	_book.draw_rect(Rect2(0, 0, 1496, 936), Color("#462f24"))
	for i in 2:
		var x := 17 + i * 732
		_book.draw_rect(Rect2(x, 20, 729, 905), Color("#ab9170"))
		_book.draw_texture_rect(PAPER, Rect2(x, 13, 730, 902), false, Color("#f7eacc"))
		_book.draw_line(Vector2(x + 27, 82), Vector2(x + 700, 82), Ink.SEAL, 2., true)
		if not _preview:
			for k in 9:
				_book.draw_line(
					Vector2(x + 31, 166 + k * 83),
					Vector2(x + 696, 166 + k * 83),
					Color("#364e6459"),
					1.7,
					true
				)
			_book.draw_line(
				Vector2(x + 59, 160), Vector2(x + 60, 843), Color("#933e3248"), 2., true
			)
	for n in 24:
		_book.draw_rect(Rect2(746 - n * 2, 13, 4 + n * 4, 902), Color("#44240d09"))
	for j in 13:
		var y := 52 + j * 69
		for x in [726, 770]:
			_book.draw_circle(Vector2(x, y), 6, INK)
		_book.draw_line(Vector2(726, y), Vector2(770, y), Color("#655046"), 7., true)
		_book.draw_line(Vector2(728, y - 2), Vector2(768, y - 2), Color("#efd8b4"), 2., true)
	if not _preview:
		var start := Vector2(54 + 732 * (_row / 8), 199 + 83 * (_row % 8))
		_book.draw_polyline(
			PackedVector2Array(
				[start + Vector2(-7, -9), start + Vector2(10, 0), start + Vector2(-7, 10)]
			),
			Ink.SEAL,
			4.,
			true
		)


func _redraw() -> void:
	_book.scale = Vector2.ONE * Settings.paper_scale
	_book.rotation = 0. if Settings.steady_view else -.008
	_book.queue_redraw()
	for child in _pages.get_children():
		_pages.remove_child(child)
		child.queue_free()
	_caption("ТУМАНСК   /   CONSIGNA", Vector2(56, 38), 22, &"maquina")
	_button("REFORMAS", Vector2(512, 25), Vector2(194, 53), _tab.bind(false), not _preview)
	_button("HILO Y PÁGINAS", Vector2(807, 25), Vector2(263, 53), _tab.bind(true), _preview)
	_button("Cerrar   [B]", Vector2(1210, 25), Vector2(202, 53), _close)
	if _preview:
		_pinboard()
		return
	_caption("Fondo común    ·    %d ₽" % GameState.rubles, Vector2(56, 86), 40, &"rotulo")
	_caption("Órdenes de taller", Vector2(800, 86), 40, &"rotulo")
	for i in CATALOG.size():
		var pos := Vector2(89 + (i / 8) * 732, 175 + (i % 8) * 83)
		var order: Array = CATALOG[i]
		_button(order[0], pos, Vector2(610, 43), _buy.bind(i), i == _row)
		var price := "HECHO" if owns(i) else "%d ₽" % order[2]
		_caption(price, pos + Vector2(494, 7), 25, &"maquina", Ink.SEAL if owns(i) else INK)
		_caption(order[1], pos + Vector2(0, 42), 23, &"texto")
	_caption("↑ ↓  Elegir     Intro  Encargar     Tab  Tablero", Vector2(64, 860), 21, &"maquina")
	if not multiplayer.is_server():
		_caption("Solo el anfitrión gestiona el fondo.", Vector2(807, 860), 22, &"maquina")


func _tab(on: bool) -> void:
	Soundscape.page(get_tree())
	_preview = on
	_redraw()


func _caption(words: String, at: Vector2, size: int, font: StringName, color := INK) -> void:
	var text := UiFonts.make_label(words, font, size, color)
	text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text.position = at
	_pages.add_child(text)


func _button(
	words: String, at: Vector2, dims: Vector2, callback: Callable, selected := false
) -> void:
	var btn := Button.new()
	btn.position = at
	btn.size = dims
	btn.text = words
	Ink.button(btn, &"texto_negrita", 28, Ink.SEAL if selected else INK, true)
	btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	btn.focus_mode = Control.FOCUS_NONE
	btn.pressed.connect(callback)
	_pages.add_child(btn)


func _pinboard() -> void:
	var pins: Array = GameState.flags.get("hilo", [])
	_caption(
		"Apunta a una página de tu cuaderno y pulsa B.",
		Vector2(60, 94),
		27,
		&"texto" if Settings.clean_text else &"manuscrita"
	)
	var last := Vector2.ZERO
	for i in pins.size():
		var pin: Dictionary = pins[i]
		var offset := Vector2(52 + i * 353, 182 + sin(i * 4.2) * 14)
		var page := NotebookPage.new()
		page.page = pin.data
		page.number = pin.number
		page.position = offset
		page.scale = Vector2.ONE * .56
		page.rotation = deg_to_rad(2.3 * cos(i * 4))
		_pages.add_child(page)
		var now := offset + Vector2(150, 7)
		if i > 0:
			var thread := Line2D.new()
			thread.width = 4
			thread.default_color = Color("#8f2e26")
			thread.points = PackedVector2Array([last, last.lerp(now, .5) + Vector2(0, 17), now])
			_pages.add_child(thread)
		last = now
		_button(
			"Descolgar  ·  " + str(i + 1),
			offset + Vector2(0, 480),
			Vector2(300, 47),
			_remove.bind(i)
		)
	_caption(
		"Últimas cuatro hojas del grupo   /   El hilo rojo marca el orden de la ruta.",
		Vector2(60, 804),
		24,
		&"maquina"
	)


func _remove(i: int) -> void:
	pin.rpc_id(1, i, true)


@rpc("any_peer", "call_local", "reliable")
func pin(index: int, remove: bool = false) -> void:
	if not multiplayer.is_server():
		return
	var sender := multiplayer.get_remote_sender_id()
	var player := Player.find(get_tree(), 1 if sender == 0 else sender)
	if player == null or index < 0 or index >= Notebook.PAGES:
		return
	var pins: Array = GameState.flags.get("hilo", []).duplicate(true)
	if remove:
		if pins.size() <= index:
			return
		pins.remove_at(index)
	else:
		pins.append(
			{
				"data": GameState.notebook(player.slot).pages[index],
				"number": index,
				"slot": player.slot
			}
		)
		if pins.size() > 4:
			pins.pop_front()
	GameState.flags["hilo"] = pins
	GameState.push()
	if visible:
		_redraw()

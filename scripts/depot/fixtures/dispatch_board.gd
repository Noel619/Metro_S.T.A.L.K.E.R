class_name DispatchBoard
extends Node3D
## Tres fichas clavadas junto a la mesa. F acerca la que se mira. J consulta las
## copias que llevas contigo. Sin indicadores de posición ni rutas automáticas.

const INK: String = "#26333C"
const BLUE: String = "#364F62"
const RED: String = "#98392F"
const POSITIONS: Array[Vector2] = [Vector2(0.04, 0.265), Vector2(-0.36, 0.68), Vector2(0.36, 0.68)]
const ANGLES: Array[float] = [-2.6, 2.5, -1.7]

var _cards: Array[PaperCard] = []


func _ready() -> void:
	for index: int in Dispatches.ORDERS.size():
		var card: PaperCard = PaperCard.create(sheet(index))
		var pos: Vector2 = POSITIONS[index]
		card.position = Vector3(pos.x, pos.y, 0.045 + index * 0.002)
		card.rotation_degrees.z = ANGLES[index]
		add_child(card)
		_cards.append(card)
		_pin(card, index)
	GameState.changed.connect(_refresh)
	var reminder: PaperCard = PaperCard.create(reminder_sheet())
	reminder.position = Vector3(-0.505, 0.255, 0.04)
	reminder.rotation_degrees.z = 5.0
	add_child(reminder)
	_pin(reminder, Dispatches.ORDERS.size())


func _pin(card: PaperCard, index: int) -> void:
	var area: Area3D = Area3D.new()
	area.collision_layer = Fixture.REACH_LAYER
	area.collision_mask = 0
	area.monitoring = false
	var holder: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(card.size.x, card.size.y, 0.02)
	holder.shape = box
	area.add_child(holder)
	card.add_child(area)
	var action: Interactable = Interactable.new()
	action.verb = &"mirar"
	area.add_child(action)
	action.interacted.connect(func(_player: Node) -> void: read(get_tree(), index))


static func reminder_sheet() -> Dictionary:
	var paper: Dictionary = PaperCard.note(
		[
			"*Antes de subir",
			"Guarda el equipo",
			"en la mochila (I).",
			"Reja del pasillo",
			"de 7 a 20 h.",
			"Vuelve a la esclusa",
			"y cierra detrás.",
			"— Papá"
		],
		0.26,
		"recado_nota"
	)
	for label: Dictionary in paper.rotulos:
		label.x = 55
		label.y *= 2
		label.size *= 2
		label.color = BLUE
	paper["recado"] = true
	return paper


func _refresh() -> void:
	for index: int in _cards.size():
		if _cards[index].data["paid"] != Dispatches.paid(Dispatches.ORDERS[index]):
			_cards[index].show_data(sheet(index))


static func read(tree: SceneTree, first: int = -1) -> void:
	var papers: Array[Dictionary] = []
	for index: int in Dispatches.ORDERS.size():
		if first < 0 and not Dispatches.paid(Dispatches.ORDERS[index]):
			first = index
		papers.append(sheet(index))
	papers.append(reminder_sheet())
	var view: CloseUp = CloseUp.open(tree, papers, maxi(0, first))
	# La vista vive en la raíz. No debe sobrevivir al cambio de nivel.
	var player: Player = Player.find(tree, tree.root.multiplayer.get_unique_id())
	if player != null:
		player.tree_exiting.connect(view.close, CONNECT_ONE_SHOT)


static func sheet(index: int) -> Dictionary:
	var order: Dictionary = Dispatches.ORDERS[index]
	var paid: bool = Dispatches.paid(order)
	var customer: CustomerData = CustomerData.by_id(order.client)
	var item: ItemData = ItemState.load_data(order.item)
	var labels: Array[Dictionary] = [
		_label("TUMANSK   /   CONSIGNA", 115, 35, 35, "rotulo", BLUE),
		_label("RECADO   Nº  0%d" % (index + 1), 958, 48, 29, "maquina", RED),
		_label(order.place, 94, 557, 29, "maquina", BLUE),
		_label(order.title, 629, 119, 64, "rotulo", INK),
		_label(item.display_name, 631, 228, 39, "texto_negrita", RED),
		_label("%d ₽" % order.pay, 1110, 222, 43, "rotulo", RED),
		_label("— " + customer.signature, 665, 523, 40, "manuscrita_negrita", BLUE, -2),
		_label(order.gear, 68, 650, 34, "texto_negrita", BLUE),
		_label("MOSTRADOR   09–19 h", 891, 659, 30, "maquina", INK),
	]
	for i: int in order.lines.size():
		labels.append(_label(order.lines[i], 628, 294 + i * 52, 38, "manuscrita", INK, -0.7))
	if index == 0:
		labels.append(_label("П Е Ч А Т Ь", 195, 282, 27, "rotulo", "#F7EBCF", -3))
	if paid:
		labels.append(_label("PAGADO", 330, 452, 62, "rotulo", RED, -12))
	return {
		"svg": order.art,
		"ancho_m": 0.64,
		"rotulos": labels,
		"paid": paid,
		"giro": ANGLES[index] * 0.4,
		"recado": true
	}


static func _label(
	text: String, x: int, y: int, size: int, font: String, color: String, rot: float = 0
) -> Dictionary:
	return {"text": text, "x": x, "y": y, "size": size, "font": font, "color": color, "rot": rot}

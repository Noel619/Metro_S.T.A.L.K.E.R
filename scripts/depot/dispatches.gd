class_name Dispatches
extends RefCounted
## Los tres recados de la consigna. No caducan ni dependen de las visitas al azar.
## La pista identifica un edificio real y un hueco del kit. Cada hallazgo es un
## objeto normal, y cada cobro queda en el libro y en las banderas de la partida.

const ORDERS: Array[Dictionary] = [
	{
		"item": &"camara_fotos",
		"client": &"relojero",
		"pay": 140,
		"site": "PLZ-Q2",
		"spot": 1,
		"art": "recado_quiosco",
		"title": "El último carrete",
		"place": "LA PLAZA  /  NORTE",
		"lines":
		[
			"Mi hija vendía prensa al norte de la plaza.",
			"De los dos quioscos, el más cercano al metro.",
			"Dejó la cámara sobre el mostrador.",
			"Si aún tiene película, no abras la tapa."
		],
		"gear": "Palanca del banco  ·  puerta trasera"
	},
	{
		"item": &"llave_inglesa",
		"client": &"chatarrero",
		"pay": 55,
		"site": "PLZ-T1",
		"spot": 1,
		"art": "recado_taller",
		"title": "Alta tensión",
		"place": "LA PLAZA  /  SURESTE",
		"lines":
		[
			"Se me partió la llave al arreglar la caldera.",
			"Hay otra en el cuarto del transformador,",
			"tras la Casa Curva Sur, junto a los trasteros.",
			"Busca en el suelo, al pie de las máquinas."
		],
		"gear": "Cizalla de la caja de tu padre  ·  tres huecos"
	},
	{
		"item": &"antibioticos",
		"client": &"vecina",
		"pay": 160,
		"site": "PLZ-C4",
		"spot": 8,
		"art": "recado_tienda",
		"title": "Turno de noche",
		"place": "ESTACIÓN  /  SUROESTE",
		"lines":
		[
			"Nos quedan dos dosis para todo el andén.",
			"Sigue el atasco hasta las cuatro tiendas.",
			"En la del noreste hay una mesa de madera.",
			"Ahí dejé la caja. Cuidado con los perros."
		],
		"gear": "Venda y señuelo  ·  entra agachado"
	}
]


static func pending(item: StringName) -> Dictionary:
	for order: Dictionary in ORDERS:
		if order.item == item and not paid(order):
			return order
	return {}


static func paid(order: Dictionary) -> bool:
	return GameState.flags.has("recado_" + String(order.item))


static func receipt(order: Dictionary) -> void:
	if paid(order) or not GameState.multiplayer.is_server():
		return
	GameState.flags["recado_" + String(order.item)] = GameState.day
	GameState.add_rubles(order.pay)
	GameState.record("encargo", order.title, order.pay)

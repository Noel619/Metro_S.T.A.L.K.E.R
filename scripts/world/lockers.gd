extends RefCounted
## Un lote por portal, compartido por los supervivientes. No se generan cuerpos
## físicos antes de que se abran las taquillas de las plantas altas.
const GOODS := {
	"PLZ": ["pila_petaca", "cafe"],
	"BLQ": ["vendas", "miel"],
	"AVM": ["avena", "sardinas"],
	"OBR": ["clavos", "remaches"],
	"IND": ["filtro_carbon", "oscilador"],
	"PHO": ["cuerda", "vendas"],
	"HOS": ["pastillas_antirradiacion", "sutura"],
	"CEN": ["relicario", "album"],
	"ZC": ["rele", "filtro_carbon"]
}


static func storey(data: Dictionary) -> int:
	var last := int(data.pisos) - 1
	var seed_value := absi(hash("llave/" + data.id))
	if data.get("sotano", false) and (last <= 0 or seed_value % 3 == 0):
		return -1
	if last > 0:
		return 1 + seed_value % last
	return 0


static func clue(data: Dictionary) -> String:
	var floor_id := storey(data)
	if floor_id == 0:
		return ""
	var place := "del sótano" if floor_id == -1 else "de la planta %02d" % (floor_id + 1)
	return "  ·  Mira en la taquilla roja " + place + "."


static func build(rooms: Node3D, base: Node3D, code: String) -> void:
	var center := Vector3(-2.16, 1.02, -5.49)
	var red := Color("#8d4130")
	var trim := Color("#382c2b")
	rooms._box(base, center, Vector3(.92, 2.04, .64), trim)
	rooms._box(base, center + Vector3(0, 0, .33), Vector3(.81, 1.91, .06), red, false)
	for i in 4:
		rooms._box(
			base, center + Vector3(0, .64 + i * .062, .37), Vector3(.5, .021, .038), trim, false
		)
	rooms._box(
		base, center + Vector3(.28, -.13, .39), Vector3(.04, .18, .045), Color("#eac787"), false
	)
	rooms._text(base, center + Vector3(0, .39, .375), "F   /   ABRIR", .0032)
	rooms._action(base, center + Vector3(0, .1, .42), Vector3(.84, 1.83, .18), "taquilla_" + code)


static func claim(level: Node, player: Player, id: String) -> String:
	if level.world.value("taquillas", id, false):
		return "vacia"
	var goods: Array = GOODS.get(id.get_slice("-", 0), GOODS.PLZ)
	var item := ItemState.create(StringName(goods[absi(hash(id)) % 2]))
	var bag := GameState.pack(player.slot)
	if not bag.auto_place(item):
		return "llena"
	GameState.set_pack(player.slot, bag)
	level.world.set_value("taquillas", id, true)
	level.stimuli.make_noise(player.position, 31, &"chapa", player.peer_id)
	return "botin_" + item.data.display_name

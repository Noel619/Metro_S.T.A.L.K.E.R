extends "res://scripts/depot/metro/platform.gd"


## Una antigua taquilla de equipajes reconvertida en bar. La abertura de
## enlace al este queda detrás del biombo para ocultar el cambio de convoy.
func furnish() -> void:
	body = StaticBody3D.new()
	root.add_child(body)
	_map()
	panel(Vector3(-9, 3.26, 12.11), 5.98, "EL ÚLTIMO ANDÉN", false, Color("#83382a"), .72)
	for x in [-11.77, -6.23]:
		rod(Vector3(x, 3.4, 12.11), Vector3(x, 4.65, 12.11), .066, METAL)
	box(Vector3(-9, 1.5, 10.45), Vector3(5.46, 2.98, .22), WOOD)
	for i in 21:
		box(
			Vector3(-11.55 + i * .254, 1.46, 10.58),
			Vector3(.233, 2.76, .07),
			WOOD.lightened(.024 * (i % 4))
		)
	_arrivals()
	for side in [-1, 1]:
		var x: float = -9 + 1.98 * side
		for i in 3:
			box(Vector3(x, 1.11 + i * .49, 10.84), Vector3(1.39, .069, .42), METAL)
			for j in 6:
				var p := Vector3(x - .54 + .21 * j, 1.15 + i * .49, 10.83)
				var color: Color = [JADE, RUST, BLUE, Color("#698253")][rng.randi_range(0, 3)]
				box(p + Vector3.UP * .139, Vector3(.137, .27, .135), color)
				box(p + Vector3.UP * .31, Vector3(.071, .114, .078), color)
				box(p + Vector3.UP * .13, Vector3(.143, .11, .138), CREAM)
				box(p + Vector3.UP * .36, Vector3(.081, .035, .096), GOLD)
		var drop := Vector3(-9 + side * 1.11, 2.20, 13.77)
		rod(drop, drop + Vector3.UP * 3.5, .023, INK)
		box(drop + Vector3.UP * .31, Vector3(.39, .065, .32), JADE)
		box(drop + Vector3.UP * .38, Vector3(.186, .091, .18), RUST)
		for k in [-1, 1]:
			box(drop + Vector3(k * .129, .15, 0), Vector3(.013, .26, .13), METAL)
		lamp(drop, AMBER, 1.62, 4.65, true)
		for z in [12.97, 14.45]:
			var seat: float = -9 + 2.36 * side
			box(Vector3(seat, .493, z), Vector3(.52, .093, 1.41), Color("#853a2c"))
			box(Vector3(seat + side * .274, .71, z), Vector3(.082, .74, 1.41), WOOD)
			box(Vector3(seat + side * .24, .85, z), Vector3(.06, .36, 1.37), RUST)
			box(Vector3(-9 + 1.09 * side, .852, z), Vector3(1.12, .017, .81), Color("#885439"))
			for j in 2:
				box(
					Vector3(-9 + 1.11 * side, .867, z - .22 + j * .39),
					Vector3(1.13, .009, .033),
					PAPER
				)
	for i in 11:
		var p := Vector3(
			-10.23 + rng.randf_range(-.24, .26), .881 + .002 * i, 13.86 + rng.randf_range(-.38, .29)
		)
		box(p, Vector3(.101, .006, .155), PAPER, rng.randf_range(-.5, .5))
		box(p + Vector3.UP * .005, Vector3(.034, .007, .045), RED)
	prop("quinque", Vector3(-7.75, .89, 14.05))
	prop("radio", Vector3(-8.1, .89, 13.25), .37)
	# Un mostrador bajo para el servicio de té deja a la vista el último enlace.
	wall(Vector3(-9, .358, 10.95), Vector3(2.46, .716, .61), WOOD.darkened(.2))
	box(Vector3(-9, .741, 10.96), Vector3(2.57, .061, .72), WOOD)
	box(Vector3(-9, .715, 11.319), Vector3(2.56, .049, .014), GOLD.darkened(.24))
	for x in [-9.77, -9., -8.23]:
		box(Vector3(x, .448, 11.264), Vector3(.706, .421, .018), JADE)
		box(Vector3(x, .578, 11.281), Vector3(.113, .024, .024), METAL)
	box(Vector3(-9, .093, 11.271), Vector3(2.45, .123, .047), METAL)
	prop("samovar", Vector3(-9.72, .772, 11.05), .17)
	for i in 3:
		prop("taza_esmaltada", Vector3(-8.83 + .274 * i, .773, 11.1 - .072 * (i % 2)), .57 * i)
	for i in 7:
		box(Vector3(-9.18, .774 + .003 * i, 11.14), Vector3(.15, .003, .204), PAPER, .073 * i)
	cable(Vector3(-12, 3.65, 12.53), Vector3(-6, 3.65, 12.53), .73)
	for i in 13:
		var u := i / 12.
		var p := Vector3(-12 + 6 * u, 3.65 - .73 * 4 * u * (1 - u), 12.53)
		box(p + Vector3.DOWN * .06, Vector3(.085, .12, .085), INK)
		box(p + Vector3.DOWN * .167, Vector3(.085, .112, .085), GOLD)
	# Llegadas. Un ramal de enlace cubierto por una cortina de lona.
	wall(Vector3(25.65, 1.48, 21.56), Vector3(.38, 2.96, 2.96), JADE)
	for i in 12:
		box(
			Vector3(25.39, 1.31, 20.18 + .25 * i),
			Vector3(.12 + .07 * (i % 2), 2.6, .28),
			WOOD.lightened(.045 * (i % 3))
		)
	wall(Vector3(24.66, 1.41, 20.07), Vector3(2.3, 2.82, .12), JADE)
	panel(Vector3(24.7, 2.48, 19.94), 2.94, "ENLACE   •   SUR", true, RED, .52)
	for i in 4:
		box(Vector3(24.69, 1.76 - .34 * i, 19.979), Vector3(1.7, .056, .07), CREAM)
	lamp(Vector3(24.12, 2.6, 19.55), AMBER, 1.05, 3.63)
	finish()


# En la cara exterior de la enfermería, a la vista de las mesas.
func _map() -> void:
	var board := Node3D.new()
	board.name = "MapaDeRutas"
	root.add_child(board)
	board.position = Vector3(-15.16, 1.86, 13.12)
	board.rotation.y = PI * .5
	var art = preload("res://scripts/world/quarters/detail.gd").new(board, "Red")
	art.box(Vector3.ZERO, Vector3(3.65, 1.87, .102), WOOD)
	art.box(Vector3(0, 0, .066), Vector3(3.52, 1.74, .038), INK)
	art.signboard(Vector3(-.68, .624, .099), "ENLACES   /   03", 1.77, GOLD, &"rotulo", .24)
	art.signboard(Vector3(-.56, -.633, .099), "TUMANSK", 1.31, PAPER, &"rotulo", .18)
	var title := ["DÁRSENA", "ABEDULES", "LÍNEA SUR"]
	var tones := [Color("#e17855"), Color("#87beaa"), GOLD]
	for i in 3:
		var c: Color = tones[i]
		var y := .365 - .36 * i
		var junction := Vector3(-.57, -.36, .114)
		var start := Vector3(-.04, y, .114)
		var end := Vector3(.56, y, .114)
		art.rod(junction, start, .029, c)
		art.rod(start, end, .029, c)
		for j in 3:
			art.box(start.lerp(end, .5 * j), Vector3(.07, .07, .039), PAPER, .78)
		art.signboard(end + Vector3(.61, 0, .014), title[i], .94, c, &"rotulo", .144)
	art.box(Vector3(-.57, -.36, .136), Vector3(.157, .157, .044), PAPER, .78)
	art.box(Vector3(-.57, -.36, .17), Vector3(.074, .074, .042), RED, .78)
	for j in 7:
		var pt := Vector3(-1.48 + .32 * (j % 2), .24 - .195 * (j / 2), .11 + j * .01)
		var rot := rng.randf_range(-.16, .16)
		art.box(pt, Vector3(.284, .32, .007), PAPER if j % 3 else CREAM, rot)
		for k in 4:
			art.box(
				pt + Vector3(0, .06 - .041 * k, .005),
				Vector3(.19 - .01 * k, .012, .005),
				METAL,
				rot
			)
		art.box(pt + Vector3(0, .124, .008), Vector3(.032, .032, .009), RED)
	art.finish()


func _arrivals() -> void:
	var place := Vector3(-9, 1.994, 10.93)
	for side in [-1, 1]:
		box(place + Vector3(1.14 * side, 0, -.18), Vector3(.11, 1.8, .29), WOOD.darkened(.32))
	box(place, Vector3(2.54, 1.89, .119), WOOD.darkened(.25))
	box(place + Vector3.BACK * .064, Vector3(2.42, 1.77, .019), Color("#233530"))
	signboard(
		place + Vector3(0, .66, .083), "LLEGADAS   /   SUR", 2.17, Color("#ffca77"), &"rotulo", .22
	)
	for i in 6:
		box(
			place + Vector3(0, .483 - i * .254, .078),
			Vector3(2.25, .008, .006),
			CREAM.darkened(.24)
		)
		if i == 5:
			break
		signboard(
			place + Vector3(0, .358 - i * .254, .084),
			"00:00   Abedules",
			2.13,
			Color("#fff1ce"),
			&"maquina",
			.208
		)
		root.board.append(root.get_child(-1))
	box(place + Vector3(0, -.91, .099), Vector3(2.48, .038, .16), WOOD)
	box(place + Vector3(.67, -.866, .127), Vector3(.145, .04, .038), CREAM)

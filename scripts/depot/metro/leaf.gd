extends Node2D
## Tinta, líneas de pliegue y dibujos del cuaderno de guardia.
const BLACK := Color("#352d29")
const BLUE := Color("#274454")
const RED := Color("#903826")
const PALE := Color("#73573655")
const HAND := &"manuscrita_negrita"
const TYPE := &"maquina"
const HEAD := &"rotulo"
var rows: Array = []
var index := 0
var side := 0
var _rng := RandomNumberGenerator.new()


func _write(
	t: String, x: float, y: float, points: int, face := HAND, c := BLACK, limit := 685.
) -> void:
	if Settings.clean_text and face == HAND:
		face = &"texto_negrita"
		points = roundi(points * .83)
	var f := UiFonts.get_font(face)
	var width := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x
	draw_set_transform(Vector2(x, y), 0., Vector2(minf(1., limit / maxf(1., width)), 1))
	draw_string(f, Vector2.ZERO, t, HORIZONTAL_ALIGNMENT_LEFT, -1, points, c)
	draw_set_transform(Vector2.ZERO)


func _pen(points: Array, c := BLUE, weight := 3.) -> void:
	var path := PackedVector2Array()
	for i in range(0, points.size(), 2):
		path.append(Vector2(points[i], points[i + 1]))
	draw_polyline(path, c, weight, true)
	for i in path.size():
		path[i] += Vector2(_rng.randf_range(-3, 3), _rng.randf_range(-3, 3))
	draw_polyline(path, Color(c, .39), 1.6, true)


func _draw() -> void:
	_rng.seed = 531 + side
	draw_rect(Rect2(0, 0, 800, 1200), Color("#d4bd94"))
	draw_texture_rect(
		preload("res://assets/textures/papel.png"), Rect2(0, 0, 800, 1200), true, Color("#efd8ae")
	)
	for i in 24:
		var y := 166 + i * 41
		draw_line(Vector2(0, y), Vector2(800, y + 1), Color("#44505530"), 1.6)
	for i in 84:
		var x := i if side == 1 else 799 - i
		draw_line(
			Vector2(x, 0), Vector2(x, 1200), Color(.18, .1, .05, .29 * pow(1. - i / 84., 2)), 1.
		)
	for i in 1200:
		draw_circle(
			Vector2(_rng.randf_range(0, 800), _rng.randf_range(0, 1200)),
			_rng.randf_range(.3, 2),
			Color("#45302223")
		)
	for r in [93., 96., 101.]:
		draw_arc(Vector2(765, 1060), r, 1.7, 5.8, 38, Color("#7948281b"), 3., true)
	_write(
		(
			"TUMANSK    /    07"
			if not side
			else "DÍA %02d     %s" % [GameState.day, GameState.time_text()]
		),
		67,
		76,
		31,
		TYPE,
		BLUE
	)
	_write(
		["Llegadas", "Recados", "Conocidos", "El andén", "En mano", "Conocidos"][index + side * 3],
		65,
		151,
		62,
		HEAD
	)
	_pen([65, 170, 720, 169], RED, 4.)
	match index:
		0:
			if not side:
				_arrivals()
			else:
				_routes()
		1:
			_letters()
		2:
			_people()
	for j in 3:
		var x := 64 + j * 225
		_write(
			["1  Enlace", "2  Correo", "3  Gente"][j],
			x,
			1162,
			33,
			TYPE,
			RED if index == j else BLUE
		)
		if index == j:
			_pen([x, 1175, x + 186, 1172], RED, 3.)


func _arrivals() -> void:
	for i in rows.size():
		var row: Array = rows[i]
		var y := 268 + i * 164
		_write(row[0], 64, y, 49, TYPE, RED)
		_write(row[1], 250, y, 47, HEAD)
		_write(row[2], 250, y + 58, 48, HAND, BLUE)
		if row[3] != "":
			_write(row[3], 58, y + 54, 37, HAND, BLUE, 173)
			if row[3] == "salieron":
				_pen([58, y - 14, 220, y - 23], PALE, 5.)
			elif row[3] == "en el bar":
				_pen([57, y + 64, 194, y + 60], RED, 3.)
	_write("Esperar junto al samovar.", 84, 1073, 51, HAND, BLUE)


func _routes() -> void:
	# Croquis a plumilla de los dos coches, la bóveda y los cables.
	for shift in [0, 13]:
		draw_arc(Vector2(397, 525), 304 + shift, PI, TAU, 30, BLUE, 3., true)
		_pen([80 + shift, 524, 80 + shift, 615, 325, 482, 325, 384], BLUE)
		_pen([708 - shift, 524, 708 - shift, 615, 462, 482, 462, 384], BLUE)
	for x in [93, 698]:
		var s := 1 if x < 400 else -1
		for k in 6:
			var t := 1. - pow(.72, k)
			var xx: float = x + s * 255 * t
			var y := 421 - 34 * t
			var w := s * 55 * (1. - t)
			_pen(
				[xx, y, xx + w, y - 5, xx + w, y + 81 - 74 * t, xx, y + 96 - 80 * t, xx, y],
				BLUE,
				3.
			)
			_pen([xx, y + 119 - 71 * t, xx + w, y + 104 - 65 * t], RED, 5.)
		for i in 25:
			var dx := i * 4
			_pen([x + s * dx, 375 - dx * .63, x + s * (dx + 18), 367 - dx * .69], PALE, 2.)
	for j in 4:
		var y := 296 + 46 * j
		var d := 1. - j * .18
		_pen([397, y - 55, 397, y, 397 - 42 * d, y + 20, 397 + 42 * d, y + 20, 397, y], BLACK, 3.)
		draw_circle(Vector2(397, y + 27), 9 * d, RED)
	_pen([74, 642, 342, 494, 454, 494, 721, 644], BLUE)
	_pen([214, 643, 351, 496, 450, 496, 586, 644], BLUE)
	_write("Enfermería", 58, 745, 44, HAND, BLUE)
	_write("Bar", 347, 738, 54, HAND, RED)
	_write("Comedor", 517, 745, 45, HAND, BLUE)
	_pen([87, 823, 681, 823, 648, 803, 681, 823, 644, 844], BLUE, 5.)
	for x in [145, 377, 612]:
		draw_circle(Vector2(x, 823), 15, RED)
		_pen([x, 803, x, 767], RED, 3.)
	_write("Al enlace sur", 469, 895, 38, HAND, BLUE)
	_write("Dos golpes si vuelven juntos.", 66, 1016, 49)
	_write("Tres si falta alguien.", 149, 1075, 48, HAND, RED)


func _letters() -> void:
	var start := 5 * side
	if rows.size() <= start:
		if side:
			_postcard()
		else:
			_write("Todavía no llevo cartas.", 68, 294, 51)
		return
	for i in mini(5, rows.size() - start):
		var row: Array = rows[start + i]
		var y := 244 + i * 177
		_write(row[0], 68, y, 39, TYPE, BLUE)
		_write(row[1], 68, y + 60, 49, HAND, BLACK, 650)
		if row[2] == "":
			_pen([61, y + 47, 284, y + 45], RED, 4.)
		else:
			_write(row[2], 395, y + 105, 38, HAND, RED, 312)


func _postcard() -> void:
	_pen([135, 420, 608, 383, 632, 695, 154, 743, 135, 420, 396, 575, 608, 383], BLUE, 5.)
	_pen([154, 743, 330, 537], BLUE)
	_pen([632, 695, 463, 517], BLUE)
	for r in [31., 40.]:
		draw_circle(Vector2(399, 574), r, RED, false, 4., true)
	_write("07", 378, 587, 34, TYPE, RED)
	_write("Para quien regrese", 134, 917, 55)
	_write("con las manos vacías.", 180, 982, 52, HAND, BLUE)


func _people() -> void:
	var start := side * 19
	if rows.size() <= start:
		if side:
			_postcard()
		else:
			_write("Aprenderme sus nombres.", 74, 285, 49, HAND, BLUE)
		return
	for i in mini(19, rows.size() - start):
		var row: Array = rows[i + start]
		var y := 222 + i * 48
		_write(row[0], 58, y, 43, HAND, BLACK, 266)
		_write(row[1], 345, y, 33, &"texto", RED if row[1] == "No regresó" else BLUE, 292)
		for j in row[3]:
			var x: int = 663 + j * 25
			draw_circle(Vector2(x, y - 12), 8, RED, j < row[2], -1. if j < row[2] else 2., true)

extends "res://scripts/world/quarters/detail.gd"
## Puertas sobre el plano. Se deja libre el frente del volumen de interacción.
const PAINT := {
	"PLZ": Color("#813e35"),
	"BLQ": Color("#306064"),
	"AVM": Color("#a34936"),
	"OBR": Color("#a75732"),
	"IND": Color("#42565b"),
	"PHO": Color("#487661"),
	"HOS": Color("#366e69"),
	"CEN": Color("#783944"),
	"ZC": Color("#43464a")
}
const TITLES := {
	"PLZ-20": "Т У М А Н С К",
	"PLZ-07": "ГОСБАНК",
	"PLZ-21": "АВТОВОКЗАЛ",
	"BLQ-07": "А П Т Е К А",
	"BLQ-ESC": "ШКОЛА   № 21",
	"BLQ-TORRE": "ДОМ   16",
	"AVM-01": "ЦЕНТРАЛЬНЫЙ   РЫНОК",
	"AVM-05": "К О С М О С",
	"AVM-10": "УНИВЕРМАГ",
	"AVM-12": "ПАРК   № 2",
	"OBR-01": "МЕТАЛЛУРГ",
	"OBR-03": "ХЛЕБ   № 1",
	"OBR-10": "ПОЖАРНАЯ ЧАСТЬ   02",
	"OBR-17": "МИЛИЦИЯ",
	"IND-07": "ТОВАРНАЯ",
	"IND-10": "ЦЕХ   01",
	"IND-11": "ЦЕХ   02",
	"IND-18": "УБЕЖИЩЕ   18",
	"PHO-04": "ЭСТРАДА",
	"PHO-06": "ВЕСНА",
	"PHO-08": "ШАХМАТЫ",
	"HOS-01": "БОЛЬНИЦА  № 3",
	"HOS-02": "ПОЛИКЛИНИКА",
	"HOS-04": "КАРАНТИН",
	"HOS-12": "ЛАБОРАТОРИЯ",
	"CEN-HOT": "Т У М А Н",
	"CEN-TEA": "О П Е Р А",
	"CEN-MUS": "МУЗЕЙ",
	"CEN-RAD": "РАДИО",
	"CEN-TEL": "ТЕЛЕГРАФ",
	"ZC-01": "НИИ   № 9",
	"ZC-05": "Б У Н К Е Р"
}


func build(data: Dictionary, wind: Material) -> void:
	var id: String = data.id
	var district := id.get_slice("-", 0)
	var color: Color = PAINT[district]
	var key := TITLES.has(id)
	var low := id in ["ZC-05", "IND-18"]
	var width := (6.1 if low else 8.6) if key else 2.22
	var top: float = (3.02 if low else 3.67) if key else 2.87
	# Jambas, remaches, umbral y restos de los bandos pegados.
	for side in [-1, 1]:
		box(Vector3(.81 * side, 1.26, -.28), Vector3(.21, 2.97, .98), color)
		box(Vector3(.81 * side, 1.24, .23), Vector3(.078, 2.68, .06), METAL)
		for i in 6:
			box(
				Vector3(.81 * side, .18 + i * .43, .274),
				Vector3(.047, .05, .03),
				GOLD.darkened(.34)
			)
	box(Vector3(0, 2.71, -.15), Vector3(width, .22, 1.58), METAL)
	box(Vector3(0, 2.79, .58), Vector3(width + .12, .074, .24), SNOW)
	if not key:
		box(Vector3(0, 2.71, .66), Vector3(width, .19, .06), color)
		box(Vector3(-1.09, 1.91, -.51), Vector3(.62, .42, .11), color)
		signboard(Vector3(-1.09, 1.91, -.443), id.get_slice("-", 1), .52, PAPER, &"maquina", .23)
		if rng.randf() > .58:
			rod(Vector3(.83, 2.32, .31), Vector3(1.7, 2.75, .31), .045, METAL)
			cloth(Vector3(1.59, 2.65, .34), .23, .7, color)
		finish(wind, 68)
		return
	root.name = "Fachada_" + id
	var accent := GOLD if district in ["CEN", "IND", "ZC"] else PAPER
	var span := width * .5
	box(Vector3(0, (top + 2.72) * .5, .12), Vector3(width, top - 2.68, 1.62), color)
	for y in [2.73, top]:
		box(Vector3(0, y, .956), Vector3(width + .18, .076, .18), accent)
	box(Vector3(0, top + .08, .17), Vector3(width + .33, .104, 1.92), METAL)
	signboard(
		Vector3(0, (top + 2.75) * .5, .962),
		TITLES[id],
		width * .84,
		accent,
		&"rotulo",
		.29 if low else .68
	)
	for j in 44:
		box(
			Vector3(rng.randf_range(-span, span), rng.randf_range(2.71, top), .936),
			Vector3(rng.randf_range(.04, .26), .023, .009),
			color.darkened(.42),
			rng.randf_range(-.2, .2)
		)
	for side in [-1, 1]:
		var x: float = side * (span - .2)
		rod(Vector3(x, 1.78, -.51), Vector3(x, 2.68, .97), .095, METAL)
		box(Vector3(x, 1.17, -.53), Vector3(.22, 3.12, .32), METAL)
		for j in 3:
			box(Vector3(side * (span - .5 - j * .36), 2.615, .55), Vector3(.28, .09, .16), GOLD)
	# Cada edificio conserva el nombre español en la puerta, bajo la rotulación original.
	match district:
		"PLZ":
			if id == "PLZ-07":
				_marquee(PATINA)
			else:
				_station(id)
		"BLQ":
			_block(id)
		"AVM":
			if id == "AVM-01":
				_market()
			else:
				_marquee(RED)
		"OBR":
			if id == "OBR-03":
				_bakery()
			elif id == "OBR-01":
				_marquee(RUST)
			else:
				_engine(id)
		"IND", "ZC":
			_plant(id, low)
			if district == "ZC":
				for side in [-1, 1]:
					var hub := Vector3(side * 1.38, 1.197, .09)
					box(hub, Vector3(.798, .797, .06), GOLD, PI / 4.)
					ring(hub + Vector3.BACK * .058, .091, .095, INK, 12)
					for j in 3:
						var a := TAU * j / 3
						var axis := Vector3(sin(a), cos(a), 0)
						rod(
							hub + axis * .168 + Vector3.BACK * .054,
							hub + axis * .374 + Vector3.BACK * .054,
							.197,
							INK,
							.045
						)
		"PHO":
			_festoons(3.92)
			prop("banco_parque", Vector3(-2.34, -.1, .1))
		"HOS":
			_hospital()
		"CEN":
			if id == "CEN-HOT":
				for s in [-1, 1]:
					for i in 3:
						var p := Vector3(s * (1.54 + i * 1.17), 1.22, -.36)
						box(p, Vector3(1.18, 2.94, .17), GOLD)
						box(p + Vector3.BACK * .16, Vector3(1.05, 2.63, .19), INK)
						box(p + Vector3.BACK * .28, Vector3(.09, 2.63, .08), GOLD)
				prop("maletas", Vector3(2.68, -.11, 1.16), -.36)
				prop("maletas", Vector3(-3.05, -.12, .8), .42)
			else:
				_marquee(PAINT.CEN)
	finish(wind, 142)


func _station(id: String) -> void:
	for i in [-1, 1]:
		var x: float = i * 2.44
		box(Vector3(x, 1.4, -.4), Vector3(2.68, 2.56, .29), BLUE)
		for j in 9:
			box(Vector3(x, 2.29 - j * .218, -.238), Vector3(2.42, .024, .04), METAL)
		signboard(
			Vector3(x, 2.48, -.232),
			"ОТПРАВЛЕНИЕ" if i < 0 else "ПРИБЫТИЕ",
			2.15,
			GOLD,
			&"maquina",
			.19
		)
		for j in 5:
			signboard(
				Vector3(x, 2.17 - j * .218, -.19),
				["07.12   ПЕРМЬ", "08.44   ОМСК", "12.19   УФА", "14.58   КУРСК", "--.--   ОТМЕНА"][
					j if i < 0 else 4 - j
				],
				2.,
				PAPER,
				&"maquina",
				.159
			)
		prop("maletas", Vector3(x, -.09, .21), .28 * i)
	if id == "PLZ-20":
		return
	for i in [-1, 1]:
		rod(Vector3(i * 1.14, 3.7, .13), Vector3(i * .4, 4.8, .13), .14, METAL)
	_clock(Vector3(0, 4.9, .16), 1.15)


func _clock(at: Vector3, r: float) -> void:
	box(at, Vector3(2.04 * r, 2.04 * r, .16), INK)
	ring(at + Vector3.BACK * .125, r, .073, GOLD, 36)
	for i in 12:
		var a := i * TAU / 12.
		var hand := Vector3(sin(a), cos(a), 0)
		rod(
			at + hand * r * .73 + Vector3.BACK * .14,
			at + hand * r * .91 + Vector3.BACK * .14,
			.068,
			PAPER
		)
	for end: Vector2 in [Vector2(.442, -.321), Vector2(.76, .247)]:
		rod(at + Vector3.BACK * .155, at + Vector3(end.x * r, end.y * r, .155), .074, PAPER)


func _cross(at: Vector3, size: float) -> void:
	box(at, Vector3(size, size, .19), PAPER)
	for dim: Vector3 in [Vector3(.27, .79, .25), Vector3(.79, .27, .26)]:
		box(at + Vector3.BACK * .026, dim * size, RED)


func _block(id: String) -> void:
	if id == "BLQ-07":
		_shops()
		_cross(Vector3(-3., 1.78, .03), 1.32)
		for i in 4:
			rod(
				Vector3(1.1, .38 + i * .52, -.32), Vector3(3.84, .81 + i * .49, -.25), .2, WOOD, .07
			)
		prop("silla_vieja", Vector3(-2.15, -.11, .26), .42)
		prop("caja_carton", Vector3(-3.18, -.12, .17), .22)
		prop("papeles", Vector3(-2.25, -.09, 1.16))
	elif id == "BLQ-TORRE":
		for s in [-1, 1]:
			for j in 15:
				var p := Vector3(s * 7.5, 3.01 * j + 2.95, -.07)
				box(p, Vector3(6.48, .25, 1.62), METAL)
				box(p + Vector3(0, .57, .74), Vector3(6.44, 1.13, .16), PATINA if j % 4 else BLUE)
				for n in 5:
					box(p + Vector3(1.54 * (n - 2), .61, .87), Vector3(.078, 1.21, .1), SNOW)
				if j % 4 == 0:
					cloth(p + Vector3(.3, 1.24, .95), 1.64, 1.64, PAPER)
	else:
		_festoons(4.4)
		box(Vector3(-2.4, 1.56, -.42), Vector3(2.36, 1.61, .27), PATINA)
		signboard(Vector3(-2.4, 1.58, -.26), "1  2  3    +    4", 1.96, PAPER, &"manuscrita", .49)
		prop("banco_parque", Vector3(-2.42, -.12, .17))
		prop("silla_vieja", Vector3(2.26, -.09, .24), -.53)


func _festoons(y: float) -> void:
	for i in 18:
		var x := i * .56 - 5.
		var h := y + .044 * x * x
		rod(Vector3(x, h, .42), Vector3(x + .56, y + .044 * pow(x + .56, 2), .42), .027, INK)
		if i % 7 != 0:
			cloth(
				Vector3(x + .23, h + .018 * x, .43),
				.42,
				.58,
				[GOLD, RED, PATINA, PAPER][i % 4],
				true
			)
	for i in [-1, 1]:
		rod(Vector3(i * 5, y + 1.1, -.76), Vector3(i * 5, y + 1.1, .46), .056, METAL)


func _market() -> void:
	for side in [-1, 1]:
		var x: float = side * 2.7
		for i in 10:
			var c := RUST if i % 2 else PAPER
			var pos := x + (i - 4.5) * .347
			box(Vector3(pos, 2.42, .66), Vector3(.347, .072, 2.6), c, 0, .216)
			cloth(Vector3(pos, 2.18, 1.91), .349, .32, c)
		for end in [-1, 1]:
			box(Vector3(x + end * 1.62, .93, 1.85), Vector3(.065, 2.48, .065), METAL)
		box(Vector3(x, .4, 1.12), Vector3(3.05, .98, .84), WOOD)
		for j in 14:
			box(
				Vector3(x + (j - 6.5) * .212, .4, 1.605),
				Vector3(.195, .92, .066),
				WOOD.lightened(rng.randf() * .14)
			)
		box(Vector3(x, .93, 1.14), Vector3(3.24, .1, 1.17), METAL)
		for j in 6:
			prop(
				["lata_vacia", "tarro_pepinillos", "botella_marron", "botella_verde"][j % 4],
				Vector3(x - .83 + .28 * j, .99, 1.27),
				.24 * j
			)
		signboard(
			Vector3(x, .56, 1.67), "СОЛЬ" if side < 0 else "ЧАЙ", 1.7, PAPER, &"manuscrita", .4
		)
		prop("caja_madera", Vector3(x + .41, -.11, 2.02), .16)
	_festoons(4.27)


func _marquee(color: Color) -> void:
	for s in [-1, 1]:
		for i in 3:
			var x: float = s * (1.32 + i * 1.36)
			box(Vector3(x, 1.36, -.28), Vector3(.31, 3.1, .56), PAPER.darkened(.24))
			for y in [.11, 2.47]:
				box(Vector3(x, y, -.25), Vector3(.47, .31, .73), color)
			if i < 2:
				box(Vector3(x + s * .67, 1.41, -.43), Vector3(.87, 1.64, .21), GOLD)
				box(
					Vector3(x + s * .67, 1.41, -.3),
					Vector3(.798, 1.55, .08),
					color if i == 0 else BLUE
				)
				ring(Vector3(x + s * .67, 1.63, -.22), .269, .036, PAPER)
				box(Vector3(x + s * .67, 1.5, -.2), Vector3(.07, 1.08, .042), GOLD, .44 * s)
				for j in 5:
					box(
						Vector3(x + s * .67, .77 + j * .037, -.23),
						Vector3(.58 - .05 * j, .017, .02),
						PAPER
					)
		cloth(Vector3(s * 4.77, 6.3, -.34), 1.06, 5.12, color)
		rod(Vector3(s * 4.77, 6.33, -.83), Vector3(s * 4.77, 6.33, -.26), .11, METAL)
		box(Vector3(s * 4.77, 6.33, -.34), Vector3(1.32, .093, .086), GOLD)
	for i in 24:
		box(
			Vector3(-4.04 + i * .35, 2.593, .95), Vector3(.127, .126, .128), PAPER if i % 5 else INK
		)
	prop("maletas", Vector3(2.96, -.09, .46), -.24)


func _hospital() -> void:
	for s in [-1, 1]:
		_cross(Vector3(2.77 * s, 1.73, -.27), 1.44)
		rod(Vector3(s * 3.97, 2.62, .47), Vector3(s * 3.97, 2.62, 2.94), .096, METAL)
		box(Vector3(s * 3.97, 1.18, 2.91), Vector3(.113, 2.96, .113), METAL)
	for i in 14:
		box(Vector3((i - 6.5) * .59, 2.7, 1.8), Vector3(.58, .09, 2.68), PATINA if i % 3 else BLUE)
	box(Vector3(0, 2.7, 3.18), Vector3(8.36, .39, .13), PAPER)
	signboard(Vector3(0, 2.7, 3.266), "СКОРАЯ   ПОМОЩЬ", 4., RED, &"rotulo", .32)
	cloth(Vector3(-3.92, 2.58, 2.86), 1.38, 2.34, PAPER)
	prop("catre", Vector3(2.6, -.12, 1.78), .69)
	prop("cubo", Vector3(1.73, -.12, 1.2))


func _bakery() -> void:
	for s in [-1, 1]:
		var x: float = 2.49 * s
		box(Vector3(x, 1.21, -.36), Vector3(2.87, 2.88, .27), RUST.darkened(.42))
		for j in 10:
			box(Vector3(x, .38 + j * .219, -.19), Vector3(2.72, .195, .075), WOOD)
		box(Vector3(x, 1.04, .112), Vector3(2.84, .14, 1.), WOOD)
		signboard(
			Vector3(x, 1.8, -.12), "ХЛЕБ" if s == 1 else "МУКА", 1.43, PAPER, &"manuscrita", .54
		)
		prop("caja_madera", Vector3(x + .41, -.11, .59), .16)
		prop("silla_vieja", Vector3(x - .66, -.12, .78), -.32)


func _engine(id: String) -> void:
	for s in [-1, 1]:
		var x: float = s * 3.04
		box(Vector3(x, 1.31, -.41), Vector3(3.84, 3.34, .32), INK)
		for j in 12:
			box(Vector3(x, .02 + j * .205, -.2), Vector3(3.66, .184, .17), RED if j != 6 else PAPER)
		for i in 3:
			box(Vector3(x + (i - 1) * 1.07, 1.78, -.088), Vector3(.84, .49, .06), INK)
		signboard(Vector3(x, .68, -.087), "0%d" % (2 + s), 1.05, PAPER, &"rotulo", .58)
	if id == "OBR-10":
		prop("neumatico", Vector3(2.9, -.08, .67))


func _plant(id: String, low: bool) -> void:
	var h := 2.46 if low else 4.19
	for s in [-1, 1]:
		var x: float = s * (2.11 if low else 3.21)
		var width := 1.98 if low else 4.16
		box(Vector3(x, h * .45, -.44), Vector3(width, h * 1.19, .28), METAL)
		for i in 14:
			box(
				Vector3(x + width * (i - 6.5) / 14., h * .45, -.27),
				Vector3(.058, h * 1.18, .11),
				INK
			)
		for j in 2:
			var y := .34 + j * 1.58
			box(Vector3(x, y, -.146), Vector3(width, .27, .1), INK)
			for i in int(width / .43):
				box(
					Vector3(x - width * .5 + .32 + i * .43, y, -.08),
					Vector3(.217, .318, .037),
					GOLD,
					-.51
				)
		rod(Vector3(x, -.32, .095), Vector3(x, h, .095), .18, RUST)
		for j in 4:
			box(Vector3(x, .2 + j * h * .235, .095), Vector3(.255, .1, .264), BLUE)
		if s > 0:
			ring(Vector3(x, 1.21, .35), .39, .062, RED)
			for i in 3:
				box(Vector3(x, 1.21, .36), Vector3(.762, .044, .046), RED, i * PI / 3)
			rod(Vector3(x, 1.21, .094), Vector3(x, 1.21, .36), .12, METAL)
		else:
			prop("bidon", Vector3(x + .48, -.12, .58), .5)
			prop("chatarra_cobre", Vector3(x + .57, -.11, 1.17))
		if id.begins_with("ZC"):
			cloth(Vector3(x + s * .64, 2.6, .14), .48, 1.62, GOLD)
	rod(
		Vector3(-3.21 if not low else -2.11, h, .095),
		Vector3(3.21 if not low else 2.11, h, .095),
		.19,
		RUST
	)


func _shops() -> void:
	# El comercio sigue los módulos de la planta baja de Mineros 7, hasta los testeros.
	for s in [-1, 1]:
		var tone := PATINA if s < 0 else BLUE
		var word := "У Н И В Е Р С А М" if s < 0 else "П Р А Ч Е Ч Н А Я"
		var at := Vector3(24.35 * s, 2.86, -.04)
		box(at, Vector3(39.9, .58, 1.5), tone)
		box(at + Vector3.UP * .32, Vector3(40.22, .14, 1.73), SNOW)
		signboard(at + Vector3.BACK * .77, word, 17.6, PAPER, &"rotulo", .51)
		for j in 11:
			var p := Vector3(s * (6.35 + j * 3.61), 1.17, -.4)
			box(p, Vector3(3.61, 3.03, .47), METAL)
			box(
				p + Vector3.BACK * .26,
				Vector3(3.29, 2.28, .16),
				INK if j % 3 else tone.darkened(.41)
			)
			box(p + Vector3(0, .62, .43), Vector3(3.39, .076, .11), SNOW)
			for n in [-1, 1]:
				box(p + Vector3(n * .56, 0, .394), Vector3(.083, 2.35, .16), tone)
			if j % 4 == 2 or j == 0:
				for k in 4:
					box(
						p + Vector3(0, k * .43 - .64, .55),
						Vector3(3.65, .22, .104),
						WOOD,
						.098 * (k - 1.6)
					)
			elif s > 0:
				for n in [-1, 1]:
					var center := p + Vector3(n * .78, -.24, .41)
					box(center, Vector3(1.2, 1.48, .22), SNOW.darkened(.18))
					ring(center + Vector3.BACK * .17, .47, .15, METAL, 16)
					box(center + Vector3.BACK * .13, Vector3(.73, .73, .064), BLUE)
			else:
				for k in 3:
					box(p + Vector3(0, -.87 + k * .48, .43), Vector3(3.37, .09, .16), WOOD)
					for n in 6:
						if rng.randf() > .65:
							box(
								p + Vector3(.48 * (n - 2.5), -.68 + .48 * k, .48),
								Vector3(.24, .33, .17),
								PAPER if k == 1 else RED
							)
			if j % 3 == 0:
				rod(p + Vector3(.45, 1.56, .98), p + Vector3(.45, 2.49, -.36), .058, INK)
			if j in [1, 7]:
				prop("caja_madera", p + Vector3(0, -1.27, 1.07), .19 * j)

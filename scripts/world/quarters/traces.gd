extends "res://scripts/world/quarters/detail.gd"
## El muro derecho queda a la vista al entrar. Nada ocupa el paso al archivo.
const BULBS := {
	"HOS": Color("#b9e7e1"),
	"ZC": Color("#cbd3a3"),
	"IND": Color("#ef9a56"),
	"CEN": Color("#ffc486"),
	"BLQ": Color("#ffcf87")
}
const SIGNS := {
	"PLZ": "БАГАЖ",
	"BLQ": "ТЕПЛО",
	"AVM": "ОБМЕН",
	"OBR": "БРИГАДА",
	"IND": "СМЕНА  3",
	"PHO": "БИЛЕТЫ",
	"HOS": "ПРИЁМ",
	"CEN": "КЛЮЧИ",
	"ZC": "КОНТРОЛЬ"
}
const LETTERS := {
	"PLZ-20":
	(
		"A las cuatro y doce se paró el reloj. La mujer de la taquilla dejó las "
		+ "maletas en orden de llegada. Hasta hoy guardo el resguardo de la "
		+ "última."
	),
	"BLQ-ESC":
	(
		"He pasado lista en el patio. Los que ya no cabían en el autobús "
		+ "volvieron a colgar sus abrigos en la clase. Esta noche dormiremos en el "
		+ "gimnasio."
	),
	"BLQ-07":
	(
		"Queda una caja de vendas detrás del mostrador. Si viene la enfermera de "
		+ "la escuela, dejad que se lleve la llave. La reconoceréis por la bufanda "
		+ "amarilla."
	),
	"AVM-05":
	(
		"La última sesión fue sin sonido. Desde el pasillo se oía a un chico "
		+ "repitiendo las frases de memoria. Al salir, ya habían cerrado el metro."
	),
	"OBR-03":
	(
		"Hicimos setenta panes antes de que faltara la corriente. Cortamos el "
		+ "último en cuatro para los de bomberos. Aún está envuelto en el paño."
	),
	"OBR-10":
	(
		"Quedaban dos coches y una sola manguera. Cuando se heló la boca de "
		+ "incendios, sacamos a la gente por las ventanas de la panificadora."
	),
	"IND-18":
	(
		"El encargado colgó su ficha en el panel al bajar al refugio. Los de la "
		+ "fundición pusieron las suyas al lado. Por la mañana solo faltaba la del "
		+ "encargado."
	),
	"PHO-06":
	(
		"La última vez que abrimos, el estanque estaba helado. Por dos tazas de "
		+ "té nos arreglaron las cadenas de las sillas. Ahora las oigo todas las "
		+ "noches."
	),
	"CEN-TEA":
	(
		"El guardarropa sigue lleno. Cuando nos pidieron mantas para el "
		+ "hospital, descosimos el telón. Dejamos los abrigos por si volvían."
	),
	"ZC-05":
	(
		"Cerraron la puerta desde dentro y pintaron la hora sobre la chapa. La "
		+ "pintura seguía húmeda cuando llegué con los recambios."
	)
}


func build(id: String) -> void:
	var district := id.get_slice("-", 0)
	var color: Color = preload("res://scripts/world/quarters/frontage.gd").PAINT[district]
	var at := Vector3(1.62, 2.08, .765)
	box(at, Vector3(2.34, 1.63, .13), WOOD)
	box(at + Vector3.BACK * .085, Vector3(2.19, 1.5, .065), color)
	var title: String = SIGNS[district]
	if id == "BLQ-ESC":
		title = "КЛАСС  4"
	if id == "OBR-03":
		title = "МУКА"
	if id == "BLQ-07":
		title = "АПТЕКА"
	signboard(at + Vector3(0, .524, .139), title, 1.83, PAPER, &"rotulo", .335)
	box(at + Vector3(0, .316, .138), Vector3(1.97, .026, .018), GOLD)
	if district == "BLQ" and id != "BLQ-07":
		if id == "BLQ-ESC":
			signboard(
				at + Vector3(0, .06, .148), "ИРА     САША     АНЯ", 1.86, PAPER, &"manuscrita", .22
			)
			for j in 3:
				var pin := at + Vector3((j - 1) * .61, -.19, .17)
				rod(pin, pin + Vector3(0, .09, .17), .038, GOLD)
				if j != 1:
					box(
						pin + Vector3(0, -.25, .09),
						Vector3(.14, .52, .089),
						GOLD if j == 2 else RED
					)
		else:
			for i in 3:
				var pin := at + Vector3(.63 * (i - 1), -.21, .146)
				box(pin, Vector3(.56, .72, .041), PAPER, .08 * i)
				for k in 6:
					box(pin + Vector3(0, .21 - .062 * k, .025), Vector3(.36, .013, .01), WOOD)
		finish()
		return
	match district:
		"PLZ", "CEN":
			for i in 12:
				var pin := at + Vector3((i % 6 - 2.5) * .326, .219 - floori(i / 6.) * .466, .185)
				box(pin, Vector3(.062, .061, .117), GOLD)
				if i == 3 or rng.randf() < .13:
					continue
				if district == "CEN":
					ring(pin + Vector3(0, -.052, .069), .066, .018, GOLD, 10)
					box(pin + Vector3(0, -.187, .073), Vector3(.037, .18, .02), PAPER, .071 * i)
					box(pin + Vector3(.034, -.27, .08), Vector3(.09, .034, .02), GOLD)
				else:
					box(
						pin + Vector3(0, -.15, .066), Vector3(.177, .276, .026), PAPER, .12 * sin(i)
					)
					for j in 3:
						box(pin + Vector3(0, -.11 - .04 * j, .087), Vector3(.127, .012, .015), INK)
			if id == "CEN-HOT":
				signboard(at + Vector3(.167, -.107, .19), "16", .21, GOLD, &"maquina", .14)
		"BLQ", "HOS":
			for j in 2:
				var y := 1.52 + .39 * j
				box(Vector3(1.62, y, .984), Vector3(2.18, .042, .29), WOOD)
				for k in 13:
					if rng.randf() < .25:
						continue
					var p := Vector3(.693 + .152 * k, y + .143, 1.)
					var shade := PAPER if k % 3 == 1 else RUST.darkened(.38)
					box(p, Vector3(.093, .204, .093), shade)
					box(p + Vector3.UP * .123, Vector3(.065, .052, .065), METAL)
					box(
						p + Vector3.BACK * .05,
						Vector3(.092, .086, .014),
						PAPER if k % 2 == 1 else RED
					)
			if district == "HOS":
				for i in 4:
					box(
						Vector3(-5.43 + i * .19, 1.81, -2.08),
						Vector3(.186, 2.1, .068),
						SNOW,
						.031 * sin(i)
					)
				rod(Vector3(-4.31, .03, -1.8), Vector3(-4.31, 2.64, -1.8), .048, METAL)
				box(Vector3(-4.31, 2.41, -1.8), Vector3(.54, .041, .04), METAL)
				box(Vector3(-4.12, 2.15, -1.8), Vector3(.196, .41, .073), PAPER)
				rod(Vector3(-4.12, 1.96, -1.8), Vector3(-4.36, .82, -2.27), .021, SNOW)
		"AVM", "PHO":
			var goods := ["СОЛЬ", "ЧАЙ", "ХЛЕБ"] if district == "AVM" else ["ПАРК", "КАТОК", "КАФЕ"]
			for i in 3:
				var tag := at + Vector3((i - 1) * .65, -.2, .17)
				box(tag, Vector3(.55, .737, .033), PAPER, .045 * (i - 1))
				signboard(tag + Vector3(0, .135, .024), goods[i], .42, INK, &"manuscrita", .154)
				signboard(
					tag + Vector3(0, -.116, .024), ["2", "5", "3"][i], .29, RED, &"manuscrita", .32
				)
		"IND", "OBR", "ZC":
			for j in 3:
				var hub := at + Vector3(.652 * (j - 1), -.075, .164)
				ring(hub, .224, .062, METAL, 16)
				ring(hub, .139, .136, PAPER, 16)
				box(hub + Vector3.BACK * .021, Vector3(.134, .142, .035), PAPER)
				rod(hub + Vector3.BACK * .096, hub + Vector3(.116 * (j - 1), .12, .096), .024, RED)
				for k in 3:
					box(
						hub + Vector3(.141 * (k - 1), -.409, .04),
						Vector3(.082, .14, .091),
						GOLD if k == j else INK
					)
			for j in 3:
				var x: float = 2.22 + j * .23
				rod(Vector3(x, 2.92, .74), Vector3(x, 3.12, .74), .084, METAL)
				rod(Vector3(x, 3.12, .74), Vector3(x, 3.12, 5.9), .079, RUST if j == 0 else BLUE)
	finish()


func notices() -> void:
	box(Vector3(1.6, 1.95, .68), Vector3(2.37, 1.54, .1), WOOD)
	for n in 7:
		var p := Vector3(.68 + n * .31, 2.04 + sin(n * 7.7) * .33, .75)
		var angle := .18 * cos(n * 4.2)
		box(p, Vector3(.3, .42, .04), PAPER, angle)
		for j in 5:
			box(
				p + Vector3(0, .11 - j * .049, .026).rotated(Vector3.BACK, angle),
				Vector3(.17 + .05 * cos(j), .01, .012),
				WOOD,
				angle
			)
	finish()

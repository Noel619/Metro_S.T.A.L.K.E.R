extends "res://scripts/world/quarters/detail.gd"
## Vestíbulo conservado como núcleo de escalera. El eje de ampliación sale
## por detrás o gira noventa grados para recorrer los edificios estrechos.
## ancho, fondo, altura libre, acceso lateral, programa, rótulo de paso
const WINGS := {
	"PLZ-07": [12, 31, 4, true, "bank", "CÁMARA"],
	"PLZ-20": [15, 62, 9, true, "rail", "ANDENES"],
	"PLZ-21": [22, 36, 5, false, "rail", "SALIDAS"],
	"BLQ-07": [11, 39, 3.14, true, "shop", "UNIVERSAM"],
	"BLQ-ESC": [13, 20, 3.7, true, "class", "AULAS"],
	"BLQ-TORRE": [14, 10, 3, false, "hotel", "VIVIENDAS"],
	"AVM-01": [42, 67, 8, false, "market", "MERCADO"],
	"AVM-05": [44, 18, 8, false, "theatre", "SALA  1"],
	"AVM-10": [39, 54, 4.5, false, "shop", "ALMACENES"],
	"AVM-12": [63, 43, 9, false, "works", "TALLER"],
	"OBR-01": [37, 30, 9, false, "theatre", "AUDITORIO"],
	"OBR-03": [33, 29, 6, false, "bread", "HORNOS"],
	"OBR-10": [49, 25, 6, false, "fire", "COCHERAS"],
	"OBR-17": [28, 16, 3.4, false, "bank", "DEPÓSITO"],
	"IND-07": [26, 70, 6, false, "works", "ANDENES"],
	"IND-10": [30, 82, 12, true, "works", "FUNDICIÓN"],
	"IND-11": [31, 82, 12, true, "works", "MONTAJE"],
	"IND-18": [18, 28, 3.6, false, "shelter", "REFUGIO"],
	"PHO-04": [11, 8, 5, true, "theatre", "ESCENA"],
	"PHO-06": [11, 5, 4, true, "cafe", "CAFÉ"],
	"PHO-08": [8, 5, 3, true, "cafe", "AJEDREZ"],
	"HOS-01": [14, 40, 3.65, true, "ward", "URGENCIAS"],
	"HOS-02": [13, 24, 3.7, true, "ward", "CONSULTAS"],
	"HOS-04": [10, 24, 3.65, false, "ward", "AISLAMIENTO"],
	"HOS-12": [13, 9, 4, true, "ward", "ANÁLISIS"],
	"CEN-HOT": [14, 55, 3.1, false, "hotel", "HABITACIONES"],
	"CEN-TEA": [42, 58, 12, false, "theatre", "PATIO DE BUTACAS"],
	"CEN-MUS": [11, 12, 4, false, "bank", "COLECCIÓN"],
	"CEN-TEL": [28, 34, 5, false, "bank", "CENTRALITA"],
	"CEN-RAD": [24, 21, 4, false, "bank", "ESTUDIOS"],
	"ZC-01": [13, 12, 3, false, "shelter", "CONTROL"],
	"ZC-05": [19, 37, 3.8, false, "shelter", "MÓDULO  9"],
	"OBR-21": [13, 8, 9, true, "church", "ALMACÉN"],
	"CEN-CAT": [16, 15, 10, true, "church", "NAVE"],
	"BLQ-G7": [11, 16, 3.4, true, "class", "CAMPANILLA"],
	"BLQ-G21": [11, 15, 3.4, true, "class", "ESTRELLITA"],
	"AVM-23": [11, 13, 3.4, false, "class", "ARDILLA"],
	"OBR-04": [12, 23, 3.6, true, "class", "AULAS"],
	"BLQ-CAL": [16, 9, 7, true, "works", "CALDERAS"],
	"BLQ-BYT": [25, 12, 4, false, "shop", "SERVICIOS"],
	"BLQ-GA1": [10, 34, 3, true, "garage", "GARAJES"],
	"BLQ-GA2": [10, 32, 3, true, "garage", "TALLER"],
	"BLQ-GA3": [9, 23, 3, false, "garage", "GARAJES"],
	"BLQ-GA4": [9, 60, 3, true, "garage", "GARAJES"],
	"AVM-06": [10, 48, 3, false, "garage", "TALLER"],
	"AVM-21": [9, 17, 3, true, "garage", "GARAJES"],
	"AVM-12B": [12, 26, 3.8, true, "bank", "OFICINA"],
	"AVM-22": [10, 8, 4, true, "garage", "REPUESTOS"],
	"AVM-18": [12, 17, 4, true, "cafe", "CLUB"],
	"OBR-03B": [11, 17, 5, true, "depot", "HARINA"],
	"OBR-07": [25, 21, 4, false, "ward", "BAÑOS"],
	"OBR-18": [18, 14, 3, false, "garage", "GARAJES"],
	"IND-02": [32, 33, 7, true, "garage", "GARAJE"],
	"IND-03B": [20, 44, 6, false, "depot", "ÁRIDOS"],
	"IND-04": [10, 12, 4.9, true, "works", "TENSIÓN"],
	"IND-12": [29, 81, 12, true, "works", "MECANIZADO"],
	"IND-09": [31, 40, 9, true, "works", "FORJA"],
	"IND-09B": [15, 13, 6, true, "works", "COMPRESORES"],
	"IND-09D": [19, 31, 7, true, "depot", "MODELOS"],
	"IND-13": [13, 27, 3.7, true, "bank", "PERSONAL"],
	"IND-13B": [14, 14, 4, true, "ward", "LABORATORIO"],
	"IND-14": [19, 15, 5, true, "cafe", "COMEDOR"],
	"IND-14B": [20, 25, 5, true, "garage", "GARAJE"],
	"IND-16": [31, 37, 7, true, "works", "TALLERES"],
	"IND-20": [27, 40, 7, true, "depot", "SECTOR  1"],
	"IND-21": [28, 41, 7, true, "depot", "SECTOR  2"],
	"IND-22": [23, 32, 6, true, "depot", "SECTOR  3"],
	"IND-23": [26, 20, 11, false, "depot", "SILOS"],
	"IND-30": [43, 43, 14, false, "works", "TURBINAS"],
	"IND-35": [18, 14, 5, true, "works", "BOMBAS"],
	"IND-36": [27, 16, 5, false, "works", "FILTROS"],
	"IND-40": [26, 17, 5, false, "bank", "CONTROL"],
	"HOS-03": [12, 18, 3.5, true, "ward", "MATERNIDAD"],
	"HOS-10": [12, 43, 3.6, false, "hotel", "RESIDENCIA"],
	"HOS-05": [11, 6, 4, true, "ward", "MORGUE"],
	"HOS-06": [15, 8, 7, true, "works", "CALDERAS"],
	"HOS-07": [9, 11, 4, true, "garage", "AMBULANCIAS"],
	"HOS-11": [16, 8, 5, true, "cafe", "COCINA"],
	"HOS-13": [12, 17, 4, true, "depot", "FARMACIA"],
	"CEN-GAL": [11, 25, 4, true, "shop", "GALERÍA"],
	"CEN-COM": [32, 31, 3.6, false, "bank", "COMISARIADO"],
	"CEN-HOT2": [18, 16, 4, false, "cafe", "RESTAURANTE"],
	"CEN-BIB": [29, 22, 5, false, "library", "HEMEROTECA"],
	"CEN-FLU": [15, 21, 5, true, "rail", "MUELLES"],
	"CEN-GL3": [8, 6, 3, true, "garage", "GARAJE"]
}
const PLASTER := Color("#ad9e86")
const TILE := Color("#6c6b60")
const CHAR := Color("#352f2d")
var code: String
var use: String
var width: float
var depth: float
var ceiling: float
var tone: Color
var scenery := MeshBuffer.new()
var space: Node3D


## Los índices son persistentes. Los nuevos edificios se añaden al final de WINGS.
static func slot(index: int, y: float) -> Vector3:
	return Vector3(index % 8 * 162, y, -420. - floori(index / 8.) * 154.)


static func side(id: String) -> bool:
	return WINGS.has(id) and WINGS[id][3]


static func supply(room: Node3D, id: String, index: int) -> Vector3:
	if index < 2 or not WINGS.has(id):
		return room.position + Vector3(-4 + index * .76, .37, -3.85)
	var cfg: Array = WINGS[id]
	var available := float(cfg[1]) - (4.8 if cfg[4] == "theatre" else .75)
	var z: float = -available * (.41 if index == 2 else .86)
	var x := .81 if index == 2 else -.87
	return room.get_node("Nave").to_global(Vector3(x, .36, z))


static func nearest_vent(wing: Node3D, id: String, source: Vector3) -> Vector3:
	var depth := float(WINGS[id][1])
	var pitch := depth / maxi(1, roundi(depth / 6.7))
	var z := clampf(-wing.to_local(source).z, .01, depth - .01)
	return wing.to_global(Vector3(1.42, 0, -(floorf(z / pitch) + .5) * pitch))


static func fits(room: Node3D, at: Vector3) -> bool:
	var rel := at - room.position
	if absf(rel.x) < 9 and absf(rel.z) < 9:
		return true
	var wing := room.get_node_or_null("Nave") as Node3D
	if wing == null:
		return false
	var p := wing.transform.affine_inverse() * rel
	var cfg: Array = WINGS[room.name]
	return absf(p.x) < float(cfg[0]) * .5 + 2. and p.z < 2 and p.z > -float(cfg[1]) - 2.


func build(owner: Node3D, id: String) -> void:
	code = id
	var cfg: Array = WINGS[id]
	width = cfg[0]
	depth = cfg[1]
	ceiling = cfg[2]
	use = cfg[4]
	tone = preload("res://scripts/world/quarters/frontage.gd").PAINT[id.get_slice("-", 0)]
	space = owner
	root.name = "Nave"
	root.position = Vector3(-6, 0, 2.55) if side(id) else Vector3(-.38, 0, -6)
	root.rotation.y = PI * .5 if side(id) else 0.
	var half := width * .5
	var center := Vector3(0, 0, -depth * .5)
	space._surface(root, center + Vector3.DOWN * .13, Vector3(width, .26, depth), TILE)
	if use != "market":
		space._surface(
			root, center + Vector3.UP * (ceiling + .14), Vector3(width, .26, depth), CHAR
		)
	for s in [-1, 1]:
		_wall(Vector3(s * half, 0, -depth * .5), .24, depth)
		_wall(Vector3(s * (half + 1.12) * .5, 0, 0), half - 1.12, .21)
		box(Vector3(s * 1.14, 1.25, 0), Vector3(.21, 2.54, .39), tone)
	_wall(Vector3(0, 0, -depth), width, .21)
	space._surface(
		root, Vector3(0, (ceiling + 2.45) * .5, 0), Vector3(2.24, ceiling - 2.45, .21), tone
	)
	signboard(Vector3(0, 2.77, .161), cfg[5], 2.16, PAPER, &"rotulo", .29)
	space._text(root, Vector3(0, 2.73, -.16), "SALIDA", .006, PAPER, PI)
	var rows := maxi(1, roundi(depth / 6.7))
	var pitch := depth / rows
	for j in rows:
		var z := -(j + .5) * pitch
		_structure(z, j)
		if id in ["BLQ-07", "CEN-HOT", "HOS-01"]:
			var grate := Vector3(1.42, .014, z)
			scenery.add_box(grate, Basis.from_scale(Vector3(.37, .012, .48)), INK.srgb_to_linear())
			for k in 7:
				scenery.add_box(
					grate + Vector3(0, .013, .127 * (k - 3)),
					Basis.from_scale(Vector3(.364, .011, .027)),
					TILE.srgb_to_linear()
				)
		match use:
			"church":
				_nave(z, j)
			"depot", "garage", "library":
				_racks(z, j)
			"market":
				_stalls(z, j)
			"theatre":
				_seats(z, j)
			"rail":
				_waiting(z, j)
			"ward", "hotel", "class":
				_rooms(z, pitch, j)
			"works", "fire", "bread":
				_factory(z, j)
			"shop", "shelter", "bank", "cafe":
				_stores(z, j)
		if j % 2 == 0:
			prop("cascotes_b", Vector3(1.83, .02, z), .43 * j)
	if use == "theatre":
		_stage()
	if use == "market":
		_vault()
	if use == "church":
		_chancel()
	if use == "hotel":
		box(Vector3(0, .017, -depth * .5), Vector3(2.32, .028, depth - .76), RED.darkened(.3))
		for s in [-1, 1]:
			var p := Vector3(s * 1.6, 1.26, -depth + .22)
			box(p, Vector3(2.4, 2.57, .23), METAL)
			for n in [-1, 1]:
				box(p + Vector3(n * .49, -.1, .14), Vector3(.94, 2.3, .09), TILE)
			signboard(
				p + Vector3(0, 1.19, .145),
				"ЛИФТ   " + str(1 if s < 0 else 2),
				1.25,
				PAPER,
				&"maquina",
				.14
			)
	var body := StaticBody3D.new()
	var col := CollisionShape3D.new()
	var shape := ConcavePolygonShape3D.new()
	shape.backface_collision = true
	shape.set_faces(solid.faces())
	col.shape = shape
	body.add_child(col)
	root.add_child(body)
	solid.append(scenery)
	finish(null, 144)


func _wall(p: Vector3, w: float, d: float) -> void:
	space._surface(root, p + Vector3.UP * ceiling * .5, Vector3(w, ceiling, d), PLASTER)
	space._surface(root, p + Vector3.UP * .65, Vector3(w + .067, 1.3, d + .067), tone, false)


func _structure(z: float, j: int) -> void:
	var structural := solid
	var h := ceiling
	var cool := use in ["ward", "shelter", "class", "works"]
	for s in [-1, 1]:
		var x: float = width * .5 * s
		if width > 18. and use != "theatre":
			box(Vector3(x * .68, h * .49, z), Vector3(.49, h, .51), METAL)
			box(Vector3(x * .68, .51, z), Vector3(.71, 1.02, .73), tone)
		solid = scenery
		if use not in ["theatre", "shelter"]:
			var at := Vector3(x - s * .21, minf(h * .62, 3.6), z)
			var glass = space._box(root, at, Vector3(.08, 1.62, 2.43), PLASTER, false)
			glass.material_override = space._glass
			for k in [-1, 0, 1]:
				box(at + Vector3(-.07 * s, 0, k * 1.18), Vector3(.16, 1.87, .091), METAL)
				box(at + Vector3(-.07 * s, k * .81, 0), Vector3(.16, .068, 2.55), WOOD)
		var lane: float = minf(1.23, width * .13) * s
		box(
			Vector3(lane, .044 if use == "hotel" else .013, z),
			Vector3(.081, .018, 3.5),
			GOLD if cool else PAPER.darkened(.41)
		)
		solid = structural
	solid = scenery
	box(Vector3(0, h - .19, z), Vector3(width, .32, .28), WOOD if use == "market" else METAL)
	for s in [-1, 1]:
		var x: float = s * width * .22
		var c := Vector3(x, minf(h - .52, 5.8), z)
		rod(c, Vector3(x, h - .08, z), .035, INK)
		box(c, Vector3(1.21, .146, .46), METAL)
		box(c + Vector3.DOWN * .092, Vector3(1.06, .05, .34), PAPER)
		if j % 2 == 0 or width > 16:
			space._light(
				root,
				c + Vector3.DOWN * .35,
				Color("#a2d9e6") if cool else Color("#ffcc87"),
				1.26,
				clampf(width * .54, 8., 17.)
			)
	if j % 2 == 1 or width <= 16:
		space._light(root, Vector3(0, minf(h - .48, 4.8), z), Color("#b2c8dc"), .87, 11.)
	solid = structural


func _waiting(z: float, j: int) -> void:
	for s in [-1, 1]:
		var x: float = s * width * .28
		prop("banco_estacion", Vector3(x, .01, z), PI if s < 0 else 0.)
		prop("maletas", Vector3(x + .31, .02, z + 1.03), rng.randf_range(-.62, .38))
		box(Vector3(x, .31, z), Vector3(2.36, .61, .47), WOOD)
		if j % 2 == 1:
			box(Vector3(x, ceiling * .5, z - 1.72), Vector3(.69, ceiling, .65), PLASTER)
			box(Vector3(x, .57, z - 1.72), Vector3(.94, 1.14, .93), GOLD)
	var pos := Vector3(0, 3.48, z)
	box(pos, Vector3(3.37, .83, .23), BLUE)
	signboard(pos + Vector3.BACK * .135, "ПУТЬ   %02d" % (j + 1), 2.83, PAPER, &"rotulo", .47)
	for s in [-1, 1]:
		rod(pos + Vector3.RIGHT * s, Vector3(s, ceiling, z), .046, INK)


func _stalls(z: float, j: int) -> void:
	for k in [-2, -1, 1, 2]:
		var x: float = k * width * .197
		var ash: bool = j % 4 == 1 and k < 0
		var c := CHAR if ash else WOOD
		box(Vector3(x, .48, z), Vector3(4.21, .96, 1.23), c)
		box(Vector3(x, .99, z), Vector3(4.39, .12, 1.36), METAL)
		for s in [-1, 1]:
			box(Vector3(x + s * 2., 1.38, z - .36), Vector3(.106, 2.76, .13), c)
		if not ash:
			for n in 8:
				box(
					Vector3(x + (n - 3.5) * .54, 2.63, z),
					Vector3(.54, .075, 2.61),
					RED if n % 2 else PAPER,
					0,
					.18
				)
			for n in 3:
				box(
					Vector3(x + (n - 1) * .96, 1.23, z),
					Vector3(.79, .35, .84),
					WOOD.lightened(.08 * n)
				)
		else:
			rod(Vector3(x - 2., 2.7, z), Vector3(x + 1.91, 1.18, z), .13, CHAR)
		if abs(k) == 1:
			prop("caja_madera" if not ash else "escombros", Vector3(x, .04, z + 1.45), j * .61)


func _vault() -> void:
	# El extradós roto se ve desde la calle. Dentro, ventanales en la linterna.
	for k in 16:
		var a := PI * k / 16.
		var b := PI * (k + 1) / 16.
		var u := Vector3(cos(a) * width * .5, ceiling + 11.7 * sin(a), 0)
		var v := Vector3(cos(b) * width * .5, ceiling + 11.7 * sin(b), 0)
		for n in 8:
			var p := Vector3.FORWARD * n * depth / 8.
			var q := Vector3.FORWARD * (n + 1) * depth / 8.
			var light := k in [7, 8] or (n == 3 and k > 4 and k < 10)
			var tint := Color("#9aafba") if light else TILE
			solid.add_face([u + p, v + p, v + q, u + q], Vector3.DOWN, [tint.srgb_to_linear()])
			rod(u + p, v + p, .24, METAL)
			if k % 2 == 0:
				rod(u + p, u + q, .21, WOOD)
		for end in [0., -depth]:
			var p := Vector3(0, 0, end)
			solid.add_face(
				[u + p, v + p, Vector3(0, ceiling, end)],
				Vector3.BACK if end < 0 else Vector3.FORWARD,
				[TILE.srgb_to_linear()]
			)
	space._light(root, Vector3(0, 14, -depth * .49), Color("#bdd9f0"), 4., 26.)
	for j in 6:
		var z := -(j + .5) * depth / 6
		for k in 12:
			var a := PI * k / 12.
			var b := PI * (k + 1) / 12.
			rod(
				Vector3(cos(a) * width * .49, 3.9 + 3.88 * sin(a), z),
				Vector3(cos(b) * width * .49, 3.9 + 3.88 * sin(b), z),
				.21,
				PATINA
			)
	space._light(root, Vector3(1, 6, -depth * .49), Color("#bbcfee"), 3., 18.)


func _rooms(z: float, pitch: float, j: int) -> void:
	for s in [-1, 1]:
		var x: float = s * 2.03
		var w := width * .5 - 2.1
		var p := Vector3(s * (2.1 + w * .5), 0, z)
		box(Vector3(x, ceiling * .5, z - pitch * .17), Vector3(.17, ceiling, pitch * .66), tone)
		box(Vector3(x, ceiling * .5, z + pitch * .477), Vector3(.17, ceiling, pitch * .067), tone)
		box(Vector3(x, ceiling - .42, z + pitch * .31), Vector3(.19, .84, pitch * .31), PLASTER)
		box(p + Vector3(0, ceiling * .5, -pitch * .5), Vector3(w, ceiling, .18), PLASTER)
		box(Vector3(x, 1.29, z - pitch * .18), Vector3(.23, 2.52, pitch * .58), PLASTER)
		var number := "%02d" % (2 * j + (1 if s < 0 else 2))
		if use == "hotel":
			box(Vector3(x * .923, .56, z - pitch * .175), Vector3(.19, 1.12, pitch * .62), WOOD)
			for k in 7:
				box(
					Vector3(x * .863, .54, z + (k - 5) * pitch * .078),
					Vector3(.043, 1.05, .055),
					GOLD
				)
			if j % 2 == 0:
				prop("maletas", Vector3(x * .66, .02, z - .52), j * .28)
		if use == "ward":
			for delta in [.94, 1.25]:
				box(
					Vector3(x * .9, delta, z - pitch * .18), Vector3(.11, .091, pitch * .62), PATINA
				)
			for size in [Vector3(.055, .62, .16), Vector3(.059, .16, .62)]:
				box(Vector3(x * .9, 1.88, z - pitch * .2), size, RED)
		if use == "class":
			for i in 3:
				var paper := Vector3(x * .89, 1.63, z - i * .73 - .54)
				box(paper, Vector3(.043, .62, .51), PAPER)
				for n in 4:
					box(paper + Vector3(-s * .04, .18 - .077 * n, 0), Vector3(.024, .029, .3), BLUE)
				box(paper + Vector3(-s * .04, -.15, 0), Vector3(.029, .16, .14), RED)

		var sign := Vector3(s * 1.88, 2.31, z + .04)
		box(sign, Vector3(.45, .39, .14), BLUE)
		signboard(sign + Vector3.BACK * .083, number, .38, PAPER, &"rotulo", .22)
		if use == "class":
			box(p + Vector3(0, 1.61, -pitch * .5 + .19), Vector3(w * .81, 1.42, .13), PATINA)
			signboard(
				p + Vector3(0, 1.59, -pitch * .5 + .28),
				"12  +  9   =   ?",
				w * .66,
				PAPER,
				&"manuscrita",
				.41
			)
			for i in 3:
				box(p + Vector3(0, .41, -1.42 + i * 1.48), Vector3(w * .62, .81, .56), WOOD)
				box(p + Vector3(0, .23, -.76 + i * 1.48), Vector3(w * .54, .44, .34), BLUE)
		else:
			for n in 2 if use == "ward" else 1:
				var bed := p + Vector3(.48 * s, .01, -pitch * .27 + n * pitch * .39)
				prop("catre", bed, PI * .5)
				box(bed + Vector3.UP * .21, Vector3(1.87, .43, .76), METAL)
				if use == "ward":
					rod(bed + Vector3(.91, 0, .54), bed + Vector3(.91, 2.44, .54), .046, METAL)
					box(bed + Vector3(.91, 2.05, .54), Vector3(.17, .39, .12), PAPER)
				else:
					prop("maletas", p + Vector3(0, .025, .34), j * .57)


func _seats(z: float, j: int) -> void:
	if z < -depth + 5.:
		return
	var count := mini(14, maxi(2, int(width * .35)))
	for s in [-1, 1]:
		for i in count:
			if rng.randf() < .16:
				continue
			var p := Vector3(s * (1.93 + i * .94), .43, z)
			box(p, Vector3(.83, .22, .74), RED)
			box(p + Vector3(0, .43, .36), Vector3(.83, .94, .16), RED.darkened(.26), .03 * j, .08)
			box(p + Vector3.DOWN * .21, Vector3(.56, .39, .51), WOOD)
	if j % 2 == 1:
		prop("escombros", Vector3(-width * .33, .03, z + .68), j * .6)


func _stage() -> void:
	var p := Vector3(0, 0, -depth + 1.84)
	var w := width * .74
	box(p + Vector3.UP * .44, Vector3(w, .88, 3.58), WOOD)
	box(
		p + Vector3(0, ceiling * .5, -1.16),
		Vector3(w * .8, ceiling * .71, .32),
		PAPER.darkened(.12)
	)
	for s in [-1, 1]:
		for i in 8:
			box(
				p + Vector3(s * (w * .43 - i * w * .014), ceiling * .5, .1 + .24 * sin(i * 2.4)),
				Vector3(w * .021, ceiling, .49),
				RED.darkened(.14 + .05 * i)
			)
	for i in 3:
		box(p + Vector3(0, .116 + i * .251, 2.74 - i * .36), Vector3(3.52, .251, .48), WOOD)
	if code == "CEN-TEA":
		for i in 6:
			var x: float = rng.randf_range(4., width * .38)
			rod(Vector3(x, .1, -33), Vector3(x + 2.38, ceiling, -44. + i * .83), .47, WOOD)
			prop("escombros_grande", Vector3(x, .03, -32. + i * .72), .24 * i)
	space._light(root, p + Vector3(0, ceiling * .62, 3.14), Color("#ffb77c"), 2.1, 12.)


func _factory(z: float, j: int) -> void:
	for s in [-1, 1]:
		var x: float = s * width * .24
		var p := Vector3(x, 0, z)
		if use == "fire":
			for n in 4:
				var q := p + Vector3((n - 1.5) * 1.34, 0, 0)
				box(q + Vector3.UP * 1.14, Vector3(1.26, 2.28, .82), RED)
				for t in 4:
					box(q + Vector3(0, 1.64 + t * .11, .41), Vector3(.93, .06, .08), INK)
				if n % 2 == 0:
					ring(q + Vector3(0, .82, .49), .54, .13, PAPER, 16)
			prop("neumatico", p + Vector3(2.73, .05, 1.66), .13 * j)
		else:
			box(
				p + Vector3.UP * 1.45,
				Vector3(width * .23, 2.91, 3.03),
				CHAR if use == "bread" else PATINA.darkened(.2)
			)
			for k in [-1, 1]:
				var q := p + Vector3(width * .052 * k, 1.33, 1.55)
				box(q, Vector3(width * .088, 1.6, .15), INK)
				if use == "bread":
					for i in 4:
						box(
							q + Vector3(0, i * .36 - .55, .11),
							Vector3(width * .086, .064, .43),
							METAL
						)
				else:
					ring(q + Vector3(0, .01, .17), .6, .14, RED, 16)
					box(q + Vector3(0, 0, .18), Vector3(.097, 1.18, .13), RED, j * .615)
			for n in 3:
				rod(p + Vector3(n * .61, 2.86, 0), p + Vector3(n * .61, ceiling, 0), .44, RUST)
			prop("bidon", p + Vector3(width * .15, .05, 1.6), .61 * j)
	if j % 2 == 0:
		box(Vector3(0, ceiling - 1.1, z), Vector3(width, .76, .51), GOLD)
		rod(Vector3(2., ceiling - 1.1, z), Vector3(2., ceiling * .44, z), .076, METAL)
		ring(Vector3(2., ceiling * .44, z), .34, .1, METAL)
	if code == "IND-11" and j == 4:
		rod(Vector3(-width * .45, ceiling, z), Vector3(3, .54, z - 3.1), .8, GOLD)


func _stores(z: float, j: int) -> void:
	for s in [-1, 1]:
		var p := Vector3(s * width * .29, 0, z)
		match use:
			"cafe":
				box(p + Vector3.UP * .43, Vector3(1.83, .81, .78), WOOD)
				prop("silla_vieja", p + Vector3(0, .02, 1.04), .13 * j)
				prop("samovar", p + Vector3(0, .87, 0))
			"shelter":
				for i in 2:
					prop("catre", p + Vector3(0, 1.33 * i, 0), PI * .5)
					box(p + Vector3(0, 1.33 * i + .25, 0), Vector3(1.92, .39, .75), METAL)
				for k in [-1, 1]:
					rod(p + Vector3.RIGHT * k, p + Vector3(k, 2.3, 0), .068, BLUE)
				prop("caja_madera", p + Vector3(0, .02, -1.67))
			_:
				box(p + Vector3.UP * .91, Vector3(3.21, 1.89, .62), METAL)
				for i in 4:
					box(
						p + Vector3(0, .32 + .412 * i, .35),
						Vector3(3.08, .34, .17),
						WOOD if use == "bank" else INK
					)
					for n in 7:
						if rng.randf() > .48:
							box(
								p + Vector3(.43 * (n - 3), .32 + .412 * i, .54),
								Vector3(.23, .193, .13),
								PAPER if n % 2 == 1 else RUST
							)
				prop("caja_carton", p + Vector3(0, .02, 1.31), j * .52)


func _nave(z: float, j: int) -> void:
	for s in [-1, 1]:
		var x: float = s * width * .29
		box(Vector3(x, ceiling * .36, z), Vector3(.85, ceiling * .72, .79), PLASTER)
		for y in [.38, ceiling * .68]:
			box(Vector3(x, y, z), Vector3(1.22, .63, 1.22), WOOD)
			box(Vector3(x, y + .36, z), Vector3(1.39, .117, 1.38), GOLD)
		if code == "OBR-21":
			for k in 3:
				prop(
					"caja_madera",
					Vector3(x - s * 1.18, .02 + .63 * (k % 2), z + .91 - floori(k / 2.) * 1.38),
					.21 * k
				)
			prop("lena", Vector3(x + .56 * s, .01, z + 1.48), .19)
		else:
			prop("escombros", Vector3(x - .51 * s, .02, z + .9), .33 * j)
			box(Vector3(x - s * 1.7, .47, z + 1.4), Vector3(2.81, .13, .49), WOOD, .036 * j)
			box(Vector3(x - s * 1.7, .78, z + 1.66), Vector3(2.81, .62, .094), WOOD)
	for i in 20:
		var a := PI * i / 20
		var b := PI * (i + 1) / 20
		var r := width * .29
		var y := ceiling * .68
		rod(
			Vector3(cos(a) * r, y + sin(a) * ceiling * .29, z),
			Vector3(cos(b) * r, y + sin(b) * ceiling * .29, z),
			.51,
			PLASTER,
			.74
		)


func _chancel() -> void:
	var m := Vector3(0, ceiling * .62, -depth + .29)
	ring(m, 2.24, .31, GOLD, 36)
	for j in 12:
		var a := TAU * j / 12.
		rod(m, m + Vector3(cos(a), sin(a), 0) * 2.18, .097, WOOD)
	for i in [-1, 1]:
		box(m + Vector3(i * 4., -1.41, 0), Vector3(1.65, 4.7, .28), BLUE)
		for y in [-.21, -2.89]:
			box(m + Vector3(i * 4., y, .19), Vector3(1.7, .066, .17), GOLD)
	space._light(root, m + Vector3.BACK * 1.1, Color("#eac989"), 1.86, 9.)


func _racks(z: float, j: int) -> void:
	for s in [-1, 1]:
		var p := Vector3(s * maxf(width * .24, 2.17), 0, z)
		if use == "garage":
			box(p + Vector3.UP * .47, Vector3(.93, .94, 2.52), BLUE)
			box(p + Vector3.UP * .97, Vector3(1.08, .11, 2.71), WOOD)
			prop("neumatico", p + Vector3(0, .01, 1.84), .52 * j)
			prop("chatarra_cobre", p + Vector3(0, 1.05, .43), .65 * j)
			if j % 2:
				prop("bidon", p + Vector3(.61 * s, 0, -1.82))
		else:
			var span := 2.54 if use == "library" else 1.89
			for end in [-1, 1]:
				box(
					p + Vector3(0, ceiling * .36, end * span),
					Vector3(1.51, ceiling * .72, .17),
					METAL
				)
			for k in 4:
				box(
					p + Vector3(0, .14 + k * .82, 0),
					Vector3(1.55, .11, span * 2),
					WOOD if use == "library" else BLUE
				)
				if use == "library":
					for n in 28:
						if rng.randf() > .19:
							var h := rng.randf_range(.36, .63)
							box(
								p + Vector3(-s * .38, .19 + k * .82 + h * .5, (n - 13.5) * .17),
								Vector3(.72, h, .155),
								[WOOD, RED, PAPER, BLUE][rng.randi() % 4]
							)
				else:
					for n in 4:
						if rng.randf() > .25:
							box(
								p + Vector3(0, .49 + k * .82, n * .91 - 1.36),
								Vector3(1.12, .58, .82),
								WOOD.lightened(rng.randf() * .21)
							)
			prop(
				"papeles" if use == "library" else "caja_madera",
				p + Vector3(-s * 1.28, .04, 1.61),
				.18 * j
			)

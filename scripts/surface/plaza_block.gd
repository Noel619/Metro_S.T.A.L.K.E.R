class_name PlazaBlock
extends InteriorMesh
## Las dos Casas Curvas, el Banco y los bloques rectos de La Plaza. El marco de la
## escalera tiene +x a lo largo del edificio y +z hacia su entrada principal.
## La planta se recorta contra la huella real, también en las alas curvas.

const POST: String = "PLZ-01"
const SHOP: String = "PLZ-05"
const BANK: String = "PLZ-07"
const BLOCKS: PackedStringArray = [
	POST, SHOP, BANK, "PLZ-10", "PLZ-15", "PLZ-16", "PLZ-17", "PLZ-18", "PLZ-22"
]
const SIGNS: Dictionary = {
	POST: "CORREOS   Nº 1", SHOP: "GASTRONOM   Nº 1", BANK: "BANCO DEL ESTADO"
}
const STREET: float = 0.22
const FIRST: float = 4.0
const STOREY: float = 3.4
const CELLAR: float = -4.2
const RUN: float = 3.6
const HALF: float = 1.15
const SHAFT: Rect2 = Rect2(-RUN, -HALF, RUN * 2.0, HALF * 2.0)
const LEAF: Vector3 = Vector3(1.18, 2.18, 0.05)
const RED: Color = Color("#834331")

var _key: String
var _title: String
var _origin: Vector2
var _floors: int
var _outline: PackedVector2Array
var _base: Transform3D
var _entries: Array[Transform3D] = []
var _doors: Array[Dictionary] = []
var _spots: Array[Dictionary] = []
var _passages: Array[Dictionary] = []


## El relieve original incluye montones de cascotes sobre las fachadas. En los
## bloques abiertos, apartarlos hasta el borde de la acera antes de triangular
## evita que asomen en la cocina o dejen una puerta enterrada.
static func clear_foundations(plan: CityPlan) -> void:
	var step: float = plan.relief_resolution
	for building: Dictionary in plan.data["edificios"]:
		if building["id"] not in BLOCKS:
			continue
		var outline: PackedVector2Array = CityPlan.ring(building["huella"][0])
		for poly: PackedVector2Array in Geometry2D.offset_polygon(outline, 4.5):
			var bounds: Rect2 = Rect2(poly[0], Vector2.ZERO)
			for p: Vector2 in poly:
				bounds = bounds.expand(p)
			var start: Vector2i = Vector2i((bounds.position / step).floor())
			var end: Vector2i = Vector2i((bounds.end / step).ceil())
			for y: int in range(start.y, end.y):
				for x: int in range(start.x, end.x):
					var point: Vector2 = (Vector2(x, y) + Vector2(0.5, 0.5)) * step
					if Geometry2D.is_point_in_polygon(point, poly):
						var index: int = y * plan.relief_size.x + x
						plan.heights[index] = plan.transit_heights[index]


## El punto medio de la curva está a medio camino entre sus dos radios.
static func stair_frame(id: String, center: Vector2, outline: PackedVector2Array) -> Transform3D:
	var axis: Vector2 = CityGeometry.long_axis(outline)
	var pivot: Vector2 = center
	if id in [POST, SHOP]:
		var radial: Vector2 = (center - Vector2(430, 330)).normalized()
		pivot = Vector2(430, 330) + radial * 94.0
		axis = Vector2(radial.y, -radial.x)
	var x: Vector3 = CityPlan.to_world(axis)
	return Transform3D(Basis(x, Vector3.UP, x.cross(Vector3.UP)), CityPlan.to_world(pivot - center))


## El terreno se corta algo más que el ojo de la escalera, bajo el forjado de la planta baja.
static func excavation(building: Dictionary) -> Rect2:
	var center: Vector2 = Vector2(building["centro"][0], building["centro"][1])
	var stairs_frame: Transform3D = stair_frame(
		building["id"], center, CityPlan.ring(building["huella"][0])
	)
	var bounds: Rect2 = Rect2(center + CityPlan.to_plan(stairs_frame.origin), Vector2.ZERO)
	for x: float in [-RUN, RUN]:
		for z: float in [-HALF, HALF]:
			bounds = bounds.expand(center + CityPlan.to_plan(stairs_frame * Vector3(x, 0, z)))
	return Rect2((bounds.position / 2.0).floor() * 2.0, Vector2.ZERO).expand(
		(bounds.end / 2.0).ceil() * 2.0
	)


func prepare(spec: Dictionary, outline: PackedVector2Array, edges: Array[Dictionary]) -> void:
	_origin = spec["origen"]
	_key = spec["clave"]
	_title = SIGNS.get(_key, String(spec["nombre"]).to_upper())
	_floors = spec["pisos"]
	_outline = outline
	_base = stair_frame(_key, _origin, spec["huella"])
	# Dos vanos de las fachadas opuestas, desfasados para que no den a la escalera.
	for side: float in [1.0, -1.0]:
		var best: float = INF
		var target: Vector3 = _base * Vector3(-5.8 * side, 0, 8.0 * side)
		var selected: Dictionary
		var index: int = 0
		for edge: Dictionary in edges:
			var normal: Vector3 = CityPlan.to_world(edge["outward"])
			if normal.dot(_base.basis.z) * side < 0.8:
				continue
			for bay: int in int(edge["bays"]):
				var at: Vector2 = (
					edge["start"] + edge["direction"] * ((bay + 0.5) * float(edge["width"]))
				)
				var score: float = CityPlan.to_world(at - _origin).distance_squared_to(target)
				if score < best:
					best = score
					selected = edge
					index = bay
		selected["ground"][index] = "entrada" if side > 0 else "servicio"


## El mismo vano decide la abertura de la fachada, su colisión, su rótulo y el paso de IA.
func facade(place: Transform3D, program: String) -> void:
	var width: float = place.basis.x.length() * 3.2
	frame = Transform3D(place.basis.orthonormalized(), place * Vector3(1.6, 0, 0))
	var roof: float = height(_floors)
	var entry: bool = program in ["entrada", "servicio"]
	var bottom: float = FIRST if entry else STREET
	# Trasdós del muro. La carpintería de las ventanas se conserva como parte de la fachada.
	var thickness: float = 0.48
	solid.add_box(
		frame * Vector3(0, (roof + bottom) * 0.5, -0.28),
		frame.basis * Basis.from_scale(Vector3(width + 0.03, roof - bottom, thickness) * 0.5),
		Color.WHITE
	)
	for level: int in range(1 if entry else 0, _floors):
		var y: float = height(level)
		box(Vector3(0, y + 0.36, -0.55), Vector3(width, 0.72, 0.14), PAINT, false)
		box(Vector3(0, y + 0.73, -0.56), Vector3(width, 0.06, 0.17), WOOD, false)
		box(Vector3(0, height(level + 1) - 0.24, -0.55), Vector3(width, 0.48, 0.14), PLASTER, false)
		for side: float in [-1.0, 1.0]:
			box(
				Vector3(side * width * 0.415, (y + height(level + 1)) * 0.5, -0.55),
				Vector3(width * 0.17, height(level + 1) - y, 0.14),
				PLASTER,
				false
			)
	beam(Vector3(-width * 0.5, roof, -0.3), Vector3(width * 0.5, roof, -0.3), 0.46, 0.96, STONE)
	beam(
		Vector3(-width * 0.5, roof + 0.96, -0.3),
		Vector3(width * 0.5, roof + 0.96, -0.3),
		0.55,
		0.08,
		IRON,
		false
	)
	if not entry:
		return
	var main: bool = program == "entrada"
	_entries.append(frame)
	var lock: String = ""
	if not main:
		lock = "cadena" if _key == SHOP else "cerradura"
	var gap: float = 1.96 if main else LEAF.x + 0.025
	_opening(width, FIRST - STREET, gap, STREET, -0.29, 0.65)
	var door_id: String = ""
	if not main:
		door_id = _door("patio", Vector3(0, STREET, 0.045), lock)
	sign_at(
		_title if main else "SERVICIO",
		Vector3(0, 3.14, 0.12),
		0,
		maxf(3.5, width) if main else 2.0,
		RED if main else PAINT
	)
	# Del pavimento a la planta baja, sin un escalón que frene al jugador.
	stairs(Vector3(0, -0.21, 1.8), Vector3(0, STREET, -0.02), gap + 0.38, 4)
	var path: PackedVector2Array = []
	for z: float in [-1.5, -0.9, 0.7, 1.3, 1.9]:
		path.append(_origin + CityPlan.to_plan(frame * Vector3(0, 0, z)))
	_passages.append(
		{
			"llegada": path,
			"hueco": PackedVector2Array([_origin + CityPlan.to_plan(frame.origin)]),
			"puerta": door_id
		}
	)
	if main and _key == POST:
		_glass()


func height(level: int) -> float:
	if level < 0:
		return CELLAR
	return STREET if level == 0 else FIRST + (level - 1) * STOREY


func build() -> void:
	frame = _base
	_slabs()
	_cellar()
	for level: int in range(-1, _floors):
		var y: float = height(level)
		var top: float = height(level + 1)
		stairs(Vector3(-RUN, y, 0), Vector3(RUN, top, 0), HALF * 2, 20 if level >= 1 else 24)
		for side: float in [-1.0, 1.0]:
			var z: float = side * (HALF + 0.07)
			beam(Vector3(-RUN, y, z), Vector3(RUN, y, z), 0.13, top - y, PAINT)
			beam(Vector3(-RUN, y + 1.02, z), Vector3(RUN, y + 1.02, z), 0.16, 0.065, BRASS, false)
		var text: String = (
			"SÓTANO" if level < 0 else ("PLANTA BAJA" if level == 0 else "PISO  %d" % level)
		)
		sign_at(text, Vector3(0, y + 1.65, HALF + 0.15), 0, 2.5)
		sign_at(
			"AZOTEA" if level == _floors - 1 else "SUBIDA",
			Vector3(0, y + 1.65, -HALF - 0.15),
			PI,
			2.5
		)
		if level >= 0:
			_rooms(level)
	_roof(height(_floors))
	parent.set_meta(&"kit_puertas", _doors)
	parent.set_meta(&"kit_botin", _spots)
	parent.set_meta(&"kit_pasos", _passages)
	# La rejilla de la manada es horizontal. Que rodee el hueco de la escalera.
	parent.set_meta(&"kit_obstaculos", [_plan_box(SHAFT.grow(0.18))])
	parent.set_meta(&"kit_interiores", Geometry2D.offset_polygon(_outline, -0.85))
	parent.set_meta(&"escalera", _base)
	parent.set_meta(&"entradas", _entries)
	finish()


func _plan_box(rect: Rect2) -> PackedVector2Array:
	var result: PackedVector2Array = []
	for point: Vector2 in [
		rect.position,
		Vector2(rect.end.x, rect.position.y),
		rect.end,
		Vector2(rect.position.x, rect.end.y)
	]:
		result.append(_origin + CityPlan.to_plan(_base * Vector3(point.x, 0, point.y)))
	return result


## Se sustrae el ojo de la escalera a cada triángulo, una vez para todas las alturas.
func _slabs() -> void:
	var well: PackedVector2Array = _plan_box(SHAFT)
	var triangles: PackedInt32Array = CityGeometry.triangulate(_outline)
	for i: int in range(0, triangles.size(), 3):
		var tri: PackedVector2Array = [
			_outline[triangles[i]], _outline[triangles[i + 1]], _outline[triangles[i + 2]]
		]
		for piece: PackedVector2Array in GridClip.subtract(tri, well):
			var indices: PackedInt32Array = Geometry2D.triangulate_polygon(piece)
			for level: int in _floors + 1:
				var y: float = height(level)
				var color: Color = STONE if level == 0 or level == _floors else Color("#76604c")
				visual.add_cap(piece, indices, y, color.srgb_to_linear(), _origin)
				visual.add_cap(piece, indices, y - 0.14, PLASTER.srgb_to_linear(), _origin, false)
				solid.add_cap(piece, indices, y, Color.WHITE, _origin)


func _opening(width: float, rise: float, gap: float, y: float, z: float, depth: float) -> void:
	for side: float in [-1.0, 1.0]:
		box(
			Vector3(side * (width + gap) * 0.25, y + rise * 0.5, z),
			Vector3((width - gap) * 0.5, rise, depth),
			STONE
		)
		box(
			Vector3(side * (gap + 0.08) * 0.5, y + 1.1, z),
			Vector3(0.08, 2.2, depth + 0.08),
			IRON,
			false
		)
	box(Vector3(0, y + (rise + 2.21) * 0.5, z), Vector3(gap, rise - 2.21, depth), STONE)


func _door(suffix: String, center: Vector3, lock: String) -> String:
	var id: String = _key + "_" + suffix
	_doors.append(
		{
			"id": id,
			"bisagra": frame.translated_local(center - Vector3.RIGHT * LEAF.x * 0.5),
			"tamano": LEAF,
			"pieza": "transformador_puerta",
			"punto": Vector3(1.05, 1.15, 0.06),
			"cierres": {lock: 1.0}
		}
	)
	return id


func _glass() -> void:
	var body: StaticBody3D = StaticBody3D.new()
	body.name = "Cristales"
	body.set_meta(Ground.META, &"cristales")
	var plate: BoxShape3D = BoxShape3D.new()
	plate.size = Vector3(1.9, 0.03, 1.7)
	var holder: CollisionShape3D = CollisionShape3D.new()
	holder.shape = plate
	body.transform = frame.translated_local(Vector3(0, STREET, -1.0))
	body.add_child(holder)
	parent.add_child(body)
	for i: int in 26:
		var pos: Vector3 = Vector3(sin(i * 4.2) * 0.8, 0.018, cos(i * 2.7) * 0.72)
		visual.add_box(
			body.transform * pos,
			(
				frame.basis
				* Basis(Vector3.UP, i * 0.8)
				* Basis.from_scale(Vector3(0.074, 0.009, 0.037))
			),
			Color("#92aca3").srgb_to_linear()
		)


func _cellar() -> void:
	frame = _base.translated_local(Vector3(0, CELLAR, 0))
	box(Vector3(0, -0.12, 0), Vector3(26, 0.24, 11), STONE)
	for side: float in [-1.0, 1.0]:
		box(Vector3(0, 1.9, 5.4 * side), Vector3(26, 3.8, 0.24), STONE)
		box(Vector3(side * 12.9, 1.9, 0), Vector3(0.25, 3.8, 11), STONE)
		box(Vector3(0, 3.1, 4.95 * side), Vector3(25.8, 0.18, 0.18), RED, false)
	for side: float in [-1.0, 1.0]:
		box(Vector3(0, 3.48, 3.1 * side), Vector3(26, 0.2, 3.8), IRON, false)
		box(Vector3(8.35 * side, 3.48, 0), Vector3(9.3, 0.2, 2.4), IRON, false)
	_rack(Vector3(-10, 0, -4.4), "sotano")
	_rack(Vector3(-8, 0, 4.4), "sotano")
	sign_at("SALIDA", Vector3(-12.74, 1.8, 0), PI * 0.5, 2.0)
	if _key == BANK:
		frame = frame * Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(7.2, 0, 0))
		_opening(10.8, 3.45, LEAF.x + 0.02, 0, 0, 0.5)
		_door("camara", Vector3(0, 0, 0.26), "cerradura")
		sign_at("CÁMARA ACORAZADA", Vector3(0, 2.72, 0.29), 0, 3.6, RED)
		frame = _base.translated_local(Vector3(0, CELLAR, 0))
		for side: float in [-1.0, 1.0]:
			_rack(Vector3(10, 0, 4.4 * side), "camara")
		for i: int in 8:
			for j: int in 5:
				box(
					Vector3(12.6, 0.54 + j * 0.37, -2.8 + i * 0.8), Vector3(0.32, 0.34, 0.77), PAINT
				)
				box(
					Vector3(12.43, 0.54 + j * 0.37, -2.8 + i * 0.8),
					Vector3(0.04, 0.075, 0.14),
					BRASS,
					false
				)
	else:
		_rack(Vector3(10, 0, 3.8), "sotano")
	frame = _base


func _roof(y: float) -> void:
	frame = _base.translated_local(Vector3(0, y, 0))
	for side: float in [-1.0, 1.0]:
		box(Vector3(0, 0.5, side * 1.24), Vector3(7.4, 1, 0.18), STONE)
		box(Vector3(0, 1, side * 1.24), Vector3(7.4, 0.1, 0.24), IRON, false)
		box(Vector3(9 * side, 0.65, 3), Vector3(1.6, 1.3, 1.4), STONE)
		box(Vector3(9 * side, 1.31, 3), Vector3(1.8, 0.15, 1.6), IRON)
	box(Vector3(-RUN, 0.5, 0), Vector3(0.16, 1, 2.4), STONE)
	box(Vector3(-9, 3.3, 3), Vector3(0.08, 4, 0.08), IRON, false)
	for k: int in 5:
		box(Vector3(-9, 4.22 + k * 0.25, 3), Vector3(2 - k * 0.25, 0.04, 0.05), IRON, false)
	_spot(Vector3(9, 1.4, 3), "azotea")
	frame = _base


## Extremos de una pared transversal, en el marco de la escalera.
func _section(x: float) -> Vector2:
	var limits: Vector2 = Vector2(INF, -INF)
	var inverse: Transform3D = _base.affine_inverse()
	var a: Vector3 = inverse * CityPlan.to_world(_outline[-1] - _origin)
	for point: Vector2 in _outline:
		var b: Vector3 = inverse * CityPlan.to_world(point - _origin)
		if (a.x <= x) != (b.x <= x):
			var z: float = lerpf(a.z, b.z, (x - a.x) / (b.x - a.x))
			limits = Vector2(minf(limits.x, z), maxf(limits.y, z))
		a = b
	return limits


func _rooms(level: int) -> void:
	var y: float = height(level)
	frame = _base.translated_local(Vector3(0, y, 0))
	if level == 0 and SIGNS.has(_key):
		_business()
	for side: float in [-1.0, 1.0]:
		var x: float = side * (12.0 if level == 0 and SIGNS.has(_key) else 7.6)
		var limits: Vector2 = _section(x)
		var number: int = 1 if side > 0 else 2
		while limits.y - limits.x > 9.0:
			var center: float = (limits.x + limits.y) * 0.5
			# Un pasillo que sigue la curva entre los apartamentos.
			for end: float in [-1.0, 1.0]:
				var a: float = center + end * 1.4
				var b: float = limits.x + 0.3 if end < 0 else limits.y - 0.3
				beam(Vector3(x, 0, a), Vector3(x, 0, b), 0.16, height(level + 1) - y, PLASTER)
				beam(Vector3(x, 0, a), Vector3(x, 0, b), 0.19, 1.1, PAINT, false)
			var next: float = x + side * 8.0
			var other: Vector2 = _section(next)
			if other.y - other.x < 9.0:
				next = x + side * 5.5
				other = _section(next)
			if other.y - other.x < 9.0:
				break
			var far_z: float = (other.x + other.y) * 0.5
			var along: Vector3 = Vector3(next - x, 0, far_z - center)
			var start: Vector3 = Vector3(x, 0, center)
			for end: float in [-1.0, 1.0]:
				var corner: Vector3 = start + Vector3.BACK * end * 1.4
				for span: Vector2 in [Vector2(0, 0.31), Vector2(0.61, 1)]:
					beam(
						corner + along * span.x,
						corner + along * span.y,
						0.14,
						height(level + 1) - y,
						PLASTER
					)
					beam(corner + along * span.x, corner + along * span.y, 0.175, 1.1, PAINT, false)
				beam(
					corner + along * 0.31 + Vector3.UP * 2.24,
					corner + along * 0.61 + Vector3.UP * 2.24,
					0.14,
					height(level + 1) - y - 2.24,
					WOOD
				)
				var site: Vector3 = start + along * 0.5 + Vector3.BACK * end * 4.7
				if _key == BANK or (level == 0 and SIGNS.has(_key)):
					_rack(site, "archivo" if _key == BANK else "trastienda")
				else:
					_flat(site, level, number, end)
				number += 2
			x = next
			limits = other
	frame = _base


func _flat(at: Vector3, level: int, number: int, side: float) -> void:
	var variant: int = hash("%s_%d_%d" % [_key, level, number]) % 5
	var flip: float = -1.0 if variant % 2 == 0 else 1.0
	var bed: Vector3 = at + Vector3.RIGHT * flip * 1.6
	box(bed + Vector3.UP * 0.17, Vector3(1.12, 0.34, 2.04), WOOD)
	box(bed + Vector3.UP * 0.42, Vector3(1.07, 0.16, 1.97), PAINT if flip > 0 else RED)
	box(bed + Vector3(0, 0.54, 0.67 * side), Vector3(0.78, 0.12, 0.44), PLASTER, false)
	if variant != 0:
		box(at + Vector3.UP * 0.012, Vector3(1.35, 0.02, 2.4), RED if variant < 3 else PAINT, false)
	# Un tabique corto deja el dormitorio resguardado desde el rellano.
	if variant in [1, 3]:
		var partition: Vector3 = at + Vector3(flip * 1.55, 0, -1.64 * side)
		box(partition + Vector3.UP * 1.54, Vector3(1.97, 3.08, 0.13), PLASTER)
		box(partition + Vector3.UP * 0.54, Vector3(2, 1.08, 0.16), PAINT, false)
	elif variant == 4:
		var cabinet: Vector3 = at + Vector3(0, 0, 1.65 * side)
		box(cabinet + Vector3.UP * 0.98, Vector3(1.28, 1.96, 0.46), WOOD)
		for x: float in [-0.31, 0.31]:
			box(cabinet + Vector3(x, 1, -0.245 * side), Vector3(0.59, 1.83, 0.05), DARK, false)
			box(
				cabinet + Vector3(x * 0.4, 1, -0.29 * side), Vector3(0.04, 0.22, 0.06), BRASS, false
			)
	var desk: Vector3 = at - Vector3.RIGHT * flip * 1.6
	_table(desk, "vivienda")
	box(desk + Vector3(0.5, 0.24, -0.79 * side), Vector3(0.42, 0.48, 0.42), WOOD)
	box(desk + Vector3(0.5, 0.7, -0.98 * side), Vector3(0.42, 0.44, 0.05), WOOD, false)


func _business() -> void:
	match _key:
		POST:
			for i: int in 3:
				_table(Vector3(-1.8 + i * 1.8, 0, 4.6), "correos")
				_rack(Vector3(-9, 0, -4.2 + i * 3.0), "correos")
			for i: int in 9:
				for j: int in 4:
					box(
						Vector3(-2 + i * 0.5, 1.1 + j * 0.39, 1.53), Vector3(0.47, 0.36, 0.48), WOOD
					)
					box(
						Vector3(-2 + i * 0.5, 1.1 + j * 0.39, 1.78),
						Vector3(0.41, 0.27, 0.02),
						DARK,
						false
					)
		SHOP:
			for i: int in 3:
				_rack(Vector3(-9, 0, -4 + i * 4), "tienda")
				_rack(Vector3(6.5, 0, 1 + i * 2.6), "tienda")
			# Dos accesos al almacén, uno por la tienda y otro por el patio.
			for x: float in [2.2, 10.4]:
				box(Vector3(x, 1.9, -5.95), Vector3(0.18, 3.8, 5.9), STONE)
			var old: Transform3D = frame
			frame = frame.translated_local(Vector3(6.3, 0, -3))
			_opening(8.2, 3.78, LEAF.x + 0.02, 0, 0, 0.2)
			_door("almacen", Vector3(0, 0, 0.11), "atrancada")
			sign_at("ALMACÉN", Vector3(0, 2.73, 0.13), 0, 2.3, RED)
			frame = old
			for x: float in [3.25, 9.0]:
				_rack(Vector3(x, 0, -5.4), "gastronom")
				if x > 6.0:
					_table(Vector3(x, 0, -7.3), "gastronom")
		BANK:
			for i: int in 4:
				var x: float = -2.7 + i * 1.8
				_table(Vector3(x, 0, 4.6), "archivo")
				for k: int in 7:
					box(
						Vector3(x - 0.75 + k * 0.25, 2.27, 4.4),
						Vector3(0.035, 2.6, 0.04),
						IRON,
						false
					)
			sign_at("CAJAS", Vector3(0, 3, 4.5), 0, 2.6)
			sign_at("CÁMARA   ·   SÓTANO", Vector3(0, 2.55, 1.32), 0, 3.2, RED)


func _table(at: Vector3, kind: String) -> void:
	box(at + Vector3.UP * 0.4, Vector3(1.44, 0.8, 0.72), WOOD)
	box(at + Vector3.UP * 0.85, Vector3(1.65, 0.1, 0.94), STONE if kind == "archivo" else IRON)
	box(at + Vector3(0, 0.48, 0.37), Vector3(1.16, 0.36, 0.02), DARK, false)
	box(at + Vector3(0, 0.5, 0.4), Vector3(0.21, 0.045, 0.06), BRASS, false)
	_spot(at + Vector3.UP * 0.9, kind)


func _rack(at: Vector3, kind: String) -> void:
	for x: float in [-0.91, 0.91]:
		box(at + Vector3(x, 1.07, 0), Vector3(0.09, 2.14, 0.84), PAINT)
	for h: float in [0.24, 0.95, 1.84]:
		box(at + Vector3.UP * h, Vector3(1.8, 0.08, 0.81), WOOD)
	_spot(at + Vector3.UP * 0.99, kind)


func _spot(at: Vector3, kind: String) -> void:
	_spots.append({"tipo": kind, "punto": frame * at})

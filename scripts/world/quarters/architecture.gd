extends "res://scripts/world/quarters/detail.gd"
## Cuerpos portantes, cubiertas y huecos reales. La misma silueta se usa para
## sombrear, chocar, ocluir y dibujar a distancia. X recorre la fachada y -Z entra.
const Footprint := preload("res://scripts/world/quarters/footprint.gd")
const BRICK := Color("#98543f")
const STONE := Color("#b6a487")
const CEMENT := Color("#858481")
const BRASS := Color("#b6894a")
const COPPER := Color("#416964")
const GLASS := Color("#263439")
const ASH := Color("#494846")
const INDUSTRY := ["nave", "almacen", "industrial", "garajes"]
const PUBLIC := ["monumental", "comercio", "escuela", "publico", "hospital", "oficinas", "hotel"]
const SPECIAL := [
	"PLZ-20",
	"AVM-01",
	"CEN-TEA",
	"OBR-01",
	"CEN-HOT",
	"CEN-TEL",
	"CEN-CIR",
	"PHO-04",
	"PHO-06",
	"PHO-08",
	"OBR-10",
	"AVM-05"
]
var key: String
var height: float
var foot: float
var outline: PackedVector2Array
var frame: Transform3D
var width: float
var length: float
var middle: float
var base_color: Color
var floors: int
var damage: int
var kind: String
var street_y: float
var shell := MeshBuffer.new()
var trim := MeshBuffer.new()


static func supports(b: Dictionary) -> bool:
	if b.id in SPECIAL or b.tipo in ["iglesia", "guarderia"] or b.id in ["ZC-05", "IND-18"]:
		return true
	return (
		(b.tipo in INDUSTRY or b.tipo in PUBLIC)
		and int(b.dano) < 4
		and b.id not in ["CEN-SOV", "PHO-01"]
		and b.huella[0].size() <= 24
	)


func generate(b: Dictionary, origin: Vector2, ground: float) -> void:
	key = b.id
	kind = b.tipo
	foot = b.cota_min - b.cota - .85
	height = b.altura
	damage = int(b.dano)
	floors = maxi(1, int(b.pisos))
	street_y = ground - b.cota
	frame = Footprint.frame(b, origin)
	outline = Footprint.local_plan(b, origin)
	var span := CityGeometry.extent(outline, Vector2.RIGHT)
	width = span.y - span.x
	middle = (span.y + span.x) * .5
	length = CityGeometry.extent(outline, Vector2.DOWN).y
	base_color = (
		{
			"hospital": Color("#b7bfaf"),
			"escuela": Color("#bc8d62"),
			"oficinas": Color("#a89e88"),
			"hotel": Color("#978578"),
			"industrial": BRICK,
			"nave": Color("#844934"),
			"almacen": Color("#765a4a"),
			"garajes": ASH,
			"publico": Color("#a59a89"),
			"comercio": Color("#b9aa89")
		}
		. get(kind, STONE)
	)
	if key == "PHO-04" or key == "PHO-06" or key == "PHO-08":
		base_color = COPPER
	if key == "OBR-10":
		base_color = BRICK
	if key == "AVM-05":
		base_color = Color("#577379")
	if key == "AVM-01":
		base_color = Color("#9e7854")
	if key in ["ZC-05", "IND-18"]:
		base_color = CEMENT
	_mass()
	_edges()
	_landmark()
	_move(shell)
	_move(trim)


func _move(mesh: MeshBuffer) -> void:
	for i in mesh.vertices.size():
		mesh.vertices[i] = frame * mesh.vertices[i]
		mesh.normals[i] = frame.basis * mesh.normals[i]
		mesh.colors[i].a = .5


func _mass() -> void:
	var h: float = (
		{
			"PLZ-20": 13.5,
			"AVM-01": 8.7,
			"CEN-TEA": 16.2,
			"CEN-TEL": 24.,
			"CEN-CIR": 11.,
			"OBR-01": 15.8,
			"AVM-05": 9.8,
			"PHO-04": 5.4,
			"PHO-06": 4.5,
			"PHO-08": 3.7,
			"OBR-10": 7.9
		}
		. get(key, height)
	)
	if kind == "iglesia":
		h = 11.7
	if kind == "guarderia":
		base_color = Color("#cdb28a")
	if kind == "nave":
		h = height * .74
	if key == "OBR-03":
		h = 9.4
	if key == "CEN-HOT":
		h = 42.8
	height = h
	solid = shell
	var shade := base_color.srgb_to_linear()
	for i in outline.size():
		var p := outline[i]
		var q := outline[(i + 1) % outline.size()]
		var a := Vector3(p.x, 0, -p.y)
		var b := Vector3(q.x, 0, -q.y)
		var nig := shade.darkened(.08 * damage)
		shell.add_face(
			[a + Vector3.UP * foot, b + Vector3.UP * foot, b + Vector3.UP * h, a + Vector3.UP * h],
			Vector3.UP.cross(b - a),
			[shade, shade, nig, nig]
		)
	if key == "AVM-01":
		# Las cuatro faldillas dejan la luz central de la bóveda abierta.
		for s in [-1, 1]:
			box(
				Vector3(s * (width * .5 - 1.2), h - .18, -length * .5),
				Vector3(2.4, .36, length),
				ASH
			)
			box(
				Vector3(0, h - .18, -length * .5 + s * (length * .5 - 2.)),
				Vector3(width - 4.8, .36, 4.),
				ASH
			)
	elif key == "CEN-TEA":
		for s in [-1, 1]:
			box(Vector3(s * (width * .5 - 6), h - .22, -length * .5), Vector3(12, .44, length), ASH)
			box(
				Vector3(0, h - .22, -length * .5 + s * (length * .5 - 7)),
				Vector3(width - 24, .44, 14),
				ASH
			)
		box(Vector3(0, h - 6, -length * .5), Vector3(width - 24, .45, length - 28), ASH)
	else:
		shell.add_cap(
			outline, CityGeometry.triangulate(outline), h, ASH.srgb_to_linear(), Vector2.ZERO
		)
	solid = trim


func _edges() -> void:
	for i in outline.size():
		var a := outline[i]
		var b := outline[(i + 1) % outline.size()]
		var size := a.distance_to(b)
		if size < 1.6:
			continue
		var x := CityPlan.to_world((b - a).normalized())
		var basis := Basis(-x, Vector3.UP, Vector3.UP.cross(x))
		var offset := CityPlan.to_world((a + b) * .5)
		var face := Transform3D(basis, offset)
		var front := basis.z.z > .99 and absf(offset.z) < .4
		var begin := trim.vertices.size()
		var entry: float = offset.x * x.x if front else INF
		_wall(size, entry)
		for n in range(begin, trim.vertices.size()):
			trim.vertices[n] = face * trim.vertices[n]
			trim.normals[n] = basis * trim.normals[n]


func _wall(w: float, door: float) -> void:
	var plant := kind in INDUSTRY or key == "OBR-10"
	var color := (
		COPPER if kind == "hospital" else BRICK if kind == "escuela" else ASH if plant else STONE
	)
	var cornice := color.lightened(.22)
	box(Vector3(0, (foot + .82) * .5, .099), Vector3(w, .82 - foot, .24), color.darkened(.28))
	box(Vector3(0, height - .15, .18), Vector3(w + .62, .43, .59), cornice)
	box(Vector3(0, height + .125, .24), Vector3(w + .81, .157, .75), METAL)
	if w < 3.:
		return
	if key in ["ZC-05", "IND-18"]:
		for n in [-1, 1]:
			box(Vector3(n * (w * .5 - .51), .97, .19), Vector3(.87, 4.1, .84), ASH)
		for i in 4:
			box(Vector3(0, .4 + i * .75, .14), Vector3(w, .065, .23), ASH)
		return
	var span := 6. if plant else 4. if kind == "hospital" else 4.55
	if key == "PLZ-20":
		span = 5.85
	if kind == "garajes":
		span = 3.2
	if key == "CEN-HOT":
		span = 3.52
	var count := maxi(1, roundi(w / span))
	var step := w / count
	var rows := clampi(floors, 1, 16)
	if plant:
		rows = 1 if height < 12 else 2
	if key in ["PLZ-20", "CEN-TEA", "OBR-01", "AVM-01", "AVM-05", "PHO-04"]:
		rows = 1
	if key == "CEN-HOT":
		rows = 14
	var pitch := height / rows
	for row in range(1, rows):
		var y := pitch * row
		box(Vector3(0, y, .16), Vector3(w + .26, .32 if key == "CEN-HOT" else .22, .43), cornice)
		if kind == "hospital" or key == "CEN-HOT":
			box(Vector3(0, y - .245, .111), Vector3(w + .08, .27, .31), color.darkened(.34))
	for j in count + 1:
		var x: float = (j - count * .5) * step
		if absf(x - door) < 1.26:
			continue
		if j % 2 == 0 or plant or key in ["PLZ-20", "AVM-01", "CEN-TEA", "AVM-05"]:
			box(
				Vector3(x, height * .46, .205),
				Vector3(.54 if plant else .42, height * 1.07, .54),
				color.darkened(.14)
			)
			box(Vector3(x, height - .68, .28), Vector3(.74, .51, .74), cornice)
			if plant:
				box(Vector3(x, .81, .34), Vector3(.76, 2.5, .7), CEMENT)
	for j in count:
		var x: float = (j + .5 - count * .5) * step
		for level in rows:
			var y: float = level * pitch
			var near := absf(x - door)
			var zone := level == 0 and near < 4.55 + step * .48
			if zone and pitch < 6.2:
				continue
			if plant:
				var gate := (
					level == 0 and not zone and (kind == "garajes" or key == "OBR-10" or j % 4 == 1)
				)
				if gate:
					_shutter(x, step * .83, minf(pitch - .43, 5.08), j)
				if kind == "garajes":
					continue
				if gate and pitch < 6:
					continue
				var sill := maxf(y + .65, y + pitch * .54 if level == 0 else y + .47)
				if zone:
					sill = maxf(sill, street_y + 4.36)
				var top := y + pitch - .9
				if top - sill > .55:
					_pane(x, sill, step * .81, top - sill, 3, true)
			else:
				var sill: float = y + minf(pitch * .28, 1.38)
				if zone:
					sill = maxf(sill, street_y + 4.15)
				if (
					(key == "PLZ-20" and is_finite(door) and absf(x) < 11.1)
					or (key == "AVM-05" and near < 12.)
				):
					continue
				var high: float = y + pitch - clampf(pitch * .17, .43, 1.82)
				if high - sill < .5:
					continue
				var wide := (
					step
					* (
						.84
						if kind in ["hospital", "escuela", "comercio", "hotel", "pabellon"]
						else .62
					)
				)
				if kind == "iglesia" or key in ["PLZ-20", "AVM-01", "OBR-01", "CEN-TEA"]:
					_arch(x, sill, wide, high - sill)
				else:
					_pane(x, sill, wide, high - sill, 2 if key != "CEN-HOT" else 1, false)
				if key == "CEN-HOT" and j % 3 == 1 and level > 0 and level < 12:
					box(Vector3(x, y + .06, .62), Vector3(step, .22, 1.42), CEMENT)
					box(Vector3(x, y + .54, 1.24), Vector3(step, .92, .14), COPPER.darkened(.26))
					box(Vector3(x, y + 1.05, 1.24), Vector3(step, .1, .23), STONE)


func _shutter(x: float, w: float, h: float, index: int) -> void:
	var tone := RED if key == "OBR-10" else COPPER if index % 2 else ASH
	box(Vector3(x, h * .47, .243), Vector3(w, h * 1.1, .31), tone)
	for i in 8:
		box(Vector3(x, h * (i + .45) / 8., .414), Vector3(w, .055, .073), METAL)
	for s in [-1, 1]:
		box(Vector3(x + s * w * .49, h * .45, .4), Vector3(.16, h * 1.22, .29), CEMENT)
		if h > 3.:
			box(Vector3(x + s * w * .211, h * .71, .43), Vector3(w * .34, .73, .065), INK)
	box(Vector3(x, h + .09, .41), Vector3(w + .25, .24, .75), METAL)


func _pane(x: float, y: float, w: float, h: float, bars: int, plant: bool) -> void:
	var p := Vector3(x, y + h * .5, .121)
	var tone := GLASS.lightened(rng.randf_range(0, .134))
	var broken := rng.randf() < damage * .155
	if broken:
		tone = INK.darkened(.42)
	var frame_color := METAL if plant else base_color.darkened(.33)
	box(p, Vector3(w, h, .276), frame_color)
	box(p + Vector3.BACK * .141, Vector3(w - .22, h - .26, .038), tone)
	for i in bars:
		var a: float = (float(i + 1) / (bars + 1) - .5) * w
		box(p + Vector3(a, 0, .21), Vector3(.078, h, .148), frame_color)
	var count := maxi(1, floori(h / 1.47))
	for i in count:
		box(
			p + Vector3(0, (float(i + 1) / (count + 1) - .5) * h, .201),
			Vector3(w, .093, .113),
			frame_color
		)
	box(Vector3(x, y - .06, .261), Vector3(w + .25, .15, .62), base_color.lightened(.18))
	if broken:
		var c := p + Vector3(w * .19, h * .19, .174)
		trim.add_face(
			[c, c + Vector3(-w * .18, h * .227, 0), c + Vector3(w * .218, h * .21, 0)],
			Vector3.BACK,
			[Color("#4d5855").srgb_to_linear()]
		)
		if rng.randf() < .53 and y < 6:
			for i in 2:
				box(
					p + Vector3(0, (i - .51) * .35, .32),
					Vector3(w * 1.16, .19, .086),
					WOOD,
					rng.randf_range(-.38, .29)
				)


func _arch(x: float, y: float, w: float, h: float) -> void:
	var r := minf(w * .5, h * .33)
	var center := Vector3(x, y + h - r, .186)
	_pane(x, y, w, h - r, 2, false)
	for j in 10:
		var a := j * PI / 10.
		var b := (j + 1) * PI / 10.
		var p := center + Vector3(cos(a) * w * .5, sin(a) * r, 0)
		var q := center + Vector3(cos(b) * w * .5, sin(b) * r, 0)
		trim.add_face([center, p, q], Vector3.BACK, [GLASS.srgb_to_linear()])
		rod(p, q, .19, STONE, .46)
		if j % 2 == 1:
			rod(center, p, .075, ASH)


func _landmark() -> void:
	solid = shell
	match key:
		"OBR-21", "CEN-CAT":
			_belfry()
		"PLZ-20":
			_station()
		"AVM-01", "CEN-CIR":
			_dome()
		"OBR-01", "CEN-TEA":
			_theatre()
		"AVM-05":
			_cinema()
		"CEN-TEL":
			_world()
		"CEN-HOT":
			_hotel()
		"PHO-04", "PHO-06", "PHO-08":
			_pavilion()
		"OBR-10":
			box(Vector3(-22., 8.8, -6), Vector3(9, 2.4, 12), BRICK)
			box(Vector3(-22., 9., .18), Vector3(7.7, 1.27, .22), GLASS)
			box(Vector3(-22., 10., -6), Vector3(10, .38, 13), ASH)
		"ZC-05", "IND-18":
			box(Vector3(0, 3.07, -length * .5), Vector3(width + .58, .62, length + .64), ASH)
			for s in [-1, 1]:
				box(Vector3(s * width * .36, 3.56, -length * .61), Vector3(1.4, 1.2, 1.7), COPPER)
				box(Vector3(s * width * .36, 4.22, -length * .61), Vector3(1.64, .16, 1.94), METAL)
		_:
			if kind == "nave" or key == "OBR-03":
				_sheds()
			elif kind == "guarderia":
				for i in 3:
					var x: float = (i - 1) * 5.
					var p := Vector3(x, 3.86, .32)
					box(p, Vector3(4.99, .33, 2.86), [BRICK, COPPER, BRASS][i])
					box(p + Vector3(-2.4, -2.06, 1.22), Vector3(.19, 4.56, .19), WOOD)
				box(Vector3(7.45, 1.8, 1.54), Vector3(.19, 4.56, .19), WOOD)
			elif kind == "hospital" or kind == "escuela":
				_wings()
			elif kind in ["comercio", "publico", "oficinas", "monumental"]:
				var w := minf(width * .61, 34.)
				box(
					Vector3(middle, height + .46, -length * .47),
					Vector3(w, 1.3, minf(length * .63, 11.)),
					ASH
				)
				box(
					Vector3(middle, height + 1.2, -length * .47),
					Vector3(w + .82, .29, minf(length * .63, 11.) + .57),
					base_color
				)
				if key == "CEN-RAD":
					_aerial(Vector3(middle, height + 1., -length * .43), 10.)
			elif kind in ["industrial", "almacen"] and width > 9:
				for j in 3:
					box(
						Vector3(middle + width * (j - 1) * .26, height + .48, -length * .5),
						Vector3(1.9, 1.25, 2.4),
						METAL
					)
					box(
						Vector3(middle + width * (j - 1) * .26, height + 1.17, -length * .5),
						Vector3(2.31, .17, 2.8),
						ASH
					)


func _station() -> void:
	# Dos alas de andenes, pabellones extremos, vestíbulo, torre y chapitel.
	for s in [-1, 1]:
		box(Vector3(59 * s, 14.57, -9), Vector3(22, 2.82, 18), STONE)
		box(Vector3(59 * s, 16.1, -9), Vector3(22.79, .61, 18.86), COPPER)
		box(Vector3(59 * s, 16.87, -9), Vector3(19.6, 1.02, 15.2), ASH)
	box(Vector3(0, 14.23, -9), Vector3(25.3, 9.6, 17.95), STONE)
	box(Vector3(0, 19.1, -9), Vector3(26.41, .85, 19.43), ASH)
	box(Vector3(0, 24.06, -9.91), Vector3(12.6, 12.3, 13.2), BRICK)
	box(Vector3(0, 30.28, -9.91), Vector3(14, .82, 14.41), STONE)
	box(Vector3(0, 32.6, -9.91), Vector3(10.72, 4.3, 11.2), COPPER)
	box(Vector3(0, 34.9, -9.91), Vector3(11.62, .59, 11.9), BRASS)
	_peak(Vector3(0, 35.1, -9.91), 5.75, 5.75, 5.64, COPPER)
	rod(Vector3(0, 40., -9.91), Vector3(0, 45., -9.91), .24, BRASS)
	solid = trim
	for s in [-1, 1]:
		for j in 2:
			var x: float = s * (6.38 + j * 4.47)
			box(Vector3(x, 8.4, .62), Vector3(1.43, 19.9, 1.41), STONE)
			for y in [5.65, 17.46]:
				box(Vector3(x, y, 1.), Vector3(1.96, .72, 1.61), BRASS)
		box(Vector3(s * 5.54, 24.45, -3.25), Vector3(.93, 10.56, .72), STONE)
		for j in 5:
			var x: float = s * (14.73 + j * 7.39)
			rod(Vector3(x, 4.03, .09), Vector3(x, 6.04, 3.68), .25, METAL)
		box(Vector3(s * 31., 6.19, 1.86), Vector3(38., .33, 4.), COPPER)
	_arch(0, 9., 9.8, 8.6)
	for j in 4:
		var yaw := Basis(Vector3.UP, PI * .5 * j)
		var n := trim.vertices.size()
		var center := Vector3(0, 24.8, 6.74 if j % 2 == 0 else 6.47)
		box(center, Vector3(8.21, 8.21, .29), INK)
		ring(center + Vector3.BACK * .24, 3.97, .29, BRASS, 40)
		for i in 12:
			var v := Vector3(sin(i * PI / 6.), cos(i * PI / 6.), 0)
			rod(
				center + v * 3. + Vector3.BACK * .32,
				center + v * 3.65 + Vector3.BACK * .32,
				.22,
				PAPER
			)
		for hand: Vector2 in [Vector2(4.2 / 12., 2.25), Vector2(12. / 60., 3.32)]:
			var end := Vector3(sin(TAU * hand.x), cos(TAU * hand.x), 0) * hand.y
			rod(center + Vector3.BACK * .48, center + end + Vector3.BACK * .48, .26, PAPER)
		for i in range(n, trim.vertices.size()):
			trim.vertices[i] = yaw * trim.vertices[i] + Vector3(0, 0, -9.91)
			trim.normals[i] = yaw * trim.normals[i]


func _peak(p: Vector3, w: float, d: float, h: float, color: Color) -> void:
	var corners := [Vector3(-w, 0, d), Vector3(w, 0, d), Vector3(w, 0, -d), Vector3(-w, 0, -d)]
	for j in 4:
		solid.add_face(
			[p + corners[j], p + corners[(j + 1) % 4], p + Vector3.UP * h],
			Vector3.UP,
			[color.srgb_to_linear()]
		)
		rod(p + corners[j], p + Vector3.UP * h, .16, BRASS)


func _dome() -> void:
	var market := key == "AVM-01"
	var center := Vector3(middle, height, -length * .5)
	var r := Vector3(width * .492, 13.3 if market else 15., length * .48)
	for j in 40:
		var a := TAU * j / 40.
		var b := TAU * (j + 1) / 40.
		var p := Vector3(cos(a), 0, sin(a)) * r
		var q := Vector3(cos(b), 0, sin(b)) * r
		var end := rng.randi_range(5, 7) if market else rng.randi_range(1, 4)
		if market and j in range(6, 12):
			end = rng.randi_range(2, 4)
		for n in 8:
			var u := PI * n / 16.
			var v := PI * (n + 1) / 16.
			var low := center + Vector3.UP * r.y * sin(u)
			var high := center + Vector3.UP * r.y * sin(v)
			var left := low + p * cos(u)
			var right := low + q * cos(u)
			var above := high + p * cos(v)
			if n < end:
				var tone := CEMENT.lightened(.05 * (j % 3)) if market else BRICK
				var points: PackedVector3Array = [left, right, high + q * cos(v), above]
				shell.add_face(points, Vector3.UP, [tone.srgb_to_linear()])
				shell.add_face(points, Vector3.DOWN, [ASH.srgb_to_linear()])
			if j % 2 == 0 and n <= end + 1:
				rod(left, above, .31, COPPER)
			if n in [0, 2, 5] and n <= end:
				rod(left, right, .21, METAL)
	if market:
		for s in [-1, 1]:
			for i in 9:
				var x: float = width * (i - 4) * .104
				rod(Vector3(x, 2.51, .2), Vector3(x, 4.1, 3.21), .13, COPPER)
			box(Vector3(s * width * .297, 4.16, 1.68), Vector3(width * .4, .39, 3.66), COPPER)
			for j in 4:
				var x: float = s * (6.36 + j * 4.83)
				rod(Vector3(x, foot, 2.7), Vector3(x, 4.05, 2.7), .24, METAL)


func _theatre() -> void:
	var opera := key == "CEN-TEA"
	var front := minf(width * .41, 24.)
	var h := height + .67
	box(Vector3(0, h, -1.), Vector3(2 * front + 2., 1.67, 11.), STONE)
	box(Vector3(0, h - .96, 2.1), Vector3(2 * front + 2.5, .41, 5.4), BRASS)
	for j in 8:
		var x := lerpf(-front + 1.38, front - 1.38, j / 7.)
		for k in 12:
			var a := k * TAU / 12.
			var b := (k + 1) * TAU / 12.
			var p := Vector3(x, 0, 3.41)
			var u := Vector3(cos(a), 0, sin(a))
			var v := Vector3(cos(b), 0, sin(b))
			shell.add_face(
				[
					p + u * 1.06 + Vector3.UP * foot,
					p + v * 1.06 + Vector3.UP * foot,
					p + v * .79 + Vector3.UP * h,
					p + u * .79 + Vector3.UP * h
				],
				u,
				[STONE.srgb_to_linear()]
			)
			rod(p + u * 1.05 + Vector3.UP * .71, p + u * .8 + Vector3.UP * (h - 2), .126, PAPER)
		for y in [street_y + .25, h - 1.7]:
			box(Vector3(x, y, 3.41), Vector3(2.49, 1.23, 2.48), CEMENT)
			box(Vector3(x, y + .53, 3.41), Vector3(2.79, .23, 2.8), STONE)
	var ridge := h + 6.4
	shell.add_face(
		[Vector3(-front, h + .81, 4.46), Vector3(front, h + .81, 4.46), Vector3(0, ridge, 4.46)],
		Vector3.BACK,
		[STONE.darkened(.17).srgb_to_linear()]
	)
	for s in [-1, 1]:
		var e := Vector3(s * (front + 1.), h + .71, 4.78)
		var p := Vector3(0, ridge, 4.78)
		rod(e, p, .66, PAPER, 1.01)
		shell.add_face(
			[e, p, p + Vector3.FORWARD * 16, e + Vector3.FORWARD * 16],
			Vector3.UP,
			[COPPER.srgb_to_linear()]
		)
		for n in 6:
			var z: float = -14. - n * (length - 28.) / 6.
			rod(
				Vector3(s * (width * .5 - 11), height, z),
				Vector3(s * rng.randf_range(.3, 5.), height - 4.7, z + 2.),
				.59,
				WOOD
			)
	if opera:
		box(Vector3(0, 22., -length + 8.), Vector3(29, 15.5, 15.2), base_color.darkened(.16))
		box(Vector3(0, 29.73, -length + 8.), Vector3(30, .57, 16.), COPPER)
	ring(Vector3(0, h + 2.95, 4.73), 1.7, .29, BRASS, 32)
	for s in [-1, 1]:
		for j in 5:
			rod(
				Vector3(s * 1.76, h + 2.3 + j * .24, 4.73),
				Vector3(s * (5.55 + j * .62), h + 2.42 + j * .32, 4.73),
				.164,
				BRASS
			)


func _cinema() -> void:
	box(Vector3(0, 11.64, -length * .61), Vector3(width * .83, 4.43, length * .73), ASH)
	box(Vector3(0, 13.92, -length * .61), Vector3(width * .86, .2, length * .76), COPPER)
	box(Vector3(0, 4.23, 1.52), Vector3(39, .54, 3.66), METAL)
	box(Vector3(0, 4.49, 3.29), Vector3(39.38, .46, .29), RED)
	for s in [-1, 1]:
		for j in 4:
			var x: float = s * (5.88 + 3.07 * j)
			box(Vector3(x, 1.72, .14), Vector3(2.73, 4.62, .49), GLASS)
			box(Vector3(x, 1.82, .46), Vector3(.11, 4.26, .19), STONE)
		for j in 2:
			box(Vector3(s * (8.4 + j * 9.89), 1.66, 2.85), Vector3(.37, 5.6, .53), BRASS)
	solid = trim
	box(Vector3(0, 7.32, .35), Vector3(24, 5.3, .53), BLUE)
	for i in 2:
		ring(Vector3(-6. + i * 11, 7.2, .69), 1.72 - i * .53, .11, BRASS, 32)
	for i in 55:
		box(
			Vector3(rng.randf_range(-11.9, 11.9), rng.randf_range(4.83, 9.74), .66),
			Vector3(.114, .117, .038),
			PAPER,
			.78
		)
	for s in [-1, 1]:
		rod(Vector3(s * 1.66, 7.08, .77), Vector3(s * 2.8, 5.7, .77), .38, RED)
		rod(Vector3(s * 1.66, 7.08, .77), Vector3(0, 9.68, .77), .46, PAPER)
	rod(Vector3(-10, 5, .78), Vector3(10, 9.58, .78), .141, BRASS)


func _world() -> void:
	var p := Vector3(middle, 29.5, -length * .5)
	box(p - Vector3.UP * 5., Vector3(11.5, 2.1, 11.5), COPPER)
	for i in 6:
		var n := Vector3(cos(i * PI / 6.), 0, sin(i * PI / 6.))
		for j in 24:
			var a := j * TAU / 24
			var b := (j + 1) * TAU / 24
			rod(
				p + (n * cos(a) + Vector3.UP * sin(a)) * 4.5,
				p + (n * cos(b) + Vector3.UP * sin(b)) * 4.5,
				.16,
				BRASS
			)
	for i in range(-2, 3):
		for j in 24:
			var a := j * TAU / 24
			var b := (j + 1) * TAU / 24
			var center := p + Vector3.UP * i * 1.56
			var radius := sqrt(4.5 * 4.5 - pow(i * 1.56, 2))
			rod(
				center + Vector3(cos(a), 0, sin(a)) * radius,
				center + Vector3(cos(b), 0, sin(b)) * radius,
				.12,
				STONE
			)


func _aerial(p: Vector3, h: float) -> void:
	rod(p, p + Vector3.UP * h, .176, METAL)
	for s in [-1, 1]:
		rod(p + Vector3.RIGHT * 2.8 * s, p + Vector3.UP * h * .79, .067, INK)
	for j in 4:
		var v := p + Vector3.UP * (h - .54 * j)
		rod(v - Vector3.RIGHT * (.45 + j * .34), v + Vector3.RIGHT * (.45 + j * .34), .088, BRASS)


func _hotel() -> void:
	box(Vector3(0, height + .91, -length * .5), Vector3(width * .73, 2.22, length * .36), ASH)
	box(Vector3(0, height + 2.11, -length * .5), Vector3(width * .8, .28, length * .37), COPPER)
	_aerial(Vector3(1, 45, -length * .5), 6.)
	for s in [-1, 1]:
		box(Vector3(s * 6.4, 21.3, .67), Vector3(1.27, 43.6, 1.45), BRICK.darkened(.17))
		for j in 14:
			box(Vector3(s * 6.4, j * 3.06, 1.31), Vector3(1.43, .31, .41), STONE)
		box(Vector3(s * 5.29, 1.72, 3.75), Vector3(.47, 5.57, .49), BRASS)
	box(Vector3(0, street_y + 4.1, 2.1), Vector3(14.41, .47, 5.28), METAL)
	box(Vector3(0, street_y + 4.23, 4.69), Vector3(14.81, .39, .29), BRASS)
	for s in [-1, 1]:
		var x: float = s * (width * .5 + .25)
		box(Vector3(x, 19.5, -length * .51), Vector3(1.8, 40.5, 5.5), BRICK)
		for j in 13:
			box(
				Vector3(x + s * .95, 1.44 + j * 3.06, -length * .51), Vector3(.26, 2.4, 3.32), GLASS
			)
			box(
				Vector3(x + s * 1.09, 1.52 + j * 3.06, -length * .51),
				Vector3(.22, .11, 3.46),
				CEMENT
			)


func _pavilion() -> void:
	for s in [-1, 1]:
		var v := Vector3(s * (width * .5 + .86), height, -length * .5)
		var tip := Vector3(0, height * 1.37, -length * .5)
		var back := Vector3.BACK * (length * .5 + 1.83)
		shell.add_face(
			[tip + back, v + back, v - back, tip - back], Vector3.UP, [COPPER.srgb_to_linear()]
		)
		shell.add_face(
			[tip + back, v + back, v - back, tip - back], Vector3.DOWN, [WOOD.srgb_to_linear()]
		)
		rod(tip + back, v + back, .37, STONE)
		for j in 3:
			var p := Vector3(s * (width * .5 - .74), foot, -j * length * .5 + 1.48)
			rod(p, p + Vector3.UP * (height - foot + .45), .37, WOOD)
	shell.add_face(
		[
			Vector3(-width * .5, height, 1.72),
			Vector3(width * .5, height, 1.72),
			Vector3(0, height * 1.37, 1.72)
		],
		Vector3.BACK,
		[WOOD.srgb_to_linear()]
	)


func _sheds() -> void:
	var across := width >= length
	var long := width if across else length
	var short := length if across else width
	var count := maxi(2, roundi(long / 15.))
	var pitch := long / count
	var rise := 3. if key == "OBR-03" else height * .35
	var center := Vector3(middle, height, -length * .5)
	var axis := Vector3.RIGHT if across else Vector3.FORWARD
	var side := Vector3.BACK if across else Vector3.RIGHT
	for j in count:
		var a := center + axis * (j * pitch - long * .5)
		var b := a + axis * pitch
		var high := b + Vector3.UP * rise
		var v := side * short * .5
		if damage >= 3 and j == count - 2:
			for i in 6:
				rod(a + v * (i * .4 - 1.), high + v * (i * .4 - 1.), .22, RUST)
			continue
		shell.add_face([a + v, a - v, high - v, high + v], Vector3.UP, [ASH.srgb_to_linear()])
		shell.add_face([b + v, b - v, high - v, high + v], axis, [GLASS.srgb_to_linear()])
		for s in [-1, 1]:
			shell.add_face(
				[a + v * s, b + v * s, high + v * s],
				side * s,
				[BRICK.darkened(.19).srgb_to_linear()]
			)
			rod(a + v * s, high + v * s, .3, CEMENT)
		rod(high - v, high + v, .38, METAL)
		for i in 10:
			var t := v * (i * .2 - 1.)
			rod(b + t, high + t, .133, METAL)
	if key in ["IND-10", "IND-11", "OBR-03"]:
		for j in 2:
			var p := Vector3(middle + width * (.21 + .096 * j), height, -length * .66)
			var h := height * (1.35 - .21 * j)
			for i in 9:
				box(
					p + Vector3.UP * (i + .5) * h / 9.,
					Vector3(2.19, h / 9. + .01, 2.19),
					BRICK if i % 3 else CEMENT
				)
			box(p + Vector3.UP * h, Vector3(2.5, .52, 2.5), ASH)
		for n in 2:
			var y := height * .82 + n * .69
			rod(
				Vector3(middle - width * .5, y, .89),
				Vector3(middle + width * .5, y, .89),
				.44,
				RUST
			)
			for i in count + 1:
				var x := middle - width * .5 + i * pitch
				box(Vector3(x, y, .61), Vector3(.26, .67, 1.37), METAL)


func _wings() -> void:
	var ward := kind == "hospital"
	var w := minf(width * .45, 17.)
	var h := height
	if length > 9:
		box(Vector3(0, h + .61, -6.), Vector3(w, 1.37, 7.2), ASH)
		for i in 3:
			box(Vector3((i - 1) * w * .32, h + 1.53, -5.76), Vector3(w * .23, .84, 3.5), COPPER)
	if key in ["BLQ-ESC", "HOS-01", "HOS-02"]:
		for s in [-1, 1]:
			var x: float = s * (12 if ward else 9.)
			box(Vector3(x, h * .48, .58), Vector3(5.44, h * 1.13, 1.56), COPPER if ward else BRICK)
			for j in floors:
				box(Vector3(x, (j + .5) * h / floors, 1.46), Vector3(4.1, 2.48, .27), GLASS)
				for k in [-1, 0, 1]:
					box(
						Vector3(x + k, (j + .5) * h / floors, 1.62), Vector3(.095, 2.49, .13), STONE
					)
			box(Vector3(x, h * 1.05, .65), Vector3(5.96, .38, 2.02), CEMENT)
		if ward:
			box(Vector3(0, h * .76, .49), Vector3(9., 9., .52), STONE)
			for dim in [Vector3(1.96, 7.16, .56), Vector3(7.16, 1.96, .55)]:
				box(Vector3(0, h * .76, .87), dim, RED)


func _belfry() -> void:
	var ruin := key == "CEN-CAT"
	var tower := Vector3(-8.65, 0, -8.55)
	var tone := STONE if ruin else BRICK
	box(tower + Vector3.UP * 14.8, Vector3(7.64, 6.8, 7.64), tone)
	for y in [12., 17.92, 24.1]:
		box(tower + Vector3.UP * y, Vector3(8.37, .64, 8.37), PAPER)
		box(tower + Vector3.UP * (y + .37), Vector3(8.91, .18, 8.91), COPPER)
	for s in [-1, 1]:
		for t in [-1, 1]:
			box(tower + Vector3(s * 3.02, 21, t * 3.02), Vector3(1.46, 6.3, 1.46), tone)
			box(tower + Vector3(s * 3.02, 23.23, t * 3.02), Vector3(1.9, .68, 1.9), PAPER)
		box(tower + Vector3(0, 15.04, 3.84 * s), Vector3(1.24, 3.92, .22), INK)
		box(tower + Vector3(3.84 * s, 15.04, 0), Vector3(.22, 3.92, 1.24), INK)
	rod(tower + Vector3.UP * 20.6, tower + Vector3.UP * 23.8, .47, ASH)
	box(tower + Vector3.UP * 20.71, Vector3(2.04, 2.49, 2.04), BRASS.darkened(.36))
	box(tower + Vector3.UP * 19.48, Vector3(2.83, .37, 2.83), BRASS)
	_peak(tower + Vector3.UP * 24.4, 4.2, 4.2, 6.11, COPPER)
	rod(tower + Vector3.UP * 30., tower + Vector3.UP * (34. if ruin else 36.), .22, BRASS)
	box(tower + Vector3.UP * (32.92 if ruin else 34.3), Vector3(2.62, .23, .25), BRASS)
	var p := Vector3(4.37, 11.6, -8.61)
	var profile := [
		Vector2(6.64, 0),
		Vector2(6.64, .84),
		Vector2(5.13, 1.13),
		Vector2(5.13, 4.56),
		Vector2(5.6, 5.),
		Vector2(5., 7.),
		Vector2(3.28, 9.15),
		Vector2(1.54, 10.1),
		Vector2(.1, 12.31)
	]
	for i in 24:
		var a := i * TAU / 24.
		var b := (i + 1) * TAU / 24.
		var u := Vector3(cos(a), 0, sin(a))
		var v := Vector3(cos(b), 0, sin(b))
		var last := rng.randi_range(3, 5) if ruin else profile.size() - 1
		for j in profile.size() - 1:
			var first: Vector2 = profile[j]
			var next: Vector2 = profile[j + 1]
			var lo := p + Vector3.UP * first.y
			var hi := p + Vector3.UP * next.y
			var tint := COPPER if j >= 4 else INK if j == 2 and i % 2 else STONE
			if j < last:
				shell.add_face(
					[lo + u * first.x, lo + v * first.x, hi + v * next.x, hi + u * next.x],
					u + v,
					[tint.srgb_to_linear()]
				)
			if i % 2 == 0 and (not ruin or i % 6 == 0 or j < last + 1):
				rod(lo + u * first.x, hi + u * next.x, .17, BRASS if not ruin else RUST)
	if not ruin:
		rod(p + Vector3.UP * 11.7, p + Vector3.UP * 15.31, .17, BRASS)
		box(p + Vector3.UP * 14.38, Vector3(1.96, .17, .17), BRASS)

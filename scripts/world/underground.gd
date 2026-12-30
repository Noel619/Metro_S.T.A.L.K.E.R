extends Node3D
## El agua ocupa el cauce izquierdo. Por el borde de hormigón se puede
## cruzar sin salpicar. Los soportes y cables comparten tres lotes de dibujo.
const WATER := preload("res://assets/shaders/colector.gdshader")
const IRON := Color("#322f2b")
const RUST := Color("#7c4331")
const PALE := Color("#b9b39e")
const COLORS := {
	"colector": Color("#354e51"),
	"peatonal": Color("#676657"),
	"galeria": Color("#6a473a"),
	"sotano": Color("#4e5140")
}
const STRIPE := {
	"colector": Color("#9b673d"),
	"peatonal": Color("#2c5354"),
	"galeria": Color("#973e2d"),
	"sotano": Color("#716040")
}
const SIGNS := {
	"colector": "КОЛЛЕКТОР", "peatonal": "ПЕРЕХОД", "galeria": "ТЕПЛОСЕТЬ", "sotano": "ПОДВАЛ"
}
const LEFT := -1.84
const EDGE := .69
const INTERVAL := 3.75
var _beams: Array = []
var _pipes: Array = []
var _bulbs: Array = []
var _wet: ShaderMaterial
var _time := 0.0
var _segments := 0
var _drip := INTERVAL


func build(owner_level: Node3D, id: String, count: int) -> void:
	_segments = count
	var info: Dictionary = owner_level.doors[id].data
	var type: String = info.tipo
	var sewer := type == "colector"
	var paint: Color = COLORS[type]
	var stripe: Color = STRIPE[type]
	var seed_value := absi(hash(id))
	for i in count:
		var p := Vector3(0, 0, -i * 4)
		var wet := sewer and i > 0 and i + 1 < count
		for side in [-1, 1]:
			owner_level._surface(self, p + Vector3(side * 2, 1.5, 0), Vector3(.24, 3, 4), paint)
		if wet:
			var water_depth := .07
			var base: MeshInstance3D = owner_level._box(
				self, p + Vector3(-.655, -.1, 0), Vector3(2.69, .2, 4), IRON
			)
			base.get_child(0).set_meta(Ground.META, &"agua")
			owner_level._surface(
				self, p + Vector3(1.345, -.1, 0), Vector3(1.31, .2, 4), Color("#746955")
			)
			_block(p + Vector3(EDGE, water_depth * .5, 0), Vector3(.075, water_depth, 4), RUST)
		else:
			owner_level._surface(self, p + Vector3(0, -.1, 0), Vector3(4, .2, 4), owner_level.FLOOR)
		owner_level._surface(self, p + Vector3(0, 3, 0), Vector3(4, .25, 4), Color("#464440"))
		if DisplayServer.get_name() == "headless":
			continue
		_arch(p, type, stripe, i)
		if i % 3 == 1:
			_lantern(owner_level, p, i % 6 == 1 or sewer)
		if i % 6 == 1:
			_sign(owner_level, p, id, type, stripe, i)
		if i % 4 == 2:
			var choices := ["cascotes_a", "cascotes_b", "ladrillos", "papeles"]
			if type == "peatonal":
				choices = ["maletas", "silla_vieja", "caja_carton", "papeles"]
			if type == "sotano":
				choices = ["lena", "bidon", "caja_madera", "cubo"]
			owner_level._prop(
				self, choices[(i / 4 + seed_value) % 4], p + Vector3(-1.32, .01, .4), .12 * sin(i)
			)
	if DisplayServer.get_name() == "headless":
		set_process(false)
		return
	if sewer:
		_channel()
	_batch(BoxMesh.new(), _beams, false)
	var cylinder := CylinderMesh.new()
	cylinder.radial_segments = 8
	cylinder.rings = 1
	cylinder.height = 1
	cylinder.top_radius = .5
	cylinder.bottom_radius = .5
	_batch(cylinder, _pipes, false)
	_batch(BoxMesh.new(), _bulbs, true)
	_beams.clear()
	_bulbs.clear()
	_pipes.clear()
	set_process(sewer)


func _arch(p: Vector3, type: String, stripe: Color, i: int) -> void:
	for sign_x in [-1, 1]:
		_block(p + Vector3(sign_x * 1.85, 1.44, 0), Vector3(.063, .19, 4), stripe)
		_block(p + Vector3(sign_x * 1.85, 1.61, 0), Vector3(.063, .045, 4), PALE)
		_block(p + Vector3(sign_x * 1.82, .15, 0), Vector3(.13, .31, 4), IRON)
		_block(p + Vector3(sign_x * 1.82, 1.44, -1.86), Vector3(.24, 2.9, .24), IRON)
		_block(p + Vector3(sign_x * 1.53, 2.51, -1.86), Vector3(.91, .27, .28), IRON, sign_x * .79)
		_block(p + Vector3(sign_x * 1.68, .28, -1.85), Vector3(.07, .28, .25), stripe)
	_block(p + Vector3(0, 2.81, -1.86), Vector3(3.82, .19, .26), IRON)
	for line in 3 if type == "galeria" else 1:
		var center := p + Vector3(-1.42 + .36 * line, 2.46, 0)
		var w := .31 if line == 0 else .18
		_rod(
			center + Vector3.BACK * 2, center + Vector3.FORWARD * 2, w, RUST if line == 0 else IRON
		)
		_rod(center + Vector3.BACK * .1, center + Vector3.FORWARD * .08, w + .055, IRON)
	for k in 2:
		var start := p + Vector3(1.25 + k * .17, 2.58, 2.14)
		var prev := start
		for j in range(1, 9):
			var t := j / 8.
			var next := (
				start
				+ Vector3(.044 * sin(t * PI), -sin(t * PI) * (.15 + .22 * k + .06 * sin(i)), -4 * t)
			)
			_rod(prev, next, .029, IRON)
			prev = next
	if type == "colector":
		for j in 6:
			_block(p + Vector3(1.29, .004, j * .68 - 1.95), Vector3(1.14, .012, .028), IRON)
	elif type == "peatonal":
		for j in 8:
			_block(p + Vector3(0, .005, .5 * j - 1.99), Vector3(3.7, .012, .013), IRON)
		for x in [-1.12, 0, 1.12]:
			_block(p + Vector3(x, .005, 0), Vector3(.016, .013, 4), IRON)
	elif type == "sotano":
		for j in 5:
			_block(
				p + Vector3(-1.68, 1.16, j * .4 - .86), Vector3(.07, 2.31, .36), Color("#594330")
			)


func _sign(rooms: Node3D, p: Vector3, id: String, kind: String, stripe: Color, i: int) -> void:
	var title: String = SIGNS[kind]
	if id == "via_paso_mercado_0":
		title = "РЫНОК"
	elif id == "via_tunel_estacion_0":
		title = "ВОКЗАЛ"
	var at := p + Vector3(0, 2.36, -1.86)
	_block(at, Vector3(2.16, .41, .08), IRON)
	_block(at, Vector3(2.08, .34, .103), stripe)
	for side in [1, -1]:
		rooms._text(
			self,
			at + Vector3(0, 0, side * .062),
			"↑   " + title + "   /   %02d" % (i / 6 + 1),
			.00365,
			Color("#f5e9be"),
			0.0 if side == 1 else PI
		)
	for n in 4:
		var clip := p + Vector3(1.796, 1.68 + .18 * sin(n * 4.41), -1.05 + n * .42)
		_block(clip, Vector3(.034, .48, .31), PALE)
		for j in 4:
			_block(
				clip + Vector3(-.021, .09 - .059 * j, 0),
				Vector3(.012, .014, .178 + .016 * sin(j)),
				IRON
			)


func _lantern(rooms: Node3D, p: Vector3, amber: bool) -> void:
	var tint := Color("#ffd08c") if amber else Color("#a6dae0")
	_block(p + Vector3(0, 2.69, 0), Vector3(.98, .16, .38), IRON)
	_bulbs.append(
		[Transform3D(Basis.from_scale(Vector3(.84, .10, .27)), p + Vector3(0, 2.58, 0)), tint]
	)
	for x in [-.38, -.12, .12, .38]:
		_block(p + Vector3(x, 2.56, 0), Vector3(.021, .128, .29), IRON)
	rooms._light(self, p + Vector3(0, 2.31, 0), tint, 2.56, 7.3)


func _channel() -> void:
	var pool := MeshInstance3D.new()
	var surface := PlaneMesh.new()
	surface.size = Vector2(EDGE - LEFT, (_segments - 2) * 4)
	pool.mesh = surface
	_wet = ShaderMaterial.new()
	_wet.shader = WATER
	_wet.set_shader_parameter("period", INTERVAL)
	_wet.set_shader_parameter("offset", Vector2((LEFT + EDGE) * .5, -(_segments - 1) * 2 + 4))
	pool.material_override = _wet
	pool.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pool.position = Vector3((LEFT + EDGE) * .5, .055, -(_segments - 1) * 2)
	add_child(pool)


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_time += delta
	_wet.set_shader_parameter("phase", _time)
	var camera := get_viewport().get_camera_3d()
	if _time < _drip:
		return
	_drip = (floorf(_time / INTERVAL) + 1) * INTERVAL
	if camera == null:
		return
	var pos := to_local(camera.global_position)
	if absf(pos.x) > 3 or absf(pos.y) > 4:
		return
	var z := clampi(roundi((-pos.z - 4) / 12.), 0, (_segments - 3) / 3)
	Soundscape.sound(get_tree(), to_global(Vector3(-.9, .1, -4 - z * 12)), 18, &"filtracion")


func _block(at: Vector3, size: Vector3, color: Color, roll := 0.) -> void:
	_beams.append([Transform3D(Basis(Vector3.BACK, roll).scaled_local(size), at), color])


func _rod(a: Vector3, b: Vector3, width: float, color: Color) -> void:
	var frame := Basis(Quaternion(Vector3.UP, a.direction_to(b)))
	_pipes.append(
		[
			Transform3D(frame.scaled_local(Vector3(width, a.distance_to(b), width)), (a + b) * .5),
			color
		]
	)


func _batch(mesh: PrimitiveMesh, parts: Array, shine: bool) -> void:
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.vertex_color_is_srgb = true
	material.roughness = .82
	if shine:
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mesh.material = material
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_colors = true
	batch.mesh = mesh
	batch.instance_count = parts.size()
	for i in parts.size():
		batch.set_instance_transform(i, parts[i][0])
		batch.set_instance_color(i, parts[i][1])
	var pieces := MultiMeshInstance3D.new()
	pieces.multimesh = batch
	add_child(pieces)

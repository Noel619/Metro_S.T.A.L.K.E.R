extends RefCounted
## Un lote opaco y otro de tela por conjunto. Coordenadas locales en metros.
const PATINA := Color("#3c7779")
const RUST := Color("#93452f")
const METAL := Color("#363938")
const INK := Color("#212629")
const GOLD := Color("#daa759")
const PAPER := Color("#e3d6b1")
const WOOD := Color("#77533d")
const RED := Color("#aa392c")
const BLUE := Color("#3a5665")
const SNOW := Color("#b7b9ae")
const WINTER := preload("res://assets/materials/nevado.tres")
const ROOM := preload("res://assets/materials/base_vertex.tres")
var root: Node3D
var solid := MeshBuffer.new()
var fabric := MeshBuffer.new()
var rng := RandomNumberGenerator.new()


func _init(parent: Node3D, key: String) -> void:
	root = parent
	rng.seed = hash(key)


func box(at: Vector3, size: Vector3, ink: Color, angle := 0., pitch := 0.) -> void:
	var axes := Basis(Vector3.BACK, angle) * Basis(Vector3.RIGHT, pitch)
	solid.add_box(at, axes * Basis.from_scale(size * .5), ink.srgb_to_linear())


func rod(a: Vector3, b: Vector3, width: float, tone: Color, depth := 0.) -> void:
	var line := b - a
	var normal := line.normalized()
	var axis := Vector3.BACK if absf(normal.z) < .94 else Vector3.UP
	var right := normal.cross(axis).normalized()
	var up := right.cross(normal)
	solid.add_box(
		(a + b) * .5,
		Basis(right * width * .5, line * .5, up * (depth if depth > 0 else width) * .5),
		tone.srgb_to_linear()
	)


func ring(at: Vector3, radius: float, width: float, ink: Color, count := 24) -> void:
	for i in count:
		var a := TAU * i / count
		var b := TAU * (i + 1) / count
		rod(
			at + Vector3(cos(a), sin(a), 0) * radius,
			at + Vector3(cos(b), sin(b), 0) * radius,
			width,
			ink
		)


func signboard(
	at: Vector3, words: String, width: float, ink := PAPER, font := &"rotulo", height := .62
) -> void:
	var sign := Label3D.new()
	sign.text = words
	sign.font = UiFonts.get_font(font)
	sign.font_size = 76
	sign.pixel_size = minf(
		height / 76.,
		width / maxf(1, sign.font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 76).x)
	)
	sign.position = at
	sign.outline_size = 0
	sign.shaded = true
	sign.modulate = ink
	sign.visibility_range_end = 64
	sign.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(sign)


func cloth(top: Vector3, width: float, length: float, tint: Color, pennant := false) -> void:
	var cols := 10
	var rows := 7
	var points := PackedVector3Array()
	var colors := PackedColorArray()
	var uv := PackedVector2Array()
	for x in cols + 1:
		var u := float(x) / cols
		var rip := 1. - absf(u - .5) * 1.84 if pennant else rng.randf_range(.88, 1.)
		for y in rows + 1:
			var v := float(y) / rows
			points.append(
				(
					top
					+ Vector3(
						(u - .5) * width,
						-v * length * rip,
						.037 * sin(16. * u + v * 2.) * (.31 + v)
					)
				)
			)
			colors.append(tint.srgb_to_linear())
			uv.append(Vector2(u, v))
			if x > 0 and y > 0:
				var i := points.size() - 1
				var j := i - rows - 1
				fabric.indices.append_array([j - 1, i - 1, i, j - 1, i, j])
	for i in points.size():
		fabric.normals.append(Vector3.BACK)
	var offset := fabric.vertices.size()
	if offset > 0:
		for i in range(fabric.indices.size() - cols * rows * 6, fabric.indices.size()):
			fabric.indices[i] += offset
	fabric.vertices.append_array(points)
	fabric.colors.append_array(colors)
	fabric.uvs.append_array(uv)


func prop(id: String, at: Vector3, yaw := 0., size := 1.) -> void:
	var item := load("res://assets/models/" + id + ".glb").instantiate() as Node3D
	item.position = at
	item.rotation.y = yaw
	item.scale = Vector3.ONE * size
	for collider: CollisionObject3D in item.find_children("*", "CollisionObject3D", true, false):
		collider.collision_layer = 0
		collider.collision_mask = 0
		if collider is RigidBody3D:
			collider.freeze = true
	for mesh: GeometryInstance3D in item.find_children("*", "GeometryInstance3D", true, false):
		mesh.visibility_range_end = 64
	root.add_child(item)


func finish(wind: Material = null, distance := 110.) -> void:
	if not solid.is_empty():
		var obj := MeshInstance3D.new()
		obj.name = "Oficio"
		obj.mesh = solid.to_mesh(WINTER if wind else ROOM)
		obj.visibility_range_end = distance
		root.add_child(obj)
	if not fabric.is_empty() and wind:
		var flag := MeshInstance3D.new()
		flag.name = "Lienzo"
		flag.mesh = fabric.to_mesh(wind)
		flag.visibility_range_end = minf(distance, 88)
		flag.custom_aabb = flag.mesh.get_aabb().grow(.85)
		root.add_child(flag)

class_name InteriorMesh
extends RefCounted
## Obra fija de un interior. Las piezas se agrupan en una malla de tinta y un cuerpo.
## El marco lleva las coordenadas de la habitación al espacio del edificio.

const STONE: Color = Color("#89816e")
const PLASTER: Color = Color("#b3a98e")
const PAINT: Color = Color("#486561")
const IRON: Color = Color("#403e39")
const BRASS: Color = Color("#c89752")
const WOOD: Color = Color("#82543d")
const DARK: Color = Color("#302e2a")
const FONT: Font = preload("res://assets/fonts/oswald/Oswald-SemiBold.ttf")
const MATERIAL: Material = preload("res://assets/materials/base_vertex.tres")

var frame: Transform3D = Transform3D.IDENTITY
var visual: MeshBuffer = MeshBuffer.new()
var solid: MeshBuffer = MeshBuffer.new()
var parent: Node3D


func _init(node: Node3D) -> void:
	parent = node


func finish() -> void:
	var mesh: MeshInstance3D = MeshInstance3D.new()
	mesh.name = "Interior"
	mesh.mesh = visual.to_mesh(MATERIAL)
	parent.add_child(mesh)
	var body: StaticBody3D = StaticBody3D.new()
	body.name = "Colision"
	parent.add_child(body)
	var holder: CollisionShape3D = CollisionShape3D.new()
	var shape: ConcavePolygonShape3D = ConcavePolygonShape3D.new()
	shape.backface_collision = true
	shape.set_faces(solid.faces())
	holder.shape = shape
	body.add_child(holder)


func box(at: Vector3, size: Vector3, color: Color, blocks: bool = true) -> void:
	var half: Basis = frame.basis * Basis.from_scale(size * 0.5)
	visual.add_box(frame * at, half, color.srgb_to_linear())
	if blocks:
		solid.add_box(frame * at, half, Color.WHITE)


func beam(
	a: Vector3, b: Vector3, width: float, height: float, color: Color, blocks: bool = true
) -> void:
	visual.add_beam(frame * a, frame * b, width, height, color.srgb_to_linear())
	if blocks:
		solid.add_beam(frame * a, frame * b, width, height, Color.WHITE)


## Los peldaños se ven uno a uno pero se pisan como una rampa, también al bajar.
func stairs(low: Vector3, high: Vector3, width: float, count: int) -> void:
	var step: Vector3 = (high - low) / count
	var side: Vector3 = (high - low).cross(Vector3.UP).normalized() * width * 0.5
	for i: int in count:
		var p: Vector3 = low + step * i + Vector3(step.x, 0, step.z) * 0.5
		beam(
			p - side,
			p + side,
			Vector2(step.x, step.z).length(),
			step.y + 0.02,
			STONE if i % 2 else Color("#746f64"),
			false
		)
		beam(
			p - side + Vector3.UP * step.y,
			p + side + Vector3.UP * step.y,
			0.04,
			0.025,
			BRASS if i % 5 == 0 else IRON,
			false
		)
	var corners: PackedVector3Array = [
		frame * (low - side), frame * (high - side), frame * (high + side), frame * (low + side)
	]
	solid.add_face(corners, Vector3.UP, [Color.WHITE])
	beam(low - Vector3.UP * 0.28, high - Vector3.UP * 0.28, width, 0.22, DARK, false)


func sign_at(words: String, at: Vector3, yaw: float, width: float, color: Color = PAINT) -> void:
	var old: Transform3D = frame
	frame = frame * Transform3D(Basis(Vector3.UP, yaw), at)
	box(Vector3.ZERO, Vector3(width, 0.56, 0.08), color, false)
	for side: float in [-1.0, 1.0]:
		box(Vector3(0, side * 0.245, 0.045), Vector3(width - 0.08, 0.018, 0.01), BRASS, false)
	var label: Label3D = Label3D.new()
	label.font = FONT
	label.font_size = 64
	label.outline_size = 0
	label.text = words
	label.pixel_size = minf(
		0.006, (width - 0.2) / FONT.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 64).x
	)
	label.modulate = Color("#f1dfb6")
	label.transform = frame.translated_local(Vector3(0, 0.02, 0.06))
	label.visibility_range_end = 55.0
	label.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(label)
	frame = old

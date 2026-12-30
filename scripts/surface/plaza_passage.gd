class_name PlazaPassage
extends InteriorMesh
## Paso del Trabajo. Las dos líneas de "subsuelo" se encuentran bajo el Minero.
## Los extremos se ajustan a la rejilla de 2 m del terreno. Cada tramo se da
## desde la calle al cruce, con +x hacia el centro y +z a la derecha.

const FLOOR_Y: float = -5.0
const LENGTH: float = 10.0
const WIDTH: float = 4.0
const CENTER: Vector2 = Vector2(430, 330)
const NAMES: PackedStringArray = ["METRO · OESTE", "CONTROL · ESTE", "AVENIDA · SO", "CORREOS · NE"]
const AXES: Array[Vector2] = [Vector2.RIGHT, Vector2.LEFT, Vector2.UP * -1, Vector2.UP]
const ENDS: Array[Vector2] = [Vector2(-10, 0), Vector2(10, 0), Vector2(-5, -6), Vector2(5, 6)]
const COLORS: Array[Color] = [
	Color("#46616a"), Color("#834331"), Color("#8e6934"), Color("#416351")
]

var mouths: Array[Transform3D] = []
var cuts: Array[Rect2] = []


func prepare(plan: CityPlan) -> void:
	var lines: Dictionary = {}
	for route: Dictionary in plan.data["subsuelo"]:
		lines[route["id"]] = route["puntos"]
	for i: int in 4:
		var end: Array = lines["paso_plaza_1" if i < 2 else "paso_plaza_2"][i % 2]
		var at: Vector2 = (Vector2(end[0], end[1]) / 2.0).round() * 2.0
		var along: Vector3 = CityPlan.to_world(AXES[i])
		var side: Vector3 = along.cross(Vector3.UP)
		var mouth: Transform3D = Transform3D(Basis(along, Vector3.UP, side), CityPlan.to_world(at))
		mouths.append(mouth)
		var a: Vector2 = CityPlan.to_plan(mouth * Vector3(0, 0, -2))
		var b: Vector2 = CityPlan.to_plan(mouth * Vector3(LENGTH, 0, 2))
		cuts.append(Rect2(a, b - a).abs())


func build() -> void:
	frame = Transform3D(Basis(), CityPlan.to_world(CENTER, FLOOR_Y))
	box(Vector3(0, -0.1, 0), Vector3(20, 0.2, 12), STONE)
	box(Vector3(0, 3.35, 0), Vector3(20, 0.24, 12), PLASTER)
	for side: float in [-1.0, 1.0]:
		for z: float in [-4.0, 4.0]:
			box(Vector3(side * 10, 1.65, z), Vector3(0.24, 3.3, 4), PAINT)
		box(Vector3(side * 8.5, 1.65, -side * 6), Vector3(3, 3.3, 0.24), PAINT)
		box(Vector3(-side * 3.5, 1.65, -side * 6), Vector3(13, 3.3, 0.24), PAINT)
		for z: float in [-3.4, 3.4]:
			box(Vector3(2.1 * side, 1.65, z), Vector3(0.6, 3.3, 0.6), STONE)
	for i: int in mouths.size():
		_arm(i)
	finish()
	parent.set_meta(&"bocas", mouths)


func _arm(i: int) -> void:
	frame = mouths[i]
	var tone: Color = COLORS[i]
	var street: float = -0.1 if i < 2 else 0.06
	var foot: Vector3 = Vector3(LENGTH, FLOOR_Y, 0)
	stairs(foot, Vector3(0, street, 0), WIDTH, 29)
	var end: Vector3 = frame.affine_inverse() * CityPlan.to_world(CENTER + ENDS[i], FLOOR_Y)
	var bend: Vector3 = foot + Vector3.RIGHT * 4
	box(Vector3(-0.12, (FLOOR_Y + street) * 0.5, 0), Vector3(0.24, street - FLOOR_Y, 4), STONE)
	box(Vector3(LENGTH + 0.1, street - 0.28, 0), Vector3(0.3, 2.9, 4.45), STONE)
	sign_at("PASO SUBTERRÁNEO", Vector3(9.9, street + 0.69, 0), -PI * 0.5, 3.68, tone)
	sign_at(NAMES[i], Vector3(10.3, street + 0.69, 0), PI * 0.5, 3.68, tone)
	for side: float in [-1.0, 1.0]:
		var edge: Vector3 = Vector3.BACK * side * 2
		box(
			Vector3(5, (FLOOR_Y + street + 0.96) * 0.5, side * 2.12),
			Vector3(10, street + 0.96 - FLOOR_Y, 0.24),
			STONE
		)
		box(Vector3(5, street + 0.96, side * 2.12), Vector3(10.1, 0.09, 0.32), tone, false)
		beam(
			foot + edge * 0.93 + Vector3.UP,
			Vector3(0, street + 1, side * 1.86),
			0.08,
			0.08,
			BRASS,
			false
		)
		for pair: Array in [[foot, bend], [bend, end]]:
			var a: Vector3 = pair[0] + edge
			var b: Vector3 = pair[1] + edge
			beam(a, b, 0.2, 3.36, STONE)
			beam(a + Vector3.UP * 1.26, b + Vector3.UP * 1.26, 0.24, 0.26, tone, false)
			beam(a + Vector3.UP * 1.58, b + Vector3.UP * 1.58, 0.23, 0.045, BRASS, false)
	_deck(foot, bend)
	# Los triángulos largos y estrechos dan contactos inestables al caminar.
	var count: int = ceili(bend.distance_to(end) / 5.0)
	for k: int in count:
		var at: Vector3 = bend.lerp(end, float(k) / count)
		_deck(at, bend.lerp(end, float(k + 1) / count))
		box(at + Vector3.UP * 3.06, Vector3(0.22, 0.29, 4), IRON, false)
		box(at + Vector3.UP * 2.9, Vector3(0.24, 0.08, 1.4), PLASTER, false)
		if k % 4 == 0:
			sign_at(NAMES[i], at + Vector3.UP * 2.62, PI * 0.5, 3.35, tone)
	sign_at(NAMES[i], end + Vector3.UP * 2.65, PI * 0.5, 3.6, tone)


func _deck(a: Vector3, b: Vector3) -> void:
	var across: Vector3 = Vector3.BACK * 2.1
	for y: float in [0.0, 3.2]:
		var up: Vector3 = Vector3.UP * y
		var points: PackedVector3Array = [
			frame * (a - across + up),
			frame * (a + across + up),
			frame * (b + across + up),
			frame * (b - across + up)
		]
		var normal: Vector3 = Vector3.UP if y == 0.0 else Vector3.DOWN
		visual.add_face(points, normal, [STONE.srgb_to_linear()])
		solid.add_face(points, normal, [Color.WHITE])


## La calzada y su colisión están trianguladas de manera independiente. Se recorta
## cada una por el mismo rectángulo y se interpolan las UV en los nuevos bordes.
func excavate(transit: CityTransit, plan: CityPlan) -> void:
	for rect: Rect2 in cuts:
		var sector: Vector2i = plan.sector_of(rect.get_center())
		var center: Vector2 = plan.sector_rect(sector).get_center()
		var local: Rect2 = Rect2(rect.position - center, rect.size)
		for mesh: MeshBuffer in transit.meshes[sector].values():
			_cut(mesh, local, false)
		_cut(transit.collision[sector], local, true)
		for batch: Array in transit.instances.get(sector, {}).values():
			for k: int in range(batch.size() - 1, -1, -1):
				var pose: Transform3D = batch[k]
				if rect.grow(0.5).has_point(CityPlan.to_plan(pose.origin)):
					batch.remove_at(k)


static func _cut(mesh: MeshBuffer, rect: Rect2, physics: bool) -> void:
	var cutter: PackedVector2Array = [
		rect.position,
		rect.position + Vector2(rect.size.x, 0),
		rect.end,
		rect.position + Vector2(0, rect.size.y)
	]
	var kept: PackedInt32Array = []
	var faces: PackedVector3Array = []
	var clipped: MeshBuffer = MeshBuffer.new()
	var count: int = mesh.vertices.size() if physics else mesh.indices.size()
	for n: int in range(0, count, 3):
		var a: int = n if physics else mesh.indices[n]
		var b: int = n + 1 if physics else mesh.indices[n + 1]
		var c: int = n + 2 if physics else mesh.indices[n + 2]
		var p: Vector2 = CityPlan.to_plan(mesh.vertices[a])
		var q: Vector2 = CityPlan.to_plan(mesh.vertices[b])
		var r: Vector2 = CityPlan.to_plan(mesh.vertices[c])
		if not rect.intersects(Rect2(p, Vector2.ZERO).expand(q).expand(r)):
			if physics:
				faces.append(mesh.vertices[a])
				faces.append(mesh.vertices[b])
				faces.append(mesh.vertices[c])
			else:
				kept.append(a)
				kept.append(b)
				kept.append(c)
			continue
		var normal: Vector3 = (mesh.vertices[c] - mesh.vertices[a]).cross(
			mesh.vertices[b] - mesh.vertices[a]
		)
		for piece: PackedVector2Array in GridClip.subtract([p, q, r], cutter):
			var points: PackedVector3Array = []
			var uvs: PackedVector2Array = []
			for point: Vector2 in piece:
				var w: Vector3 = CityTransit.barycentric(point, p, q, r)
				points.append(
					mesh.vertices[a] * w.x + mesh.vertices[b] * w.y + mesh.vertices[c] * w.z
				)
				if not physics:
					uvs.append(mesh.uvs[a] * w.x + mesh.uvs[b] * w.y + mesh.uvs[c] * w.z)
			clipped.add_face(points, normal, [Color.WHITE if physics else mesh.colors[a]], uvs)
	if physics:
		faces.append_array(clipped.faces())
		mesh.vertices = faces
	else:
		mesh.indices = kept
		mesh.append(clipped)

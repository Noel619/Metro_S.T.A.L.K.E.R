extends RefCounted
## Entradas de servicio fuera de taludes y patios obstruidos. Índice del lado,
## fracción de fachada y cota de la acera medidas con tests/portals.gd.
const SIDE_DOORS := {
	"CEN-HOT": [1, .5, 12.96],
	"IND-10": [2, .5, 0.],
	"OBR-03": [0, .75, 1.07],
	"PLZ-P4": [1, .5, 0],
	"OBR-09": [1, .5, .48],
	"OBR-B2": [0, .65, 0],
	"OBR-B4": [0, .2, 0],
	"CEN-V2-1": [2, .35, 14.0],
	"CEN-V2-4": [2, .5, 13.46],
	"CEN-V3-7": [2, .5, 13.89]
}


static func front(b: Dictionary) -> Array:
	var loop := CityPlan.ring(b.huella[0])
	var best := -INF
	var normal := Vector2.DOWN
	var p := loop[0]
	for i in loop.size():
		var a := loop[i]
		var c := loop[(i + 1) % loop.size()]
		var mid := (a + c) * .5
		var n := (c - a).normalized().orthogonal()
		if Geometry2D.is_point_in_polygon(mid + n * .22, loop):
			n = -n
		if SIDE_DOORS.has(b.id) and SIDE_DOORS[b.id][0] == i:
			var entrance := a.lerp(c, SIDE_DOORS[b.id][1]) + n * .85
			return [entrance, Vector3(n.x, 0, -n.y)]
		var score := minf(46, a.distance_to(c)) - n.y * 22
		if score > best:
			best = score
			p = mid + n * .85
			normal = n
	return [p, Vector3(normal.x, 0, -normal.y)]


## Ejes locales de la planta. +Z sale a la calle. El portal sobresale 85 cm.
static func frame(data: Dictionary, origin: Vector2) -> Transform3D:
	var entry := front(data)
	var outward: Vector3 = entry[1]
	var right := Vector3.UP.cross(outward)
	var start := CityPlan.to_world(entry[0] - origin, data.cota) - outward * .85
	return Transform3D(Basis(right, Vector3.UP, outward), start)


static func local_plan(data: Dictionary, origin: Vector2) -> PackedVector2Array:
	var inverse := frame(data, origin).affine_inverse()
	var loop := PackedVector2Array()
	for p in CityGeometry.clean(CityPlan.ring(data.huella[0])):
		var point: Vector3 = inverse * CityPlan.to_world(p - origin)
		loop.append(Vector2(point.x, -point.z))
	return loop

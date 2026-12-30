extends "res://scripts/world/quarters/detail.gd"
## Los cuatro monumentos del parque tienen malla y colisión idénticas.
## Las coordenadas locales toman el centro de la huella y la cota del plano.
const MODELS := ["PHO-01", "PHO-03", "PHO-A1", "PHO-A2"]


func build(data: Dictionary) -> MeshBuffer:
	match data.id:
		"PHO-01":
			_arches()
		"PHO-03":
			_memorial()
		"PHO-A1":
			_carousel()
		"PHO-A2":
			_swings()
	var result := MeshBuffer.new()
	result.append(solid, Vector3.UP * float(data.cota))
	for i in result.colors.size():
		result.colors[i].a = 0.
	return result


func _arches() -> void:
	for i in [-1, 1]:
		for z in [-14., -8., 8., 14.]:
			var p := Vector3(i * 4.7, 0, z)
			box(p + Vector3.UP * 4.5, Vector3(1.94, 10.2, 1.96), PAPER.darkened(.24))
			for j in 8:
				var a := TAU * j / 8
				rod(
					p + Vector3(cos(a), .31, sin(a)) * 1.06,
					p + Vector3(cos(a), 9.46, sin(a)) * 1.06,
					.29,
					SNOW
				)
			for h in [.31, 9.4]:
				box(p + Vector3.UP * h, Vector3(2.5, .84, 2.5), PATINA)
				box(p + Vector3.UP * (h + .44), Vector3(2.57, .16, 2.57), PAPER)
		for j in 16:
			var a := PI * j / 16.
			var b := PI * (j + 1) / 16.
			rod(
				Vector3(i * 4.7, 6 + 6 * sin(a), 7.9 * cos(a)),
				Vector3(i * 4.7, 6 + 6 * sin(b), 7.9 * cos(b)),
				.96,
				WOOD,
				1.46
			)
		box(Vector3(i * 4.7, 10.21, 0), Vector3(2.41, .86, 30.5), PAPER)
		box(Vector3(i * 4.7, 10.8, 0), Vector3(2.79, .42, 31.), PATINA)
		box(Vector3(i * 4.7, 10.05, i * 11.), Vector3(2.45, 3.2, 7.8), PAPER.darkened(.31))
		box(Vector3(i * 4.7, 11.89, i * 11.), Vector3(3., .52, 8.4), PATINA)
	for j in 12:
		box(Vector3(0, 10.24, j * 2.55 - 14.), Vector3(8.7, .48, .45), WOOD)
	for z in [-11., 11.]:
		box(Vector3(0, 9.97, z), Vector3(10., .84, 7.7), METAL)


func _memorial() -> void:
	for i in 5:
		box(
			Vector3(0, .04 + i * .177, 0),
			Vector3(9 - i * .67, .2, 7 - i * .6),
			METAL.lightened(.032 * i)
		)
	box(Vector3(0, 1.74, 0), Vector3(4.87, 1.9, 3.11), INK)
	for i in 4:
		var a := PI * .5 * i
		var b := a + PI * .5
		var points := PackedVector3Array(
			[
				Vector3(cos(a) * 2.38, 2.68, sin(a) * 2.38),
				Vector3(cos(b) * 2.38, 2.68, sin(b) * 2.38),
				Vector3(0, 18, 0)
			]
		)
		solid.add_face(
			points, Vector3(cos(a + .785), 0, sin(a + .785)), [PAPER.darkened(.34).srgb_to_linear()]
		)
	for i in 5:
		var a := TAU * i / 5
		rod(Vector3(0, 2.17, 1.63), Vector3(sin(a), 2.17 + cos(a) * .43, 1.63), .171, GOLD)


func _carousel() -> void:
	box(Vector3(0, 3.48, 0), Vector3(1.35, 7.2, 1.35), METAL)
	for i in 24:
		var a := TAU * i / 24
		var b := TAU * (i + 1) / 24
		var p := Vector3(cos(a), 0, sin(a))
		var q := Vector3(cos(b), 0, sin(b))
		var apex := Vector3.UP * 7.79
		var v := p * 7.64 + Vector3.UP * 5.42
		var w := q * 7.64 + Vector3.UP * 5.42
		var tone := RUST if i % 2 else PAPER
		if i not in [4, 5, 16]:
			solid.add_face([apex, v, w], Vector3.UP, [tone.srgb_to_linear()])
			solid.add_face([apex, v, w], Vector3.DOWN, [tone.darkened(.26).srgb_to_linear()])
			rod(v, w, .36, tone, .68)
			rod(v - Vector3.UP * .32, w - Vector3.UP * .32, .091, GOLD)
		rod(apex, v, .15, METAL)
		if i % 2 == 0:
			rod(v, p * 2.2 + Vector3.UP * 4.2, .121, METAL)
			rod(p * 2.2 + Vector3.UP * 4.2, Vector3.UP * 4, .18, PATINA)
			var chair := p * 6.23 + Vector3.UP * rng.randf_range(.68, 1.64)
			for side in [-1, 1]:
				var start: Vector3 = chair + p * side * .41
				rod(
					start if i != 6 else start + Vector3.UP,
					p * (6.23 + side * .41) + Vector3.UP * 5.82,
					.046,
					METAL
				)
			if i != 6:
				var left := p.cross(Vector3.UP)
				rod(chair - p * .56, chair + p * .56, .16, [BLUE, RED, GOLD][i % 3], .71)
				rod(
					chair - p * .54 + left * .31 + Vector3.UP * .24,
					chair + p * .54 + left * .31 + Vector3.UP * .24,
					.46,
					PATINA,
					.1
				)
		if i % 6 == 1:
			rod(p * 6.8 - Vector3.UP * .79, p * 6.8 + Vector3.UP * 5.79, .21, RUST)
	for i in 5:
		box(Vector3(0, 1.36 + i * .61, 0), Vector3(1.46, .2, 1.46), GOLD)


func _swings() -> void:
	for row in [-1, 1]:
		var base := Vector3(0, 0, row * 3.19)
		for x in [-4.7, 0., 4.7]:
			var top := base + Vector3(x, 4.77, 0)
			for side in [-1, 1]:
				rod(top, base + Vector3(x, -.62, side * 1.86), .16, PATINA)
		rod(base + Vector3(-5, 4.77, 0), base + Vector3(5, 4.77, 0), .21, RED)
		for i in 4:
			var center := base + Vector3(i * 2.34 - 3.49, .8, .13)
			var tilt := .67 if i == 2 else 0.
			box(center, Vector3(1.29, .091, .52), WOOD, tilt)
			for s in [-1, 1]:
				var start: Vector3 = center + Vector3(s * .57, tilt * s * .57, 0)
				rod(start, start + Vector3(0, 3.98 - tilt * s * .57, -.13), .036, METAL)

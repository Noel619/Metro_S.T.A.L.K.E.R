extends "res://scripts/world/quarters/detail.gd"


## Cada patio usa su polígono real. Se apartan los postes y porterías del centro.
static func populate(parent: Node3D, city: City, fabric_material: Material) -> void:
	var recipe := load("res://scripts/world/quarters/yards.gd")
	var index := 0
	for yard: Dictionary in city.plan.data.patios:
		var outline := CityPlan.ring(yard.forma[0])
		var axis := CityGeometry.long_axis(outline)
		var center := CityGeometry.centroid(outline)
		var along := CityGeometry.extent(outline, axis)
		var across := CityGeometry.extent(outline, axis.orthogonal())
		var group := Node3D.new()
		group.name = "%s_%03d" % [yard.tipo, index]
		parent.add_child(group)
		group.position = CityPlan.to_world(center, city.surface_height(center))
		group.rotation.y = axis.angle()
		var detail = recipe.new(group, group.name)
		detail.layout(
			yard.tipo, (along.y - along.x) * .5, (across.y - across.x) * .5, int(yard.zona), city
		)
		detail.finish(fabric_material, 104)
		index += 1


func layout(kind: String, half: float, depth: float, zone: int, city: City) -> void:
	match kind:
		"juegos":
			_play(zone)
		"pista", "hockey":
			for end in [-1, 1]:
				_goal(end * (half - 1.8), kind == "hockey", city)
		"huerto":
			for j in 4:
				var z := depth * (j - 1.5) * .49
				for x in [-1, 1]:
					box(Vector3(x * half * .65, .32, z), Vector3(.07, 1.64, .07), WOOD, .045 * j)
				rod(Vector3(-half * .65, .79, z), Vector3(half * .65, .93, z), .025, METAL)
				for k in 7:
					var start := Vector3(half * (k - 3) * .18, 0, z)
					rod(start, start + Vector3(.2, .46, .05), .045, WOOD)
		"cementerio":
			for j in 5:
				for i in 6:
					var p := Vector3(5.7 * (i - 2.5), 0, 6.2 * (j - 2))
					p.y = _height(city, p)
					var a := rng.randf_range(-.26, .26)
					box(p + Vector3.UP * .58, Vector3(.14, 1.68, .12), WOOD, a)
					box(p + Vector3(-.34 * a, .94, 0), Vector3(.83, .126, .12), WOOD, a)
					box(p + Vector3(-.18 * a, .62, .081), Vector3(.33, .2, .034), PAPER, a)
					box(p + Vector3(0, .046, .97), Vector3(.96, .17, 2.05), INK)
		"patio_transformadores":
			for j in 4:
				for i in 3:
					var base := Vector3((j - 1.5) * 14, 0, (i - 1) * 12)
					base.y = _height(city, base)
					box(base + Vector3.UP * 1.45, Vector3(3., 3.51, 2.4), BLUE)
					for n in 12:
						box(base + Vector3(n * .24 - 1.33, 1.5, 0), Vector3(.069, 3., 3.37), METAL)
					for n in 3:
						var at := base + Vector3(n - .98, 3.2, 0)
						rod(at, at + Vector3.UP * 1.52, .144, RUST)
						for k in 5:
							box(at + Vector3.UP * (.27 * k + .22), Vector3(.4, .118, .41), PAPER)
		"acero", "carbon":
			for i in 4:
				var at := Vector3((i - 1.5) * half * .39, 0, (1 if i % 2 else -1) * depth * .41)
				at.y = _height(city, at)
				for n in 6:
					box(
						at + Vector3(0, .12 * n, 0),
						Vector3(half * .34, .11, 1.38),
						METAL if n % 2 else RUST,
						.01 * n
					)
		"aparcamiento":
			for s in [-1, 1]:
				var p := Vector3(s * half * .56, 0, depth * .77)
				p.y = _height(city, p)
				rod(p - Vector3.UP * .2, p + Vector3.UP * 2.21, .076, METAL)
				box(p + Vector3.UP * 2, Vector3(.51, .62, .065), BLUE)
				signboard(p + Vector3(0, 2, .044), "P", .3, PAPER, &"rotulo", .44)
		"basuras":
			for s in [-1, 1]:
				var p := Vector3(s * half * .32, 0, 0)
				p.y = _height(city, p)
				box(
					p + Vector3.UP * .44,
					Vector3(1., 1.14, .95),
					PATINA.darkened(.24) if s == 1 else METAL
				)
				box(p + Vector3.UP * 1.04, Vector3(1.09, .09, 1.08), INK, .081 * s)
				box(p + Vector3(0, .86, .5), Vector3(.24, .095, .083), RUST)


func _height(city: City, at: Vector3) -> float:
	return city.surface_height(CityPlan.to_plan(root.transform * at)) - root.position.y


func _play(zone: int) -> void:
	var tone: Color = [RED, BLUE, PATINA, GOLD, RUST, BLUE, RED, PATINA][zone - 1]
	for side in [-1, 1]:
		var top := Vector3(1.77 * side, 2.6, -1.6)
		for leg in [-1, 1]:
			rod(top, Vector3(1.77 * side, -.42, -1.6 + leg * .91), .112, tone)
		var y := rng.randf_range(.49, .79)
		for i in [-1, 1]:
			var x: float = side * .83 + i * .43
			rod(Vector3(x, 2.6, -1.6), Vector3(x, y, -1.54), .028, METAL)
		box(Vector3(side * .83, y, -1.54), Vector3(.97, .09, .39), WOOD)
	rod(Vector3(-1.94, 2.59, -1.6), Vector3(1.94, 2.59, -1.6), .123, RED)
	if zone == 2:
		for s in [-1, 1]:
			rod(Vector3(s * 3.6, -.41, 2.48), Vector3(s * 3.6, 2.68, 2.48), .074, BLUE)
		rod(Vector3(-3.6, 2.59, 2.48), Vector3(3.6, 2.59, 2.48), .029, INK)
		for j in 5:
			cloth(
				Vector3(-2.84 + 1.18 * j, 2.59, 2.48),
				rng.randf_range(.52, 1.13),
				rng.randf_range(.43, 1.66),
				[PAPER, RED, SNOW, BLUE, PAPER][j]
			)
	else:
		for side in [-1, 1]:
			box(Vector3(side * .89, .22, 1.36), Vector3(.12, .84, .54), METAL)
		for i in 3:
			box(Vector3(0, .6, 1.2 + .18 * i), Vector3(2.27, .081, .14), tone)
		box(Vector3(0, .92, 1.14), Vector3(2.27, .27, .11), WOOD)


func _goal(x: float, hockey: bool, city: City) -> void:
	var top := 1.26 if hockey else 2.35
	var wide := 1.05 if hockey else 2.86
	var at := Vector3(x, 0, 0)
	at.y = _height(city, at)
	var tone := RED if hockey else PAPER
	var back := signf(x) * .79
	for s in [-1, 1]:
		var p := at + Vector3(0, 0, s * wide)
		rod(p - Vector3.UP * .31, p + Vector3.UP * top, .087, tone)
		rod(p + Vector3.UP * top, p + Vector3(back, .05, 0), .062, METAL)
	rod(at + Vector3(0, top, -wide), at + Vector3(0, top, wide), .087, tone)
	for j in 10:
		var z := wide * (j - 5) * .2
		rod(at + Vector3(0, top, z), at + Vector3(back, rng.randf_range(.01, .35), z), .02, METAL)
	if hockey:
		for j in 6:
			var p := at + Vector3(back * 2., 0, (j - 2.5) * 1.7)
			box(p + Vector3.UP * .38, Vector3(.091, 1.23, 1.66), PAPER)
			box(p + Vector3.UP * .97, Vector3(.13, .1, 1.68), RED)

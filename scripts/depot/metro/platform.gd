extends "res://scripts/world/quarters/detail.gd"
## Eje X paralelo a la vía. Las cotas corresponden a Station.FRONT + 6,70.
const CREAM := Color("#c3ab80")
const JADE := Color("#295555")
const TILE := Color("#858071")
const STONE := Color("#988c77")
const AMBER := Color("#ffb665")
const ICE := Color("#99d6ec")
var body: StaticBody3D
var patina := ROOM.duplicate() as ShaderMaterial


func build(passage: Node3D) -> void:
	patina.shader = preload("res://assets/shaders/anden.gdshader")
	for piece: MeshInstance3D in passage.find_children("*", "MeshInstance3D", true, false):
		piece.material_override = patina
	body = StaticBody3D.new()
	root.add_child(body)
	body.name = "Fabrica"
	foundation()
	arcade()
	for s in [-1, 1]:
		car(s)
		workshop(s)
		tunnel(s)
	market()
	beds()
	fittings()
	finish()
	root.get_node("Oficio").material_override = patina


func block(at: Vector3, size: Vector3) -> void:
	var shape := BoxShape3D.new()
	shape.size = size
	var node := CollisionShape3D.new()
	node.shape = shape
	node.position = at
	body.add_child(node)


func wall(at: Vector3, size: Vector3, tint: Color) -> void:
	box(at, size, tint)
	block(at, size)


func panel(at: Vector3, w: float, words: String, back := false, tint := JADE, h := .56) -> void:
	box(at, Vector3(w, h, .085), METAL)
	var n := Vector3.FORWARD if back else Vector3.BACK
	box(at + n * .052, Vector3(w - .065, h - .06, .023), tint)
	signboard(at + n * .07, words, w - .19, PAPER, &"rotulo", h * .53)
	if back:
		(root.get_child(-1) as Label3D).rotation.y = PI


func lamp(at: Vector3, color: Color, power: float, reach: float, essential := false) -> void:
	var light := OmniLight3D.new()
	light.position = at
	light.light_color = color
	light.light_energy = power
	light.omni_range = reach
	light.omni_attenuation = .93
	light.set_meta("reserva", essential)
	light.set_meta("watts", power)
	root.add_child(light)
	var tube := MeshInstance3D.new()
	var bulb := BoxMesh.new()
	var cold := color.b > color.r
	bulb.size = Vector3(1.34, .07, .11) if cold else Vector3(.16, .2, .16)
	tube.mesh = bulb
	tube.position = at + Vector3.UP * .16
	var glass := StandardMaterial3D.new()
	glass.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glass.albedo_color = color
	glass.emission_enabled = true
	glass.emission = color
	glass.emission_energy_multiplier = 2.8
	tube.material_override = glass
	root.add_child(tube)
	light.set_meta("tubo", tube)
	box(at + Vector3.UP * .31, Vector3(1.52, .12, .26) if cold else Vector3(.42, .1, .42), METAL)
	rod(at + Vector3.UP * .36, at + Vector3.UP * 1.5, .026, INK)


func cable(a: Vector3, b: Vector3, drop: float, tone := INK, thick := .032) -> void:
	var start := a
	for j in range(1, 13):
		var u := j / 12.
		var end := a.lerp(b, u) + Vector3.DOWN * drop * 4 * u * (1 - u)
		rod(start, end, thick, tone)
		start = end


func foundation() -> void:
	wall(Vector3(0, -.12, 17.55), Vector3(52.2, .24, 14.6), TILE)
	wall(Vector3(0, 2.05, 24.9), Vector3(52.4, 4.1, .24), JADE)
	for s in [-1, 1]:
		wall(Vector3(20.5 * s, 2.05, 10.32), Vector3(11, 4.1, .2), STONE)
		wall(Vector3(26 * s, 2, 13.04), Vector3(.26, 4, 5.65), STONE)
		wall(Vector3(26 * s, 2, 22.04), Vector3(.26, 4, 5.82), STONE)
		wall(Vector3(26 * s, 3.6, 17.5), Vector3(.24, 1.2, 3.5), METAL)
		# Cierra el antiguo paso de carga y el trasdós del testero.
		box(Vector3(26 * s, 5.54, 17.56), Vector3(.25, 4.9, 14.6), JADE)
		box(Vector3(26 * s, 3.4, 17.5), Vector3(.36, .38, 4.5), GOLD)
		for z in [15.79, 19.21]:
			box(Vector3(26 * s, 1.58, z), Vector3(.39, 3.16, .24), METAL)
			for i in 8:
				box(Vector3(26 * s, .17 + i * .4, z), Vector3(.405, .19, .25), GOLD)
	box(Vector3(-15.12, 1.8, 6.55), Vector3(.23, 3.6, 4), WOOD)
	for i in 10:
		box(
			Vector3(-14.96, 1.63, 4.84 + i * .38),
			Vector3(.11, 3.26, .34),
			WOOD.lightened(.018 * (i % 4))
		)
	for i in 24:
		var a := PI * i / 24.
		var b := PI * (i + 1) / 24.
		var u := Vector3(0, 3.7 + 3.84 * sin(a), 17.55 + 7.38 * cos(a))
		var v := Vector3(0, 3.7 + 3.84 * sin(b), 17.55 + 7.38 * cos(b))
		box(
			(u + v) * .5,
			Vector3(52.1, .24, u.distance_to(v) + .09),
			STONE,
			0,
			atan2(v.z - u.z, v.y - u.y) - PI * .5
		)
		for x in range(-25, 26, 5):
			rod(u + Vector3(x, -.18, 0), v + Vector3(x, -.18, 0), .32, METAL)
	for x in range(-25, 26, 5):
		for z in [10.65, 24.33]:
			if abs(x) == 20 and z < 12:
				continue
			box(Vector3(x, 1.94, z), Vector3(.38, 3.9, .3), METAL)
			box(Vector3(x, 3.62, z), Vector3(.71, .42, .66), RUST)
		for z in [14.4, 19.4]:
			rod(Vector3(x, 5.09, z), Vector3(x, 7.24, z), .057, METAL)
		box(Vector3(x, 5.1, 16.9), Vector3(.11, .13, 6.3), METAL)
		if x < 25:
			for i in 3:
				cable(
					Vector3(x, 5, 14.6 + i * .12), Vector3(x + 5, 5, 14.6 + i * .12), .27 + i * .16
				)
			for j in 9:
				box(Vector3(x + .27 + j * .56, .017, 20.69), Vector3(.39, .026, .18), GOLD)
	for z in [11.26, 11.58, 23.74]:
		box(Vector3(0, 4.24, z), Vector3(52, .19, .19), RUST)
		for x in range(-25, 26, 2):
			box(Vector3(x, 4.24, z), Vector3(.13, .24, .24), METAL)
	for x in [-22, -14, -6, 0, 6, 14, 22]:
		lamp(Vector3(x, 3.92, 17.5), ICE if x % 4 else AMBER, 1.55, 7.35, x == 0)
		rod(Vector3(x, 4.2, 17.5), Vector3(x, 7.46, 17.5), .027, INK)


func arcade() -> void:
	for part in [[-15, -12.3], [-9.7, -7.3], [-4.7, 4.7], [7.3, 9.7], [12.3, 15]]:
		block(Vector3((part[0] + part[1]) * .5, 1.96, 9.9), Vector3(part[1] - part[0], 3.92, .7))
	for x in [-11, -6, 6, 11]:
		block(Vector3(x, 3.5, 9.9), Vector3(2.6, 1, .7))
		box(Vector3(x, .012, 9.9), Vector3(2.6, .024, .72), TILE)
		panel(
			Vector3(x, 3.48, 9.38),
			3.06,
			{-11: "ENFERMERÍA", -6: "COMEDOR", 6: "MERCADO", 11: "TALLER"}[x],
			true,
			JADE,
			.46
		)
		panel(Vector3(x, 3.46, 10.36), 3.1, "CONSIGNA    •    SALIDA", false, JADE, .44)
		for z in [8.55, 10.96]:
			box(Vector3(x, .036, z), Vector3(2.35, .012, .084), GOLD)
	for i in 6:
		var x: float = -15. + 5 * i
		for j in 3:
			cable(
				Vector3(x, 3.64, 8.94 + j * .16),
				Vector3(x + 5, 3.64, 8.94 + j * .16),
				.35 + .18 * j,
				INK if j != 1 else RUST
			)
	for z in [4.04, 4.3]:
		box(Vector3(0, 3.47, z), Vector3(30, .15, .15), METAL)
		for i in range(-14, 15, 2):
			box(Vector3(i, 3.47, z), Vector3(.14, .19, .19), RUST)
	for x in [-12.7, -7.5, 7.6, 12.8]:
		for i in 4:
			var p := Vector3(
				x + rng.randf_range(-.48, .48), rng.randf_range(1.18, 2.17), 9.45 - i * .009
			)
			box(
				p,
				Vector3(.41, .52, .012),
				PAPER.darkened(rng.randf_range(.0, .32)),
				rng.randf_range(-.12, .12)
			)
			box(p + Vector3(0, 0, -.01), Vector3(.16, .18, .012), TILE)
			signboard(
				p + Vector3(0, .17, -.024),
				"SE BUSCA" if i % 2 else "RACIONES",
				.34,
				RED,
				&"rotulo",
				.067
			)
			(root.get_child(-1) as Label3D).rotation.y = PI
			if i % 2:
				box(p + Vector3(0, .017, -.023), Vector3(.086, .078, .009), CREAM)
				box(p + Vector3(0, .056, -.029), Vector3(.09, .036, .009), INK)
				box(p + Vector3(0, -.056, -.026), Vector3(.129, .055, .009), BLUE)
			for j in 3:
				box(
					p + Vector3(0, -.134 - j * .035, -.012),
					Vector3(.26 - j * .03, .011, .01),
					METAL
				)


func car(s: int) -> void:
	var x := s * 10.6
	for i in 14:
		box(
			Vector3(x, .021, 21.44 + i * .207),
			Vector3(19.66, .04, .199),
			WOOD.darkened(.19 + .028 * (i % 4))
		)
	for k in [-1, 1]:
		box(Vector3(x, .024, 20.99 + k * .066), Vector3(19.66, .047, .038), METAL)
	var paint := Color("#306266") if s < 0 else Color("#794337")
	wall(Vector3(x, 1.42, 24.38), Vector3(19.86, 2.84, .14), paint)
	box(Vector3(x, 2.99, 22.8), Vector3(19.93, .24, 2.98), METAL)
	box(Vector3(x, 3.14, 22.8), Vector3(19.76, .12, 2.3), JADE)
	for z in [21.29, 24.31]:
		box(Vector3(x, 2.89, z), Vector3(19.92, .22, .43), METAL, 0, .48 if z < 22 else -.48)
	for k in [-1, 1]:
		wall(Vector3(x + 9.86 * k, 1.44, 22.81), Vector3(.13, 2.88, 3.1), paint)
		box(Vector3(x + 9.94 * k, 1.7, 22.81), Vector3(.03, .94, 1.72), INK)
		box(Vector3(x + 10 * k, .42, 22.81), Vector3(.37, .25, 2.3), METAL)
	for i in range(-6, 7):
		var at := x + i * 1.5
		if abs(i) == 3:
			for side in [-1, 1]:
				box(Vector3(at + side * .746, 1.14, 21.14), Vector3(.095, 2.28, .19), GOLD)
				box(Vector3(at + side * .744, 1.17, 21.039), Vector3(.056, 1.73, .055), INK)
			box(Vector3(at, .024, 21.13), Vector3(1.5, .048, .45), GOLD)
			box(Vector3(at, 2.52, 21.2), Vector3(1.5, .53, .17), paint)
			panel(Vector3(at, 2.52, 21.05), 1.43, "Coche   %02d" % (4 + s), true, INK, .33)
			lamp(Vector3(at, 2.13, 22.45), AMBER, .92, 3.9, true)
			continue
		block(Vector3(at, 1.4, 21.25), Vector3(1.51, 2.8, .14))
		box(Vector3(at, .59, 21.25), Vector3(1.5, 1.18, .18), paint)
		box(Vector3(at, 2.485, 21.25), Vector3(1.5, .73, .18), paint)
		for k in [-1, 1]:
			box(Vector3(at + k * .65, 1.65, 21.25), Vector3(.2, .96, .18), paint)
		for y in [.18, .3, .42, .54, .66]:
			box(Vector3(at, y, 21.13), Vector3(1.5, .034, .066), paint.lightened(.1))
		for y in [1.03, 2.29]:
			box(Vector3(at, y, 21.132), Vector3(1.5, .104, .065), CREAM)
		for y in [1.19, 2.12]:
			box(Vector3(at, y, 21.16), Vector3(1.16, .05, .14), INK)
		box(Vector3(at, 1.65, 21.236), Vector3(.07, .97, .1), METAL)
		box(Vector3(at, 1.97, 21.231), Vector3(1.1, .058, .09), METAL)
		if i % 3 != 1:
			for j in 6:
				box(
					Vector3(at - .49 + j * .105, 1.64, 21.36 + .035 * (j % 2)),
					Vector3(.12, .96, .062),
					CREAM.darkened(.22 * (j % 2))
				)
		if i % 2 == 0:
			box(Vector3(at, 3.29, 22.68), Vector3(.84, .26, 1.32), METAL)
	panel(
		Vector3(x, 2.55, 21.07),
		3.9,
		"DORMITORIO  03" if s < 0 else "FAMILIAS  05",
		true,
		paint,
		.44
	)
	for i in [-8, -5, -2, 2, 5, 8]:
		cot(Vector3(x + i, 0, 23.79), s < 0, BLUE if s < 0 else RUST)
		box(Vector3(x + i + 1.26, 1.62, 24.22), Vector3(.36, 1.45, .27), WOOD)
		box(Vector3(x + i + 1.26, 1.38, 24.07), Vector3(.25, .18, .05), CREAM)
		box(Vector3(x + i + 1.26, 1.1, 23.94), Vector3(.44, .09, .49), WOOD)
		if i in [-8, -2, 5]:
			prop("taza_esmaltada", Vector3(x + i + 1.26, 1.16, 23.85))
		else:
			prop("velas", Vector3(x + i + 1.26, 1.15, 23.88))
		if s > 0:
			box(Vector3(x + i, 1.4, 24.28), Vector3(.72, .56, .058), WOOD)
			box(Vector3(x + i, 1.4, 24.23), Vector3(.6, .46, .054), CREAM)
			box(Vector3(x + i, 1.4, 24.18), Vector3(.48, .33, .05), BLUE)
			for j in 3:
				box(
					Vector3(x + i - .16 + j * .15, 1.32, 24.14),
					Vector3(.11, .21, .03),
					JADE.lightened(.11 * j)
				)
				box(Vector3(x + i - .16 + j * .15, 1.45, 24.14), Vector3(.09, .1, .03), CREAM)
		if i in [-5, 2, 8]:
			prop("maletas", Vector3(x + i - 1.29, 0, 23.85), PI)
			cable(Vector3(x + i - 1.32, 2.47, 23.16), Vector3(x + i + 1.26, 2.47, 23.16), .2)
			for j in 3:
				box(
					Vector3(x + i - .85 + j * .46, 2.04, 23.16),
					Vector3(.32, .62, .03),
					[CREAM, RUST, BLUE][j],
					.06 * j
				)
	lamp(Vector3(x, 2.13, 22.55), AMBER, .84, 4.6)
	for i in [-8, 8]:
		lamp(Vector3(x + i, 2.1, 22.64), AMBER, .7, 3.55)


func cot(p: Vector3, high: bool, tone: Color) -> void:
	for s in [-1, 1]:
		for t in [-1, 1]:
			box(
				p + Vector3(.97 * s, .99 if high else .39, .39 * t),
				Vector3(.06, 1.98 if high else .78, .06),
				METAL
			)
	for i in 2 if high else 1:
		var at := p + Vector3.UP * (.36 + 1.06 * i)
		box(at, Vector3(2, .084, .84), METAL)
		box(at + Vector3.UP * .112, Vector3(1.91, .15, .79), CREAM)
		box(at + Vector3(-.72, .237, 0), Vector3(.38, .13, .62), PAPER)
		box(at + Vector3(.29, .195, 0), Vector3(1.28, .066, .833), tone)
		box(at + Vector3(.29, .052, -.413), Vector3(1.28, .33, .042), tone)
		for x in [-.245, .67]:
			box(at + Vector3(x, .135, -.06), Vector3(.04, .204, .76), tone.lightened(.26))
	block(p + Vector3.UP * .34, Vector3(2, .68, .86))


func workshop(s: int) -> void:
	var x := 20 * s
	var hue := PATINA if s < 0 else RUST
	wall(Vector3(x - 4.72 * s, 1.74, 12.81), Vector3(.15, 3.48, 5.18), hue)
	box(Vector3(x, 3.53, 12.94), Vector3(9.61, .17, 5.43), METAL)
	for k in [-1, 1]:
		wall(Vector3(x + 3.02 * k, .6, 15.38), Vector3(3.54, 1.2, .13), hue)
		block(Vector3(x + 3.02 * k, 1.96, 15.38), Vector3(3.54, 1.68, .13))
		for i in 8:
			box(
				Vector3(x + 3.02 * k - 1.69 + i * .48, 1.94, 15.38),
				Vector3(.056, 1.52, .085),
				METAL
			)
		if s < 0:
			cot(Vector3(x + k * 2.88, 0, 11.31), false, JADE)
			prop("botiquin", Vector3(x + k * 1.6, .025, 11.4))
			for j in 4:
				box(
					Vector3(x + k * 4.09, 1.79, 11.12 + j * .4),
					Vector3(.1, 2.69, .43),
					SNOW.darkened(.05 * (j % 2))
				)
		else:
			wall(Vector3(x + 2.88 * k, .478, 11.11), Vector3(2.9, .95, .89), WOOD)
			prop("bateria_coche", Vector3(x + 2.66 * k, .97, 11.19))
			for j in 7:
				box(
					Vector3(x + 2.88 * k - .96 + j * .31, 1.89, 10.5),
					Vector3(.087, .45 + .14 * (j % 3), .065),
					METAL
				)
				box(
					Vector3(x + 2.88 * k - .96 + j * .31, 2.09, 10.52), Vector3(.216, .12, .1), GOLD
				)
	box(Vector3(x, 3, 15.38), Vector3(9.57, .82, .2), hue)
	panel(
		Vector3(x, 3.03, 15.52),
		5.26,
		"+   ENFERMERÍA   +" if s < 0 else "TALLER   Nº 2",
		false,
		hue,
		.72
	)
	for k in [-1, 1]:
		box(Vector3(x + k * 1.25, 1.36, 15.38), Vector3(.105, 2.72, .23), METAL)
		lamp(Vector3(x + 2.57 * k, 2.72, 12.71), ICE if k == s else AMBER, 1.47, 5.)
	if s < 0:
		box(Vector3(x, 2.34, 10.53), Vector3(1.1, .32, .13), RED)
		box(Vector3(x, 2.34, 10.53), Vector3(.32, 1.1, .14), RED)
	else:
		for i in 3:
			ring(Vector3(x, 1.5 + i * .25, 10.69), .41, .055, INK)
	if s < 0:
		for xx in [-21.71, -18.29]:
			box(Vector3(xx, 1.18, 11.59), Vector3(.04, 2.36, .04), METAL)
			box(Vector3(xx, 2.31, 11.59), Vector3(.44, .032, .045), METAL)
			box(Vector3(xx + .15, 2.09, 11.59), Vector3(.178, .38, .1), PAPER)
			box(Vector3(xx + .15, 1.98, 11.59), Vector3(.177, .138, .105), PATINA)
			cable(Vector3(xx + .15, 1.94, 11.58), Vector3(xx - .31, .79, 11.41), .19, CREAM, .016)
		for i in range(12):
			box(Vector3(x, 1.02 + i * .093, 10.502), Vector3(2.05, .037, .035), JADE)
		prop("silla_vieja", Vector3(-19, 0, 11.21), 2.5)
	for j in 4:
		prop("caja_madera", Vector3(x + 4 * s, .02, 12.18 + j * .72), rng.randf_range(-.1, .1))
	wall(Vector3(x - 2.24 * s, .51, 13.53), Vector3(2.3, 1.02, .85), hue)
	prop("quinque", Vector3(x - 2.98 * s, 1.04, 13.59))


func tunnel(s: int) -> void:
	var x := 32 * s
	wall(Vector3(x, -.12, 17.5), Vector3(12, .24, 3.35), METAL)
	for z in [15.81, 19.19]:
		wall(Vector3(x, 1.71, z), Vector3(12, 3.42, .16), JADE)
		for y in [2.12, 2.38, 2.61]:
			box(Vector3(x, y, z + (.21 if z < 17 else -.21)), Vector3(12, .13, .13), RUST)
	wall(Vector3(x, 3.21, 17.5), Vector3(12, .22, 3.4), INK)
	wall(Vector3(38 * s, 1.6, 17.5), Vector3(.24, 3.2, 3.4), METAL)
	for i in range(26, 39, 2):
		for k in [-1, 1]:
			box(Vector3(i * s, 1.17, 17.5 + 1.49 * k), Vector3(.11, 2.34, .14), METAL)
			rod(
				Vector3(i * s, 2.3, 17.5 + 1.5 * k), Vector3(i * s, 3.1, 17.5 + .59 * k), .16, METAL
			)
		box(Vector3(i * s, 3.04, 17.5), Vector3(.16, .12, 1.24), METAL)
	for i in [27, 33, 36]:
		lamp(Vector3(i * s, 2.53, 17.5), ICE if i != 36 else AMBER, .76, 4.9, i == 27)
	for i in range(40):
		box(Vector3((26 + i * .3) * s, .017, 17.5), Vector3(.072, .028, 1.3), TILE)
	if s == 1:
		for z in [16.42, 18.58]:
			wall(Vector3(35.74, .6, z), Vector3(3.3, 1.2, .79), JADE)
			for i in 10:
				box(Vector3(34.45 + i * .28, .82, z), Vector3(.094, .8, .84), METAL)
			box(Vector3(35.7, 1.38, z), Vector3(3.1, .28, .6), RUST)
			for i in [34.55, 36.95]:
				box(Vector3(i, 2.29, z), Vector3(.25, 1.69, .26), METAL)
	else:
		for i in range(5):
			for z in [16.29, 18.7]:
				wall(Vector3(-36 + i, .41, z), Vector3(.93, .82, .89), WOOD)
				for k in [-.32, .32]:
					box(Vector3(-36 + i + k, .42, z), Vector3(.063, .85, .91), METAL)
		wall(Vector3(-24.44, .54, 15.96), Vector3(2.65, 1.08, .78), JADE)
		for x2 in [-25.45, -23.43]:
			rod(Vector3(x2, 1., 15.61), Vector3(x2, 2.75, 15.61), .065, METAL)
		panel(Vector3(-24.44, 2.44, 15.6), 2.61, "GUARDIA", false, RED)
		prop("radio", Vector3(-24.96, 1.1, 15.9))


func market() -> void:
	for s in [-1, 1]:
		var x: float = s * 2.72
		var hue := RUST if s < 0 else JADE
		wall(Vector3(x, .5, 13.83), Vector3(4.62, 1., .98), WOOD)
		for j in 12:
			box(
				Vector3(x - 2.11 + j * .384, .47, 14.334),
				Vector3(.36, .85, .038),
				WOOD.lightened(.035 * (j % 4))
			)
		for k in [-1, 1]:
			box(Vector3(x + 2.27 * k, 1.66, 13.8), Vector3(.1, 3.32, .11), WOOD)
			rod(Vector3(x + 2.27 * k, 2.21, 13.8), Vector3(x + 1.58 * k, 3.14, 13.8), .077, WOOD)
		for j in 14:
			var at := Vector3(x - 2.31 + j * .356, 3.13, 12.84)
			var color := CREAM if j % 3 == 0 else hue
			box(at, Vector3(.355, .082, 3.83), color, 0, .16)
			box(at + Vector3(0, -.46, 1.86), Vector3(.355, .32 + .07 * sin(j), .05), color)
		panel(Vector3(x, 2.49, 14.75), 3.6, "COMEDOR" if s < 0 else "MERCADO", false, hue)
		lamp(Vector3(x, 2.16, 13.61), AMBER, 1.47, 4.6)
		for i in 3:
			box(Vector3(x, 1 + i * .59, 10.93), Vector3(4.4, .09, .81), WOOD)
			for j in 9:
				box(
					Vector3(x - 1.92 + j * .47, 1.23 + i * .59, 10.93),
					Vector3(.41, .36, .42),
					[RUST, CREAM, BLUE, JADE][rng.randi_range(0, 3)]
				)
		for j in 3:
			for k in range(6):
				var jar := Vector3(x - 1.4 + .55 * k, 1.13 + j * .59, 11.193)
				box(jar, Vector3(.18, .27, .182), [JADE, RUST, GOLD][(k + j) % 3])
				box(jar + Vector3.UP * .14, Vector3(.21, .046, .21), METAL)
				box(jar + Vector3.BACK * .092, Vector3(.17, .092, .018), CREAM)
		for j in 5:
			prop(
				(
					["taza_esmaltada", "sopa", "pan", "samovar", "taza_esmaltada"]
					if s < 0
					else ["radio_bolsillo", "botiquin", "filtro", "caja_carton_pequena", "velas"]
				)[j],
				Vector3(x - 1.74 + j * .84, 1.02, 13.91)
			)
	for x in [-10.1, -7.9]:
		wall(Vector3(x, .42, 13.86), Vector3(1.31, .84, 2.81), WOOD)
		for i in [-1, 1]:
			prop("taza_esmaltada", Vector3(x, .87, 13.86 + i * .78))
	for x in [-11.37, -6.67]:
		wall(Vector3(x, .24, 13.86), Vector3(.45, .48, 2.95), WOOD)
	for x in [8, 9.04, 10.08]:
		wall(Vector3(x, .41, 13.17), Vector3(.96, .82, 1.18), WOOD)
		prop("caja_madera_b", Vector3(x, .83, 13.17), .07)
		prop("bidon", Vector3(x, .02, 11.54))
	panel(Vector3(0, 3.93, 10.72), 7.26, "ТУМАНСК    •    ТУПИК", false, JADE, .76)


func beds() -> void:
	for s in [-1, 1]:
		for i in range(4):
			var x: float = s * (21.62 + i * .96)
			wall(Vector3(x, .552, 23.77), Vector3(.89, 1.1, 1.46), WOOD)
			prop("caja_madera", Vector3(x, 1.12, 23.77))
		for x in [13.39, 16.38]:
			prop("banco_estacion", Vector3(x * s, 0, 19.88), PI)
			block(Vector3(x * s, .37, 19.88), Vector3(1.91, .74, .53))


func fittings() -> void:
	for x in [-18, -8, 8, 18]:
		for edge in [-2.12, 2.12]:
			rod(Vector3(x + edge, 3.66, 15.76), Vector3(x + edge, 7.42, 15.76), .037, METAL)
		var title := "←  GUARDIA    •    GENERADORES  →"
		panel(Vector3(x, 3.48, 15.81), 5.76, title, false, JADE, .54)
		panel(Vector3(x, 3.48, 15.71), 5.76, "←  GENERADORES    •    GUARDIA  →", true, JADE, .54)
	for s in [-1, 1]:
		cable(Vector3(0, 5.06, 19.52), Vector3(s * 10, 5.06, 19.52), .94)
		for i in 5:
			var pos := Vector3(s * (2.48 + i * .81), 3.94 + absf(i - 3) * .08, 19.52)
			box(
				pos,
				Vector3(.6, .63 + rng.randf() * .3, .04),
				[RUST, STONE, BLUE, JADE, CREAM][i],
				.08 * cos(i)
			)

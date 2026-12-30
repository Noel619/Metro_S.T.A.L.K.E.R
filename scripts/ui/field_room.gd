extends Node3D
## Almacén en desuso del andén 7. Espacio aislado de la simulación de la ciudad.
const PLASTER := preload("res://assets/shaders/interior.gdshader")
const IRON := Color("#302f2b")
const RUST := Color("#794532")
const STRIPE := Color("#b88750")
var camera: Camera3D


func _ready() -> void:
	camera = Camera3D.new()
	add_child(camera)
	camera.fov = 31
	camera.near = .045
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#222c2f")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#b8c5c8")
	env.ambient_light_energy = .32
	env.fog_enabled = true
	env.fog_light_color = Color("#596465")
	env.fog_density = .013
	env.fog_sky_affect = 0
	camera.environment = env
	_block(Vector3(0, -.111, 0), Vector3(18, .22, 19), Color("#544f49"))
	for j in range(-8, 9):
		_block(Vector3(j * 1.1, -.003, 0), Vector3(.012, .01, 14), IRON)
		_block(Vector3(0, -.003, j * 1.1), Vector3(17, .01, .012), IRON)
	for i in 96:
		if i % 8 == 0:
			continue
		var yaw := TAU * i / 96
		var at := Vector3(sin(yaw) * 1.64, .004, cos(yaw) * 1.64)
		var width := .09 if i % 4 == 0 else .035
		_block(at, Vector3(.106, .004, width), STRIPE).rotation.y = yaw
	_block(Vector3(0, 2.87, -4.31), Vector3(18, 4, .26), Color("#666156"))
	_block(Vector3(0, .57, -4.31), Vector3(18, 1.45, .28), Color("#3c5558"))
	_block(Vector3(0, 1.32, -4.31), Vector3(18, .066, .3), STRIPE)
	for x in [-5.0, -2.97, 2.97, 5.0]:
		_block(Vector3(x, 2, -3.98), Vector3(.21, 5, .49), IRON)
		_block(Vector3(x, .38, -3.96), Vector3(.31, .76, .6), RUST)
	for i in 3:
		var pipe := MeshInstance3D.new()
		var tube := CylinderMesh.new()
		tube.top_radius = .079 if i == 0 else .048
		tube.bottom_radius = tube.top_radius
		tube.height = 17
		pipe.mesh = tube
		add_child(pipe)
		pipe.position = Vector3(0, 2.54 + i * .172, -3.62)
		pipe.rotation.z = PI / 2
		_paint(pipe, RUST if i == 0 else IRON)
	for x in [-3.9, 3.9]:
		_block(Vector3(x, 2.13, -4.13), Vector3(1.41, 1.58, .23), Color("#b6c9ca"), true)
		for j in range(-2, 3):
			_block(Vector3(x + j * .31, 2.13, -3.97), Vector3(.044, 1.59, .12), IRON)
		for j in [-.69, .0, .69]:
			_block(Vector3(x, 2.13 + j, -3.97), Vector3(1.51, .046, .13), IRON)
	for i in 5:
		_block(Vector3(-2.53 + i * .12, 1.26, -4.01), Vector3(.078, 2.51, .088), IRON)
	for i in 11:
		_block(Vector3(2.22, .115 + i * .215, -4.01), Vector3(.8, .035, .102), IRON)
	var number := Label3D.new()
	number.font = UiFonts.get_font(&"rotulo")
	number.font_size = 192
	number.pixel_size = .0047
	number.text = "07"
	number.modulate = Color("#938774")
	number.outline_size = 0
	number.shaded = true
	number.position = Vector3(2.26, 1.86, -3.88)
	add_child(number)
	Interiors._prop(self, "caja_madera", Vector3(-2.68, .02, -1.44), .27)
	Interiors._prop(self, "bidon", Vector3(-2.22, .01, -2.54))
	Interiors._prop(self, "maletas", Vector3(2.26, .01, -1.86), -.44)
	Interiors._prop(self, "papeles", Vector3(2, .022, -.5), .81)
	Interiors._prop(self, "cascotes_b", Vector3(-1.9, .0, -.2))
	Interiors._prop(self, "ladrillos", Vector3(2.88, .0, -2.42))
	_light(Vector3(-1.8, 3.59, 2.3), "#ffdaa9", 5.9, 6.3, true)
	_light(Vector3(2.31, 2.37, -1.81), "#a7d7ef", 6.9, 5.0, false)
	_light(Vector3(-2.91, 1.31, -2.07), "#ff9e5b", 2.54, 3.45, false)
	_light(Vector3(.88, 1.27, 2.37), "#b0c5d2", 1.67, 4.25, false)
	_dust()


func _paint(piece: MeshInstance3D, color: Color) -> void:
	var material := ShaderMaterial.new()
	material.shader = PLASTER
	material.set_shader_parameter("pigment", color)
	piece.material_override = material


func _block(at: Vector3, dims: Vector3, tint: Color, lit := false) -> MeshInstance3D:
	var block := Interiors._box(self, at, dims, tint, false)
	if lit:
		var glow := StandardMaterial3D.new()
		glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		glow.albedo_color = tint
		block.material_override = glow
	else:
		_paint(block, tint)
	return block


func _light(at: Vector3, tint: String, power: float, reach: float, shadows: bool) -> void:
	var light := OmniLight3D.new()
	add_child(light)
	light.position = at
	light.light_color = Color(tint)
	light.light_energy = power
	light.omni_range = reach
	light.shadow_enabled = shadows
	light.omni_attenuation = 1.53


func _dust() -> void:
	var dust := CPUParticles3D.new()
	dust.position = Vector3(0, 2.54, -1.14)
	dust.lifetime = 16
	dust.preprocess = 10
	dust.amount = 125
	dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	dust.emission_box_extents = Vector3(4, 1.15, 2.2)
	dust.gravity = Vector3(.016, -.027, 0)
	dust.initial_velocity_max = .16
	var fleck := SphereMesh.new()
	fleck.radius = .005
	fleck.height = .01
	fleck.rings = 2
	fleck.radial_segments = 4
	dust.mesh = fleck
	add_child(dust)


## Embocadura de la bajante. El Inquilino sigue bajo el forjado.
func hatch() -> Node3D:
	var group := Node3D.new()
	add_child(group)
	var pos := Vector3(0, .01, .12)
	Interiors._box(group, pos, Vector3(.91, .024, .75), Color("#0e0d0f"), false)
	for s in [-1, 1]:
		Interiors._box(group, pos + Vector3(.46 * s, 0, 0), Vector3(.062, .095, .84), RUST, false)
		Interiors._box(group, pos + Vector3(0, 0, .389 * s), Vector3(1, .084, .062), RUST, false)
		for j in 6:
			Interiors._box(
				group,
				pos + Vector3(.46 * s, .051, .111 * j - .29),
				Vector3(.026, .017, .026),
				IRON,
				false
			)
	var grate := Node3D.new()
	group.add_child(grate)
	grate.position = pos + Vector3(0, .032, -.432)
	grate.rotation.x = -2.29
	for j in 8:
		Interiors._box(
			grate, Vector3(-.375 + .107 * j, 0, .35), Vector3(.049, .04, .70), IRON, false
		)
	for j in [0, .68]:
		Interiors._box(grate, Vector3(0, 0, j), Vector3(.86, .061, .043), RUST, false)
	return group

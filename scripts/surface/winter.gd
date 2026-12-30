class_name Winter
extends Node3D
## El clima visual comparte rumbo, velocidad y refugio con el modelo de percepción.

const Air := preload("res://scripts/world/quarters/air.gd")
const Yards := preload("res://scripts/world/quarters/yards.gd")
const SMOKE := preload("res://assets/shaders/ceniza.gdshader")
const CLOUD := preload("res://assets/textures/nubes.png")
const FIRES := [
	Vector2(354, 337),
	Vector2(402, 388),
	Vector2(244, 147),
	Vector2(537, 318),
	Vector2(584, 489),
	Vector2(208, 355),
	Vector2(93, 92),
	Vector2(1126, 589),
	Vector2(727, 828),
	Vector2(478, 986),
	Vector2(1010, 1040)
]
var air: Air
var fabric: ShaderMaterial
var level: SurfaceLevel
var sheltered := false
var flock_target := Vector3.INF
var _time := 0.0
var _check := 0.0
var _wind := Vector3.ZERO
var _snow: GPUParticles3D
var _mist: Array[MeshInstance3D] = []
var _fires: Array[OmniLight3D] = []
var _birds: Array[Node3D] = []
var _beacons: Array[OmniLight3D] = []
var _metal_at := 14.0
var _light := 1.0
var _flock := Vector3.INF


func _ready() -> void:
	level = get_parent() as SurfaceLevel
	if DisplayServer.get_name() == "headless":
		set_process(false)
		return
	fabric = ShaderMaterial.new()
	fabric.shader = preload("res://assets/shaders/tela_barrio.gdshader")
	_snow = GPUParticles3D.new()
	_snow.amount = 2600
	_snow.lifetime = 5.0
	_snow.preprocess = 4.0
	_snow.visibility_aabb = AABB(Vector3(-38, -14, -38), Vector3(76, 34, 76))
	var flakes := ParticleProcessMaterial.new()
	flakes.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	flakes.emission_box_extents = Vector3(13, 3, 13)
	flakes.scale_min = 0.32
	flakes.scale_max = 1.6
	flakes.gravity = Vector3(0, -0.32, 0)
	flakes.spread = 10
	_snow.process_material = flakes
	var quad := QuadMesh.new()
	quad.size = Vector2(.025, .042)
	var white := StandardMaterial3D.new()
	white.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	white.cull_mode = BaseMaterial3D.CULL_DISABLED
	quad.material = white
	_snow.draw_pass_1 = quad
	add_child(_snow)
	for i in 14:
		_mist.append(_cloud(Vector2(12 + i % 4 * 5, 1.0 + i % 3 * .64), false, i))
	for spot: Vector2 in FIRES:
		_brazier(level.plan.ground_point(spot, .14))
	_evacuation()
	var yards := Node3D.new()
	yards.name = "Patios"
	add_child(yards)
	Yards.populate(yards, level.city, fabric)
	air = Air.new()
	add_child(air)
	for i in 9:
		_bird()


func _cloud(size: Vector2, plume: bool, index: int) -> MeshInstance3D:
	var sheet := MeshInstance3D.new()
	var mesh := QuadMesh.new()
	mesh.size = size
	sheet.mesh = mesh
	var mat := ShaderMaterial.new()
	mat.shader = SMOKE
	mat.set_shader_parameter("cloud", CLOUD)
	mat.set_shader_parameter("phase", index * .371)
	mat.set_shader_parameter("plume", plume)
	mat.set_shader_parameter("tone", Color("#39383b") if plume else Color("#b5b8b9"))
	mat.set_shader_parameter("opacity", .77 if plume else .14)
	sheet.material_override = mat
	sheet.extra_cull_margin = size.x
	sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sheet)
	return sheet


func _brazier(at: Vector3) -> void:
	var drum := (load("res://assets/models/bidon.glb") as PackedScene).instantiate() as Node3D
	drum.position = at
	for body: RigidBody3D in drum.find_children("*", "RigidBody3D", true, false):
		body.freeze = true
	add_child(drum)
	var rim := .86
	var light := OmniLight3D.new()
	light.position = at + Vector3.UP * (rim + .18)
	light.light_color = Color("#ff8a3d")
	light.omni_range = 6
	light.distance_fade_enabled = true
	light.distance_fade_begin = 44
	add_child(light)
	_fires.append(light)
	for i in 2:
		var smoke := _cloud(Vector2(3.8 + i * 4, 5 + i * 6), true, _fires.size() * 2 + i)
		smoke.position = light.position + Vector3.UP * (1.45 + i * 4)
		light.set_meta("humo%d" % i, smoke)
	var fire := GPUParticles3D.new()
	fire.amount = 47
	fire.lifetime = .74
	fire.preprocess = .8
	fire.visibility_aabb = AABB(Vector3(-1, -1, -1), Vector3(2, 4, 2))
	var ash := ParticleProcessMaterial.new()
	ash.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	ash.emission_sphere_radius = .18
	ash.direction = Vector3.UP
	ash.initial_velocity_min = .35
	ash.initial_velocity_max = 1.4
	ash.gravity = Vector3.UP
	var heat := Gradient.new()
	heat.colors = PackedColorArray([Color("#fff2b0"), Color("#ff8f29"), Color("#c4351a00")])
	var ramp := GradientTexture1D.new()
	ramp.gradient = heat
	ash.color_ramp = ramp
	var taper := CurveTexture.new()
	taper.curve = Curve.new()
	taper.curve.add_point(Vector2(0, 1))
	taper.curve.add_point(Vector2(1, .02))
	ash.scale_curve = taper
	fire.process_material = ash
	var shard := PrismMesh.new()
	shard.size = Vector3(.145, .41, .15)
	var flame := StandardMaterial3D.new()
	flame.vertex_color_use_as_albedo = true
	flame.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	flame.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	shard.material = flame
	fire.draw_pass_1 = shard
	light.add_child(fire)
	fire.position.y = -.11


func _bird() -> void:
	var crow := Node3D.new()
	var black := StandardMaterial3D.new()
	black.albedo_color = Color("#222329")
	for side in [-1, 1]:
		var wing := MeshInstance3D.new()
		var shape := PrismMesh.new()
		shape.size = Vector3(.55, .07, .29)
		shape.left_to_right = .8 if side > 0 else .2
		wing.mesh = shape
		wing.material_override = black
		wing.position.x = side * .25
		crow.add_child(wing)
	add_child(crow)
	_birds.append(crow)


func _physics_process(delta: float) -> void:
	if _snow == null:
		return
	_check -= delta
	if _check > 0:
		return
	_check = .25
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var at := cam.global_position
	var ray := PhysicsRayQueryParameters3D.create(at, at + Vector3.UP * 65, 1)
	sheltered = at.y < -28 or not get_world_3d().direct_space_state.intersect_ray(ray).is_empty()
	var w := level.env.weather
	var target := w.blowing() * w.speed()
	_wind = _wind.lerp(target, .22)
	fabric.set_shader_parameter("viento", _wind)
	var drift := _wind * (.67 + .13 * sin(_time * 1.3))
	var flakes := _snow.process_material as ParticleProcessMaterial
	flakes.direction = (drift + Vector3.DOWN * 1.9).normalized()
	flakes.initial_velocity_min = Vector2(drift.length(), 1.7).length()
	flakes.initial_velocity_max = flakes.initial_velocity_min * 1.2
	_snow.visible = not sheltered
	_snow.amount_ratio = 1.0 if w.wind == Weather.Wind.VENTISCA else (.65 if w.snowing else .085)
	var hour := GameState.hour()
	_light = smoothstep(5, 8, hour) * (1 - smoothstep(17, 19.5, hour))
	var mat: ShaderMaterial = level.get_node("Ambiente").environment.sky.sky_material
	mat.set_shader_parameter("wind", Vector2(target.x, target.z))
	mat.set_shader_parameter("cloud_speed", .00035 + w.speed() * .00023)
	for sheet in _mist:
		sheet.visible = not sheltered
		var mist := sheet.material_override as ShaderMaterial
		mist.set_shader_parameter("opacity", (.08 + .027 * w.speed()) * (.12 + .88 * _light))
		mist.set_shader_parameter("speed", .016 * _wind.dot(cam.global_basis.x))


func _process(delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	_time += delta
	var at := camera.global_position
	_snow.position = at + Vector3.UP * 5 - _wind * 1.6
	for i in _mist.size():
		var sheet := _mist[i]
		var p := sheet.position + _wind * delta * .57
		p.x = at.x + wrapf(p.x - at.x, -29, 29)
		p.z = at.z + wrapf(p.z - at.z, -29, 29)
		if sheet.position == Vector3.ZERO:
			p = at + Vector3(sin(i * 2.4), 0, cos(i * 2.4)) * (7 + i * 1.35)
		p.y = level.plan.height_at(CityPlan.to_plan(p)) + .49 + i % 3 * .17
		sheet.position = p
	for i in _fires.size():
		var light := _fires[i]
		light.light_energy = 2.3 + .44 * sin(_time * 16 + i) + .35 * sin(_time * 8 + i)
		var wind := _wind * (.24 + .04 * sin(_time + i))
		for j in 2:
			var smoke: MeshInstance3D = light.get_meta("humo%d" % j)
			smoke.position = light.position + Vector3.UP * (1.45 + j * 4) + wind * (1 + j * 3)
		var fire := light.get_child(0) as GPUParticles3D
		fire.emitting = at.distance_squared_to(light.position) < 8100
		(fire.process_material as ParticleProcessMaterial).gravity = wind + Vector3.UP
	for i in _beacons.size():
		var lamp := _beacons[i]
		var fade := 1.0 - _light
		if i % 3 == 0 and fmod(_time + i, 11.0) < .24:
			fade *= .17
		lamp.light_energy = fade * 1.75
		lamp.visible = fade > .02 and at.distance_squared_to(lamp.position) < 4900
	if _time >= _metal_at and not sheltered:
		_metal_at = _time + randf_range(22, 59)
		for lamp: OmniLight3D in _beacons:
			if at.distance_to(lamp.position) < 23 and _wind.length() > .5:
				Soundscape.sound(get_tree(), lamp.position, 37, &"chapa")
				break
	if not flock_target.is_finite():
		for bird in _birds:
			bird.visible = false
		_flock = Vector3.INF
		return
	if not _flock.is_finite():
		_flock = flock_target
	_flock = _flock.lerp(flock_target, 1 - exp(-delta * 1.25))
	for i in _birds.size():
		var a := _time * .14 + i * .12
		var crow := _birds[i]
		crow.visible = _light > .08
		crow.position = (
			_flock + Vector3(cos(a) * (34 + i % 3 * 6), i % 4 + sin(a * 2) * 4, sin(a) * 42)
		)
		crow.rotation.y = -a
		for j in 2:
			var wing := crow.get_child(j) as Node3D
			wing.rotation.z = (.12 + maxf(0, sin(a * 3)) * .68 * sin(14 * _time + i)) * (j * 2 - 1)
			wing.position.y = sin(wing.rotation.z) * (j * 2 - 1) * .24


## Los objetos se agrupan donde alguien se detuvo, al resguardo del viento.
func _evacuation() -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 32283
	for spot: Vector2 in [
		Vector2(349, 321),
		Vector2(362, 326),
		Vector2(387, 385),
		Vector2(400, 393),
		Vector2(433, 324),
		Vector2(329, 281),
		Vector2(258, 153),
		Vector2(194, 353),
		Vector2(242, 461),
		Vector2(497, 964),
		Vector2(583, 480)
	]:
		for i in 11:
			var id: String = [
				"maletas",
				"silla_vieja",
				"caja_carton",
				"neumatico",
				"botella_rota",
				"papeles",
				"cascotes_a",
				"papeles",
				"ladrillos",
				"bolsa_basura",
				"rama"
			][i]
			var angle := random.randf_range(0, TAU)
			var p := spot + Vector2.from_angle(angle) * random.randf_range(.2, 1 + i * .36)
			var obj: Node3D = load("res://assets/models/" + id + ".glb").instantiate()
			add_child(obj)
			obj.position = level.plan.ground_point(p, .12)
			obj.rotation.y = angle
			_set_distance(obj)
	for spot: Vector2 in [
		Vector2(351, 319),
		Vector2(390, 389),
		Vector2(407, 394),
		Vector2(322, 283),
		Vector2(233, 138),
		Vector2(201, 354),
		Vector2(243, 462),
		Vector2(494, 966),
		Vector2(581, 478)
	]:
		var origin := level.plan.ground_point(spot, .13)
		var stand := Node3D.new()
		add_child(stand)
		stand.position = origin
		stand.rotation.y = -.57 if spot.y < 350 else -.25
		for i in 2:
			_board(stand, Vector3(.08, 2.65, .08), Vector3(i * 1.8 - .9, 1.3, 0), Color("#4c3d37"))
		_board(stand, Vector3(2.43, .77, .1), Vector3(0, 2, 0), Color("#772f26"))
		for j in 2:
			var ink := Label3D.new()
			ink.text = "ЭВАКУАЦИЯ" if j == 0 else "←    М Е Т Р О    •    07 – 20"
			ink.pixel_size = .005
			ink.font_size = 65 if j == 0 else 25
			ink.outline_size = 0
			ink.modulate = Color("#f7deb1")
			ink.shaded = true
			ink.position = Vector3(0, 2.12 - j * .33, .056)
			stand.add_child(ink)
		stand.rotation.z = random.randf_range(-.16, .16)
		var beacon := OmniLight3D.new()
		beacon.light_color = Color("#ffc885")
		beacon.position = Vector3(0, 2.53, .49)
		beacon.omni_range = 5.2
		beacon.visible = false
		stand.add_child(beacon)
		_beacons.append(beacon)
		_board(stand, Vector3(.54, .085, .48), Vector3(0, 2.62, .25), Color("#3b3934"))
		_board(stand, Vector3(.35, .07, .12), Vector3(0, 2.55, .39), Color("#d6bf8c"))
		_set_distance(stand)


func _board(parent: Node3D, size: Vector3, at: Vector3, tone: Color) -> void:
	var panel := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	var mat := StandardMaterial3D.new()
	mat.albedo_color = tone
	panel.mesh = mesh
	panel.material_override = mat
	panel.position = at
	parent.add_child(panel)


func _set_distance(node: Node) -> void:
	if node is RigidBody3D:
		(node as RigidBody3D).freeze = true
	if node is CollisionObject3D:
		(node as CollisionObject3D).collision_layer = 0
	if node is GeometryInstance3D:
		(node as GeometryInstance3D).visibility_range_end = 96
	for child in node.get_children():
		_set_distance(child)

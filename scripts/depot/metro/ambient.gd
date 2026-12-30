extends Node3D
## El reloj compartido fija los cortes. Las motas y animales son locales.
const Detail = preload("res://scripts/world/quarters/detail.gd")
var rng := RandomNumberGenerator.new()
var lamps: Array[OmniLight3D] = []
var old: Array[OmniLight3D] = []
var rodents: Array[Node3D] = []
var drops: Array[Node3D] = []
var _pulse := 0.
var _next := 3.
var _clock := 0.
var _cut := false
var _smoke: MultiMeshInstance3D
var _home: Node


func _ready() -> void:
	_home = get_parent()
	rng.seed = 714
	for node in _home.get_children():
		if node is OmniLight3D:
			lamps.append(node)
	_hook.call_deferred()
	_pools()
	_particles()
	for j in 4:
		_rat()


func _hook() -> void:
	for node in _home.get_parent().get_children():
		if node is OmniLight3D and node.name.begins_with("Colgante"):
			node.set_meta("watts", node.light_energy)
			old.append(node)


func _pools() -> void:
	var water := ShaderMaterial.new()
	water.shader = preload("res://assets/shaders/gotera.gdshader")
	for pos in [
		Vector3(-8.4, .04, 7.1),
		Vector3(7.6, .045, 8.1),
		Vector3(-12.7, .033, 18.57),
		Vector3(10.02, .033, 16.54),
		Vector3(-2, .034, 19.22),
		Vector3(23.2, .035, 18.22),
		Vector3(30.2, .042, 17.7)
	]:
		var pool := MeshInstance3D.new()
		var patch := PlaneMesh.new()
		patch.size = Vector2(2.72, 1.46) * rng.randf_range(.65, 1.4)
		pool.mesh = patch
		pool.material_override = water
		pool.position = pos
		pool.rotation.y = rng.randf_range(-.4, .4)
		add_child(pool)
		var bead := Node3D.new()
		add_child(bead)
		bead.position = pos
		var draw = Detail.new(bead, "Gota")
		draw.box(Vector3.ZERO, Vector3(.014, .075, .014), Color("#a8dad8"))
		draw.finish()
		drops.append(bead)


func _particles() -> void:
	var cloud := MultiMesh.new()
	cloud.transform_format = MultiMesh.TRANSFORM_3D
	cloud.use_custom_data = true
	cloud.use_colors = true
	cloud.mesh = QuadMesh.new()
	var sources := [
		Vector3(-1.96, 1.28, 13.8),
		Vector3(6.82, 1.41, 4.76),
		Vector3(33.69, 1.52, 16.35),
		Vector3(13.41, 4.19, 11.54),
		Vector3(-9.34, 3.25, 4.26),
		Vector3(-26.45, 2.2, 16.02)
	]
	cloud.instance_count = 740
	for i in cloud.instance_count:
		var p := Vector3.ZERO
		var color := Color("#ffdca4")
		var speed := .18
		var scale_m := .013
		if i < sources.size() * 13:
			p = sources[i / 13]
			speed = .46
			scale_m = 1.36
			color = Color("#b3bdc9")
		elif i < 200:
			p = Vector3([-14, -6, 0, 6, 14][i % 5], 3.76, 17.5)
			color = Color("#171612")
			speed = .75
			scale_m = .047
		else:
			p = Vector3(rng.randf_range(-19, 19), rng.randf_range(.4, 4), rng.randf_range(5.5, 21.))
			scale_m = rng.randf_range(.009, .025)
		cloud.set_instance_transform(i, Transform3D(Basis(), p))
		cloud.set_instance_custom_data(i, Color(rng.randf(), rng.randf(), speed, scale_m))
		cloud.set_instance_color(i, color)
	var fx := MultiMeshInstance3D.new()
	fx.multimesh = cloud
	fx.custom_aabb = AABB(Vector3(-40, -1, 2), Vector3(80, 9, 23))
	fx.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://assets/shaders/vapor.gdshader")
	fx.material_override = mat
	add_child(fx)
	_smoke = MultiMeshInstance3D.new()
	var stove := MultiMesh.new()
	stove.transform_format = MultiMesh.TRANSFORM_3D
	stove.use_custom_data = true
	stove.use_colors = true
	stove.mesh = cloud.mesh
	stove.instance_count = 11
	for i in 11:
		stove.set_instance_transform(
			i, Transform3D(Basis(), DepotRoom.STOVE_CENTER + Vector3(0, .91, .11))
		)
		stove.set_instance_custom_data(i, Color(rng.randf(), rng.randf(), .52, 1.03))
		stove.set_instance_color(i, Color("#706b6a"))
	_smoke.multimesh = stove
	_smoke.custom_aabb = AABB(Vector3(-3, 0, -4), Vector3(4, 4, 3))
	_smoke.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_smoke.material_override = mat
	_smoke.visible = false
	add_child(_smoke)


func _rat() -> void:
	var rat := Node3D.new()
	add_child(rat)
	var fur := Color("#493632")
	for part: Array in [
		[0, .091, 0, .27, .147, .144],
		[.139, .095, 0, .108, .107, .099],
		[.204, .067, 0, .069, .055, .067]
	]:
		var ball := SphereMesh.new()
		ball.radial_segments = 9
		ball.rings = 5
		var piece := MeshInstance3D.new()
		piece.mesh = ball
		piece.position = Vector3(part[0], part[1], part[2])
		piece.scale = Vector3(part[3], part[4], part[5])
		var material := StandardMaterial3D.new()
		material.albedo_color = fur
		piece.material_override = material
		rat.add_child(piece)
	var draw = Detail.new(rat, "Rata")
	for s in [-1, 1]:
		draw.box(Vector3(.11, .145, s * .045), Vector3(.043, .052, .025), draw.WOOD, .26)
		draw.box(Vector3(.16, .108, s * .049), Vector3(.017, .019, .012), draw.INK)
		for x in [-.072, .077]:
			draw.box(Vector3(x, .022, .05 * s), Vector3(.062, .055, .024), draw.INK)
	draw.rod(Vector3(-.1, .068, 0), Vector3(-.25, .028, -.036), .017, fur)
	draw.rod(Vector3(-.25, .028, -.036), Vector3(-.36, .022, .017), .01, fur)
	draw.finish()
	rodents.append(rat)


func blackout() -> bool:
	var minute := int(GameState.minute)
	return not _home.value("luz", false) and (minute + GameState.day * 7) % 119 < 6


func _process(delta: float) -> void:
	_clock += delta
	_pulse += delta
	_next -= delta
	for i in drops.size():
		drops[i].position.y = .06 + 3.1 * (1. - pow(fposmod(_clock * .64 + .78, 1.), 2.))
	if _pulse < .054:
		return
	_pulse = 0
	if _home.world:
		_smoke.visible = _home.world.value("estufa", "encendida", false)
	var dark := blackout()
	if dark != _cut:
		_cut = dark
		Soundscape.sound(get_tree(), Vector3(0, 4, 17), 42, &"palanca")
	for i in lamps.size():
		var l := lamps[i]
		var level := 1.
		if dark and not l.get_meta("reserva"):
			level = .032
		elif i % 5 == 2:
			level = .93 + .07 * sin(_clock * 6 + i) + .04 * cos(_clock * 4)
		elif not _home.value("luz", false) and i % 3 == 0 and fposmod(_clock + i * 3.7, 17.) < .65:
			level = .62 + .15 * sin(_clock * 11.)
		l.light_energy = float(l.get_meta("watts")) * level
		var tube: MeshInstance3D = l.get_meta("tubo")
		tube.visible = level > .08
	for l in old:
		l.light_energy = float(l.get_meta("watts")) * (.12 if dark else 1.)
	for i in rodents.size():
		var t := fposmod(_clock + i * 8.3, 29.)
		var x := smoothstep(0, 6, t) - smoothstep(18, 23, t)
		var moving := t < 6 or (t > 18 and t < 23)
		var rat := rodents[i]
		rat.position = Vector3(
			[-13., -8., 12., -6.][i] + x * 9.,
			.04 + .014 * absf(sin(t * 17)) if moving else .034,
			[8.54, 20.42, 18.54, 11.14][i] + .13 * sin(x * 18)
		)
		rat.rotation.y = PI if t > 18 else 0.
	if _next < 0:
		_next = rng.randf_range(4., 10.)
		var n := rng.randi_range(0, 5)
		var sound: StringName = [&"gotera", &"chapa", &"eco", &"tos", &"radio", &"chapa"][n]
		var pos: Vector3 = [
			drops[rng.randi_range(0, 6)].position,
			Vector3(31, 2, 17.5),
			Vector3(-32, 1, 17.5),
			Vector3(-20, 1, 12),
			Vector3(-24, 1, 16),
			Vector3(20, 1, 13)
		][n]
		Soundscape.sound(get_tree(), pos, 13 if n == 0 or n == 3 else 39, sound)

extends Node3D
## Los sonidos de fondo no generan pistas para la IA. La nieve y la distancia
## de detección continúan bajo el control del tiempo de la partida.
const MOODS := {
	"PLZ": [Color("#ffd79b"), &"papel", .24],
	"BLQ": [Color("#ffc27a"), &"chapa", .19],
	"AVM": [Color("#fdb468"), &"papel", .31],
	"OBR": [Color("#ff9650"), &"chapa", .32],
	"IND": [Color("#ff953f"), &"chapa", .61],
	"PHO": [Color("#ffc37c"), &"chapa", .14],
	"HOS": [Color("#91dee0"), &"gotera", .15],
	"CEN": [Color("#ffd69a"), &"papel", .2],
	"ZC": [Color("#c3cd92"), &"chapa", .76]
}
var lamps: Array[OmniLight3D] = []
var _age := 0.
var _due := 6.
var _pulse := 0.
var _rng := RandomNumberGenerator.new()
var _ash: GPUParticles3D
var _winter: Winter


func _ready() -> void:
	_winter = get_parent() as Winter
	_rng.seed = 48293
	_ash = GPUParticles3D.new()
	_ash.amount = 392
	_ash.lifetime = 5.
	_ash.preprocess = 2.
	_ash.visibility_aabb = AABB(Vector3(-22, -13, -22), Vector3(44, 26, 44))
	_ash.local_coords = false
	_ash.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var flakes := ParticleProcessMaterial.new()
	flakes.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	flakes.emission_box_extents = Vector3(8, 3, 8)
	flakes.scale_min = .43
	flakes.scale_max = 1.47
	flakes.angular_velocity_min = -188.
	flakes.angular_velocity_max = 192.
	flakes.spread = 26.
	flakes.gravity = Vector3.DOWN * .21
	_ash.process_material = flakes
	var leaf := QuadMesh.new()
	var m := StandardMaterial3D.new()
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.billboard_keep_scale = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = Color("#5a4739")
	leaf.size = Vector2(.037, .054)
	leaf.material = m
	_ash.draw_pass_1 = leaf
	_ash.emitting = false
	add_child(_ash)


func illuminate(post: Node3D, code: String) -> void:
	var lamp := OmniLight3D.new()
	var tag := code.get_slice("-", 0)
	lamp.set_meta("region", tag)
	lamps.append(lamp)
	lamp.light_color = MOODS[tag][0]
	lamp.omni_range = 6.2
	lamp.omni_attenuation = 1.64
	lamp.position = Vector3(-1.66 if code != "HOS-01" else 1.7, 3.24, 2.87)
	lamp.visible = false
	post.add_child(lamp)


func _physics_process(delta: float) -> void:
	_age += delta
	_pulse -= delta
	if _pulse > 0:
		return
	_pulse = .15
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	var eye := camera.global_position
	var nearest: OmniLight3D
	var near_sq := 38. * 38.
	for i in lamps.size():
		var lamp := lamps[i]
		var dist := lamp.global_position.distance_squared_to(eye)
		lamp.visible = dist < 76. * 76.
		if lamp.visible:
			var fault := .31 if fmod(_age + 3.61 * i, 17.3) < .29 else 1.
			lamp.light_energy = (
				(1.04 + 1.62 * (1. - _winter._light)) * fault * (1. + .051 * sin(_age * 4. + i))
			)
		if dist < near_sq:
			near_sq = dist
			nearest = lamp
	if eye.y < -30:
		_ash.emitting = false
		return
	var plan := _winter.level.plan
	var p := CityPlan.to_plan(eye)
	var zone := plan.zone_at(p)
	var tag: String = ["", "PLZ", "BLQ", "AVM", "OBR", "IND", "PHO", "CEN", "ZC"][zone]
	if nearest:
		tag = nearest.get_meta("region")
	var wind := _winter._wind
	var dirt := tag in ["IND", "ZC", "OBR"]
	_ash.emitting = not _winter.sheltered and dirt
	if _ash.emitting:
		var mat := _ash.process_material as ParticleProcessMaterial
		_ash.position = eye + Vector3.UP * 2.6 - wind * .98
		_ash.amount_ratio = MOODS[tag][2]
		mat.direction = (wind * .7 + Vector3.DOWN * .61).normalized()
		mat.initial_velocity_min = .69 + wind.length() * .4
		mat.initial_velocity_max = mat.initial_velocity_min * 1.53
	if _age < _due:
		return
	if zone == 6 and p.distance_to(Vector2(290, 1012)) < 27 and wind.length() > .46:
		Soundscape.sound(get_tree(), plan.ground_point(Vector2(290, 1012), 3.4), 38, &"chapa")
		_due = _age + _rng.randf_range(12, 21)
	elif nearest and near_sq < 24 * 24 and (wind.length() > .41 or tag == "HOS"):
		Soundscape.sound(get_tree(), nearest.global_position, 32, MOODS[tag][1])
		_due = _age + _rng.randf_range(16, 32)

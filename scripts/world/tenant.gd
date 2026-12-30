class_name Tenant
extends Node3D
## Asoma por el forjado durante la ventana de peligro. El archivo de campo
## mantiene la pose de escucha sin enviar vibraciones ni avisos al mundo.
const MODEL := preload("res://assets/models/inquilino.glb")
const Limb := preload("res://scripts/world/limb.gd")
var exhibition := false
var _age := 0.0
var _demo := false
var _rig: Skeleton3D
var _limbs: Array[Limb] = []
var _spine: int
var _neck: int
var _head: int


func _ready() -> void:
	var body := MODEL.instantiate()
	add_child(body)
	_rig = body.find_child("Skeleton3D", true, false)
	_spine = _rig.find_bone("Spine")
	_neck = _rig.find_bone("Neck")
	_head = _rig.find_bone("Head")
	for s in ["L", "R"]:
		_limbs.append(Limb.new(_rig, ["Arm" + s, "Elbow" + s, "Wrist" + s]))
	_process(0)


func emerge_demo(enabled: bool) -> void:
	if exhibition:
		_demo = enabled
		_age = 0.0


func _process(delta: float) -> void:
	_age += delta
	if _age >= 4.6 and not exhibition:
		queue_free()
		return
	if _demo:
		_age = fmod(_age, 4.6)
	var active := not exhibition or _demo
	var t := _age if active else fmod(_age, 4.6)
	# Primero se aferra al brocal. Un segundo impulso endereza el tronco.
	var rise := 1.
	if active:
		rise = (
			.36 * smoothstep(.11, .58, t)
			+ .64 * smoothstep(.51, 1.19, t)
			- .25 * smoothstep(3.31, 3.82, t)
			- .75 * smoothstep(3.75, 4.57, t)
		)
	_rig.position.y = (rise - 1) * 2.46
	var strike := (smoothstep(1.035, 1.305, t) - smoothstep(1.43, 2.05, t)) if active else 0.
	var brace := 1 - rise
	var breath := sin(TAU * t / 2.3)
	var turn := _listen(t)
	var follow := _listen(fposmod(t - .16, 4.6))
	var bend := -.043 + .043 * breath - .39 * brace - .32 * strike
	var twist := Quaternion(Vector3.UP, follow * .144 - .17 * strike)
	_rig.set_bone_pose_rotation(_spine, twist * Quaternion(Vector3.RIGHT, bend))
	_rig.set_bone_pose_rotation(
		_neck,
		Quaternion(Vector3.UP, .225 * turn) * Quaternion(Vector3.RIGHT, .19 * strike + .21 * brace)
	)
	var roll := Quaternion(Vector3.BACK, .34 * turn + .054 * breath)
	_rig.set_bone_pose_rotation(
		_head,
		(
			Quaternion(Vector3.UP, .22 * turn)
			* roll
			* Quaternion(Vector3.RIGHT, .13 * breath - .14 * strike)
		)
	)
	for i in 2:
		var reach := Vector3.ZERO
		var swing := strike if i == 0 else 0.
		var lift := 0.
		if active:
			var start := .013 + .136 * i
			var end := 4.23 - .23 * i
			var contact := smoothstep(start, start + .31, t) - smoothstep(end, end + .31, t)
			lift = sin(PI * contact)
			# Compensa la altura del cuerpo para fijar la palma al suelo.
			reach.y = -_rig.position.y * contact + .237 * lift
			reach.z = .38 * (1 - contact)
			reach.x = (.17 if i == 0 else -.17) * (1 - contact)
		reach += Vector3(.147, .938, -1.323) * swing
		_limbs[i].place(_rig.get_bone_pose(_spine), reach, -.25 * swing, .31 * swing - .23 * lift)


func _listen(t: float) -> float:
	return (
		smoothstep(.21, .47, t)
		- smoothstep(.78, 1.03, t)
		- smoothstep(1.83, 2.1, t)
		+ smoothstep(2.72, 3.09, t)
		+ .49 * (smoothstep(3.14, 3.32, t) - smoothstep(3.74, 4.19, t))
	)

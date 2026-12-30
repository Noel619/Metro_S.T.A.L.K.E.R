class_name Caller
extends Node3D
## El Llamador pisa en diagonal. El saco y la mandíbula responden a la misma
## señal de imitación que oye el jugador en la calle y en las galerías.
const MODEL := preload("res://assets/models/llamador.glb")
const Limb := preload("res://scripts/world/limb.gd")
const CYCLE := 1.2
const SUPPORT := .52
var stride := 0.0
var moving := false
var speed := 2.4
var _attack := 2.0
var _rig: Skeleton3D
var _limbs: Array[Limb] = []
var _time := 0.0
var _step := 0.0
var _call := 0.0
var _spine: int
var _head: int
var _voice: int
var _jaw: int


func _ready() -> void:
	var body := MODEL.instantiate()
	add_child(body)
	_rig = body.find_child("Skeleton3D", true, false)
	_spine = _rig.find_bone("Spine")
	_head = _rig.find_bone("Head")
	_voice = _rig.find_bone("Voice")
	_jaw = _rig.find_bone("Jaw")
	for limb in ["ArmL", "ArmR", "LegL", "LegR"]:
		_limbs.append(Limb.new(_rig, [limb, limb + "B", limb + "Foot"]))


func relax() -> void:
	_attack = 2.
	_call = 0.


func imitate() -> void:
	_call = 1.0


## Un segundo de aviso. Los cuartos delanteros se pliegan antes del salto.
func lunge() -> void:
	_attack = 0.0


func _process(delta: float) -> void:
	_time = fmod(_time + delta, 4.0)
	_attack += delta
	_step = move_toward(_step, 1.0 if moving else 0.0, 6 * delta)
	stride = fmod(stride + delta * (speed if moving else _step) / CYCLE, 1.0)
	_call = maxf(0, _call - delta * .625)
	var elapsed := (1 - _call) * 1.6
	var inhale := smoothstep(0, .29, elapsed) * (1 - smoothstep(.3, .62, elapsed))
	var sing := smoothstep(.2, .38, elapsed) * (1 - smoothstep(.93, 1.48, elapsed))
	var pulse := sing * (.78 + .22 * cos(12 * (elapsed - .45)))
	var coil := smoothstep(0, .6, _attack) * (1 - smoothstep(.74, .95, _attack))
	var leap := smoothstep(.77, .99, _attack) * (1 - smoothstep(1.08, 1.6, _attack))
	var snap := smoothstep(.65, .92, _attack) * (1 - smoothstep(.965, 1.04, _attack))
	var breath := sin(_time * PI) + .17 * sin(2.0 * PI * _time)
	var phase := TAU * stride
	var sway := sin(phase) * _step
	var bob := sin(2 * phase - .73) * _step
	var listen := (
		(
			smoothstep(.65, .96, _time)
			- smoothstep(1.7, 2.14, _time)
			- .68 * (smoothstep(2.23, 2.46, _time) - smoothstep(3.15, 3.88, _time))
		)
		* (1 - _step)
	)
	_rig.set_bone_pose_position(
		0,
		Vector3(
			.042 * sway,
			.031 * bob - .095 * coil + .026 * leap + .013 * breath,
			.086 * coil - .24 * leap
		)
	)
	_rig.set_bone_pose_rotation(0, Quaternion(Vector3.UP, -.055 * sway))
	var chest := .038 * breath + .111 * sing - .147 * coil - .116 * leap + .039 * bob
	_rig.set_bone_pose_rotation(
		_spine,
		(
			Quaternion(Vector3.UP, .108 * sway + .1 * listen)
			* Quaternion(Vector3.BACK, .07 * sway)
			* Quaternion(Vector3.RIGHT, chest)
		)
	)
	var turn := Quaternion(Vector3.UP, .36 * listen - .05 * sway)
	var tilt := Quaternion(Vector3.BACK, -.21 * listen - .063 * sway)
	_rig.set_bone_pose_rotation(
		_head,
		(
			turn
			* tilt
			* Quaternion(
				Vector3.RIGHT, .24 * pulse + .047 * breath + .14 * coil + .161 * snap - .043 * bob
			)
		)
	)
	_rig.set_bone_pose_scale(_voice, Vector3.ONE * (1 + .04 * breath + .28 * inhale + .218 * pulse))
	_rig.set_bone_pose_rotation(
		_jaw, Quaternion(Vector3.RIGHT, -.051 * (breath + 1) - .51 * pulse - .61 * snap)
	)
	_feet(leap)


func _feet(leap: float) -> void:
	var hips := _rig.get_bone_pose(0)
	var shoulders := hips * _rig.get_bone_pose(_spine)
	for i in 4:
		var front := i < 2
		var side := -1. if i % 2 == 0 else 1.
		var phase := fmod(stride + (.5 if i in [0, 3] else 0.) + (0. if front else .035), 1.)
		# En apoyo, la garra retrocede exactamente la distancia recorrida.
		var flight := clampf((phase - SUPPORT) / (1 - SUPPORT), 0, 1)
		var z := CYCLE * (phase - SUPPORT * .5 - smoothstep(0, 1, flight))
		var arc := pow(sin(PI * flight), 2) * _step
		var offset := Vector3(
			side * .071 * arc,
			(.191 if front else .143) * arc,
			(z + (.051 if front else -.053)) * _step
		)
		if front:
			offset += Vector3(side * .073, .148, -.22) * leap
		var pitch := -.38 * arc * cos(PI * flight)
		_limbs[i].place(shoulders if front else hips, offset, side * .132 * arc, pitch)

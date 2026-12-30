extends SkeletonModifier3D
## Capas de gesto en el espacio del esqueleto, encima del ciclo de locomoción.
var task := ""
var time := 0.
var seated := 0.
var talking := false
var gaze := 0.
var nod := 0.
var _bones: Dictionary = {}
var _blend := 0.
var _last := ""


func _turn(s: Skeleton3D, part: String, radians: float, axis := Vector3.RIGHT) -> void:
	if not _bones.has(part):
		_bones[part] = s.find_bone(part)
	var idx: int = _bones[part]
	if idx < 0 or absf(radians) < .0001:
		return
	var parent := s.get_bone_global_pose(s.get_bone_parent(idx)).basis.get_rotation_quaternion()
	var offset := Quaternion(axis, radians)
	s.set_bone_pose_rotation(
		idx, parent.inverse() * offset * parent * s.get_bone_pose_rotation(idx)
	)


func advance(delta: float, what: String, speak: bool, yaw: float, pitch: float) -> void:
	time += delta
	task = what
	talking = speak
	seated = move_toward(seated, 1. if task in ["sit", "drink"] else 0., delta * 2.6)
	gaze = lerp_angle(gaze, clampf(yaw, -.96, .96), minf(1, delta * 6))
	nod = lerpf(nod, clampf(pitch, -.45, .45), minf(1, delta * 6))
	if task != _last:
		_blend = 0.
	_last = task
	_blend = move_toward(_blend, 1., delta * 3.)


func _process_modification() -> void:
	var s := get_skeleton()
	if not s:
		return
	var sway := sin(time * 1.7)
	var breath := sin(time * 2.6)
	_turn(s, "Chest", .021 * breath)
	_turn(s, "Neck", gaze * .37, Vector3.UP)
	_turn(s, "Head", gaze * .63 + .047 * sway, Vector3.UP)
	_turn(s, "Head", -nod + .024 * breath + (.08 * sin(time * 7) if talking else 0.))
	if seated > 0:
		for side in ["Left", "Right"]:
			_turn(s, side + "UpperLeg", -1.48 * seated)
			_turn(s, side + "LowerLeg", 1.51 * seated)
			_turn(s, side + "UpperArm", -.37 * seated)
			_turn(s, side + "LowerArm", -.72 * seated)
		_turn(s, "Spine", .14 * seated)
	var right := 0.
	var elbow := 0.
	var left := 0.
	var bend := 0.
	var reach := sin(time * 4.15)
	match task:
		"drink_standing":
			var sip := smoothstep(.27, .93, sin(time * .87))
			right = -.42 - .28 * sip
			elbow = -1.28 - .81 * sip
			_turn(s, "Head", -.11 * sip)
		"drink":
			var sip := smoothstep(.27, .93, sin(time * .87))
			right = -.21 * sip
			elbow = -.93 * sip
			_turn(s, "Head", -.11 * sip)
		"aid":
			right = -1.28 + .08 * reach
			elbow = -.37 + .13 * cos(time * 4.15)
			left = -1.03
			bend = -.64
			_turn(s, "Spine", .16)
			_turn(s, "Chest", .13 + .04 * reach, Vector3.UP)
		"stir", "serve", "check":
			right = -.86 + .14 * reach
			elbow = -.46 + .12 * sway
			left = -.52
			bend = -.76
			_turn(s, "Chest", .19 * sway, Vector3.UP)
			_turn(s, "Spine", .16)
		"fix", "lift":
			right = -.94 + .26 * reach
			elbow = -.36 + .15 * reach
			left = -.79
			bend = -.58
			_turn(s, "Chest", .13 * reach, Vector3.UP)
		"write", "fold":
			right = -.64
			elbow = -.84 + .047 * sin(time * 14.)
			left = -.55
			bend = -.83
			_turn(s, "RightLowerArm", .26 + .12 * sin(time * 5.2), Vector3.UP)
		"sick":
			right = .02
			elbow = -.03
			_turn(s, "RightUpperArm", .13, Vector3.BACK)
			_turn(s, "Head", -.18, Vector3.UP)
			_turn(s, "Chest", .014 * breath)
		"cough":
			elbow = -1.77
			right = -.6
			_turn(s, "Spine", .13 + .09 * maxf(0, sin(time * 9.)) * smoothstep(.4, 1., sway))
		"signal", "radio":
			right = -.63
			elbow = -1.96 + .081 * sway
		"argue", "talk":
			right = -.45 - .35 * reach
			elbow = -.81 - .42 * sway
			_turn(s, "RightUpperArm", -.22 * reach, Vector3.BACK)
			left = -.28
			bend = -.46 + .27 * reach
		"watch", "wait":
			_turn(s, "Head", .34 * sin(time * .65) if not talking else 0., Vector3.UP)
	if talking and seated < .02 and task not in ["haul", "soup", "sleep", "sick"]:
		left = -.62 + .21 * sway
		bend = -.86 + .26 * reach
		_turn(s, "LeftUpperArm", .2 * sin(time * 3.5), Vector3.BACK)
	_turn(s, "RightUpperArm", right * _blend)
	_turn(s, "RightLowerArm", elbow * _blend)
	_turn(s, "LeftUpperArm", left * _blend)
	_turn(s, "LeftLowerArm", bend * _blend)

extends RefCounted
## Cadena de dos huesos con apoyo en el suelo. Los mutantes se esculpen
## con los ejes de reposo alineados y las distancias en metros.
var _rig: Skeleton3D
var _base: int
var _end: int
var _joint: int
var _first: Vector3
var _second: Vector3
var _pole: Vector3
var _rest: Vector3
var _socket: Vector3


func _init(rig: Skeleton3D, names: Array) -> void:
	_rig = rig
	_base = rig.find_bone(names[0])
	_joint = rig.find_bone(names[1])
	_end = rig.find_bone(names[2])
	_socket = rig.get_bone_rest(_base).origin
	_first = rig.get_bone_rest(_joint).origin
	_second = rig.get_bone_rest(_end).origin
	_pole = _first.slide((_first + _second).normalized()).normalized()
	_rest = rig.get_bone_global_rest(_end).origin


func place(parent: Transform3D, offset: Vector3, turn := 0.0, pitch := 0.0) -> void:
	var line := _rest + offset - parent * _socket
	var axis := line.normalized()
	var a := _first.length()
	var b := _second.length()
	var reach := clampf(line.length(), absf(a - b) + .001, a + b - .001)
	var along := (a * a - b * b + reach * reach) / (2 * reach)
	var pivot := (
		axis * along + _pole.slide(axis).normalized() * sqrt(maxf(0, a * a - along * along))
	)
	var upper := Quaternion(_first.normalized(), pivot.normalized())
	var lower := Quaternion(_second.normalized(), (axis * reach - pivot).normalized())
	_rig.set_bone_pose_rotation(_base, parent.basis.get_rotation_quaternion().inverse() * upper)
	_rig.set_bone_pose_rotation(_joint, upper.inverse() * lower)
	_rig.set_bone_pose_rotation(
		_end, lower.inverse() * Quaternion(Vector3.UP, turn) * Quaternion(Vector3.RIGHT, pitch)
	)

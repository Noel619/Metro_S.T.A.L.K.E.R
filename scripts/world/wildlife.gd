class_name Wildlife
extends Node3D
## Liebres en la playa de vías, ratas en los solares.
var rabbit := false
var speed := 0.
var _time := 0.
var _stride := 0.
var _motion := 0.
var _body := Node3D.new()
var _head := Node3D.new()
var _ears: Array[Node3D] = []
var _feet: Array[Node3D] = []
var _tail: Array[Node3D] = []


func _ready() -> void:
	add_child(_body)
	_head.position = Vector3(0, .27, -.125)
	_body.add_child(_head)
	var coat := Color("#948e7f") if rabbit else Color("#51493e")
	var belly := coat.lightened(.22)
	var dark := Color("#211d1f")
	_lump(_body, Vector3(0, .2, 0), Vector3(.27, .32, .45), coat)
	_lump(_body, Vector3(0, .155, -.08), Vector3(.22, .224, .36), belly)
	_lump(_head, Vector3(0, .04, -.085), Vector3(.22, .21, .23), coat)
	_lump(_head, Vector3(0, .002, -.172), Vector3(.143, .11, .135), belly)
	_lump(_head, Vector3(0, .024, -.237), Vector3(.043, .027, .025), dark)
	for side: int in [-1, 1]:
		_lump(_head, Vector3(side * .083, .065, -.152), Vector3.ONE * .035, dark)
		var ear := Node3D.new()
		ear.position = Vector3(side * .06, .087, -.065)
		_head.add_child(ear)
		_ears.append(ear)
		var dims := Vector3(.068, .275 if rabbit else .1, .049)
		var at := Vector3.UP * dims.y * .41
		_lump(ear, at, dims, coat)
		_lump(ear, at + Vector3.FORWARD * .015, dims * .72, Color("#816356"))
		for back: bool in [false, true]:
			var joint := Node3D.new()
			_body.add_child(joint)
			joint.position = Vector3(side * (.093 if back else .069), .149, .116 if back else -.13)
			_feet.append(joint)
			_lump(
				joint,
				Vector3(0, -.035, 0),
				Vector3(.119 if back else .069, .189, .16 if back else .079),
				coat
			)
			_lump(
				joint, Vector3(0, -.121, -.033), Vector3(.068, .057, .15 if back else .107), belly
			)
	if rabbit:
		_lump(_body, Vector3(0, .18, .21), Vector3.ONE * .114, Color("#d6d2bd"))
	else:
		var parent := _body
		for i in 5:
			var segment := Node3D.new()
			parent.add_child(segment)
			segment.position = Vector3(0, .083, .151) if i == 0 else Vector3.BACK * .085
			var width := .041 - i * .006
			_lump(segment, Vector3.BACK * .044, Vector3(width, width, .118), Color("#74584b"))
			_tail.append(segment)
			parent = segment
		scale = Vector3(.39, .29, .51)


func _lump(parent: Node3D, at: Vector3, dims: Vector3, col: Color) -> void:
	var part := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radial_segments = 8
	mesh.rings = 4
	part.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = col
	part.material_override = material
	part.position = at
	part.scale = dims
	parent.add_child(part)


func _process(delta: float) -> void:
	_time += delta
	_motion = move_toward(_motion, smoothstep(.08, 1.45, speed), delta * 6.)
	_stride += delta * clampf(speed * (6. if rabbit else 13.), 5., 32.)
	var hop := maxf(0., sin(_stride)) * _motion
	_body.position.y = hop * (.123 if rabbit else .021)
	_body.rotation.x = cos(_stride) * _motion * (.16 if rabbit else .045)
	var idle := 1. - _motion
	var sniff := smoothstep(.1, .87, sin(_time * 1.75))
	_head.rotation.x = idle * (-sniff * .73 + sin(_time * 19.) * .035) - _body.rotation.x * .55
	_head.rotation.y = idle * sin(_time * 2.) * .34
	for i in _ears.size():
		var flick := pow(maxf(0., sin(_time * 3.2 + i * 3.)), 19.)
		_ears[i].rotation = Vector3(
			.21 + .93 * _motion + .38 * flick, 0, (-1 if i == 0 else 1) * (.22 + flick * .17)
		)
	for i in _feet.size():
		var phase := _stride + PI * (i % 2) + (.21 if rabbit else PI) * floorf(i * .5)
		_feet[i].rotation.x = sin(phase) * .88 * _motion
		_feet[i].position.y = .149 + maxf(0., cos(phase)) * .052 * _motion
	for i in _tail.size():
		_tail[i].rotation.y = sin(_time * 4. - i * .84) * (.22 + .12 * _motion)

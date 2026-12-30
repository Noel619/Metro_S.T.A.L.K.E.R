extends "res://scripts/world/quarters/detail.gd"
## La lona se despliega en el plano XZ del inventario. Los cierres quedan fuera
## de la zona de agarre para poder coger los objetos de las esquinas.
const HIDE := Color("#553529")
const STRAP := Color("#865538")
const FLAX := Color("#c4a577")
const BUCKLE := Color("#b38a53")
const EDGE := Color("#3f4434")


func _stitch(a: Vector3, b: Vector3, count: int, color: Color = FLAX) -> void:
	for i in count:
		var t := float(i) / count
		rod(a.lerp(b, t), a.lerp(b, t + .59 / count), .00091, color)


func _stud(p: Vector3) -> void:
	box(p, Vector3(.005, .0019, .005), BUCKLE, .65)
	box(p + Vector3.UP * .001, Vector3(.002, .001, .002), HIDE)


func _buckle(x: float, z: float) -> void:
	for side in [-1, 1]:
		box(Vector3(x + .011 * side, .006, z), Vector3(.003, .004, .019), BUCKLE)
		box(Vector3(x, .006, z + .009 * side), Vector3(.023, .004, .003), BUCKLE)
	box(Vector3(x, .008, z - .003), Vector3(.003, .002, .014), GOLD)


func _lining(w: float, h: float) -> void:
	var quilt := PlaneMesh.new()
	quilt.size = Vector2(w, h)
	var lining := MeshInstance3D.new()
	lining.name = "Lona"
	lining.mesh = quilt
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://assets/shaders/lona.gdshader")
	lining.material_override = mat
	lining.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(lining)


func unfold(step: float, gap: float) -> void:
	var w := Backpack.SIZE.x * step
	var h := Backpack.SIZE.y * step
	var x := w * .5
	var z := h * .5
	var belt := z + gap
	_lining(w, h)
	box(Vector3(0, -.011, 0), Vector3(w + .051, .017, h + .057), EDGE)
	# Ribetes, presillas y extremos de las dos correas.
	for side in [-1, 1]:
		var s: float = side
		box(Vector3((x + .009) * s, .001, 0), Vector3(.018, .012, h + .028), HIDE)
		box(Vector3((x + .008) * s, .007, 0), Vector3(.012, .004, h + .028), STRAP)
		_stitch(Vector3((x + .005) * s, .009, -z), Vector3((x + .005) * s, .009, z), 36)
		box(Vector3(0, .0005, (z + .006) * s), Vector3(w, .009, .013), HIDE)
		_stitch(Vector3(-x, .005, (z + .006) * s), Vector3(x, .005, (z + .006) * s), 46)
		for j in 3:
			var a: float = (j - 1) * .086
			box(Vector3((x + .013) * s, .011, a), Vector3(.032, .007, .019), EDGE)
			_stud(Vector3((x + .014) * s, .015, a))
		var cx := .106 * s
		box(Vector3(cx, .001, -z - .022), Vector3(.019, .005, .039), STRAP)
		_buckle(cx, -z - .024)
		box(Vector3(cx, -.004, belt - .012), Vector3(.022, .006, gap), HIDE)
		_stud(Vector3(cx, .002, belt - .016))
	# Asidero cosido.
	for s in [-1, 1]:
		box(Vector3(s * .042, -.006, -z - .028), Vector3(.012, .009, .036), HIDE)
	box(Vector3(0, -.005, -z - .045), Vector3(.096, .011, .012), STRAP)
	_stitch(Vector3(-.043, .001, -z - .045), Vector3(.043, .001, -z - .045), 13)
	# Tres bolsillos de extracción rápida con las teclas pintadas en las tapas.
	for i in Backpack.BELT_SLOTS:
		var cx: float = (i - 1) * 2 * step
		box(Vector3(cx, -.008, belt + step), Vector3(2 * step - .002, .013, 2 * step + .006), HIDE)
		box(
			Vector3(cx, -.004, belt + step),
			Vector3(2 * step - .011, .008, 2 * step - .003),
			EDGE.lightened(.12)
		)
		box(Vector3(cx, .001, belt - .008), Vector3(.075, .006, .021), STRAP)
		for sign in [-1, 1]:
			_stud(Vector3(cx + sign * .031, .005, belt - .008))
			var edge := Vector3(cx + sign * .039, .001, belt)
			_stitch(edge, edge + Vector3.BACK * (step * 2), 15)
		signboard(Vector3(cx, .005, belt - .008), str(i + 1), .018, PAPER, &"rotulo", .017)
		var number := root.get_child(-1) as Label3D
		number.rotation.x = -PI / 2
		number.shaded = false
	finish()
	var cloth := root.get_child(-1) as MeshInstance3D
	cloth.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

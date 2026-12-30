extends Node3D
## Un único objeto asegurado al bastidor. El giro de la carga nace del mosquetón.
const HOOK = Backpack.Hook
const Detail = preload("res://scripts/world/quarters/detail.gd")
const LEATHER := Color("#623925")
const EDGE := Color("#b47d4c")
const STEEL := Color("#a99b79")
const BUCKLE := Color("#55392b")
const THREAD := Color("#d5ad71")
var index: int
var kind: int
var pivot := Node3D.new()
var cargo := Node3D.new()
var ties: Array[Node3D] = []
var _bounds: AABB
var _rest: Vector3
var _hover := 0.
var _angle := 0.
var _speed := 0.
var _selected := false
var _releasing := false
var _base_turn := 0.
var _tied_roll := false
var _cinching: Tween


func mount(entry: int, hook: int, data: ItemData, at: Vector3) -> void:
	index = entry
	kind = hook
	position = at
	add_child(pivot)
	pivot.add_child(cargo)
	var source: String = "cuerda_plegada" if kind == HOOK.ROPE else data.model
	var model: Node3D = load(WorldItems.MODELS_DIR + source + ".glb").instantiate()
	NotebookView._freeze(model)
	for piece: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var box := BackpackView._bounds_of(model)
	# La mochila de primer plano y sus piezas usan la misma referencia de escala.
	var factor := .69
	var suspended := kind in [HOOK.MASK, HOOK.ROPE]
	match kind:
		HOOK.BAR, HOOK.CUTTER:
			model.rotation.y = PI * .5
		HOOK.MASK:
			model.basis = Basis(Vector3.BACK, .23) * Basis(Vector3.RIGHT, -PI * .5)
			factor = .62
		HOOK.ROPE:
			_tied_roll = position.x < .18
			factor = .54
			model.rotation.x = -.06
		HOOK.SLING:
			if box.size.y > box.size.z or data.id == &"botas":
				model.rotation.x = -PI * .5
			if box.size.x > maxf(box.size.y, box.size.z):
				model.rotation.y = PI * .5
			var dims: Vector3 = (model.transform * box).size
			factor = minf(.69, minf(.154 / dims.x, minf(.4 / dims.z, .15 / dims.y)))
			rotation.y = PI * .5
			position.z = .245 + dims.x * factor * .5
			position.y = -.32 * dims.y * factor
	model.scale = Vector3.ONE * factor
	model.position = -(model.basis * box.get_center())
	cargo.add_child(model)
	_bounds = model.transform * box
	if kind == HOOK.BAR:
		# El cuello de la palanca sobresale hacia el exterior.
		model.position.x -= .029
		_bounds.position.x -= .029
	_rest = Vector3(0, 0, _bounds.size.z * .5 + .026) if suspended else Vector3.ZERO
	if _tied_roll:
		_rest = Vector3(.076, -.016, -.009)
	cargo.position = _rest
	if suspended:
		_hanger()
		_speed = 0. if Settings.steady_view else (-.93 if kind == HOOK.MASK else .78)
	else:
		var width := .019 if kind == HOOK.BAR else _bounds.size.x
		for sign in [-1, 1]:
			var h: float = minf(.087, _bounds.size.z * .29) * sign
			if kind == HOOK.BAR:
				h = .086 * sign - position.z
			var span := width * .51
			if kind == HOOK.CUTTER:
				span = .032 if sign < 0 else .055
			_strap(span, _bounds.size.y * .5, h)
	_base_turn = .07 if kind == HOOK.MASK else 0.
	pivot.rotation.y = _base_turn


func _hardware(parent: Node3D) -> Node3D:
	var n := Node3D.new()
	parent.add_child(n)
	return n


func _finish(parts: RefCounted) -> void:
	parts.finish()
	var mesh := parts.root.get_child(-1) as MeshInstance3D
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _strap(span: float, depth: float, z: float) -> void:
	var back := Detail.new(self, "Respaldo")
	var side := 1. if position.x > 0 else -1.
	var start := Vector3(-position.x + side * .146, -position.y + .008, z - position.z)
	if kind == HOOK.SLING:
		start = Vector3(position.z - .222, -position.y - .01, z)
	var end := Vector3(0, -depth - .004, z)
	back.rod(start, end, .007, LEATHER, .019)
	back.box(end, Vector3(span * 2 + .01, .007, .023), LEATHER)
	_finish(back)
	var latch := _hardware(self)
	ties.append(latch)
	latch.position = Vector3(-side * span, -depth, z)
	var strap := Detail.new(latch, "Cincha")
	var h := depth * 2 + .004
	var mid := Vector3(side * span, h, 0.)
	for x in [0., 2. * span]:
		strap.box(Vector3(side * x, depth, 0), Vector3(.005, h, .019), LEATHER)
	strap.box(mid, Vector3(2 * span + .012, .005, .022), LEATHER)
	for k in [-1, 1]:
		strap.box(mid + Vector3(0, .0028, k * .009), Vector3(2 * span + .011, .001, .0018), EDGE)
		for j in int(span / .003):
			strap.box(
				mid + Vector3(-span + .004 + j * .006, .003, k * .006),
				Vector3(.003, .001, .001),
				THREAD
			)
	var clasp := mid + Vector3(side * (span - .006), .005, 0)
	for k in [-1, 1]:
		strap.box(clasp + Vector3(k * .007, 0, 0), Vector3(.0028, .003, .022), STEEL)
		strap.box(clasp + Vector3(0, 0, k * .01), Vector3(.016, .003, .0028), STEEL)
	strap.box(clasp, Vector3(.015, .003, .002), BUCKLE)
	_finish(strap)


func _hanger() -> void:
	var beam := Detail.new(self, "Asa")
	var seam := 0. if position.z > -.05 else -.102
	var start := Vector3(.146 - position.x, .014 - position.y, seam - position.z)
	var middle := start * .48 + Vector3(0, 0, -.012)
	beam.rod(start, middle, .007, LEATHER, .017)
	beam.rod(middle, Vector3.ZERO, .007, LEATHER, .017)
	beam.box(start, Vector3(.017, .006, .021), EDGE)
	beam.box(start + Vector3.UP * .004, Vector3(.007, .003, .007), STEEL)
	var anchor := _hardware(self)
	anchor.rotation.x = 0.
	var ring := Detail.new(anchor, "Argolla")
	ring.ring(Vector3.ZERO, .011, .0035, STEEL, 14)
	_finish(ring)
	_finish(beam)
	var strap := Detail.new(pivot, "Tirante")
	if _tied_roll:
		# El cinturón atraviesa el ojo del rollo y vuelve a la argolla de la costura.
		for s in [-1., 1.]:
			var lip := Vector3(.025, -.016 + s * .022, -.003)
			var inner := Vector3(.054, lip.y, -.005)
			strap.rod(Vector3.ZERO, lip, .009, LEATHER, .016)
			strap.rod(lip, inner, .009, LEATHER, .016)
			strap.box(inner, Vector3(.008, .044, .016), LEATHER)
		strap.box(Vector3(.03, .009, -.003), Vector3(.012, .006, .017), STEEL)
		_finish(strap)
		return
	for s in [-1, 1]:
		var tip := Vector3(s * .031, .01, .069)
		strap.rod(Vector3(0, .001, .009), tip, .004, LEATHER, .012)
		strap.rod(Vector3(0, .004, .009), tip + Vector3.UP * .003, .0018, EDGE)
		strap.box(tip, Vector3(.014, .009, .016), BUCKLE)
		strap.box(tip + Vector3.UP * .005, Vector3(.007, .002, .006), STEEL)
	_finish(strap)


func hit_distance(camera: Camera3D, screen: Vector2) -> float:
	var inv := cargo.global_transform.affine_inverse()
	var ray := inv.basis * camera.project_ray_normal(screen)
	var from := inv * camera.project_ray_origin(screen)
	var contact: Variant = _bounds.grow(.005).intersects_ray(from, ray)
	if contact == null:
		return INF
	if kind == HOOK.BAR and absf(contact.x) > .017 and contact.z > _bounds.position.z + .066:
		return INF
	return from.distance_to(contact)


func hover(on: bool) -> void:
	if _selected == on:
		return
	_selected = on
	if on and not Settings.steady_view:
		_speed += .36


func _process(dt: float) -> void:
	if _releasing:
		return
	_hover = move_toward(_hover, 1. if _selected else 0., dt * 6.)
	var weight := smoothstep(0., 1., _hover)
	if Settings.steady_view:
		_angle = 0.
		_speed = 0.
	elif kind in [HOOK.MASK, HOOK.ROPE]:
		# Péndulo amortiguado; pasos cortos también en equipos de baja frecuencia.
		var left := minf(.1, dt)
		while left > 0.:
			var step := minf(.008, left)
			var gravity := 76. if kind == HOOK.MASK else 109.
			_speed -= step * (gravity * sin(_angle) + 4.65 * _speed)
			_angle += _speed * step
			left -= step
	pivot.rotation.y = _base_turn + _angle * (.24 if _tied_roll else 1.)
	cargo.position = _rest + Vector3.UP * weight * .008
	if kind in [HOOK.MASK, HOOK.ROPE]:
		pivot.rotation.x = -weight * (.035 if _tied_roll else .10)
	else:
		for latch in ties:
			latch.position.y = -_bounds.size.y * .5 + weight * .008


func fasten() -> void:
	if Settings.steady_view or DisplayServer.get_name() == "headless":
		return
	_cinching = create_tween().set_parallel()
	var side := 1. if position.x > 0 else -1.
	pivot.position = Vector3(side * .026, .04, -.015)
	_cinching.tween_property(pivot, "position", Vector3.ZERO, .23).set_delay(.11).set_trans(
		Tween.TRANS_SINE
	)
	for i in ties.size():
		var latch := ties[i]
		latch.rotation.z = side * 1.31
		(
			_cinching
			. tween_property(latch, "rotation:z", 0., .16)
			. set_delay(.28 + .052 * i)
			. set_trans(Tween.TRANS_QUAD)
			. set_ease(Tween.EASE_OUT)
		)


func release() -> void:
	_releasing = true
	if _cinching:
		_cinching.kill()
	for latch in ties:
		var side := 1. if position.x > 0 else -1.
		latch.create_tween().tween_property(latch, "rotation:z", side * 1.52, .145).set_trans(
			Tween.TRANS_SINE
		)
	var t := pivot.create_tween().set_parallel()
	var lift := Vector3(-position.x * .32, .065, -.025)
	if kind == HOOK.SLING:
		lift = Vector3(-.025, .077, .02)
	elif kind == HOOK.MASK:
		lift = Vector3(-.068, .084, -.054)
	t.tween_property(pivot, "position", lift, .22).set_delay(.09).set_trans(Tween.TRANS_SINE)
	t.tween_property(pivot, "rotation:y", .24 if kind == HOOK.MASK else -.12, .3)

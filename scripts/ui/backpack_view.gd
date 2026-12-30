class_name BackpackView
extends Node3D
## La mochila abierta (F3-03, README 10.2: "la mochila abierta, en 3D"): la lona con
## su cuadrícula de 6 × 5 delante de ti, sobre las rodillas, con cada cosa en su sitio
## (su modelo, pequeño) y, debajo, los tres huecos del cinturón. Con el ratón se señala
## una cosa (se levanta un poco) y con el botón izquierdo se coge; I o Esc la cierran.
## El tiempo no se para.

signal closed

## Lo que mide cada casilla en la vista y dónde va la lona (en el marco de la cámara).
const CELL: float = 0.045
const DISTANCE: float = 0.355
const RISE: float = 0.048
const TILT: float = deg_to_rad(78.0)
const Mount = preload("res://scripts/ui/pack_hook.gd")
const Lining = preload("res://scripts/ui/rucksack.gd")
const BELT_GAP: float = 0.035
## Lo que se levanta lo señalado.
const HOVER_LIFT: float = 0.012

var pack: PlayerPack

var _camera: Camera3D
var _items: Node3D
var _hooks: Dictionary = {}
var _closing := false
var _opening: Tween
var _first_look := true
var _worn := false
var _hover: int = -1
var _hover_belt: int = -1
## Cada cosa dibujada: índice de la mochila (o -1 - hueco del cinturón) -> nodo.
var _drawn: Dictionary = {}
var _snapshot: Dictionary = {}
var _grab := -1
var _pressed := Vector2.ZERO
var _dragging := false
var _anchor := Vector2i.ZERO
var _turned := false
var _last_turn := false
var _origin := Vector3.ZERO
var _target := Vector2i.ZERO
var _fits := false
var _thread: MeshInstance3D
var _shadow := ShaderMaterial.new()
var _guide_material := _thread_material()


## Abre la vista delante de [param camera].
func open(owner_pack: PlayerPack, camera: Camera3D) -> void:
	pack = owner_pack
	_camera = camera
	name = "MochilaAbierta"
	position = Vector3(0.0, RISE, -DISTANCE)
	rotation.x = TILT
	camera.add_child(self)
	FrontDesk.inspecting = true
	_shadow.shader = preload("res://assets/shaders/apoyo.gdshader")
	pack.player.condition.changed.connect(_check_health)
	Lining.new(self, "Mochila").unfold(CELL, BELT_GAP)
	_thread = MeshInstance3D.new()
	_thread.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_thread)
	_items = Node3D.new()
	_items.name = "Cosas"
	add_child(_items)
	_refresh()
	pack.changed.connect(_refresh)
	if not Settings.steady_view and DisplayServer.get_name() != "headless":
		var rest := transform
		position += Vector3(-.035, -.49, -.048)
		rotation.x -= .37
		rotation.z = -.095
		_opening = create_tween()
		_opening.tween_property(self, "transform", rest, .32).set_trans(Tween.TRANS_CUBIC).set_ease(
			Tween.EASE_OUT
		)
		_opening.tween_property(self, "rotation:x", rest.basis.get_euler().x + .016, .055)
		_opening.tween_property(self, "transform", rest, .11).set_trans(Tween.TRANS_SINE)

	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _check_health() -> void:
	if pack.player.condition.dead:
		close()


func _exit_tree() -> void:
	if not is_queued_for_deletion():
		FrontDesk.inspecting = false


func close() -> void:
	if is_queued_for_deletion() or _closing:
		return
	if Settings.steady_view or DisplayServer.get_name() == "headless" or pack.player.condition.dead:
		_finish()
		return
	_depart(-1)


func _depart(slot: int) -> void:
	_closing = true
	if _opening:
		_opening.kill()
	var chosen: Dictionary = {}
	if slot >= 0:
		chosen = pack.contents().entries[slot].duplicate(true)
		if not Settings.steady_view:
			_hooks[slot].release()
		Soundscape.sound(get_tree(), _camera.global_position, 2., &"chapa")
	if not Settings.steady_view and DisplayServer.get_name() != "headless":
		var motion := create_tween()
		if slot >= 0:
			motion.tween_interval(.24)
		motion.tween_property(self, "position:y", -.53, .21).set_trans(Tween.TRANS_QUAD).set_ease(
			Tween.EASE_IN
		)
		motion.parallel().tween_property(self, "rotation:x", rotation.x - .36, .21)
		await motion.finished
	if slot >= 0 and not pack.player.condition.dead:
		var bag := pack.contents()
		if slot < bag.entries.size() and bag.entries[slot] == chosen:
			pack.take(slot)
	_finish()


func _finish() -> void:
	FrontDesk.inspecting = false
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	closed.emit()
	queue_free()


func _input(event: InputEvent) -> void:
	if _closing:
		get_viewport().set_input_as_handled()
		return
	if is_queued_for_deletion():
		return
	for slot in Backpack.BELT_SLOTS:
		if event.is_action_pressed(StringName("belt_%d" % (slot + 1))):
			if _drawn.has(-1 - slot):
				pack.belt_key(slot)
				close()
			get_viewport().set_input_as_handled()
			return
	if event.is_action_pressed(&"backpack") or event.is_action_pressed(&"pause"):
		close()
	elif event is InputEventMouseMotion:
		if _grab >= 0:
			if _dragging or event.position.distance_to(_pressed) > 9.:
				_drag(event.position)
		else:
			_point_at(event.position)
	elif event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				_pick(event.position)
			elif _grab >= 0:
				_release(event.position)
		elif event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
			var single := _grab < 0
			if single:
				_point_at(event.position)
				if _hover >= 0 and not _hooks.has(_hover):
					_pick(event.position)
			if _grab >= 0:
				_turned = not _turned
				_anchor = Vector2i(_anchor.y, _anchor.x)
				_drag(event.position)
				if single:
					_release(event.position)
	else:
		return
	get_viewport().set_input_as_handled()


func _pick(screen: Vector2) -> void:
	_point_at(screen)
	if _hooks.has(_hover):
		_depart(_hover)
	elif _hover_belt >= 0 and _drawn.has(-1 - _hover_belt):
		pack.belt_key(_hover_belt)
		close()
	elif _hover >= 0 and _drawn.has(_hover):
		_grab = _hover
		_pressed = screen
		_origin = _drawn[_grab].position
		var entry: Dictionary = pack.contents().entries[_grab]
		_anchor = cell_under(screen) - Vector2i(entry.celda)
		_turned = entry.girado


func _drag(screen: Vector2) -> void:
	var next := cell_under(screen) - _anchor
	if _dragging and _target == next and _last_turn == _turned:
		return
	_last_turn = _turned
	_dragging = true
	var contents := pack.contents()
	var entry: Dictionary = contents.entries[_grab]
	var data := ItemState.load_data(entry.estado.id)
	var shape := Backpack.shape_of(data, _turned)
	_target = next
	_fits = contents.fits(data, _target, _turned, _grab)
	var span := Vector2i.ONE
	var guide := MeshBuffer.new()
	var tint := Color("#eabc71") if _fits else Color("#a53c23")
	for cell in shape:
		span = span.max(cell + Vector2i.ONE)
		var here := _target + cell
		if not Rect2i(Vector2i.ZERO, Backpack.SIZE).has_point(here):
			continue
		var at := (Vector2(here) - Vector2(Backpack.SIZE) * .5) * CELL
		if not Settings.interaction_cues:
			continue
		for side in 4:
			var a := Vector2(.5, .5) + Vector2(-.46, -.46).rotated(side * PI * .5)
			var b := Vector2(.5, .5) + Vector2(.46, -.46).rotated(side * PI * .5)
			guide.add_beam(
				Vector3(at.x + a.x * CELL, .001, at.y + a.y * CELL),
				Vector3(at.x + b.x * CELL, .001, at.y + b.y * CELL),
				.0015,
				.0006,
				tint.srgb_to_linear()
			)
	_thread.mesh = null if guide.is_empty() else guide.to_mesh(_guide_material)
	var item: Node3D = _drawn[_grab]
	var middle := (Vector2(_target) + Vector2(span - Backpack.SIZE) * .5) * CELL
	item.position = Vector3(middle.x, .029, middle.y) if cell_under(screen).x >= 0 else _origin
	item.rotation.y = 0. if entry.girado == _turned else (PI * .5 if _turned else -PI * .5)


func _release(screen: Vector2) -> void:
	var index := _grab
	if not _dragging and screen.distance_to(_pressed) <= 9.:
		_grab = -1
		pack.take(index)
		close()
		return
	_drag(screen)
	_drawn[index].position = _origin
	_drawn[index].rotation.y = 0.
	_grab = -1
	_dragging = false
	_thread.mesh = null
	if _fits:
		pack.arrange(index, _target, _turned)
	_point_at(screen)


## La casilla de la lona bajo un punto de la pantalla (o (-1, -1)).
func cell_under(screen: Vector2) -> Vector2i:
	var local: Vector2 = _on_canvas(screen)
	if local.x == INF:
		return Vector2i(-1, -1)
	var cell: Vector2i = Vector2i(floori(local.x / CELL), floori(local.y / CELL))
	if cell.x < 0 or cell.y < 0 or cell.x >= Backpack.SIZE.x or cell.y >= Backpack.SIZE.y:
		return Vector2i(-1, -1)
	return cell


func _point_at(screen: Vector2) -> void:
	var contents: Backpack = pack.contents()
	var cell: Vector2i = cell_under(screen)
	var hover: int = contents.index_at(cell) if cell.x >= 0 else -1
	var belt: int = -1
	if hover < 0:
		var local: Vector2 = _on_canvas(screen)
		var belt_top: float = Backpack.SIZE.y * CELL + BELT_GAP
		if (
			local.x >= 0.
			and local.x < CELL * Backpack.SIZE.x
			and local.y >= belt_top
			and local.y <= belt_top + CELL * 2.0
		):
			belt = clampi(floori(local.x / (CELL * 2.0)), 0, Backpack.BELT_SLOTS - 1)
	if cell.x < 0 and belt < 0:
		var nearest := INF
		for id in _hooks:
			var distance: float = _hooks[id].hit_distance(_camera, screen)
			if distance < nearest:
				hover = id
				nearest = distance
	if hover != _hover or belt != _hover_belt:
		_hover = hover
		_hover_belt = belt
		_lift()


## Un punto de la pantalla sobre la lona, en metros desde su esquina de arriba a la
## izquierda (x a la derecha, y hacia abajo); INF si no la toca.
func _on_canvas(screen: Vector2) -> Vector2:
	if _camera == null:
		return Vector2(INF, INF)
	var from: Vector3 = _camera.project_ray_origin(screen)
	var direction: Vector3 = _camera.project_ray_normal(screen)
	var plane: Plane = Plane(global_basis.y.normalized(), global_position)
	var hit: Variant = plane.intersects_ray(from, direction)
	if hit == null:
		return Vector2(INF, INF)
	var local: Vector3 = global_transform.affine_inverse() * (hit as Vector3)
	var width: float = Backpack.SIZE.x * CELL
	var height: float = Backpack.SIZE.y * CELL
	return Vector2(local.x + width * 0.5, local.z + height * 0.5)


func _anchor_for(hook: int, bag: Backpack) -> Vector3:
	var paired := (
		bag.mounted(Backpack.Hook.MASK) >= 0 and not _worn and bag.mounted(Backpack.Hook.ROPE) >= 0
	)
	match hook:
		Backpack.Hook.BAR:
			return Vector3(-.17, .012, -.001)
		Backpack.Hook.CUTTER:
			return Vector3(-.234 if bag.mounted(Backpack.Hook.BAR) >= 0 else -.207, -.006, .04)
		Backpack.Hook.MASK:
			return Vector3(.218, -.048, -.016 if paired else -.086)
		Backpack.Hook.ROPE:
			return Vector3(.162, .002, -.105) if paired else Vector3(.223, -.013, -.111)
	return Vector3(0, -.065, .327)


func _refresh() -> void:
	if _closing:
		return
	var worn: bool = pack.player.surface_rules and Exposure.state(pack.player.slot).on
	var updated: Dictionary = GameState.packs.get(str(pack.player.slot), {})
	if _snapshot == updated and worn == _worn:
		return
	_snapshot = updated.duplicate(true)
	_worn = worn
	_hooks.clear()
	_grab = -1
	_dragging = false
	_thread.mesh = null
	_hover = -1
	_hover_belt = -1
	for child: Node in _items.get_children():
		child.queue_free()
	_drawn.clear()
	var contents: Backpack = pack.contents()
	var width: float = Backpack.SIZE.x * CELL
	var height: float = Backpack.SIZE.y * CELL
	for index: int in contents.entries.size():
		var entry: Dictionary = contents.entries[index]
		var data: ItemData = ItemState.load_data(StringName(entry["estado"].get("id", "")))
		if data == null:
			continue
		var hook := contents.hook_at(index)
		if hook >= 0:
			if hook == Backpack.Hook.MASK and worn:
				continue
			var mount := Mount.new()
			_items.add_child(mount)
			mount.mount(index, hook, data, _anchor_for(hook, contents))
			_hooks[index] = mount
			if _first_look and pack.last_fastened == entry.estado.get("uid", -1):
				mount.fasten()
			continue
		var shape: Array[Vector2i] = Backpack.shape_of(data, bool(entry["girado"]))
		var span: Vector2i = Vector2i.ONE
		for part: Vector2i in shape:
			span = Vector2i(maxi(span.x, part.x + 1), maxi(span.y, part.y + 1))
		var cell: Vector2i = entry["celda"]
		var center: Vector3 = Vector3(
			(cell.x + span.x * 0.5) * CELL - width * 0.5,
			0.0,
			(cell.y + span.y * 0.5) * CELL - height * 0.5
		)
		_drawn[index] = _place_model(data, center, Vector2(span) * CELL, bool(entry["girado"]))
	if _first_look:
		pack.last_fastened = -1
		_first_look = false
	if not _hooks.is_empty():
		var screen := get_viewport().get_visible_rect().size
		var aspect := screen.x / screen.y
		var load_below := contents.mounted(Backpack.Hook.SLING) >= 0
		var depth := .49 if load_below else .408
		position = Vector3(0, .088 if load_below else .018, -maxf(depth, .49 / aspect + .04))
		rotation.x = deg_to_rad(84.)
	for slot: int in Backpack.BELT_SLOTS:
		if contents.belt[slot].is_empty():
			continue
		var data: ItemData = ItemState.load_data(StringName(contents.belt[slot].get("id", "")))
		if data == null:
			continue
		var center: Vector3 = Vector3(
			(slot * 2.0 + 1.0) * CELL - width * 0.5, 0.0, height * 0.5 + BELT_GAP + CELL
		)
		_drawn[-1 - slot] = _place_model(data, center, Vector2(CELL * 2.0, CELL * 2.0), false)
	_lift()


## El modelo de una cosa, quieto y sin física, encajado en su hueco.
func _place_model(data: ItemData, center: Vector3, room: Vector2, rotated: bool) -> Node3D:
	var holder: Node3D = Node3D.new()
	holder.position = center
	_items.add_child(holder)
	var model: Node3D = load(WorldItems.MODELS_DIR + data.model + ".glb").instantiate()
	for body: Node in model.find_children("*", "CollisionObject3D", true, false):
		(body as CollisionObject3D).process_mode = Node.PROCESS_MODE_DISABLED
		if body is RigidBody3D:
			(body as RigidBody3D).freeze = true
	var bounds: AABB = _bounds_of(model)
	var footprint := Vector2(bounds.size.x, bounds.size.z)
	if rotated:
		footprint = Vector2(footprint.y, footprint.x)
	var fit: float = (
		minf(
			minf(room.x / maxf(.01, footprint.x), room.y / maxf(.01, footprint.y)),
			.062 / maxf(.01, bounds.size.y)
		)
		* .88
	)
	model.scale = Vector3.ONE * minf(fit, 1.0)
	model.rotation.y = PI * 0.5 if rotated else 0.0
	model.position = (
		-(model.basis * bounds.get_center()) + Vector3.UP * bounds.size.y * 0.5 * model.scale.x
	)
	for body in model.find_children("*", "MeshInstance3D", true, false):
		body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.add_child(model)
	var shadow := MeshInstance3D.new()
	shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var plane := PlaneMesh.new()
	plane.size = (footprint * model.scale.x * 1.24 + Vector2(.008, .008)).min(room * 1.1)
	shadow.mesh = plane
	shadow.position = center + Vector3(.002, .0006, .003)
	shadow.material_override = _shadow
	_items.add_child(shadow)
	return holder


func _lift() -> void:
	for id in _hooks:
		_hooks[id].hover(id == _hover)
	for key: int in _drawn:
		var node: Node3D = _drawn[key]
		var raised: bool = key == _hover or (key < 0 and -1 - key == _hover_belt)
		node.position.y = HOVER_LIFT if raised else 0.0


static func _bounds_of(model: Node3D) -> AABB:
	var bounds: AABB = AABB()
	var first: bool = true
	for node: Node in model.find_children("*", "MeshInstance3D", true, false):
		var mesh: MeshInstance3D = node as MeshInstance3D
		var box: AABB = _relative(mesh, model) * mesh.get_aabb()
		bounds = box if first else bounds.merge(box)
		first = false
	return bounds


static func _relative(node: Node3D, ancestor: Node3D) -> Transform3D:
	var result: Transform3D = Transform3D.IDENTITY
	var current: Node = node
	while current != null and current != ancestor:
		if current is Node3D:
			result = (current as Node3D).transform * result
		current = current.get_parent()
	return result


static func _thread_material() -> StandardMaterial3D:
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.vertex_color_use_as_albedo = true
	material.no_depth_test = false
	return material

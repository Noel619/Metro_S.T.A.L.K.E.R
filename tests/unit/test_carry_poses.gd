extends "res://tests/test_case.gd"
## Comprobar los contactos sobre los triángulos importados detecta cambios
## de escala y de origen que pasarían inadvertidos con una caja envolvente.
const Pose = preload("res://scripts/actors/carry_pose.gd")
const TOLERANCE := .003


func _touches(p: Vector3, faces: PackedVector3Array) -> bool:
	for i in range(0, faces.size(), 3):
		var a := faces[i]
		var b := faces[i + 1]
		var c := faces[i + 2]
		for j in 3:
			var edge := Geometry3D.get_closest_point_to_segment(
				p, faces[i + j], faces[i + (j + 1) % 3]
			)
			if edge.distance_to(p) <= TOLERANCE:
				return true
		var normal := (b - a).cross(c - a).normalized()
		if normal.is_zero_approx():
			continue
		var hit: Variant = Geometry3D.ray_intersects_triangle(p + normal * .01, -normal, a, b, c)
		if hit != null and p.distance_to(hit) <= TOLERANCE:
			return true
	return false


func test_every_item_has_contacts_on_its_model() -> void:
	var world := WorldItems.new()
	world.save_key = "prueba_agarres"
	add_child(world)
	var checked := {}
	var count := 0
	for file in DirAccess.get_files_at("res://data/items"):
		if not file.ends_with(".tres"):
			continue
		var data := ItemState.load_data(file.trim_suffix(".tres"))
		var item := world.spawn_with(data.id, Transform3D.IDENTITY)
		var pose := Pose.new(item)
		count += 1
		assert_false(pose.hands.is_empty(), file)
		assert_almost(pose.turn.determinant(), 1., .001, file)
		if not checked.has(data.model):
			checked[data.model] = true
			var faces := GripModifier.faces_of(item.visual())
			var contacts := pose.hands.values()
			if not pose.support.is_empty():
				contacts.append(pose.support)
			for contact in contacts:
				assert_true(
					_touches(contact.point, faces), "%s en %s" % [data.model, contact.point]
				)
				assert_almost(contact.normal.length(), 1., .001, file)
		world.remove_item(item)
	assert_true(count >= 134)
	assert_true(checked.size() >= 87)
	world.free()


func test_pry_keeps_hook_in_place_and_adds_a_second_hand() -> void:
	var level: Node = load("res://scenes/depot/deposito.tscn").instantiate()
	add_child(level)
	var player: Player = level.local_player()
	player.position = Vector3(0, .035, 2.31)
	player.rotation.y = PI
	player.head_pitch = 0.
	await _frames(10)
	var bar: Carryable = level.items.give(player, &"palanca")
	assert_false(bar.visual().visible, "no flota durante la entrega")
	await _frames(35)
	assert_true(bar.visual().visible)
	assert_eq(player.held_item(), bar)
	var grip := player.arms().grip
	assert_true(grip.is_one_handed())
	var pose := player.carry_pose
	var hold := player.carry_target(bar, false)
	var eye := player.arms().global_transform
	var target := eye * Vector3(0., 0., -1.26)
	pose.blend = 1.
	pose.pry(hold, eye, target, 0.)
	var first := pose.at_work(hold)
	pose.pry(hold, eye, target, 1.)
	var second := pose.at_work(hold)
	assert_almost((first * pose.tip).distance_to(second * pose.tip), 0., .0001)
	assert_true((first * pose.anchor).y > (second * pose.anchor).y + .03, "tirar hacia abajo")
	player.set_process(false)
	player.working = true
	pose.update(player, .3)
	await _frames(16)
	assert_eq(grip.targets.size(), 2)
	if grip.targets.size() == 2:
		assert_true(grip.targets.Right.distance_to(grip.targets.Left) > .2)
		assert_true(grip.targets.Right.x > grip.targets.Left.x)
	player.working = false
	pose.update(player, .3)
	await _frames(16)
	assert_true(grip.is_one_handed())
	assert_eq(grip.targets.size(), 1)
	player.inspecting = true
	player.hold_rotation = Quaternion(Vector3.UP, PI)
	pose.update(player, .1)
	player.inspecting = false
	for step in 60:
		pose.update(player, 1. / 60.)
	assert_true(Basis(player.hold_rotation).is_equal_approx(pose.turn))
	level.free()


func _frames(count: int) -> void:
	for i in count:
		await get_tree().physics_frame

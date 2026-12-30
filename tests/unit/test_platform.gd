extends "res://tests/test_case.gd"
## Desde la consigna, sin tocar el guardado del jugador.
var depot: DepotLevel
var metro
var player: Player


func before_each() -> void:
	DepotLevel.continue_saved = false
	depot = load("res://scenes/depot/deposito.tscn").instantiate()
	add_child(depot)
	for i in 10:
		await get_tree().physics_frame
	player = depot.local_player()
	metro = depot.station.get_node("Anden")
	GameState.clock_running = false


func after_each() -> void:
	depot.free()
	GameState.reset_for_new_game("")
	GameState.clock_running = false


func test_platform_routes() -> void:
	for x in [-11, -6, 6, 11]:
		_walk(Vector2(x, 6.5), Vector2(x, 11.4))
	for x in [-6, 6]:
		_walk(Vector2(x, 11.4), Vector2(x, 17.5))
	for x in [-11, 11]:
		_walk(Vector2(x, 11.4), Vector2(x * 1.21, 11.4))
		_walk(Vector2(x * 1.21, 11.4), Vector2(x * 1.21, 17.5))
	_walk(Vector2(-28.4, 17.5), Vector2(37.4, 17.5))
	for s in [-1, 1]:
		_walk(Vector2(s * 20, 17.5), Vector2(s * 20, 11.6))
		for x in [6.1, 15.1]:
			_walk(Vector2(s * x, 17.5), Vector2(s * x, 22.37))
		_walk(Vector2(s * 1.38, 22.37), Vector2(s * 19.5, 22.37))
	assert_true(metro.gate.visible)
	assert_eq(metro.gate.collision_layer, 1)
	assert_true(metro.visit(player, "reserva").contains("pase"))
	metro.visit(player, "pase")
	assert_true(metro.gate.visible)
	metro.visit(player, "central")
	assert_false(metro.value("luz", false))
	GameState.minute = 469.
	assert_true(metro.air.blackout())
	metro.visit(player, "pieza")
	metro.visit(player, "central")
	assert_false(metro.air.blackout())
	metro.visit(player, "pase")
	await get_tree().physics_frame
	assert_eq(metro.gate.collision_layer, 0)
	_walk(Vector2(-28, 17.5), Vector2(-37.35, 17.5))
	var count := depot.items.items().size()
	metro.visit(player, "reserva")
	metro.visit(player, "reserva")
	assert_eq(depot.items.items().size(), count + 1)
	for i in 30:
		await get_tree().physics_frame


func _walk(a: Vector2, b: Vector2) -> void:
	var space := player.get_world_3d().direct_space_state
	var capsule := CapsuleShape3D.new()
	capsule.height = 1.78
	capsule.radius = .32
	var shape := PhysicsShapeQueryParameters3D.new()
	shape.shape = capsule
	shape.collision_mask = 1
	var count := ceili(a.distance_to(b) * 5.)
	for i in count + 1:
		var pos := a.lerp(b, float(i) / count)
		var at := Vector3(pos.x, .968, pos.y)
		shape.transform = Transform3D(Basis(), at)
		var hit := space.intersect_shape(shape, 1)
		if not hit.is_empty():
			assert_true(false, str("Paso cerrado en ", pos, " por ", hit[0].collider.get_path()))
			return
		var ray := PhysicsRayQueryParameters3D.create(at, at + Vector3.DOWN * 1.04, 1)
		assert_false(space.intersect_ray(ray).is_empty(), str("Hueco bajo ", pos))


func test_counters_in_reach() -> void:
	for id: String in metro.DESKS:
		var at: Vector3 = metro.DESKS[id][0]
		var area: Area3D = metro.get_node("Servicio_" + id)
		var from := at + area.basis.z * 1.35
		from.y = 1.63
		var q := PhysicsRayQueryParameters3D.create(from, at, Player.MASK_REACH, [player.get_rid()])
		q.collide_with_areas = true
		var hit := player.get_world_3d().direct_space_state.intersect_ray(q)
		assert_eq(hit.get("collider"), area, id)
		assert_true(Interactable.of(area) != null)
	var cash := GameState.rubles
	metro.request_use(&"sopa")
	assert_eq(GameState.rubles, cash, "Demasiado lejos")
	player.position = Vector3(-2.7, .05, 15.64)
	await get_tree().physics_frame
	metro.request_use(&"sopa")
	assert_eq(GameState.rubles, cash - 8)
	assert_true(GameState.fed_today > .7)


func test_neighbours_remember() -> void:
	var cash := GameState.rubles
	metro.visit(player, "camas")
	metro.visit(player, "auxilio")
	metro.visit(player, "auxilio")
	assert_eq(GameState.rubles, cash - 32)
	var snapshot := depot.world.save_state()
	depot.world.load_state({})
	assert_false(metro.has_changed("rescate"))
	depot.world.load_state(snapshot)
	assert_false(metro.has_changed("rescate"))
	GameState.day += 1
	metro._process(0.)
	metro.crowd.update_people()
	assert_true(metro.has_changed("abrigo"))
	assert_true(metro._aid.visible)
	assert_true(metro.crowd.people[11].position.z > 21.)
	metro.visit(player, "familia")
	metro.visit(player, "familia")
	assert_eq(GameState.rubles, cash - 4)
	Exposure.state(player.slot).dose = 36.
	metro.visit(player, "cura")
	assert_eq(GameState.rubles, cash - 4)
	assert_eq(Exposure.state(player.slot).dose, 11.)

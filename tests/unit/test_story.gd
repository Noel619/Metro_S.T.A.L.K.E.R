extends "res://tests/test_case.gd"

var _save: String
var _surface: SurfaceLevel


func before_each() -> void:
	_save = SaveSystem.save_path
	SaveSystem.save_path = "user://test_ultimo_turno.json"
	SaveSystem.delete_save()
	GameState.reset_for_new_game("Lara", "chica")


func after_each() -> void:
	if CloseUp.is_open():
		CloseUp.active.close()
	if is_instance_valid(_surface):
		_surface.free()
	SaveSystem.delete_save()
	SaveSystem.save_path = _save
	Sortie.arrived()
	GameState.reset_for_new_game("")


func _enter() -> void:
	_surface = load(Sortie.SURFACE_SCENE).instantiate()
	add_child(_surface)
	await _wait(9)


func _wait(ticks: int) -> void:
	for j in ticks:
		await get_tree().physics_frame


func _door(id: String) -> void:
	var p := _surface.local_player()
	var area: Area3D = _surface.interiors.areas[id]
	var offset := Vector3.BACK
	if _surface.interiors.doors.has(id):
		offset = _surface.interiors.doors[id].face
	p.position = area.global_position - Vector3.UP * 1.1 + offset * .78
	p.velocity = Vector3.ZERO
	await _wait(3)
	_surface.interiors.use_door(id)
	await _wait(30)
	if CloseUp.is_open():
		CloseUp.active.close()


func test_route_archive_air_and_resume() -> void:
	await _enter()
	var access := _surface.interiors
	assert_true(access.doors.size() >= 200)
	var player := _surface.local_player()
	var exposure := _surface.get_node("Respiracion") as Exposure
	assert_true(exposure.danger(Vector2(325, 295)) == Vector2.ZERO)
	assert_true(exposure.danger(Vector2(1295, 985)).y > 0)
	for key: String in Interiors.CURATED:
		assert_true(access.areas.has(key))
		await _door(key)
		assert_true(player.position.y < -90 and player.is_on_floor(), "entrada " + key)
		for id: String in Interiors.CURATED[key]:
			assert_true(ItemState.load_data(id) != null)
		await _door("nota_" + key)
		assert_true(_surface.world.value("cartas", key.get_slice("-", 0), false))
		await _door("pista_" + key)
		if key == "BLQ-07":
			var cabinet := Interiors.Lockers.storey(access.doors[key].data)
			assert_true(cabinet != 0)
			access._extend(key, cabinet)
			var count_before := GameState.pack(0).entries.size()
			await _door("taquilla_" + key)
			assert_eq(GameState.pack(0).entries.size(), count_before + 1)
			await _door("taquilla_" + key)
			assert_eq(GameState.pack(0).entries.size(), count_before + 1)
			var bag := GameState.pack(0)
			for tool in ["cuerda", "mascara", "filtro", "pastillas_antirradiacion"]:
				assert_true(bag.auto_place(ItemState.create(tool)))
			GameState.set_pack(0, bag)
			exposure._act(KEY_M)
			assert_true(Exposure.state(0).on)
			Exposure.state(0).dose = 85.0
			exposure._act(KEY_G)
			assert_eq(Exposure.state(0).dose, 35.0)
			assert_eq(Exposure.locate(GameState.pack(0), "pastillas_antirradiacion"), -1)
			await _door("balcon_BLQ-07")
			assert_true(player.position.y > -10 and player.is_on_floor(), "balcón")
			assert_eq(Exposure.locate(GameState.pack(0), "cuerda"), -1)
			await _door("ventana_BLQ-07")
			assert_true(player.position.y < -100 and player.is_on_floor(), "ventana")
			assert_eq(access.inside[player.peer_id], key)
			var saved := player.position
			GameState.flags["reanudar"] = {
				"pos": [saved.x, saved.y, saved.z],
				"room": key,
				"yaw": player.rotation.y,
				"pitch": player.head_pitch,
				"condition": player.condition.save_state(),
				"armed": true
			}
			assert_eq(SaveSystem.save_game(), OK)
			var count := _surface.items.items().size()
			_surface.free()
			GameState.reset_for_new_game("")
			assert_eq(SaveSystem.load_game(), OK)
			Sortie.arriving = Sortie.UP
			await _enter()
			player = _surface.local_player()
			access = _surface.interiors
			assert_true(_surface.world.value("taquillas", key, false))
			assert_eq(_surface.items.items().size(), count, "el botín no se duplica")
			assert_true(player.position.distance_to(saved) < .4)
			assert_true(_surface.has_opened())
			assert_eq(access.inside[player.peer_id], key)
			assert_eq(Archive.stage(), 1)
		await _door("salir_" + key)
		assert_true(player.position.y > -20, "salida " + key)
	var gate := "BLQ-07"
	var hidden := [ItemState.create(&"pan").to_dict(), ItemState.create(&"gasa").to_dict()]
	_surface.world.set_value("escondites", gate, hidden)
	var crew: Dictionary = GameState.ecology.actors.relevo
	crew.mode = "registro"
	Ecology.relocate(crew, CityPlan.to_plan(access.doors[gate].pos))
	access._raids()
	access._raids()
	assert_eq(_surface.world.value("escondites", gate).size(), 1)
	assert_eq(Archive.stage(), 8)
	assert_true(Archive.recover("casa"))
	assert_false(Archive.recover("casa"))
	await _door("via_paso_plaza_1_0")
	assert_true(player.is_on_floor() and player.position.y < -160)
	await _door("salir_via_paso_plaza_1_1")
	assert_true(player.position.x > 525)
	await _door("via_paso_mercado_0")
	GameState.minute = 21 * 60
	var districts := _surface.get_node("Distritos") as Districts
	var report := {}
	assert_true(districts._passage("mercado", _surface.players(), report))
	assert_true(report.has("mercado_tunel"))
	var at: Vector3 = report.mercado_tunel[0]
	_surface.stimuli.make_noise(at + Vector3.BACK * 4, 16, &"paso")
	assert_eq(districts._voice.mercado, "grava0")
	_surface.stimuli.make_noise(at + Vector3.BACK * 4, 26, &"tos")
	assert_eq(districts._voice.mercado, "tos")
	assert_true(districts._passage("mercado", _surface.players(), report))
	assert_true(report.mercado_tunel[0].z > at.z)
	await _door("salir_via_paso_mercado_1")
	assert_false(districts._passage("mercado", _surface.players(), report))
	await _door("via_colector_centro_0")
	assert_true(districts._passage("barranco", _surface.players(), report))
	var center: Vector3 = access.rooms["via_colector_centro_0"].position
	var space := player.get_world_3d().direct_space_state
	center.z = report.barranco_tunel[0].z
	var channel := center + Vector3(-.7, .04, 0)
	var walkway := center + Vector3(1.27, .04, 0)
	assert_eq(Ground.material_of(space, Ground.below(space, channel, .42)), &"agua")
	assert_eq(Ground.material_of(space, Ground.below(space, walkway, .42)), &"hormigon")
	_surface.stimuli.make_noise(channel, 26, &"paso")
	assert_eq(districts._voice.barranco, "charco0")
	_surface.stimuli.make_noise(walkway, 26, &"paso")
	assert_eq(districts._voice.barranco, "grava0")
	await _door("salir_via_colector_centro_1")
	var patrol := ScoutPlan.new()
	districts._plans.relevo = patrol
	for distance in [80.0, 2.0]:
		districts._positions.relevo = player.position + Vector3.RIGHT * distance
		districts._routes.relevo = player.position
		districts._cool.alarma_relevo = districts._now() + 120
		districts._run_traps(_surface.players(), report)
		assert_false(districts._routes.has("relevo"))
		assert_eq(patrol.evidence.size(), 0 if distance > 55 else 1)
	var clue := patrol.decide(districts._now(), 0, 0)
	assert_true(patrol.justified(clue))
	assert_eq(clue.kind, "señuelo")
	assert_eq(clue.where, CityPlan.to_plan(player.position))


func _walk_to(point: Vector2, height: float) -> void:
	var p := _surface.local_player()
	var base: Vector3 = _surface.interiors.rooms["BLQ-07"].position
	p.rotation.y = 0
	for j in 300:
		var delta := p.position - base
		var diff := point - Vector2(delta.x, delta.z)
		if diff.length() < .17:
			break
		p.scripted_input = diff.normalized()
		await get_tree().physics_frame
	p.scripted_input = Vector2.ZERO
	await _wait(12)
	var actual := p.position - base
	var target := Vector3(point.x, height, point.y)
	assert_true(actual.distance_to(target) < .32, "meta %s, real %s" % [target, actual])
	assert_true(p.is_on_floor())


func test_escalera_de_mineros_a_pie() -> void:
	await _enter()
	await _door("BLQ-07")
	await _walk_to(Vector2(5, 4.6), 0)
	await _walk_to(Vector2(5, -4), Interiors.STOREY)
	await _walk_to(Vector2(3.42, -4), Interiors.STOREY)
	await _walk_to(Vector2(3.42, 4.5), Interiors.STOREY)
	await _walk_to(Vector2(5, 4.5), Interiors.STOREY)
	await _walk_to(Vector2(5, -4), Interiors.STOREY * 2)
	await _walk_to(Vector2(5, 4.55), Interiors.STOREY)
	await _walk_to(Vector2(3.42, 4.5), Interiors.STOREY)
	await _walk_to(Vector2(3.42, -4), Interiors.STOREY)
	await _walk_to(Vector2(5, -4), Interiors.STOREY)
	await _walk_to(Vector2(5, 4.55), 0)
	await _walk_to(Vector2(0, 4.65), 0)
	_surface.interiors.use_door("salir_BLQ-07")
	await _wait(30)
	assert_true(_surface.local_player().position.y > -20)

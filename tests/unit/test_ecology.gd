extends "res://tests/test_case.gd"


func test_a_month_without_a_player() -> void:
	var sim := Ecology.new()
	sim.advance(1, 0)
	sim.advance(15, 421)
	var copy := Ecology.new()
	copy.restore(JSON.parse_string(JSON.stringify(sim.save())))
	sim.advance(31, 0)
	copy.advance(31, 0)
	assert_eq(sim.tick, 43200)
	assert_eq(sim.actors.size(), 22)
	assert_true(sim.encounters > 0)
	assert_eq(sim.encounters, copy.encounters)
	assert_eq(sim.totals, copy.totals)
	assert_eq(sim.history.fallen.keys(), copy.history.fallen.keys())
	assert_true(sim.journal.size() <= Ecology.LIMIT)
	assert_true(sim.traces.size() <= Ecology.LIMIT)
	for key: String in sim.actors:
		var actor: Dictionary = sim.actors[key]
		assert_true(actor.hunger <= 100 and actor.fatigue <= 100)
		assert_true(Ecology.point(actor).distance_to(Ecology.point(copy.actors[key])) < .1)
		assert_true(Rect2(0, 0, 1600, 1200).has_point(Ecology.point(actor)))


func test_no_tactics_without_an_observation() -> void:
	var plan := ScoutPlan.new()
	plan.observe("omnisciente", Vector2.ONE, 0)
	assert_true(plan.decide(0, 0, 0).is_empty())
	for cause: String in ScoutPlan.VALID:
		plan.observe(cause, Vector2.ONE, 10)
		var result := plan.decide(10, 0, 0)
		assert_true(result.why > 0 and result.observed <= result.time)
	assert_true(plan.decide(40, 0, 0).is_empty())
	plan.observe("huellas", Vector2.ONE, 92)
	assert_eq(plan.decide(93, 0, 0).mode, "emboscada")
	assert_eq(plan.decide(93, 0, 1).mode, "retirada")


func test_every_order_uses_only_perceived_evidence() -> void:
	for cause: String in ScoutPlan.VALID:
		var brain := ScoutPlan.new()
		brain.observe(cause, Vector2(2, 3), 10)
		for fatigue in [0, 99]:
			for fear in [0.0, .94]:
				var task := brain.decide(11, fatigue, fear)
				assert_true(brain.justified(task))
				var pair := ScoutPlan.split(task, Vector2.ZERO, false)
				var relay := ScoutPlan.split(task, Vector2.ZERO, true)
				assert_true(pair[0] != pair[1])
				assert_eq(pair[1], relay[0])
				assert_eq(pair[0], relay[1])
				task.where += Vector2.ONE
				assert_false(brain.justified(task))
		assert_true(brain.decide(36, 0, 0).is_empty())


func test_no_se_puede_reescribir_la_orden_del_vigia() -> void:
	var plan := ScoutPlan.new()
	plan.observe("ruido", Vector2.ONE, 5)
	var order := plan.decide(6, 0, 0)
	for change in [{"time": 7.0}, {"mode": "rodear"}, {"why": 2}, {"observed": 4.0}]:
		var forged := order.merged(change, true)
		assert_false(plan.justified(forged))
		assert_true(plan.tactics(forged, Vector2.ZERO, true, false, true).is_empty())
	assert_true(plan.justified(order))
	assert_eq(plan.contact("vigia", 2, Vector2.ZERO, 10, 1, true, 1.6), "avisar")
	assert_true(plan.tactics(plan.history.back(), Vector2.ZERO, true, false, true).is_empty())


func test_paid_reforms_and_shared_notes() -> void:
	GameState.reset_for_new_game("Leonor")
	var level: DepotLevel = load(Sortie.DEPOT_SCENE).instantiate()
	add_child(level)
	for i in 6:
		await get_tree().physics_frame
	var book := level.get_node("Reformas") as Improvements
	var balance := GameState.rubles
	book._buy(0)
	book._buy(0)
	assert_eq(GameState.rubles, balance - Improvements.CATALOG[0][2])
	assert_true(Improvements.owns(0))
	book._buy(10)
	assert_false(Improvements.owns(10))
	for page in 5:
		book.pin(page)
	assert_eq(GameState.flags.hilo.size(), 4)
	assert_eq(GameState.flags.hilo[0].number, 1)
	book.pin(0, true)
	assert_eq(GameState.flags.hilo[0].number, 2)
	level.free()
	GameState.reset_for_new_game("")


func test_every_district_has_supplies_and_models() -> void:
	var distinct := {}
	for zone: String in Interiors.DISTRICT_LOOT:
		for id: String in Interiors.DISTRICT_LOOT[zone]:
			var data := ItemState.load_data(id)
			assert_eq(String(data.id), id)
			assert_true(ResourceLoader.exists("res://assets/models/" + data.model + ".glb"))
			assert_true(data.base_value > 0 and data.weight > 0)
			distinct[id] = true
	assert_eq(distinct.size(), 24)


func test_a_pack_can_find_and_consume_carrion_only_once() -> void:
	var sim := Ecology.new()
	sim.reset()
	var pack: Dictionary = sim.actors.volga
	pack.hunger = 65
	sim.record("Restos de caza", Ecology.point(pack), "carroña")
	assert_true(sim._scavenge(pack))
	assert_eq(pack.hunger, 0)
	assert_false(sim._scavenge(pack))
	assert_eq(sim.traces[0].kind, "restos")


func test_patrol_covers_a_known_door_and_lays_bait_on_return() -> void:
	var plan := ScoutPlan.new()
	var spot := Vector2(84, 72)
	plan.observe("huellas", spot, 0)
	plan.observe("puerta", spot + Vector2(3, 1), 89)
	plan.observe("huellas", spot, 90)
	var task := plan.decide(91, 20, 0)
	var order := plan.tactics(task, spot - Vector2.ONE, false, false, true)
	assert_eq(order.size(), 5)
	assert_eq(order[0].pos, spot + Vector2(3, 1))
	assert_eq(order[1].verb, "tender")
	assert_eq(order[2].verb, "cebar")
	assert_eq(order[-1].verb, "cubrir")
	for step: Dictionary in order:
		assert_eq(step.why, 3)
		assert_eq(step.exit, 2)
	var relay := plan.tactics(task, spot - Vector2.ONE, true, true, false)
	assert_eq(relay.size(), 2)
	assert_eq(relay[0].verb, "cubrir")
	task.where = Vector2.ZERO
	assert_true(plan.tactics(task, spot, true, true, true).is_empty())


func test_tenant_follows_the_riser_before_the_ceiling() -> void:
	var aim := Vector3(-4.1, 3.25, -4.78)
	var pos := Vector3(2.67, -3.25, 3.86)
	var step := Interiors.shaft_step(pos, aim, 2)
	assert_eq(step, pos + Vector3.UP * 2)
	for i in 10:
		var next := Interiors.shaft_step(step, aim, 2.95)
		assert_true(next.distance_to(step) <= 2.951)
		step = next
	assert_eq(step, aim)


func test_el_grafo_enlaza_las_calles_en_ambos_sentidos() -> void:
	var sim := Ecology.new()
	sim.reset()
	var nav := CityNav.from_plan(CityPlan.load_default(), Rect2i(0, 0, 1600, 1200))
	var count := 0
	for key: String in sim.roads:
		var edges: Array = sim.roads[key]
		assert_eq(edges.size(), Ecology.ROUTES[key].size() - 1)
		for i in edges.size():
			var path: Array = edges[i]
			count += 1
			if i:
				assert_eq(path[0], edges[i - 1][-1])
			for j in range(1, path.size()):
				var p := Vector2(path[j - 1][0], path[j - 1][1])
				var q := Vector2(path[j][0], path[j][1])
				assert_true(nav.is_walkable(p) and nav.is_walkable(q), key)
				assert_true(nav.line_free(p, q), "%s %s %s" % [key, p, q])
	assert_eq(count, 75)


func test_el_relevo_no_avanza_dos_veces_y_recuerda_al_vigia() -> void:
	var sim := Ecology.new()
	sim.reset()
	var key := "relevo"
	sim.tick = 480
	var actor: Dictionary = sim.actors[key]
	var here := Ecology.point(actor).move_toward(sim.waypoint(key, actor), 3)
	sim.enter(key)
	sim.update_local(key, here, here + Vector2(2, -1))
	sim.advance(1, 481)
	assert_eq(Ecology.point(actor), here)
	var plan := ScoutPlan.new()
	plan.observe("ruido", Vector2(24, 15), 962)
	actor.clues = plan.remember(963)
	sim.leave(key)
	var again := Ecology.new()
	again.restore(JSON.parse_string(JSON.stringify(sim.save())))
	var copy: Dictionary = again.actors[key]
	assert_true(Ecology.point(copy).distance_to(here) < .01)
	assert_eq(Vector2(copy.buddy[0], copy.buddy[1]), Vector2(2, -1))
	var mind := ScoutPlan.new()
	mind.recall(copy.clues, 965)
	assert_eq(mind.decide(965, 0, 0).where, Vector2(24, 15))
	assert_true(mind.decide(986, 0, 0).is_empty())
	again.advance(1, 482)
	assert_true(absf(Ecology.point(copy).distance_to(here) - 2.35) < .01)


func test_aviso_personal_y_contacto_visual_antes_del_dano() -> void:
	var plan := ScoutPlan.new()
	var pos := Vector2(13, 45)
	for id in ["patrulla", "vigia"]:
		assert_eq(plan.contact(id, 1, pos, 20, 1, false, 1.85), "")
		assert_eq(plan.contact(id, 1, pos, 20, 3, true, 1.85), "")
		assert_eq(plan.contact(id, 1, pos, 20, 1, true, 1.85), "avisar")
		assert_eq(plan.contact(id, 1, pos, 20.5, 1, true, 1.85), "")
		assert_eq(plan.contact(id, 2, pos, 21, 1, true, 1.85), "avisar")
		assert_eq(plan.contact(id, 1, pos, 21, 1, false, 1.85), "")
		assert_eq(plan.contact(id, 1, pos, 21.1, 1, true, 1.85), "avisar")
		assert_eq(plan.contact(id, 1, pos + Vector2.RIGHT, 22.2, 1, true, 1.85), "atacar")
		assert_eq(plan.contact(id, 2, pos, 24, 1, true, 1.85), "avisar")
	for decision: Dictionary in plan.history:
		assert_true(plan.justified(decision))
		assert_eq(decision.time, decision.observed)
		assert_eq(decision.kind, "vista")
		decision.observed -= 1
		assert_false(plan.justified(decision))


func test_cada_orden_de_la_pareja_tiene_pruebas() -> void:
	var actions: Dictionary = {}
	var at := Vector2(11, 13)
	for source: String in ScoutPlan.VALID:
		for mode in ["busca", "retirada", "repetido"]:
			for door in [false, true]:
				var plan := ScoutPlan.new()
				if mode == "repetido":
					plan.observe("huellas", at, 0)
					plan.observe("huellas", at, 59)
				if door:
					plan.observe("puerta", at + Vector2(10, 0), 120)
				plan.observe(source, at, 122)
				for delay in [0, 4, 25]:
					var task := plan.decide(122 + delay, 0, 1 if mode == "retirada" else 0)
					for relay in [false, true]:
						for armed in [false, true]:
							for bait in [false, true]:
								var orders := plan.tactics(task, Vector2.ZERO, relay, armed, bait)
								if delay == 25:
									assert_true(orders.is_empty())
									continue
								assert_true(plan.justified(task))
								for order: Dictionary in orders:
									actions[order.verb] = true
									assert_eq(order.why, task.why)
									if order.exit:
										var exit_record: Dictionary = plan.evidence[order.exit - 1]
										assert_eq(exit_record.kind, "puerta")
										assert_true(task.time - exit_record.time < 24)
									if order.verb == "cebar":
										assert_true(bait and not armed)
	for verb in [
		"acercarse", "tender", "cebar", "buscar", "cubrir", "retroceder", "flanquear", "esperar"
	]:
		assert_true(actions.has(verb), verb)


func test_ambientes_segun_plano() -> void:
	var layouts: Dictionary = {}
	var records: Dictionary = {}
	for building: Dictionary in CityPlan.load_default().data.edificios:
		if (
			int(building.pisos) < 1
			or float(building.superficie) < 95
			or int(building.dano) >= 4
			or str(building.interior) in ["ninguno", "no", "menor"]
		):
			continue
		var region: String = building.id.get_slice("-", 0)
		records[region] = true
		assert_true(Interiors.RECORDS.has(region))
		for i in int(building.pisos):
			layouts[Interiors.layout(building, i)] = true
	assert_eq(layouts.size(), 5)
	assert_eq(records.size(), 9)
	for record: Array in Interiors.RECORDS.values():
		for index in [1, 2]:
			assert_true(ResourceLoader.exists("res://assets/models/" + record[index] + ".glb"))

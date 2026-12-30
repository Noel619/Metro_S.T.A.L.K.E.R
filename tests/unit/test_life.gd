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


func test_conversations_and_letters() -> void:
	var talk = metro.conversations
	var voices = talk.Voices
	var cash := GameState.rubles
	assert_eq(voices.PEOPLE.size(), 38)
	assert_eq(talk.respond("Olga", "link"), "")
	for id: String in voices.CLIENTS:
		assert_true(CustomerData.by_id(id) != null, id)
	for n: String in metro.crowd.actors.keys() + voices.CLIENTS.values():
		var bio: Array = voices.PEOPLE[n]
		assert_eq(talk.respond(n, "start"), bio[1])
		assert_eq(talk.respond(n, "0"), bio[3])
		assert_eq(talk.respond(n, "1"), bio[5])
	for listener: String in voices.LINKS:
		assert_eq(talk.respond(listener, "link"), voices.LINKS[listener][3])
	for author: String in voices.MAIL:
		assert_eq(talk.respond(author, "offer"), voices.MAIL[author][1])
		assert_eq(talk._stage(author), 0)
		talk.respond(author, "accept")
		assert_eq(talk.respond(author, "finish"), "")
	assert_eq(talk.respond("Ania", "start"), voices.MAIL.Ania[1])
	assert_eq(talk._stage("Ania"), 1)
	var save := depot.world.save_state()
	depot.world.load_state({})
	assert_eq(talk._stage("Ania"), 0)
	depot.world.load_state(save)
	GameState.day += 1
	for author: String in voices.MAIL:
		var recipient: String = voices.MAIL[author][0]
		assert_eq(talk.respond(author, "start"), voices.PEOPLE[author][6])
		assert_eq(talk._mail(recipient), author)
		assert_eq(talk.respond(recipient, "deliver"), voices.MAIL[author][3])
		talk.respond(author, "finish")
		assert_eq(talk._stage(author), 3)
		assert_eq(talk.respond(author, "finish"), "")
	assert_eq(GameState.rubles, cash + talk.TIP * voices.MAIL.size())


func test_arrivals_and_stopping() -> void:
	var folk = metro.crowd
	var talk = metro.conversations
	for t in [424, 443, 465, 553, 574]:
		GameState.minute = t
		folk.update_people(1.)
		assert_eq(folk.actors.Ania.visible, t in [443, 465, 553])
		assert_false(folk.actors.Olga.visible)
		if t == 465:
			assert_eq(folk.jobs.Ania, "drink")
	GameState.minute = 443
	folk.update_people(1.)
	var a: Node3D = folk.actors.Ania
	talk._request.rpc_id(1, "Ania", "start")
	assert_eq(depot.world.state_of("charla_Ania"), {})
	player.position = a.position + Vector3(0, .03, 1.6)
	assert_eq(talk.nearest(player), "Ania")
	var old := a.position
	talk._request.rpc_id(1, "Ania", "start")
	assert_false(depot.world.state_of("charla_Ania").is_empty())
	GameState.minute += 3.
	folk.update_people(1.)
	assert_almost(a.position.distance_to(old), 0., .01)
	talk._request.rpc_id(1, "Ania", "bye")
	GameState.minute += 1.
	folk.update_people(1.)
	assert_true(a.position.distance_to(old) > 1.)
	GameState.minute = 660
	folk.update_people(1.)
	assert_true(folk.actors.Olga.visible)
	assert_false(a.visible)


func test_footpaths() -> void:
	var shifts = metro.crowd.shifts
	var paths: Dictionary = {}
	for d in [1, 2, 3]:
		shifts.plan(d, d == 2, d > 1, d == 3)
		for duty: Array in shifts.schedules:
			for j in range(1, duty.size()):
				var a: String = duty[j - 1][1]
				var b: String = duty[j][1]
				paths[a + " / " + b] = shifts.path(a, b)
	for stop in ["fondo", "barra"]:
		paths[stop] = shifts.path("puerta", stop)
	for stop in ["té", "botica", "correo1", "correo2", "filtros1", "filtros2", "pilas", "hierro"]:
		paths[stop] = shifts.path("llegada", stop)
	var sp := player.get_world_3d().direct_space_state
	var shape := PhysicsShapeQueryParameters3D.new()
	shape.shape = SphereShape3D.new()
	shape.shape.radius = .175
	shape.collision_mask = 1
	for key: String in paths:
		var line: PackedVector2Array = paths[key]
		var t := 0.
		while true:
			var pt: Array = shifts.sample(line, t, 1.)
			if pt.is_empty():
				break
			var v := Vector3(pt[0], 1.02, pt[1])
			shape.transform = Transform3D(Basis(), v)
			var hits := sp.intersect_shape(shape, 1)
			if not hits.is_empty():
				assert_true(false, str(key, " en ", v, " / ", hits[0].collider.name))
				break
			t += .18


func test_counter_talk() -> void:
	var talk = metro.conversations
	player.position = Station.STALL_VENDOR + Vector3(0, .05, 2.)
	assert_eq(talk.nearest(player), "Zina")
	depot.counter.start_visit([&"chatarrero", "comprar"])
	var visitor := depot.counter.customer
	visitor.position = Station.WINDOW_SPOT
	visitor.walk([])
	depot.counter._on_arrived()
	player.position = Station.WINDOW_SPOT + Vector3(0, .05, 2.)
	assert_eq(talk.nearest(player), "Gleb")
	talk._request.rpc_id(1, "Gleb", "start")
	var seconds := depot.counter._timer
	depot.counter._process(.5)
	assert_eq(depot.counter._timer, seconds)
	talk._request.rpc_id(1, "Gleb", "bye")
	depot.counter._process(.5)
	assert_true(depot.counter._timer < seconds)


func test_los_guardias_transmiten_las_noticias_de_la_superficie() -> void:
	var sim := GameState.ecology
	sim.rumor("Matvéi volvió con vendas.")
	for guard: String in ["Sasha", "Lev"]:
		assert_eq(metro.conversations.respond(guard, "outside"), "Matvéi volvió con vendas.")
	assert_eq(metro.conversations.respond("Dina", "outside"), "")


func test_zoya_vuelve_herida_y_deja_medicinas_solo_una_vez() -> void:
	var sim := GameState.ecology
	sim.reset()
	GameState.minute = 626
	sim.advance(1, 626)
	metro._sync_courier()
	metro.crowd.update_people(1.)
	var who: PlayerAvatar = metro.crowd.actors.Zoya
	assert_true(who.visible)
	assert_eq(metro.crowd.jobs.Zoya, "sick")
	assert_true(metro.conversations.respond("Zoya", "trip").contains("perros"))
	assert_true(who.get_skeleton().find_bone("Hips") >= 0)
	var cash := GameState.rubles
	var stock := sim.medicine
	assert_true(stock > 0)
	metro.visit(player, "cura")
	assert_eq(sim.medicine, stock)
	Exposure.state(player.slot).dose = 18.
	assert_true(metro.visit(player, "cura").contains("Zoya"))
	assert_eq(GameState.rubles, cash)
	sim.restore(JSON.parse_string(JSON.stringify(sim.save())))
	metro._sync_courier()
	assert_eq(sim.medicine, stock - 1)
	assert_eq(int(metro.value("dosis")), stock - 1)
	GameState.minute = 680
	sim.advance(1, 680)
	metro._sync_courier()
	metro.crowd.update_people()
	assert_false(who.visible)
	assert_eq(metro.conversations.respond("Zoya", "trip"), "")
	GameState.day = 3
	GameState.minute = 1001
	sim.advance(3, 1001)
	metro._sync_courier()
	metro.crowd.update_people(1.)
	assert_true(who.visible)
	assert_eq(metro.crowd.jobs.Zoya, "drink_standing")
	assert_true(metro.conversations.respond("Zoya", "trip") != "")


func test_correo_entrega_y_conserva_recuerdos_tras_la_carga() -> void:
	var sim := GameState.ecology
	sim.reset()
	GameState.minute = 722
	sim.advance(1, 722)
	metro._sync_courier()
	metro.crowd.update_people(1.)
	for traveler in ["Matvéi", "Yegor"]:
		assert_true(metro.crowd.actors[traveler].visible)
		assert_true(metro.conversations.respond(traveler, "trip").contains("vendas"))
	var stock := int(sim.history.stores.vendas)
	assert_true(stock > 0)
	sim.restore(JSON.parse_string(JSON.stringify(sim.save())))
	metro._sync_courier()
	assert_eq(int(sim.history.stores.vendas), stock)
	var cash := GameState.rubles
	player.condition.blood = .7
	assert_true(metro.visit(player, "cura").contains("Zoya"))
	sim.medicine = 0
	player.condition.blood = .7
	assert_true(metro.visit(player, "cura").contains("Ferroviarios"))
	assert_eq(int(sim.history.stores.vendas), stock - 1)
	assert_eq(GameState.rubles, cash)
	GameState.minute = 756
	sim.advance(1, 756)
	metro._sync_courier()
	metro.crowd.update_people(1.)
	assert_false(metro.crowd.actors.Yegor.visible)
	assert_eq(metro.conversations.respond("Yegor", "trip"), "")


func test_las_entregas_cambian_el_precio_y_se_gastan_una_vez() -> void:
	var sim := GameState.ecology
	sim.reset()
	sim.actors.hollin.cargo = 1
	sim._return_home(sim.actors.hollin)
	metro._sync_courier()
	assert_eq(metro._filter_price(), 25)
	var cash := GameState.rubles
	metro.visit(player, "filtro")
	metro.visit(player, "filtro")
	assert_eq(GameState.rubles, cash - 25)
	assert_eq(metro._filter_price(), 40)
	assert_eq(sim.history.stores.filtros, 0)
	for i in 10:
		await get_tree().physics_frame


func test_una_venda_real_viaja_con_el_correo_y_le_salva() -> void:
	var sim := GameState.ecology
	sim.reset()
	GameState.minute = 722
	sim.advance(1, 722)
	metro._sync_courier()
	metro.crowd.update_people(1.)
	var talk = metro.conversations
	var item := depot.items.give(player, &"vendas")
	await get_tree().create_timer(WorldItems.GIVE_DELAY + .05).timeout
	assert_true(player.held_item() == item)
	assert_false(sim.history.offer(sim, "Zoya"))
	assert_true(talk._options("Matvéi").any(func(choice): return choice[0] == "bandage"))
	player.position = metro.crowd.actors["Matvéi"].position + Vector3(0, .03, 1.1)
	talk._request.rpc_id(1, "Matvéi", "bandage")
	assert_true(player.held_item() == null)
	assert_false(sim.history.offer(sim, "Matvéi"))
	sim.restore(JSON.parse_string(JSON.stringify(sim.save())))
	var mail: Dictionary = sim.actors.correo
	assert_true(mail.members[0].bandage)
	assert_false(mail.members[1].has("bandage"))
	sim.conflict.reset()
	mail.mode = "ronda"
	mail.members[0].hurt = 2
	sim.conflict._begin(sim, "ceniza", "correo")
	sim.conflict.hit(sim, "ceniza", 0, "correo", 0)
	assert_eq(mail.members.size(), 2)
	assert_eq(mail.members[0].hurt, 2)
	assert_false(mail.members[0].has("bandage"))
	assert_eq(sim.totals["vendas usadas"], 1)
	sim._return_home(mail)
	mail.mode = "descanso"
	mail.until = sim.tick + 90
	metro._sync_courier()
	assert_true(talk.respond("Matvéi", "trip").contains("venda que me diste"))
	assert_false(talk.respond("Yegor", "trip").contains("venda que me diste"))
	await get_tree().physics_frame

extends "res://tests/test_case.gd"

const Fire = preload("res://scripts/world/fire_control.gd")
const Teams = preload("res://scripts/world/companies.gd")


func test_la_recarga_se_guarda_y_no_repone_reserva() -> void:
	var sim := Ecology.new()
	sim.reset()
	var p: Dictionary = sim.actors.peaje.members[1]
	for t in [3, 4, 5]:
		assert_true(Teams.shoot(p, t))
		assert_false(Teams.shoot(p, t))
	assert_eq(p.ammo, 3)
	sim.restore(JSON.parse_string(JSON.stringify(sim.save())))
	p = sim.actors.peaje.members[1]
	assert_false(Teams.shoot(p, 6))
	for t in [7, 8, 9]:
		assert_true(Teams.shoot(p, t))
	assert_false(Teams.shoot(p, 22))
	assert_eq(int(p.ammo), 0)
	assert_eq(int(sim.actors.peaje.members[0].ammo), 6)


func test_el_blanco_depende_del_riesgo_y_la_distancia() -> void:
	var near := {"id": "persona", "range": 7., "armed": false}
	var rival := {"id": "banda", "range": 9., "armed": true}
	for options: Array in [[near, rival], [rival, near]]:
		assert_eq(Fire.choose(options, ""), rival)
	near.range = 3.
	assert_eq(Fire.choose([near, rival], "banda"), rival)
	assert_eq(Fire.choose([near, rival], ""), near)
	assert_true(Fire.choose([], "persona").is_empty())
	assert_true(Fire.blocks(Vector3.UP, Vector3(0, 1, 8), Vector3(0, 0, 4), 1.7))
	assert_false(Fire.blocks(Vector3.UP, Vector3(0, 1, 8), Vector3(2, 0, 4), 1.7))


func _hit() -> Ecology:
	var sim := Ecology.new()
	sim.reset()
	sim.tick = 600
	for a: Dictionary in sim.actors.values():
		a.truce = 750
	for unit: Dictionary in [sim.actors.peaje, sim.actors.ceniza]:
		unit.truce = 0
		unit.mode = "ronda"
		Ecology.relocate(unit, Vector2(350, 310))
	sim.conflict.advance(sim)
	sim.conflict.hit(sim, "peaje", 1, "ceniza", 1)
	return sim


func test_un_vigia_puede_herir_a_otro_y_recibir_auxilio() -> void:
	var sim := _hit()
	assert_true(sim.report().contains("Vadim hirió a Gleb"))
	assert_eq(sim.actors.ceniza.members[0].hurt, 0)
	assert_eq(sim.actors.ceniza.members[1].hurt, 1)
	sim.advance(1, 603)
	assert_true(sim.actors.ceniza.has("aid"))
	sim.restore(JSON.parse_string(JSON.stringify(sim.save())))
	sim.advance(1, 606)
	assert_eq(int(sim.actors.ceniza.members[1].hurt), 0)
	assert_eq(int(sim.actors.ceniza.medic), 0)
	assert_eq(sim.totals["curas de pareja"], 1)
	assert_true(sim.journal.any(func(line): return "Fedot vendó a Gleb" in line))


func test_si_no_llega_el_companero_no_hay_cura() -> void:
	var sim := _hit()
	sim.enter("ceniza")
	sim.advance(1, 612)
	assert_eq(sim.actors.ceniza.members[1].hurt, 1)
	assert_eq(sim.actors.ceniza.medic, 1)
	assert_false(sim.actors.ceniza.has("aid"))


func test_la_resolucion_remota_cede_el_disparo_a_la_escena() -> void:
	var sim := Ecology.new()
	sim.reset()
	sim.local_fire = true
	sim.tick = 600
	for key in ["ceniza", "peaje"]:
		sim.enter(key)
		sim.actors[key].mode = "ronda"
		Ecology.relocate(sim.actors[key], Vector2(350, 310))
	sim.conflict.advance(sim)
	assert_true(sim.conflict.rivals.has("ceniza"))
	sim.advance(1, 605)
	for key in ["ceniza", "peaje"]:
		for p: Dictionary in sim.actors[key].members:
			assert_eq(int(p.ammo), 6)
	sim.leave("ceniza")
	sim.advance(1, 607)
	assert_true(sim.actors.ceniza.members.any(func(p): return p.ammo < 6))


func test_animacion_de_recarga_manipula_el_cargador_y_vuelve_al_agarre() -> void:
	var district := Districts.new()
	var body := district._model("saqueadores", "peaje_vigia")
	add_child(body)
	var rifle = body.get_child(0).get_node("Fusil")
	var pos: Vector3 = rifle.magazine.position
	rifle.reloading = true
	rifle._process(.9)
	rifle.pose._process_modification()
	assert_true(pos.distance_to(rifle.magazine.position) > .15)
	assert_true(rifle.global_transform.is_finite())
	rifle._process(1.)
	assert_almost(pos.distance_to(rifle.magazine.position), 0.)
	rifle.reloading = false
	rifle._process(.2)
	assert_almost(pos.distance_to(rifle.magazine.position), 0.)
	body.free()
	district.free()


func test_se_pierde_el_aviso_tras_el_muro_y_la_bala_se_puede_vendar() -> void:
	GameState.reset_for_new_game("Prueba")
	GameState.minute = 600.
	var level: SurfaceLevel = load(Sortie.SURFACE_SCENE).instantiate()
	add_child(level)
	for i in 6:
		await get_tree().physics_frame
	GameState.clock_running = false
	var d := level.get_node("Distritos") as Districts
	d.set_physics_process(false)
	var player := level.local_player()
	player.set_physics_process(false)
	var sim := GameState.ecology
	sim.conflict.reset()
	var a: Dictionary = sim.actors.ceniza
	a.erase("aid")
	a.erase("withdraw")
	a.mode = "ronda"
	var p: Dictionary = a.members[1]
	p.ammo = 6
	p.hurt = 0
	p.erase("reload")
	p.erase("next_shot")
	d._positions.clear()
	d._partner.clear()
	var here := Vector3(356, 42, -340)
	d._positions.ceniza = here + Vector3.LEFT * 3
	d._partner.ceniza = here
	var id := "ceniza_vigia"
	player.position = here + Vector3.FORWARD * 5.
	d._turn(id, here, player.position)
	var control := Fire.new()
	var players: Array[Player] = [player]
	assert_eq(control.decide(d, "ceniza", 1, here, players).mode, "apuntar")
	assert_eq(p.ammo, 6)
	var wall := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(4., 4., .25)
	shape.shape = box
	wall.add_child(shape)
	wall.position = here + Vector3.FORWARD * 2. + Vector3.UP
	level.add_child(wall)
	await get_tree().physics_frame
	d._seconds += 3.
	d._turn(id, here, player.position)
	assert_true(control.decide(d, "ceniza", 1, here, players).is_empty())
	assert_eq(p.ammo, 6)
	wall.free()
	await get_tree().physics_frame
	d._turn(id, here, player.position)
	control.decide(d, "ceniza", 1, here, players)
	assert_eq(p.ammo, 6)
	d._seconds += 2.5
	d._turn(id, here, player.position)
	control.decide(d, "ceniza", 1, here, players)
	assert_eq(p.ammo, 5)
	assert_eq(control.flight.size(), 1)
	assert_false(player.condition.bleeding)
	control.advance(d, .006)
	assert_false(player.condition.bleeding)
	control.advance(d, .012)
	assert_eq(control.flight.size(), 0)
	assert_true(player.condition.bleeding)
	assert_almost(player.condition.blood, 1. - Wounds.SHOT_LOSS)
	level.wounds.bandage(player)
	assert_false(player.condition.bleeding)
	level.free()
	GameState.reset_for_new_game("")

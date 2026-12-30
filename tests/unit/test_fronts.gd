extends "res://tests/test_case.gd"

const Teams = preload("res://scripts/world/companies.gd")
const Remains = preload("res://scripts/world/remains.gd")


func _street(keys: Array) -> Ecology:
	var sim := Ecology.new()
	sim.reset()
	sim.tick = 600
	for id: String in sim.actors:
		var unit: Dictionary = sim.actors[id]
		unit.truce = 0 if id in keys else 1400
		unit.mode = "ronda"
		if id in keys:
			sim.relocate(unit, Vector2(330 + keys.find(id) * 5, 318))
	return sim


func test_tres_bandas_conservan_sus_frentes_al_guardar_y_retirarse() -> void:
	var sim := _street(["relevo", "ceniza", "peaje"])
	sim.conflict.advance(sim)
	assert_eq(sim.conflict.fights.size(), 3)
	assert_eq(sim.conflict.enemies("relevo").size(), 2)
	var copy := Ecology.new()
	copy.restore(JSON.parse_string(JSON.stringify(sim.save())))
	assert_eq(copy.conflict.links, sim.conflict.links)
	for world: Ecology in [sim, copy]:
		world.conflict.hit(world, "ceniza", 0, "relevo", 0)
		assert_eq(world.conflict.enemies("relevo"), [])
		assert_eq(world.conflict.enemies("ceniza"), ["peaje"])
		assert_eq(world.conflict.enemies("peaje"), ["ceniza"])
		assert_eq(world.actors.ceniza.mode, "apuntar")
		assert_true(world.actors.relevo.has("aid"))
		world.advance(1, 619)
		assert_true(world.conflict.orders.is_empty())
		assert_true(world.conflict.links.is_empty())
	assert_eq(sim.totals, copy.totals)
	assert_eq(sim.journal, copy.journal)


func test_refuerzos_ven_un_solo_frente_y_no_duplican_balazos() -> void:
	var sim := _street(["relevo", "ceniza", "peaje"])
	for key: String in ["relevo", "ceniza", "peaje"]:
		sim.enter(key)
	sim.local_fire = true
	sim.visibility = func(a, b): return a != "relevo" and b != "relevo"
	sim.conflict.advance(sim)
	assert_eq(sim.conflict.fights.size(), 1)
	sim.visibility = func(a, b): return Teams.pair(a, b) != "peaje/relevo"
	sim.advance(1, 601)
	assert_eq(sim.conflict.enemies("ceniza").size(), 2)
	assert_eq(sim.conflict.enemies("relevo"), ["ceniza"])
	sim.visibility = func(_a, _b): return true
	sim.advance(1, 602)
	assert_eq(sim.conflict.fights.size(), 3)
	sim.local_fire = false
	sim.advance(1, 603)
	assert_true(sim.totals.disparos > 0)
	for key: String in ["relevo", "ceniza", "peaje"]:
		var people: Array = sim.actors[key].members
		assert_true(people[0].ammo + people[1].ammo >= 11)


func test_baja_permanente_relevo_y_un_solo_saqueo() -> void:
	var sim := _street(["ceniza", "peaje"])
	var loser: Dictionary = sim.actors.ceniza
	loser.members[0].hurt = 2
	loser.cargo = 1
	sim.conflict.advance(sim)
	sim.conflict.hit(sim, "peaje", 0, "ceniza", 0)
	assert_eq(loser.members.size(), 1)
	assert_eq(loser.members[0].name, "Gleb")
	assert_eq(loser.members[0].loss, "Fedot")
	assert_false(loser.has("aid"))
	assert_eq(sim.history.fallen.Fedot.cargo, 1)
	assert_eq(sim.actors.peaje.cargo, 0)
	var at := Ecology.point(sim.history.fallen.Fedot)
	Ecology.relocate(sim.actors.peaje, at)
	sim.actors.peaje.members[1].ammo = 2
	sim.enter("peaje")
	sim.loot_visible = func(_key, _at): return false
	sim.advance(1, 610)
	assert_false(sim.history.fallen.Fedot.has("since"))
	sim.loot_visible = func(_key, _at): return true
	sim.advance(1, 612)
	assert_eq(sim.actors.peaje.mode, "saqueo")
	assert_eq(sim.actors.peaje.cargo, 0)
	sim.restore(JSON.parse_string(JSON.stringify(sim.save())))
	sim.advance(1, 613)
	assert_eq(sim.totals.saqueos, 1)
	assert_eq(int(sim.actors.peaje.cargo), 1)
	assert_eq(int(sim.actors.peaje.members[1].ammo), 6)
	assert_eq(int(sim.history.fallen.Fedot.ammo), 2)
	assert_false(sim.history.scavenge(sim, "peaje", sim.actors.peaje))
	sim.advance(5, 640)
	assert_true(sim.history.fallen.has("Fedot"))
	assert_false(sim.actors.ceniza.members.any(func(p): return p.name == "Fedot"))


func test_el_tirador_regresa_al_cuerpo_que_vio_caer_a_distancia() -> void:
	var sim := _street(["ceniza", "niebla"])
	var shooter: Dictionary = sim.actors.ceniza
	var victim: Dictionary = sim.actors.niebla
	victim.members[0].hurt = 2
	Ecology.relocate(victim, Ecology.point(shooter) + Vector2(28, 0))
	sim.conflict.advance(sim)
	sim.conflict.hit(sim, "ceniza", 0, "niebla", 0)
	assert_eq(victim.mode, "extinta")
	assert_false(sim.history.scavenge(sim, "peaje", sim.actors.peaje))
	sim.advance(1, 609)
	assert_eq(shooter.mode, "recoger")
	assert_false(sim.totals.has("saqueos"))
	sim.advance(1, 625)
	assert_eq(sim.totals.get("saqueos", 0), 1)


func test_sin_supervivientes_se_detiene_la_ruta() -> void:
	var sim := _street(["ceniza", "niebla"])
	sim.actors.niebla.members[0].hurt = 2
	sim.conflict.advance(sim)
	sim.conflict.hit(sim, "ceniza", 0, "niebla", 0)
	var pos := Ecology.point(sim.actors.niebla)
	sim.restore(JSON.parse_string(JSON.stringify(sim.save())))
	sim.advance(5, 430)
	assert_eq(sim.actors.niebla.mode, "extinta")
	assert_eq(sim.actors.niebla.members, [])
	assert_eq(sim.actors.niebla.delivered, 0.)
	assert_eq(Ecology.point(sim.actors.niebla), pos)
	assert_false(sim.conflict.rivals.has("niebla"))
	assert_false(sim.actors.niebla.has("visit"))


func test_la_tregua_caduca_y_la_deuda_se_recuerda() -> void:
	var sim := _street(["peaje", "ceniza"])
	var a: Dictionary = sim.actors.peaje
	var b: Dictionary = sim.actors.ceniza
	for tick in [600, 700, 800]:
		sim.tick = tick
		sim.history.wound(sim, a, b, "Arkadi", b.members[0])
	assert_true(sim.history.grudge(b, a, 801) > 0)
	assert_eq(sim.history.grudge(b, a, 4000), 0.)
	assert_eq(sim.history.relation(a, b, 900), "neutral")
	sim.restore(JSON.parse_string(JSON.stringify(sim.save())))
	sim.tick = 900
	sim.conflict.advance(sim)
	assert_true(sim.conflict.fights.is_empty())
	sim.tick = 1281
	sim.conflict.advance(sim)
	assert_eq(sim.conflict.fights.size(), 1)


func test_un_puesto_crece_cambia_de_manos_y_se_abandona() -> void:
	var sim := _street([])
	var spot := Vector2(330, 305)
	for i in 4:
		sim.claim(sim.actors.peaje, spot)
	assert_eq(sim.claims["la plaza"].level, 3)
	sim.claim(sim.actors.ceniza, spot)
	assert_eq(sim.claims["la plaza"].level, 1)
	for a: Dictionary in sim.actors.values():
		a.until = 1100
	sim.advance(1, 1080)
	assert_false(sim.claims.has("la plaza"))
	for key in ["puesto/PLZ-01/Puente/3", "cuerpo/peaje/Arkadi/0", "cuerpo/correo/Yegor/1"]:
		var model := Remains.make("puesto" if key.begins_with("puesto") else "caído", key)
		add_child(model)
		assert_true(model.get_child_count() > 0)
		model.free()


func test_las_tablas_paran_balas_y_dejan_paso_por_el_centro() -> void:
	var walls := {}
	var code := "puesto/PLZ-01/Cuervos/2"
	var out := {code: [Vector3.ZERO, "puesto", "", false, Vector2.DOWN]}
	var root := Node3D.new()
	add_child(root)
	Remains.sync_cover(root, out, walls)
	await get_tree().physics_frame
	var space := root.get_world_3d().direct_space_state
	for x: float in [-1.65, 0., 1.65]:
		var ray := PhysicsRayQueryParameters3D.create(
			Vector3(x, 1.29, 2.), Vector3(x, 1.29, -1.), 1
		)
		assert_eq(space.intersect_ray(ray).is_empty(), x != -1.65)
	Remains.sync_cover(root, {}, walls)
	await get_tree().physics_frame
	await get_tree().physics_frame
	assert_eq(root.get_child_count(), 0)
	root.free()


func test_carabina_mas_corta_con_retroceso_propio() -> void:
	var d := Districts.new()
	var model := d._model("saqueadores", "tiza_vigia")
	add_child(model)
	var weapon = model.get_child(0).get_node("Fusil")
	assert_true(weapon.carbine)
	assert_almost(weapon.flash.position.z, .517)
	weapon.fire()
	assert_almost(weapon.kick, .78)
	weapon.aiming = true
	weapon._process(.5)
	weapon.pose._process_modification()
	assert_true(weapon.global_transform.is_finite())
	model.free()
	d.free()

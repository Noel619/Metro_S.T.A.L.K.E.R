extends "res://tests/test_case.gd"

const Teams = preload("res://scripts/world/companies.gd")


func _street(keys: Array) -> Ecology:
	var sim := Ecology.new()
	sim.reset()
	sim.tick = 630
	for id: String in sim.actors:
		var a: Dictionary = sim.actors[id]
		a.truce = 0 if keys.has(id) else 800
		a.mode = "ronda"
		if keys.has(id):
			Ecology.relocate(a, Vector2(331 + keys.find(id) * 6, 314))
	return sim


func test_facciones_y_patrullas_con_identidad() -> void:
	var sim := _street([])
	var people := {}
	for k: String in Teams.ROSTER:
		var a: Dictionary = sim.actors[k]
		for p: Dictionary in a.members:
			assert_false(people.has(p.name))
			people[p.name] = true
		for other: String in Teams.COLORS:
			assert_eq(Teams.relation(a.faction, other), Teams.relation(other, a.faction))
	assert_eq(people.size(), 21)
	assert_eq(Teams.relation("Cuervos", "Cuervos"), "propia")
	assert_eq(Teams.relation("Cuervos", "Puente"), "hostil")


func test_las_parejas_aliadas_curan_y_no_disparan() -> void:
	var sim := _street(["correo", "relevo"])
	sim.actors.correo.members[1].hurt = 2
	sim.conflict.advance(sim)
	assert_eq(sim.actors.correo.members[1].hurt, 1)
	assert_eq(sim.actors.relevo.medic, 0)
	assert_eq(sim.encounters, 0)
	assert_true(sim.actors.correo.members[1].memory.size() == 1)
	assert_true(sim.report().contains("Yegor"))


func test_los_neutrales_y_la_propia_banda_no_abren_fuego() -> void:
	for pair: Array in [["planta", "relevo"], ["savia", "correo"]]:
		var sim := _street(pair)
		sim.conflict.advance(sim)
		assert_eq(sim.encounters, 0)


func test_disputa_continua_al_cargar_y_gasta_municion() -> void:
	var sim := _street(["peaje", "ceniza"])
	sim.conflict.advance(sim)
	assert_eq(sim.conflict.rivals.get("peaje"), "ceniza")
	var copy := Ecology.new()
	copy.restore(JSON.parse_string(JSON.stringify(sim.save())))
	assert_eq(copy.conflict.orders, sim.conflict.orders)
	for world: Ecology in [sim, copy]:
		world.advance(1, 645)
		assert_true(world.conflict.orders.is_empty())
		assert_true(world.totals.get("disparos", 0) > 0)
		var spent := 0
		for actor: Dictionary in [world.actors.peaje, world.actors.ceniza]:
			for person: Dictionary in actor.members:
				spent += 6 - int(person.ammo)
		assert_true(world.totals.get("disparos de vigía", 0) > 0)
		assert_eq(spent, world.totals.disparos)
		assert_true(world.traces.any(func(t): return t.kind == "casquillos"))
	assert_eq(sim.totals, copy.totals)
	assert_eq(sim.journal, copy.journal)


func test_un_muro_corta_la_linea_de_tiro_y_evita_el_dano() -> void:
	var sim := _street(["peaje", "ceniza"])
	sim.enter("peaje")
	sim.enter("ceniza")
	sim.visibility = func(_a, _b): return false
	sim.conflict.advance(sim)
	assert_eq(sim.encounters, 0)
	sim.visibility = func(_a, _b): return true
	sim.conflict.advance(sim)
	assert_eq(sim.encounters, 1)
	sim.visibility = func(_a, _b): return false
	sim.advance(1, 631)
	assert_false(sim.totals.has("disparos"))
	assert_true(sim.conflict.rivals.is_empty())


func test_jauria_prefiere_al_solitario_y_este_aprende() -> void:
	var sim := _street(["volga", "correo", "savia"])
	sim.actors.volga.hunger = 80
	sim.conflict.advance(sim)
	assert_eq(sim.conflict.rivals.get("volga"), "savia")
	sim.advance(1, 638)
	assert_true(sim.actors.savia.members[0].hurt > 0)
	assert_true(sim.actors.savia.warned)
	assert_true(sim.report().contains("Zoya"))
	var other := _street(["volga", "savia"])
	other.actors.volga.hunger = 50
	other.actors.savia.warned = true
	other.conflict.advance(other)
	other.advance(1, 631)
	assert_eq(other.actors.savia.reserve, 1)
	assert_eq(other.actors.savia.members[0].hurt, 0)
	assert_eq(other.actors.volga.mode, "comiendo")


func test_una_zona_se_agota_y_cambia_de_manos() -> void:
	var sim := _street([])
	var place := Vector2(325, 295)
	sim._collect(sim.actors.ceniza, place)
	sim._collect(sim.actors.peaje, place)
	sim._collect(sim.actors.correo, place)
	assert_eq(sim.actors.correo.cargo, 0)
	assert_eq(sim.totals.agotados, 1)
	assert_eq(sim.claims["la plaza"].owner, "Puente")
	assert_eq(sim.totals.relevos, 1)
	sim.tick += 901
	sim._collect(sim.actors.correo, place)
	assert_eq(sim.actors.correo.cargo, 1)
	sim._return_home(sim.actors.correo)
	assert_eq(sim.actors.correo.delivered, 1)


func test_migracion_de_una_partida_anterior() -> void:
	var old := _street([]).save()
	old.erase("conflict")
	old.actors.erase("savia")
	old.actors.relevo.erase("members")
	old.actors.relevo.food = 3
	var sim := Ecology.new()
	sim.restore(old)
	assert_eq(sim.actors.relevo.food, 3)
	assert_eq(sim.actors.relevo.members.size(), 2)
	assert_eq(sim.actors.savia.members[0].name, "Zoya")


func test_el_fusil_sube_al_hombro_y_retrocede() -> void:
	var district := Districts.new()
	var model := district._model("saqueadores", "peaje")
	add_child(model)
	var gun = model.get_child(0).get_node("Fusil")
	gun.pose._process_modification()
	var low: float = gun.global_position.y
	gun.aiming = true
	gun._process(.4)
	gun.pose._process_modification()
	assert_true(gun.global_position.y > low + .14)
	assert_almost(gun.global_basis.z.y, 0., .05)
	gun.fire()
	gun._process(.02)
	assert_true(gun.flash.light_energy > 0)
	gun._process(.4)
	assert_almost(gun.kick, 0.)
	model.free()
	district.free()

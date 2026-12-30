extends "res://tests/test_case.gd"


func test_el_ladrido_no_renueva_la_vista_ni_sigue_a_otro_viajero() -> void:
	var search := preload("res://scripts/ai/pack_search.gd").new()
	var first := Percept.create(Percept.SIGHT, Vector3.ZERO, 1., &"presa", 0.)
	first.subject = 3
	search.observe(first)
	search.clock = .2
	var last := Percept.create(Percept.SIGHT, Vector3.RIGHT, 1., &"presa", .2)
	last.subject = 3
	search.observe(last)
	assert_almost(search.velocity_of(last).x, 5.)
	var other := Percept.create(Percept.SIGHT, Vector3.LEFT, 1., &"presa", .2)
	other.subject = 4
	search.observe(other)
	assert_eq(search.velocity_of(other), Vector3.ZERO)
	assert_true(search.intercept(last, 1, Vector3.FORWARD, 16.).x > last.position.x)
	search.clock = 1.5
	var told := Percept.create(Percept.TOLD, last.position, .75, &"presa", 1.5)
	told.source = last
	search.observe(told)
	assert_false(search.contact(told))
	assert_eq(search.velocity_of(told), Vector3.ZERO)
	search.begin(told, Vector3.FORWARD)
	assert_true(search.sector(1, 8.).distance_to(search.sector(2, 8.)) > 13.)
	assert_true(search.sector(0, 8.).x > 4.)


func test_una_pared_interrumpe_el_mordisco() -> void:
	var pack := Pack.new()
	var dog := Dog.new()
	var player := Player.new()
	var arena := Node3D.new()
	add_child(arena)
	dog.setup("pardo", 0, 1.)
	player.setup(1, "chico", 0)
	player.surface_rules = true
	arena.add_child(dog)
	arena.add_child(player)
	dog.set_physics_process(false)
	player.set_physics_process(false)
	player.position = Vector3.RIGHT * 1.3
	await get_tree().physics_frame
	assert_true(pack._clear_bite(dog, player))
	var wall := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(.1, 2., 3.)
	shape.shape = box
	wall.add_child(shape)
	wall.position = Vector3(.65, 1., 0.)
	arena.add_child(wall)
	await get_tree().physics_frame
	await get_tree().physics_frame
	assert_false(pack._clear_bite(dog, player))
	arena.free()
	pack.free()


func test_la_bandada_oye_el_golpe_pero_no_el_paso_ni_su_propia_alarma() -> void:
	var birds := preload("res://scripts/world/cornejas.gd").new()
	birds._clock = 7.
	birds._active[1] = {"at": Vector3.ZERO, "since": 0.}
	var noise := NoiseEvent.new()
	noise.position = Vector3.RIGHT * 8.
	noise.kind = &"paso"
	noise.radius = 3.
	birds._hear(noise)
	assert_true(birds._scared.is_empty())
	noise.kind = &"cornejas"
	noise.radius = 22.
	birds._hear(noise)
	assert_true(birds._scared.is_empty())
	noise.kind = &"chapa"
	birds._hear(noise)
	assert_true(birds._scared.has(1))
	birds.free()


func test_el_graznido_no_se_convierte_en_presa() -> void:
	var pack := Pack.new()
	var sight := Percept.create(Percept.SIGHT, Vector3.LEFT, .7, &"presa", .0)
	sight.subject = 3
	pack._search.observe(sight)
	pack.memory.remember(sight)
	pack._search.clock = 3.
	var alarm := Percept.create(Percept.HEARING, Vector3.RIGHT, .9, &"cornejas", 3.)
	pack._search.observe(alarm)
	pack.memory.remember(alarm)
	assert_eq(pack.memory.facts.size(), 2)
	assert_eq(pack._best_prey(), null)
	assert_eq(pack._best_clue(), alarm)
	assert_eq(alarm.subject, 0)
	pack.free()


func test_el_vigia_debe_girarse_para_ver_a_su_espalda() -> void:
	assert_false(ScoutPlan.can_spot(Vector2.UP, Vector2.DOWN * 6., 32., true, true))
	assert_true(ScoutPlan.can_spot(Vector2.DOWN, Vector2.DOWN * 6., 32., false, false))
	assert_false(ScoutPlan.can_spot(Vector2.UP, Vector2.UP * 10., 6., false, true))
	assert_true(ScoutPlan.can_spot(Vector2.UP, Vector2.UP * 10., 6., true, true))
	assert_false(ScoutPlan.can_spot(Vector2.UP, Vector2.RIGHT * 10., 16., false, false))
	assert_true(ScoutPlan.can_spot(Vector2.UP, Vector2.RIGHT * 10., 16., false, true))


func test_buscan_desde_la_ultima_posicion_y_abandonan_el_sector() -> void:
	var brain := ScoutPlan.new()
	brain.observe("vista", Vector2(10., 8.), 0.)
	brain.observe("vista", Vector2(10., 10.), .5)
	var task := brain.decide(3., 0., 0.)
	assert_eq(task.where, Vector2(10., 10.))
	var early := brain.tactics(task, Vector2.ZERO, false, false, false)
	var later := brain.tactics(brain.decide(10., 0., 0.), Vector2(12., 9.), false, false, false)
	assert_true(early[0].pos.distance_to(later[0].pos) > 5.)
	assert_true(later[0].pos.distance_to(later[1].pos) > 10.)
	assert_true(brain.decide(15., 0., 0.).is_empty())


func test_la_liebre_huye_se_para_y_retoma_su_ruta() -> void:
	var brain := ScoutPlan.new()
	brain.observe("ruido", Vector2.LEFT * 4., 0.)
	assert_true(brain.escape(Vector2.ZERO, 1.).x > 0.)
	assert_eq(brain.escape(Vector2.RIGHT, 3.), Vector2.RIGHT)
	assert_eq(brain.escape(Vector2.RIGHT, 5.), Vector2.INF)
	for rabbit: bool in [true, false]:
		var body := Wildlife.new()
		body.rabbit = rabbit
		add_child(body)
		body.speed = 2.5
		for frame in 11:
			body._process(.02)
		assert_true(absf(body._feet[0].rotation.x) > .01)
		assert_true(body._ears[0].rotation.x > .8)
		body.free()


func test_el_llamador_espera_al_silencio_y_calla_si_huye() -> void:
	var level := Districts.new()
	level._seconds = 35.
	level._listen_first("mercado")
	level._seconds += 1.3
	assert_false(level._will_call("mercado", false))
	level._listen_first("mercado")
	level._seconds += 1.4
	assert_false(level._will_call("mercado", false))
	level._seconds += 2.
	assert_false(level._will_call("mercado", true))
	assert_true(level._will_call("mercado", false))
	level._seconds += .8
	assert_false(level._will_call("mercado", false))
	level.free()


func test_el_graznido_real_llega_a_la_manada_y_solo_se_oye_una_vez() -> void:
	var scene := Patio.new()
	add_child(scene)
	var dog := Dog.new()
	dog.setup("vieja", 0, 1.)
	scene.jauria.add_child(dog)
	scene.jauria.dogs.append(dog)
	dog.global_position = Vector3.RIGHT * 4.
	dog.perception.hearing_factor = 1.
	var pack := Pack.new()
	scene.add_child(pack)
	pack.set_dogs(scene.jauria.dogs)
	var birds := scene.cornejas
	birds._settle(PackedVector3Array([Vector3.ZERO, Vector3.LEFT]), Vector3.FORWARD)
	birds._clock = 7.
	birds._tick = 1.
	assert_true(birds._predator_near(Vector3.ZERO))
	# La chapa queda fuera del oído del perro. Solo oye a la bandada.
	scene.stimuli.make_noise(Vector3.LEFT * 9., 12., &"chapa", 0, false)
	birds._physics_process(.01)
	birds._physics_process(.01)
	assert_true(birds._active.is_empty())
	assert_eq(scene.stimuli.recent.size(), 2)
	assert_eq(scene.stimuli.recent.back().kind, &"cornejas")
	assert_eq(pack._best_prey(), null)
	pack._decide()
	assert_eq(pack.mode, Pack.Mode.INVESTIGAR)
	if pack.target() != null:
		assert_eq(pack.target().kind, &"cornejas")
		assert_eq(pack.target().subject, 0)
	scene.free()


class Patio:
	extends SurfaceLevel

	func _ready() -> void:
		stimuli = Stimuli.new()
		add_child(stimuli)
		jauria = SurfacePack.new()
		add_child(jauria)
		add_child(cornejas)
		set_process(false)

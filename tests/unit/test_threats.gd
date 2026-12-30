extends "res://tests/test_case.gd"
const Guide := preload("res://scripts/ui/field_guide.gd")


func test_las_siete_fichas_muestran_los_modelos_de_partida() -> void:
	var guide := Guide.new()
	add_child(guide)
	var seen: Dictionary = {}
	for i in 7:
		guide.select(i)
		var rig := guide._actor.find_child("Skeleton3D", true, false) as Skeleton3D
		assert_true(rig != null)
		var mesh := rig.find_child("detalle_*", true, false) as MeshInstance3D
		assert_true(mesh != null and mesh.skin != null)
		seen[mesh.name] = true
		guide._pause()
		assert_false(guide._actor.can_process())
		guide._pause()
		assert_true(guide._actor.can_process())
		guide._act()
		assert_true(guide._active)
		await get_tree().process_frame
		guide._act()
		assert_false(guide._active)
		guide._zoom = .32
		guide._frame()
		assert_true(guide._room.camera.transform.is_finite())
		await get_tree().process_frame
	assert_eq(seen.size(), 7)
	guide.select(-1)
	assert_eq(guide._index, 6)
	guide.select(7)
	assert_eq(guide._index, 0)
	guide.free()


func test_ciclo_del_llamador_y_respuesta_a_la_imitacion() -> void:
	var animal := Caller.new()
	add_child(animal)
	animal.moving = true
	animal.imitate()
	var rig := animal._rig
	var largest := 0.
	var raised := 0.
	for i in 120:
		animal._process(1. / 60)
		largest = maxf(largest, rig.get_bone_pose_scale(rig.find_bone("Voice")).x)
		var wrist := rig.get_bone_global_pose(rig.find_bone("ArmLFoot")).origin
		raised = maxf(raised, wrist.y)
		assert_true(wrist.is_finite() and wrist.y > .09)
	assert_true(largest > 1.19)
	assert_true(raised > .26)
	assert_true(rig.get_bone_pose_scale(rig.find_bone("Voice")).x < 1.07)
	animal.free()


func test_el_inquilino_solo_permanece_en_exposicion() -> void:
	var tenant := Tenant.new()
	add_child(tenant)
	assert_true(tenant._rig.position.y < -2)
	tenant._process(1.45)
	assert_almost(tenant._rig.position.y, 0.)
	tenant._process(3.2)
	assert_true(tenant.is_queued_for_deletion())
	var specimen := Tenant.new()
	specimen.exhibition = true
	add_child(specimen)
	specimen._process(8)
	assert_false(specimen.is_queued_for_deletion())
	specimen.free()


func test_apoyo_del_llamador_y_embestida() -> void:
	var animal := Caller.new()
	add_child(animal)
	animal.moving = true
	animal._step = 1.
	var rig := animal._rig
	var foot := rig.find_bone("ArmRFoot")
	animal._process(0)
	var start := rig.get_bone_global_pose(foot).origin
	for j in 14:
		animal._process(1. / 60)
		var new_pose := rig.get_bone_global_pose(foot).origin
		var travel := Vector3.FORWARD * (j + 1) * animal.speed / 60.
		assert_true((new_pose + travel).distance_to(start) < .002)
	animal.moving = false
	animal.lunge()
	animal._process(.6)
	assert_true(rig.get_bone_pose_position(0).z > .07)
	animal._process(.4)
	assert_true(rig.get_bone_pose_position(0).z < -.2)
	animal.free()


func test_el_inquilino_conserva_un_apoyo_durante_el_golpe() -> void:
	var tenant := Tenant.new()
	add_child(tenant)
	var rig := tenant._rig
	var hand := rig.find_bone("WristR")
	var target := rig.get_bone_global_rest(hand).origin
	var reach := 0.
	for i in 225:
		tenant._process(1. / 60)
		if i > 38:
			var contact := rig.position + rig.get_bone_global_pose(hand).origin
			assert_true(contact.distance_to(target) < .002)
		reach = maxf(reach, -rig.get_bone_global_pose(rig.find_bone("WristL")).origin.z)
	assert_true(reach > 1.94)
	tenant.free()


func test_las_acciones_de_la_guia_se_pueden_interrumpir() -> void:
	var guide := Guide.new()
	add_child(guide)
	for i in 7:
		guide.select(i)
		for j in Guide.ACTIONS[i].size():
			guide._cycle(1)
			guide._process(.1)
			assert_true(guide._active)
			await get_tree().process_frame
			if i in [2, 3, 4]:
				var anim := (
					guide._actor.find_child("AnimationPlayer", true, false) as AnimationPlayer
				)
				assert_eq(
					anim.assigned_animation,
					StringName(guide._motion.text.to_lower().replace("ñ", "n"))
				)
			guide._act()
			assert_false(guide._active)
	guide.free()


func test_las_patrullas_interrumpen_el_gesto_para_correr() -> void:
	for guard in [false, true]:
		var actor := PlayerAvatar.patrol(guard)
		add_child(actor)
		actor.signal_patrol()
		actor._process(.15)
		assert_eq(actor._player.current_animation, &"avistar" if guard else &"transmitir")
		if guard:
			assert_true(actor.get_skeleton().find_bone("Optica") >= 0)
		actor.speed = 3.3
		actor._process(.05)
		assert_eq(actor._player.current_animation, &"correr")
		actor.speed = 1.8
		actor._process(.05)
		assert_eq(actor._player.current_animation, &"caminar")
		actor.free()


func test_un_tramo_de_patrulla_mantiene_su_velocidad() -> void:
	var district := Districts.new()
	var model := district._model("saqueadores", "turno")
	add_child(model)
	var actor := model.get_child(0) as PlayerAvatar
	district._models["turno"] = model
	district._targets["turno"] = [Vector3.FORWARD * .825, "saqueadores", "investigar"]
	district._remaining = Districts.RATE
	for frame in 15:
		district._process(1. / 60.)
		assert_almost(actor.speed, 3.3, .001)
	assert_almost(model.position.z, -.825)
	district._process(.016)
	assert_true(actor.speed > 3.)
	district._process(.065)
	assert_eq(actor.speed, 0.)
	model.free()
	district.free()


func test_el_mordisco_sobrevive_al_cambio_de_orden() -> void:
	var dog := Dog.new()
	dog.setup("negro", 0, 1.)
	add_child(dog)
	dog.stop(&"morder")
	dog._animate(.35)
	dog.go_to(Vector3.FORWARD * 8, Dog.Gait.TROT)
	dog.move_speed = 2.9
	dog._animate(.1)
	assert_eq(dog._played, &"morder")
	dog._animate(.1)
	dog._animate(.1)
	assert_eq(dog._played, &"trote")
	dog.free()

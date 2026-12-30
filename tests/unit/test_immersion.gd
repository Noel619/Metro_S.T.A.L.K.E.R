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


func test_sign_and_logbook_follow_same_schedule() -> void:
	var talk = metro.conversations
	assert_eq(metro.board.size(), 5)
	var first: String = metro.board[0].text
	for d in 3:
		GameState.day += 1
		metro._refresh()
		talk._journal(0)
		assert_true(FrontDesk.inspecting)
		var entries: Array = talk._book.leaves[0].rows
		assert_eq(entries.size(), 5)
		for i in 5:
			assert_true(metro.board[i].text.begins_with(entries[i][0]))
			assert_true(metro.board[i].text.contains(entries[i][1]))
		if d == 0:
			assert_true(metro.board[0].text != first)
	for person in talk.Voices.PEOPLE:
		talk.respond(person, "0")
	for author in talk.Voices.MAIL:
		assert_eq(talk.respond(author, "accept"), talk.Voices.THANKS[author])
	talk._journal(1)
	assert_eq(talk._book.leaves[0].rows.size(), talk.Voices.MAIL.size())
	talk._journal(2)
	assert_eq(talk._book.leaves[1].rows.size(), 38)
	talk._close()
	assert_false(FrontDesk.inspecting)
	assert_true(talk._book == null)


func test_wrist_only_while_consulted() -> void:
	var optics := player.optics
	var camera := get_viewport().get_camera_3d()
	player.surface_rules = true
	optics.set_air(true, 47., 1., 106.)
	optics._raised = 1.
	optics._update_watch(camera)
	assert_eq(optics._filter.text, "F 01:46")
	assert_eq(optics._dose.text, "D 047")
	var normal := optics._dose.modulate
	optics.set_air(true, 66., 2., 3.)
	assert_eq(optics._filter.text, "F 00:03")
	assert_true(optics._dose.modulate != normal)
	assert_eq(optics.ambient_risk, 2.)
	optics._raised = 0.
	optics._update_watch(camera)
	assert_false(optics._watch.visible)


func test_help_and_counter_marks_are_optional() -> void:
	assert_false(FieldHelp.is_open())
	depot._help.toggle()
	assert_true(FieldHelp.is_open())
	depot._help.toggle()
	assert_false(FieldHelp.is_open())
	var original := Settings.interaction_cues
	Settings.interaction_cues = true
	metro._aim(true, "cura")
	metro._process(.4)
	assert_true(metro._message.text.contains("15 ₽"))
	metro._process(4.)
	assert_eq(metro._message.text, "")
	metro._aim(true, "camas")
	Settings.interaction_cues = false
	metro._process(.4)
	assert_eq(metro._message.text, "")
	Settings.interaction_cues = original


func test_canvas_drag_rotate_and_cancel() -> void:
	var bag := Backpack.new()
	bag.place(ItemState.create(&"llave_inglesa", 1), Vector2i.ZERO)
	bag.place(ItemState.create(&"lata_conserva", 2), Vector2i(2, 2))
	bag.put_on_belt(ItemState.create(&"brujula", 3), 1)
	GameState.set_pack(player.slot, bag)
	player._open_backpack()
	var view := player._backpack_view
	var cam := get_viewport().get_camera_3d()
	var a := cam.unproject_position(view.to_global(Vector3(-.1125, 0, -.09)))
	var b := cam.unproject_position(view.to_global(Vector3(-.0675, 0, .09)))
	var c := cam.unproject_position(view.to_global(Vector3(-.0225, 0, 0)))
	var d := cam.unproject_position(view.to_global(Vector3(-.0675, 0, -.09)))
	assert_eq(view.cell_under(a), Vector2i.ZERO)
	view._pick(a)
	view._drag(c)
	assert_false(view._fits)
	view._release(c)
	assert_eq(player.pack.contents().entries[0].celda, Vector2i.ZERO)
	view._pick(a)
	view._drag(b)
	GameState.push()
	assert_true(view._dragging)
	view._release(b)
	assert_eq(player.pack.contents().entries[0].celda, Vector2i(1, 4))
	view._pick(b)
	var turn := InputEventMouseButton.new()
	turn.position = d
	turn.button_index = MOUSE_BUTTON_RIGHT
	turn.pressed = true
	view._input(turn)
	view._release(d)
	assert_true(player.pack.contents().entries[0].girado)
	assert_eq(player.pack.contents().index_at(Vector2i(1, 2)), 0)
	view._point_at(cam.unproject_position(view.to_global(Vector3(0, 0, .183))))
	assert_eq(view._hover_belt, 1)
	view._point_at(cam.unproject_position(view.to_global(Vector3(.18, 0, .183))))
	assert_eq(view._hover_belt, -1)
	view._pick(d)
	view._drag(b)
	GameState.set_pack(player.slot, bag)
	assert_false(view._dragging)
	assert_eq(player.pack.contents().belt[1].id, "brujula")
	view.close()
	assert_false(FrontDesk.inspecting)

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


func _loaded() -> Backpack:
	var bag := Backpack.new()
	for id in [&"palanca", &"cizalla", &"mascara", &"cuerda", &"botas"]:
		assert_true(bag.auto_place(ItemState.create(id, bag.entries.size() + 1)))
	return bag


func test_gear_is_secured_outside() -> void:
	var bag := _loaded()
	assert_eq(bag.loose_items(), 0)
	assert_false(bag.auto_place(ItemState.create(&"radio")))
	assert_false(bag.auto_place(ItemState.create(&"mascara_militar")))
	assert_false(bag.auto_place(ItemState.create(&"palanca")))
	assert_false(bag.put_on_belt(ItemState.create(&"palanca"), 1))
	assert_false(bag.fits(ItemState.load_data(&"palanca"), Vector2i.ZERO))
	assert_false(bag.move(0, Vector2i.ZERO, true))
	for i in 30:
		assert_true(bag.auto_place(ItemState.create(&"lata_conserva", i + 10)))
	assert_false(bag.auto_place(ItemState.create(&"trapo")))
	var loaded := Backpack.from_dict(bag.to_dict())
	assert_eq(loaded.entries.size(), 35)
	assert_almost(loaded.weight(), 19.4, .001)
	assert_eq(loaded.loose_items(), 30)
	assert_eq(Exposure.locate(loaded, "mascara"), loaded.mounted(Backpack.Hook.MASK))
	assert_eq(loaded.take(0).data.id, &"palanca")
	assert_eq(loaded.mounted(Backpack.Hook.BAR), -1)


func test_legacy_duplicates_keep_state() -> void:
	var old := {"mochila": []}
	for i in 3:
		var item := ItemState.create(&"palanca" if i < 2 else &"lata_conserva", 41 + i)
		old.mochila.append({"estado": item.to_dict(), "celda": [0, i], "girado": false})
	var bag := Backpack.from_dict(old)
	assert_eq(bag.mounted(Backpack.Hook.BAR), 0)
	assert_eq(bag.index_at(Vector2i.ZERO), -1)
	assert_eq(bag.index_at(Vector2i.DOWN), 1)
	assert_eq(bag.index_at(Vector2i(0, 2)), 2)
	var again := Backpack.from_dict(bag.to_dict())
	assert_eq(again.take(0).uid, 41)
	assert_eq(again.take(0).uid, 42)
	assert_eq(again.take(0).uid, 43)


func test_mounted_pick_and_worn_mask() -> void:
	var bag := _loaded()
	player.surface_rules = true
	GameState.set_pack(player.slot, bag)
	Exposure.state(player.slot).on = true
	var mask := bag.mounted(Backpack.Hook.MASK)
	player._open_backpack()
	var view := player._backpack_view
	assert_false(view._hooks.has(mask))
	player.pack.take(mask)
	assert_true(player.held_item() == null)
	Exposure.state(player.slot).on = false
	GameState.push()
	assert_eq(view._hooks.size(), 5)
	var cam := get_viewport().get_camera_3d()
	for index in view._hooks:
		var point := cam.unproject_position(view._hooks[index].cargo.global_position)
		view._point_at(point)
		assert_eq(view._hover, index, "Selección del anclaje %d" % index)
	player.pack.request_take.rpc_id(1, mask, hash(bag.entries[0]))
	assert_true(player.held_item() == null)
	view._pick(cam.unproject_position(view._hooks[mask].cargo.global_position))
	for i in 15:
		await get_tree().physics_frame
	assert_true(player.held_item() != null)
	if player.held_item():
		assert_eq(player.held_item().state.data.id, &"mascara")
	assert_eq(player.pack.contents().entries.size(), 4)


func test_chore_items_still_count_when_strapped() -> void:
	var bag := Backpack.new()
	var parcel := ItemState.create(&"caja_carton", 88)
	parcel.extra.contenido = ["lata_conserva"]
	bag.auto_place(parcel)
	GameState.set_pack(player.slot, bag)
	assert_true(depot.chores._packed_box())
	bag.take(0)
	parcel.extra.padre = true
	bag.auto_place(parcel)
	GameState.set_pack(player.slot, bag)
	assert_false(depot.chores._packed_box())
	var before := depot.chores._loose_trash()
	bag.take(0)
	bag.auto_place(ItemState.create(&"bolsa_basura", 90))
	GameState.set_pack(player.slot, bag)
	assert_eq(depot.chores._loose_trash(), before + 1)


func test_store_fastens_once_and_a_second_bar_stays_in_hand() -> void:
	var first := depot.items.give(player, &"palanca")
	for i in 18:
		await get_tree().physics_frame
	var uid := first.state.uid
	assert_eq(player.held_item(), first)
	player.pack.store_held()
	for i in 8:
		await get_tree().physics_frame
	assert_true(player.held_item() == null)
	assert_eq(player.pack.last_fastened, uid)
	player._open_backpack()
	assert_eq(player.pack.last_fastened, -1)
	assert_eq(player._backpack_view._hooks.size(), 1)
	player._backpack_view.close()
	var second := depot.items.give(player, &"palanca")
	for i in 18:
		await get_tree().physics_frame
	player.pack.store_held()
	assert_eq(player.held_item(), second)
	assert_eq(player.pack.contents().entries.size(), 1)
	assert_eq(player.pack.contents().entries[0].estado.uid, uid)

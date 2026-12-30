extends "res://tests/test_case.gd"
## Reservas finitas y migración de las partidas anteriores a los interiores.

var _world: DepotWorld
var _items: WorldItems
var _city: City
var _sites: SurfaceSites


func before_each() -> void:
	_world = DepotWorld.new()
	_world.save_key = "superficie"
	add_child(_world)
	_items = WorldItems.new()
	_items.save_key = "objetos_superficie"
	add_child(_items)
	_city = City.new()
	add_child(_city)
	_sites = SurfaceSites.new()
	_sites.setup(_city, _world, _items)
	_building("PLZ-Q2", "quiosco", 0)
	_building("PLZ-01", "correos", 50)
	_building("BLQ-T1", "transformador", 100)


func after_each() -> void:
	_sites.free()
	SaveSystem.clear_parked()


func _building(id: String, kind: String, x: float) -> void:
	var model: Node3D = Node3D.new()
	model.position.x = x
	_city.add_child(model)
	_city.kit_models[id] = model
	var points: Array = []
	for i: int in 10:
		points.append({"tipo": kind, "punto": Vector3(0, 0, i)})
	model.set_meta(&"kit_botin", points)


func test_stock_is_sparse_and_stable() -> void:
	for id: String in _city.kit_models:
		var points: Array = _city.kit_models[id].get_meta(&"kit_botin")
		for n: int in 30:
			var stock: Array = SurfaceSites.stock(id, points, n)
			assert_eq(stock, SurfaceSites.stock(id, points, n))
			assert_true(stock.size() >= 1 and stock.size() <= (3 if id == "BLQ-T1" else 2))
			if id == "PLZ-01":
				assert_eq(stock[0]["objeto"], "paquete_correos")


func test_empty_buildings_stay_empty_after_travel_and_save() -> void:
	_sites.seed_loot()
	var remaining: int = 0
	for item: Carryable in _items.items():
		if item.body().global_position.x < 90.0:
			_items.remove_item(item)
		else:
			remaining += 1
	assert_true(remaining > 0)
	# Lo que va en la mano se quita y se aparca en el mismo fotograma.
	SaveSystem.park_all()
	await get_tree().process_frame
	_items.clear()
	_world.load_state({})
	SaveSystem.restore_parked()
	_sites.seed_loot()
	assert_eq(_items.items().size(), remaining)
	for item: Carryable in _items.items():
		assert_true(item.body().global_position.x > 90.0)
	_items.clear()
	var saved: Dictionary = JSON.parse_string(JSON.stringify(_world.save_state()))
	_world.load_state(saved)
	_sites.seed_loot()
	assert_eq(_items.items().size(), 0, "tampoco al agotar la última zona")
	_building("HOS-C1", "tienda", 150)
	_sites.seed_loot()
	assert_true(_items.items().size() > 0)
	for item: Carryable in _items.items():
		assert_true(item.body().global_position.x > 140.0, "solo el sitio nuevo")


func test_legacy_save_only_adds_new_sites() -> void:
	_world.set_values("botin", {"sembrado": true, "semilla": 1789})
	_sites.seed_loot()
	var count: int = _items.items().size()
	assert_true(count >= 2)
	for item: Carryable in _items.items():
		assert_true(item.body().global_position.x > 40.0, "no repone el quiosco")
	_sites.seed_loot()
	assert_eq(_items.items().size(), count)


func test_a_hundred_apartments_do_not_multiply_the_stock() -> void:
	var points: Array = []
	for i: int in 100:
		points.append({"tipo": "vivienda", "punto": Vector3(i, 0, 0)})
	points.append({"tipo": "camara", "punto": Vector3(0, -3, 0)})
	for n: int in 50:
		var stock: Array = SurfaceSites.stock("PLZ-07", points, n)
		assert_true(stock.size() >= 4 and stock.size() <= 6)
		assert_true(SurfaceSites.LOOT["camara"].has(stock[0]["objeto"]))
		var locations: Dictionary = {}
		for entry: Dictionary in stock:
			locations[entry["punto"]] = true
		assert_eq(locations.size(), stock.size(), "nunca dos objetos en el mismo sitio")

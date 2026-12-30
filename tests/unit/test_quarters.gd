extends "res://tests/test_case.gd"
## La ruta sin pantalla omite los adornos. Se construyen aquí de forma explícita.
const Air := preload("res://scripts/world/quarters/air.gd")
const Frontage := preload("res://scripts/world/quarters/frontage.gd")
const Park := preload("res://scripts/world/quarters/park.gd")
const Traces := preload("res://scripts/world/quarters/traces.gd")
const Yards := preload("res://scripts/world/quarters/yards.gd")


func test_each_address_gets_a_matching_wall_and_an_unblocked_sign() -> void:
	var plan := CityPlan.load_default()
	var cloth := ShaderMaterial.new()
	cloth.shader = preload("res://assets/shaders/tela_barrio.gdshader")
	var seen := {}
	var zones := {}
	for building: Dictionary in plan.data.edificios:
		var id: String = building.id
		if not Frontage.TITLES.has(id):
			continue
		var region := id.get_slice("-", 0)
		assert_true(Traces.SIGNS.has(region) and Air.MOODS.has(region), id)
		assert_true(
			(
				Interiors.CURATED.has(id)
				or (
					int(building.pisos) >= 1
					and float(building.superficie) >= 95
					and int(building.dano) < 4
					and str(building.get("interior", "")) not in ["ninguno", "no", "menor"]
				)
			),
			id
		)
		var post := Node3D.new()
		var builder := Frontage.new(post, id)
		builder.build(building, cloth)
		assert_true(post.has_node("Oficio"), id)
		_check_cloth(builder.fabric, id)
		var room := Node3D.new()
		Traces.new(room, id).build(id)
		assert_true(room.has_node("Oficio"), id)
		for body: CollisionObject3D in post.find_children("*", "CollisionObject3D", true, false):
			assert_eq(body.collision_layer, 0, id)
		post.free()
		room.free()
		seen[id] = true
		zones[int(building.zona)] = true
	assert_eq(seen.size(), Frontage.TITLES.size())
	assert_eq(zones.size(), 8)
	for id: String in Traces.LETTERS:
		assert_true(seen.has(id), id)


func _check_cloth(buffer: MeshBuffer, id: String) -> void:
	var size := buffer.vertices.size()
	assert_eq(buffer.uvs.size(), size, id)
	assert_eq(buffer.normals.size(), size, id)
	for index in buffer.indices:
		if index < 0 or index >= size:
			assert_true(false, id)
			break


func test_yards_follow_the_city_plan() -> void:
	var city := City.new()
	city.plan = CityPlan.load_default()
	city._props = CityProps.new(city.plan)
	var root := Node3D.new()
	Yards.populate(root, city, ShaderMaterial.new())
	assert_eq(root.get_child_count(), city.plan.data.patios.size())
	for group: Node3D in root.get_children():
		assert_true(group.has_node("Oficio"), group.name)
		assert_true(group.position.is_finite(), group.name)
		var yard: Dictionary = city.plan.data.patios[group.get_index()]
		var point := CityPlan.to_plan(group.position)
		assert_true(Geometry2D.is_point_in_polygon(point, CityPlan.ring(yard.forma[0])), group.name)
	root.free()
	city.free()


func test_park_silhouettes_and_clearance() -> void:
	var plan := CityPlan.load_default()
	var builder := CityBuildings.new(plan)
	var count := 0
	for building: Dictionary in plan.data.edificios:
		if building.id not in Park.MODELS:
			continue
		var anchor := Vector2(building.centro[0], building.centro[1])
		var detail := builder.build(building, anchor)
		assert_true(detail.triangle_count() > 120, building.id)
		if building.id == "PHO-01":
			var y := float(building.cota) + 1.65
			var ray := Vector3(12, y, 0)
			for i in range(0, detail.indices.size(), 3):
				var a := detail.vertices[detail.indices[i]]
				var b := detail.vertices[detail.indices[i + 1]]
				var c := detail.vertices[detail.indices[i + 2]]
				assert_true(
					(
						Geometry3D.segment_intersects_triangle(ray, Vector3(-12, y, 0), a, b, c)
						== null
					),
					"Arco obstruido"
				)
		count += 1
	assert_eq(count, 4)


func test_structures_occupy_their_recorded_footprint() -> void:
	var plan := CityPlan.load_default()
	var builder := CityBuildings.new(plan)
	var seen := {}
	for data: Dictionary in plan.data.edificios:
		if not CityBuildings.Architecture.supports(data):
			continue
		var center := Vector2(data.centro[0], data.centro[1])
		var body := builder.build(data, center)
		var surface: MeshBuffer = builder.details[data.id]
		var bounds := AABB(body.vertices[0], Vector3.ZERO)
		for p in body.vertices:
			bounds = bounds.expand(p)
		assert_true(bounds.is_finite(), data.id)
		assert_true(surface.triangle_count() > 80, data.id)
		for point in CityPlan.ring(data.huella[0]):
			var pos := CityPlan.to_world(point - center, data.cota)
			assert_true(bounds.grow(.12).has_point(pos), data.id)
		if data.id == "PLZ-20":
			assert_almost(bounds.end.y, 45., .2, "El reloj domina la cubierta")
		if data.id == "AVM-01":
			assert_true(bounds.end.y > 20., "Bóveda")
		seen[int(data.zona)] = true
	assert_eq(seen.size(), 8)
	assert_eq(builder.details.size(), 87)


func test_loot_models_have_physics() -> void:
	for id in [&"registro", &"acta"]:
		var model := ItemState.load_data(id).model
		var node: Node = load("res://assets/models/" + model + ".glb").instantiate()
		assert_eq(node.find_children("*", "RigidBody3D", true, false).size(), 1, id)
		node.free()

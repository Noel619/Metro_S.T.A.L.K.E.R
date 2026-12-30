extends SceneTree
## Hornea las aristas de la simulación lejana con los mismos obstáculos que
## la percepción local. Se regenera al modificar las rutas o las manzanas.


func _initialize() -> void:
	_bake.call_deferred()


func _bake() -> void:
	var city := CityPlan.load_default()
	var grid := CityNav.from_plan(city, Rect2i(0, 0, 1600, 1200))
	var routes: Dictionary = load("res://scripts/world/ecology.gd").ROUTES
	# Excluye patios cerrados. Para cada punto se toma la calle accesible más próxima.
	var size := grid.region.size
	var seen := PackedByteArray()
	seen.resize(size.x * size.y)
	var waiting := PackedVector2Array([grid.nearest_walkable(Vector2(300, 285))])
	var index := 0
	while index < waiting.size():
		var pos := Vector2i(waiting[index])
		index += 1
		for direction: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
			var next := pos + direction
			var cell := next.x + size.x * next.y
			if not grid.region.has_point(next) or seen[cell] or grid.grid.is_point_solid(next):
				continue
			seen[cell] = 1
			waiting.append(Vector2(next))
	print("Red de calles ", waiting.size())
	for y in size.y:
		for x in size.x:
			if not seen[x + y * size.x]:
				grid.grid.set_point_solid(Vector2i(x, y))
	var result := {}
	for id: String in routes:
		var route: Array = routes[id]
		if route.size() <= 1:
			continue
		var edges := []
		for i in route.size() - 1:
			var a := grid.nearest_walkable(Vector2(route[i][0], route[i][1]), 55)
			var b := grid.nearest_walkable(Vector2(route[i + 1][0], route[i + 1][1]), 55)
			var path := grid.path(a, b)
			if path.is_empty():
				push_error("No hay itinerario %s %d %s %s" % [id, i, a, b])
				quit(1)
				return
			var line := [[a.x, a.y]]
			for point: Vector2 in path:
				line.append([point.x, point.y])
			edges.append(line)
		result[id] = edges
		print(id, " · ", edges.size(), " tramos transitables")
	var file := FileAccess.open("res://data/ciudad/recorridos.json", FileAccess.WRITE)
	file.store_string(JSON.stringify(result, "", true) + "\n")
	file.close()
	quit()

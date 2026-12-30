extends SceneTree
## Barrido del suelo y línea de interacción desde la calle, sin teletransportar
## al jugador ni alterar el guardado. Verifica el alcance real para cada puerta.


func _initialize() -> void:
	run.call_deferred()


func run() -> void:
	var level = load("res://scenes/surface/superficie.tscn").instantiate()
	root.add_child(level)
	current_scene = level
	for i in 8:
		await physics_frame
	var p = level.local_player()
	var arch = level.interiors
	var space = p.get_world_3d().direct_space_state
	for code: String in arch.doors:
		arch._portal(code)
	for i in 4:
		await physics_frame
	var passed = 0
	for id: String in arch.doors:
		var d = arch.doors[id]
		var area = arch.areas[id]
		var end = area.global_position
		var direction = d.face
		var clear = false
		for offset in [0, .55, -.55, 1, -1, 1.4, -1.4]:
			var base = d.pos + direction * 1.45 + direction.cross(Vector3.UP) * offset
			var from = base + Vector3.UP * 1.54
			var floor_hit = space.intersect_ray(
				PhysicsRayQueryParameters3D.create(from, base - Vector3.UP * 2, 1)
			)
			if floor_hit.is_empty() or abs(floor_hit.position.y - base.y) > .95:
				continue
			from = floor_hit.position + Vector3.UP * 1.54
			var to: Vector3 = from + from.direction_to(end) * p.REACH
			var q = PhysicsRayQueryParameters3D.create(from, to, p.MASK_REACH, [p.get_rid()])
			q.collide_with_areas = true
			var hit = space.intersect_ray(q)
			if hit.get("collider") == area:
				clear = true
				break
		if clear:
			passed += 1
		else:
			print("FALLA ", id, " ", d.pos)
	print("ACCESOS ", passed, " / ", arch.doors.size())
	# Montar una planta representativa de cada barrio y cada distribución.
	var variants := {}
	var neighborhoods := {}
	var probes := {}
	var lockers := 0
	var tunnels: Array[String] = []
	var kit := load("res://scripts/world/interiors.gd")
	var cabinets := load("res://scripts/world/lockers.gd")
	for id: String in arch.doors:
		if id.begins_with("via_"):
			if id.ends_with("_0"):
				arch._build(id)
				tunnels.append(id)
			continue
		var info: Dictionary = arch.doors[id].data
		var district := id.get_slice("-", 0)
		var layout: int = kit.layout(info, 0)
		var floor_id: int = cabinets.storey(info)
		if floor_id != 0:
			lockers += 1
		if variants.has(layout) and neighborhoods.has(district):
			continue
		variants[layout] = true
		neighborhoods[district] = true
		arch._build(id)
		probes["nota_" + id] = id
		if floor_id != 0:
			arch._extend(id, floor_id)
			probes["taquilla_" + id] = id
	for i in 3:
		await physics_frame
	var samples := 0
	var failures := 0
	for id: String in tunnels:
		var base: Vector3 = arch.rooms[id].position
		var finish: Vector3 = arch.areas["salir_" + id.trim_suffix("_0") + "_1"].global_position
		# El módulo de salida mide cuatro metros. Su puerta queda a 45 cm del fondo.
		var last_landing := finish.z + 4.0 - .45
		for lane in [-.65, 1.26]:
			var offset := Vector3(lane, .1, 0)
			var start: Vector3 = base + offset
			var end := Vector3(start.x, start.y, finish.z + 1)
			var sight := PhysicsRayQueryParameters3D.create(
				start + Vector3.UP, end + Vector3.UP, Ground.MASK
			)
			if not space.intersect_ray(sight).is_empty():
				print("PASO OBSTRUIDO ", id, " ", lane)
				failures += 1
			for meter in int(start.distance_to(end)):
				var point := start + Vector3.FORWARD * (meter + .5)
				var floor_hit := Ground.below(space, point, .5)
				var wet: bool = (
					lane < 0
					and arch.doors[id].data.tipo == "colector"
					and point.z < base.z - 2
					and point.z > last_landing
				)
				samples += 1
				if (
					floor_hit.is_empty()
					or Ground.material_of(space, floor_hit) != (&"agua" if wet else &"hormigon")
				):
					print("SUELO ", id, " ", point)
					failures += 1
	print("GALERÍAS ", tunnels.size(), " · muestras ", samples, " · fallos ", failures)
	var reached := 0
	for key: String in probes:
		var target: Area3D = arch.areas[key]
		var end := target.global_position
		var from := end + Vector3(0, .45, 1.13)
		var ray := PhysicsRayQueryParameters3D.create(from, end, p.MASK_REACH, [p.get_rid()])
		ray.collide_with_areas = true
		var hit: Dictionary = space.intersect_ray(ray)
		var floor_hit: Dictionary = space.intersect_ray(
			PhysicsRayQueryParameters3D.create(from, from - Vector3.UP * 2.2, 1)
		)
		if hit.get("collider") == target and not floor_hit.is_empty():
			reached += 1
		else:
			print("FALLA lectura ", key)
	print(
		"INTERIORES ",
		reached,
		" / ",
		probes.size(),
		" · barrios ",
		neighborhoods.size(),
		" · tipos ",
		variants.size(),
		" · taquillas previstas ",
		lockers
	)
	var valid := reached == probes.size() and neighborhoods.size() == 9 and variants.size() == 5
	valid = valid and tunnels.size() == 10 and failures == 0
	quit(0 if passed == arch.doors.size() and passed > 200 and valid else 1)

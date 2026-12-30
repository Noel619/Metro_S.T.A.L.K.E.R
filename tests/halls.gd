extends SceneTree
## Comprueba el paso en ambos sentidos, el suelo y la visibilidad hasta el fondo.


func _initialize() -> void:
	run.call_deferred()


func run() -> void:
	var level = load("res://scenes/surface/superficie.tscn").instantiate()
	root.add_child(level)
	current_scene = level
	for i in 6:
		await physics_frame
	var arch = level.interiors
	var halls = load("res://scripts/world/quarters/halls.gd")
	var space: PhysicsDirectSpaceState3D = level.get_world_3d().direct_space_state
	var before: int = level.items.items().size()
	for key: String in halls.WINGS:
		arch._build(key)
	for i in 4:
		await physics_frame
	var failures := 0
	var samples := 0
	var found: Array = level.items.items()
	if found.size() != before + halls.WINGS.size() * 4:
		print("Botín incompleto ", found.size() - before)
		failures += 1
	var capsule := CapsuleShape3D.new()
	capsule.radius = .32
	capsule.height = 1.78
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = capsule
	q.collision_mask = 1
	for id: String in halls.WINGS:
		var room: Node3D = arch.rooms[id]
		var wing: Node3D = room.get_node("Nave")
		var cfg: Array = halls.WINGS[id]
		var depth := float(cfg[1]) - (5.12 if cfg[4] == "theatre" else 1.28)
		for idx in [2, 3]:
			var target: Vector3 = halls.supply(room, id, idx)
			var present := false
			for item in found:
				if item.body().global_position.distance_to(target) < .55:
					present = true
					break
			if not present:
				print("FALTA ", id, " ", idx)
				failures += 1
		if id in arch.RESIDENTS:
			var vent: Vector3 = halls.nearest_vent(wing, id, wing.to_global(Vector3(0, 0, -depth)))
			if not halls.fits(room, vent) or absf(wing.to_local(vent).z + depth) > 4:
				print("REJILLA ", id)
				failures += 1
		for lane in [-.38, 0., .38]:
			for h in [.35, 1.59]:
				var a := wing.to_global(Vector3(lane, h, 1.36))
				var b := wing.to_global(Vector3(lane, h, -depth))
				for points in [[a, b], [b, a]]:
					var hit := space.intersect_ray(
						PhysicsRayQueryParameters3D.create(points[0], points[1], 1)
					)
					if not hit.is_empty():
						print(
							"OBSTÁCULO ",
							id,
							" ",
							wing.to_local(hit.position),
							" ",
							hit.collider.get_path()
						)
						failures += 1
		for n in range(-1, ceili(depth)):
			var at := wing.to_global(Vector3(0, .58, -n))
			q.transform = Transform3D(Basis(), at + Vector3.UP * .39)
			var contact := space.intersect_shape(q, 1)
			if not contact.is_empty():
				print("CÁPSULA ", id, " ", n, " ", contact[0].collider.get_path())
				failures += 1
			var floor_hit := space.intersect_ray(
				PhysicsRayQueryParameters3D.create(at, at + Vector3.DOWN * .81, 1)
			)
			if floor_hit.is_empty() or not halls.fits(room, at):
				print("FALLO ", id, " ", n)
				failures += 1
			samples += 1
	print("SALAS ", halls.WINGS.size(), " · muestras ", samples, " · fallos ", failures)
	quit(0 if failures == 0 else 1)

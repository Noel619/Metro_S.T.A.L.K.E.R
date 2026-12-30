extends SceneTree
## Planos en tiempo de juego. Uso con --fixed-fps 12 --resolution 960x540 y
## -- --sin-ayuda --destino=/ruta/absoluta. Se dejan originales en JPEG.
var _path := ""
var _frame := 0


func _initialize() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--destino="):
			_path = arg.trim_prefix("--destino=")
	if not _path.is_absolute_path() or not DirAccess.dir_exists_absolute(_path):
		quit(1)
		return
	_film.call_deferred()


func _film() -> void:
	var state := root.get_node("GameState")
	var depot: Node = load("res://scenes/depot/deposito.tscn").instantiate()
	root.add_child(depot)
	await create_timer(.32).timeout
	var cam := Camera3D.new()
	depot.add_child(cam)
	cam.make_current()
	await _shot(
		cam, Vector3(1.2, 1.49, -.83), Vector3(2.31, 1.42, -1.95), Vector3(2.64, 1.46, -3.46), 34
	)
	depot.free()
	await process_frame
	var city: Node = load("res://scenes/surface/superficie.tscn").instantiate()
	root.add_child(city)
	city.city.set_near_distance(255)
	await create_timer(.12).timeout
	cam = Camera3D.new()
	city.add_child(cam)
	cam.make_current()
	cam.fov = 64
	state.minute = 17.9 * 60
	city._apply_sky()
	await _shot(cam, Vector3(392, 1.54, -378), Vector3(395, 1.44, -381), Vector3(396, 3, -396), 29)
	state.minute = 18.35 * 60
	city._apply_sky()
	await _shot(cam, Vector3(361, 1.24, -346), Vector3(357, 1.61, -343), Vector3(325, 3, -295), 35)
	city.interiors._build("BLQ-07")
	var offset: Vector3 = city.interiors.rooms["BLQ-07"].position
	await _shot(
		cam,
		offset + Vector3(-1.1, 1.57, 4.9),
		offset + Vector3(-1.5, 1.6, 2.14),
		offset + Vector3(-2.3, 1.51, -5.7),
		25
	)
	city.free()
	quit()


func _shot(cam: Camera3D, a: Vector3, b: Vector3, look: Vector3, count: int) -> void:
	for i in range(-2, count):
		var t := clampf(float(i) / count, 0, 1)
		cam.position = a.lerp(b, t * .5 + .5 * smoothstep(0, 1, t))
		cam.look_at(look)
		await process_frame
		await RenderingServer.frame_post_draw
		if i < 0:
			continue
		var file := _path.path_join("toma%04d.jpg" % _frame)
		root.get_texture().get_image().save_jpg(file, .963)
		_frame += 1
		if _frame % 10 == 0:
			print("Fotograma ", _frame)

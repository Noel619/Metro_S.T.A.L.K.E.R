extends Node3D
## Bandadas locales. El servidor elige superficies expuestas, emite la
## alarma desde el posadero y replica solo llegadas y salidas.
const LIMIT := 4
var level: SurfaceLevel
var _clock := 0.
var _tick := 0.
var _next := 1.
var _cursor := 0
var _serial := 0
var _active := {}
var _scared := {}
var _drawn := {}
var _rng := RandomNumberGenerator.new()
var _wing: ArrayMesh
var _body: ArrayMesh
var _call: AudioStreamWAV


func _ready() -> void:
	level = get_parent() as SurfaceLevel
	if level == null:
		set_physics_process(false)
		return
	_rng.seed = 94623 + GameState.day * 13 + int(GameState.minute)
	if DisplayServer.get_name() != "headless":
		_wing = _shape(true)
		_body = _shape(false)
		_call = _croak()
		set_process(true)
	else:
		set_process(false)
	if multiplayer.is_server():
		level.stimuli.noise_made.connect(_hear)
	set_physics_process(multiplayer.is_server())


func _ray(a: Vector3, b: Vector3) -> Dictionary:
	var query := PhysicsRayQueryParameters3D.create(a, b, 1)
	query.hit_from_inside = true
	return get_world_3d().direct_space_state.intersect_ray(query)


func _physics_process(delta: float) -> void:
	_clock += delta
	for key: int in _scared.keys():
		if _active.has(key):
			var ear: Vector3 = _active[key].at + Vector3.UP * .32
			if _ray(_scared[key], ear).is_empty():
				_launch(key, true)
	_scared.clear()
	_tick -= delta
	if _tick > 0:
		return
	_tick = .32
	var people := level.players()
	if people.is_empty():
		return
	var weather := level.env.weather
	var roost := GameState.hour() < 5.5 or GameState.hour() >= 20.5 or weather.speed() > 10.
	for key: int in _active.keys():
		var row: Dictionary = _active[key]
		var perch: Vector3 = row.at
		var nearest := INF
		for observer: Player in people:
			if not observer.condition.dead:
				nearest = minf(nearest, observer.global_position.distance_to(perch))
		if nearest > 82. or roost or _clock >= row.until:
			_launch(key, false)
		elif _clock - float(row.since) > 4.5:
			if _predator_near(perch):
				_launch(key, true)
				continue
			if nearest >= 4.:
				continue
			for visitor: Player in people:
				var eye := visitor.eye_position()
				if (
					not visitor.condition.dead
					and eye.distance_to(perch) < 4.5
					and _ray(eye, perch + Vector3.UP * .2).is_empty()
				):
					_launch(key, true)
					break
	if roost or _active.size() >= LIMIT or _clock < _next:
		return
	_next = _clock + 1.25
	var person: Player = people[_cursor % people.size()]
	_cursor += 1
	if person.condition.dead or person.position.y < -30.:
		return
	var spin := _rng.randf_range(-1.04, 1.04)
	var facing := -person.global_basis.z.rotated(Vector3.UP, spin)
	var center := person.global_position + facing * _rng.randf_range(12., 32.)
	var wind := weather.blowing()
	var spots := _find_perches(center, wind)
	if spots.size() >= 2:
		_settle(spots, wind)


func _predator_near(perch: Vector3) -> bool:
	for dog: Dog in level.jauria.dogs:
		var muzzle := dog.global_position + Vector3.UP * .57
		if (
			muzzle.distance_squared_to(perch) < 27.
			and _ray(muzzle, perch + Vector3.UP * .24).is_empty()
		):
			return true
	return false


func _find_perches(center: Vector3, wind: Vector3) -> PackedVector3Array:
	var spots := PackedVector3Array()
	var hit := _ray(center + Vector3.UP * 95., center - Vector3.UP * 9.)
	if hit.is_empty() or hit.normal.y < .89:
		return spots
	var place: Vector3 = hit.position
	if place.y - center.y > 21.:
		return spots
	for other: Dictionary in _active.values():
		if place.distance_to(other.at) < 21.:
			return spots
	for i: int in _rng.randi_range(3, 6):
		var offset := wind.cross(Vector3.UP) * (i - 2.) * .83 + wind * _rng.randf_range(-.52, .52)
		var floor_hit := _ray(place + offset + Vector3.UP * 1.25, place + offset - Vector3.UP)
		if floor_hit.is_empty() or floor_hit.normal.y < .82:
			continue
		var foot: Vector3 = floor_hit.position
		var top := foot + Vector3.UP * .22
		if not _ray(top, top + Vector3.UP * 12. - wind * 8.).is_empty():
			continue
		var high := top + Vector3.UP * 5.6
		var drift := wind.rotated(Vector3.UP, (spots.size() - 2) * .19)
		high += drift * 4.
		if not _ray(top, high).is_empty():
			continue
		if _ray(high, high + drift * 32. + Vector3.UP * 19.).is_empty():
			spots.append(foot)
	return spots


func _settle(spots: PackedVector3Array, wind: Vector3) -> void:
	_serial += 1
	_active[_serial] = {
		"at": spots[0],
		"spots": spots,
		"wind": wind,
		"since": _clock,
		"until": _clock + _rng.randf_range(45, 89)
	}
	_arrive.rpc(_serial, spots, wind, 0.)
	_next = _clock + _rng.randf_range(10., 18.)


func sync_peer(peer: int) -> void:
	for key: int in _active:
		var row: Dictionary = _active[key]
		_arrive.rpc_id(peer, key, row.spots, row.wind, _clock - float(row.since))


func _hear(event: NoiseEvent) -> void:
	if event.kind == &"cornejas" or event.radius < 11.:
		return
	for key: int in _active:
		var row: Dictionary = _active[key]
		if _clock - float(row.since) < 4.5:
			continue
		var ear: Vector3 = row.at + Vector3.UP * .32
		var origin := event.position + Vector3.UP * .38
		if ear.distance_to(origin) <= minf(44., event.radius * .78):
			_scared[key] = origin


func _launch(key: int, startled: bool) -> void:
	var row: Dictionary = _active[key]
	_active.erase(key)
	_depart.rpc(key, startled)
	if startled:
		level.stimuli.make_noise(row.at + Vector3.UP * .5, 18., &"cornejas", 0, false, self)
	_next = maxf(_next, _clock + 7.)


@rpc("authority", "call_local", "reliable")
func _arrive(key: int, spots: PackedVector3Array, wind: Vector3, age: float) -> void:
	if _wing == null or _drawn.has(key):
		return
	var flock := []
	for i: int in spots.size():
		var root := Node3D.new()
		add_child(root)
		_part(root, _body)
		var left := _part(root, _wing)
		var right := _part(root, _wing)
		flock.append([root, left, right])
	_drawn[key] = {"spots": spots, "wind": wind, "age": age, "out": -1., "group": flock}
	_pose(_drawn[key])


@rpc("authority", "call_local", "reliable")
func _depart(key: int, startled: bool) -> void:
	if not _drawn.has(key):
		return
	var row: Dictionary = _drawn[key]
	row.out = 0.
	if startled and _call != null:
		var voice := AudioStreamPlayer3D.new()
		voice.stream = _call
		voice.bus = "Efectos"
		voice.max_distance = 30.
		voice.unit_size = 6.
		voice.volume_db = -8.
		voice.pitch_scale = .92 + (key % 6) * .034
		add_child(voice)
		voice.position = row.spots[0] + Vector3.UP
		voice.finished.connect(voice.queue_free)
		voice.play()


func _process(delta: float) -> void:
	for key: int in _drawn.keys():
		var row: Dictionary = _drawn[key]
		row.age += delta
		if row.out >= 0.:
			row.out += delta
			if row.out > 7.5:
				for parts: Array in row.group:
					parts[0].queue_free()
				_drawn.erase(key)
				continue
		_pose(row)


func _pose(row: Dictionary) -> void:
	var wind: Vector3 = row.wind
	for i: int in row.group.size():
		var parts: Array = row.group[i]
		var root: Node3D = parts[0]
		var left: Node3D = parts[1]
		var right: Node3D = parts[2]
		var age: float = row.age - i * .24
		var flight := maxf(0., float(row.out) - i * .085)
		var entry := clampf(1. - age / 3.2, 0., 1.)
		var spread := smoothstep(0., .2, flight)
		var airborne := maxf(smoothstep(0., .13, entry), spread)
		var phase := age * (24. + i * .72) + 2.4 * i
		var yaw := sin(age * .76 + i) * .57
		var travel := wind.rotated(Vector3.UP, (i - 2) * .19)
		var pos: Vector3 = row.spots[i] + Vector3.UP * .22
		pos += (Vector3.UP * 12. - wind * 8.) * entry * entry
		# Dos tramos comprobados al buscar el posadero, con impulso inicial
		# y aceleración hacia el planeo en la dirección del viento.
		var launch := minf(1., flight / 1.55)
		var glide := maxf(0., flight - 1.55) / 5.35
		pos += (Vector3.UP * 5.6 + travel * 4.) * launch
		pos += (Vector3.UP * 19. + travel * 32.) * glide
		pos.y += airborne * sin(phase - .75) * .045
		root.position = pos
		var heading := wind.lerp(travel, spread)
		root.rotation.y = (
			atan2(-heading.x, -heading.z) + yaw * (1. - airborne) + i * .34 * (1. - airborne)
		)
		var peck := pow(maxf(0., sin(age * 2.3 + i * 1.9)), 9.)
		root.rotation.x = lerpf(-.52 * peck, .38 * spread - .21 * entry, airborne)
		var angle := lerpf(-.44, sin(phase) * .96 + .14, airborne)
		left.rotation.z = -angle
		right.rotation.z = angle
		left.scale.x = -(.15 + .85 * airborne)
		right.scale.x = .15 + .85 * airborne
		var fade := smoothstep(-.1, .45, age) * (1. - smoothstep(5., 6.9, flight))
		root.scale = Vector3.ONE * maxf(.002, fade)


func _part(root: Node3D, mesh: ArrayMesh) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = mesh
	root.add_child(part)
	return part


func _shape(wing: bool) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var points: Array[Vector3] = [
		Vector3(-.07, 0, .30),
		Vector3(.07, 0, .30),
		Vector3(0, .09, -.16),
		Vector3(0, -.115, -.03),
		Vector3(-.105, 0, 0),
		Vector3(.105, 0, 0),
		Vector3(0, .16, -.19),
		Vector3(0, .065, -.36),
		Vector3(-.068, .06, -.16),
		Vector3(.068, .06, -.16)
	]
	var faces: Array[int] = [
		0,
		1,
		2,
		4,
		0,
		2,
		1,
		5,
		2,
		0,
		3,
		1,
		4,
		3,
		0,
		1,
		3,
		5,
		4,
		2,
		3,
		5,
		3,
		2,
		6,
		8,
		9,
		6,
		7,
		8,
		6,
		9,
		7,
		8,
		7,
		9,
		8,
		4,
		3,
		9,
		3,
		5,
		2,
		6,
		8,
		9,
		6,
		2,
		8,
		3,
		9
	]
	if wing:
		points = [
			Vector3(0, 0, -.08),
			Vector3(.22, .05, -.16),
			Vector3(.54, 0, -.12),
			Vector3(.42, 0, -.04),
			Vector3(.53, -.02, .02),
			Vector3(.39, 0, .045),
			Vector3(.47, -.02, .12),
			Vector3(.23, 0, .14),
			Vector3(0, 0, .115)
		]
		faces = [0, 1, 7, 0, 7, 8, 1, 2, 3, 1, 3, 7, 3, 4, 5, 3, 5, 7, 5, 6, 7]
	else:
		for x: float in [-.04, .04]:
			var n := points.size()
			points.append_array(
				[
					Vector3(x - .009, -.068, 0),
					Vector3(x + .009, -.068, 0),
					Vector3(x, -.22, .02),
					Vector3(x, -.214, -.05)
				]
			)
			faces.append_array([n, n + 1, n + 2, n + 1, n + 2, n + 3])
	for index: int in faces:
		st.add_vertex(points[index])
	st.generate_normals()
	var mat := StandardMaterial3D.new()
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.albedo_color = Color("232932") if wing else Color("181c21")
	mat.roughness = .82
	st.set_material(mat)
	return st.commit()


func _croak() -> AudioStreamWAV:
	var clip := AudioStreamWAV.new()
	clip.mix_rate = 22050
	clip.format = AudioStreamWAV.FORMAT_16_BITS
	var samples := PackedByteArray()
	samples.resize(22050 * 2)
	var phase := 0.
	var rnd := RandomNumberGenerator.new()
	rnd.seed = 729
	var air := 0.
	for i: int in 22050:
		var t := i / 22050.
		var local := t if t < .5 else t - .54
		var u := clampf(local / .365, 0., 1.)
		var env := smoothstep(0., .12, u) * (1. - smoothstep(.46, 1., u))
		air = lerpf(air, rnd.randf_range(-1., 1.), .35)
		phase += TAU * (605. - 258. * u + 18. * air + 24. * sin(t * 112.)) / 22050.
		var rasp := sin(phase) * .26 + sin(phase * 2.) * .21 + sin(phase * 3.) * .09
		samples.encode_s16(i * 2, int((rasp + air * .32) * env * 19500.))
	clip.data = samples
	return clip

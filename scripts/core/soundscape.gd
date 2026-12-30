class_name Soundscape
extends Node
## El servidor ya distribuye los estímulos. Cada oyente calcula sus propios obstáculos.
const GROUP := &"paisaje_sonoro"
var _level: SurfaceLevel
var _air: AudioStreamPlayer
var _room: AudioStreamPlayer
var _music: AudioStreamPlayer
var _next := 0.0
var _muffle := 0.0
var _echo: AudioEffectReverb
var _index: Dictionary = {}
var _stride := 0.0
var _strip: VBoxContainer


func _ready() -> void:
	if DisplayServer.get_name() == "headless":
		set_process(false)
		return
	add_to_group(GROUP)
	_level = get_parent() as SurfaceLevel
	_room = _play("hogar", "Ambiente", -70, true)
	_air = _play("aire", "Ambiente", -70, true)
	_music = _play("tema", "Musica", -26)
	_next = randf_range(185, 310)
	_echo = AudioEffectReverb.new()
	_echo.dry = 1
	_echo.wet = .06
	AudioServer.add_bus_effect(AudioServer.get_bus_index("Efectos"), _echo)


func _exit_tree() -> void:
	if _echo == null:
		return
	var bus := AudioServer.get_bus_index("Efectos")
	for i in AudioServer.get_bus_effect_count(bus):
		if AudioServer.get_bus_effect(bus, i) == _echo:
			AudioServer.remove_bus_effect(bus, i)
			break


func _play(id: String, bus: String, db: float, repeat := false) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	var sound := load("res://assets/audio/" + id + ".ogg") as AudioStreamOggVorbis
	sound.loop = repeat
	player.stream = sound
	player.bus = bus
	player.volume_db = db
	add_child(player)
	player.play()
	return player


func _process(delta: float) -> void:
	if is_instance_valid(_strip):
		_strip.visible = not (
			FrontDesk.inspecting
			or CloseUp.is_open()
			or NotebookView.is_open()
			or FieldHelp.is_open()
			or LockpickView.is_open()
		)
	var inside := _level == null or _level.winter.sheltered
	var listener := Player.find(get_tree(), multiplayer.get_unique_id())
	var stairs := 0.0
	if listener != null and _level == null:
		stairs = smoothstep(.25, 2.7, listener.global_position.y)
		if stairs > .3 and StyleDirector.zone == StyleDirector.ZONE_DEPOT:
			StyleDirector.set_zone(StyleDirector.ZONE_SURFACE)
		elif stairs < .2 and StyleDirector.zone != StyleDirector.ZONE_DEPOT:
			StyleDirector.set_zone(StyleDirector.ZONE_DEPOT)
		_stride += listener.move_speed * delta
		if _stride > .93:
			_stride = 0
			sound(get_tree(), listener.global_position, 7, &"paso", &"losas")
	var air: float = (
		-44 + 33 * stairs
		if _level == null
		else -18 + minf(9, _level.env.weather.speed()) - (16 if inside else 0)
	)
	var home: float = -15 - 26 * stairs if _level == null else -70
	var fade := 1 - exp(-2.5 * delta)
	_air.volume_db = lerpf(_air.volume_db, air - StyleDirector.fear * 7, fade)
	_room.volume_db = lerpf(_room.volume_db, home, fade)
	_echo.wet = lerpf(_echo.wet, .36 if inside else .065, fade)
	_music.volume_db = lerpf(_music.volume_db, -23 - stairs * 10 - StyleDirector.fear * 18, fade)
	_next -= delta
	if _next <= 0 and not _music.playing:
		_music.play()
		_next = randf_range(185, 310)


static func sound(
	tree: SceneTree, at: Vector3, radius: float, kind: StringName, ground: StringName = &""
) -> void:
	var mixer := tree.get_first_node_in_group(GROUP) as Soundscape
	if mixer != null:
		mixer._hear(at, radius, kind, ground)


static func page(tree: SceneTree) -> void:
	var mixer := tree.get_first_node_in_group(GROUP) as Soundscape
	if mixer != null:
		var fx := mixer._play("papel", "Interfaz", -12)
		fx.finished.connect(fx.queue_free)


func _hear(at: Vector3, radius: float, kind: StringName, ground: StringName) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null or radius <= 0:
		return
	var distance := at.distance_to(camera.global_position)
	if distance > radius:
		return
	var walls := 0
	if distance > 2:
		var query := PhysicsRayQueryParameters3D.create(
			camera.global_position, at + Vector3.UP * .1, 1
		)
		walls = int(not camera.get_world_3d().direct_space_state.intersect_ray(query).is_empty())
	var wind := int(_level.env.weather.wind) if _level != null and at.y > -30 else 0
	var limit := maxf(2.4, NoiseRules.heard_radius(radius, wind, walls))
	if distance >= limit:
		return
	var id := "golpe"
	var gain := -9.0
	match kind:
		&"paso", &"caida":
			var prefix := (
				"charco" if ground == &"agua" else ("paso" if ground == &"nieve" else "grava")
			)
			_index[prefix] = (int(_index.get(prefix, 0)) + 1) % (2 if prefix == "charco" else 3)
			id = prefix + str(_index[prefix])
			gain = -14 + clampf(radius - 8, -6, 4)
		&"ladrido", &"tos", &"eco", &"radio", &"contador", &"aliento":
			id = String(kind)
		&"filtracion":
			id = "filtracion"
			gain = -14
		&"papel", &"gotera":
			id = "papel" if kind == &"papel" else "filtracion"
			gain = -19.
		&"disparo":
			id = "disparo"
			gain = -2.
		&"chapa":
			id = "metal"
			gain = -18
		&"imitacion":
			id = String(ground)
		&"compuerta", &"palanca", &"cizalla", &"alarma":
			id = "metal"
		&"jadeo":
			id = "aliento"
			gain = -15
		&"mochila", &"ropa", &"cebo":
			return
	_subtitle(camera, at, "gotera" if kind == &"gotera" else id)
	if id == "aliento":
		if Time.get_ticks_msec() < _muffle:
			return
		_muffle = Time.get_ticks_msec() + 6250
	var fx := AudioStreamPlayer3D.new()
	fx.stream = load("res://assets/audio/" + id + ".ogg")
	fx.bus = "Efectos"
	fx.volume_db = gain - walls * 8
	fx.pitch_scale = 1.0 if kind == &"imitacion" else randf_range(.91, 1.06)
	fx.attenuation_filter_cutoff_hz = 1300 if walls else 15500
	fx.max_distance = limit
	fx.unit_size = clampf(limit * .26, 2.0, 11)
	fx.max_db = fx.volume_db
	add_child(fx)
	fx.global_position = at
	fx.finished.connect(fx.queue_free)
	fx.play()


func _subtitle(camera: Camera3D, at: Vector3, id: String) -> void:
	if not Settings.captions:
		return
	var titles := {
		"disparo": "Disparos",
		"eco": "Golpes en la bajante",
		"filtracion": "Goteo en el colector",
		"charco0": "Pasos en el agua",
		"charco1": "Pasos en el agua",
		"tos": "Tos seca",
		"ladrido": "Ladridos",
		"radio": "Radio entrecortada",
		"papel": "Papel al viento",
		"gotera": "Goteo en la marquesina",
		"metal": "Metal que cruje",
		"golpe": "Impacto",
		"contador": "Chasquidos del dosímetro",
		"aliento": "Respiración",
		"paso0": "Pasos en nieve",
		"grava0": "Pasos en grava"
	}
	if not titles.has(id):
		return
	var offset := camera.to_local(at)
	if offset.length() < 2.4 and id in ["paso0", "grava0"]:
		return
	radio_line(camera, at, titles[id])


func radio_line(camera: Camera3D, at: Vector3, words: String) -> void:
	var offset := camera.to_local(at)
	var direction := ""
	if Settings.captions and offset.length() >= 2.4:
		if absf(offset.x) > absf(offset.z) * .64:
			direction = "  /  izquierda" if offset.x < 0 else "  /  derecha"
		else:
			direction = "  /  detrás" if offset.z > 0 else "  /  delante"
	if _strip == null:
		var layer := CanvasLayer.new()
		layer.layer = 8
		add_child(layer)
		_strip = VBoxContainer.new()
		layer.add_child(_strip)
		_strip.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
		_strip.offset_left = -625
		_strip.offset_right = 625
		_strip.offset_top = -119
		_strip.offset_bottom = -23
		_strip.alignment = BoxContainer.ALIGNMENT_END
		_strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for old: Label in _strip.get_children():
		if old.text == words + direction:
			return
	if _strip.get_child_count() >= 2:
		var first := _strip.get_child(0)
		_strip.remove_child(first)
		first.queue_free()
	var strip := Label.new()
	strip.text = words + direction
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	preload("res://scripts/ui/ink.gd").text(strip, &"texto_cursiva", 28)
	strip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_strip.add_child(strip)
	get_tree().create_timer(2.2).timeout.connect(strip.queue_free)

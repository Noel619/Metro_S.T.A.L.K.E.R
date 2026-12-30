extends CanvasLayer
## Medición optativa en la máquina que dibuja la partida. Se usa reloj de pared
## para incluir las esperas del controlador y la sincronización vertical.
const FILE := "user://rendimiento.csv"
var _previous := 0
var _times := PackedFloat64Array()
var _label: Label
var _place := ""
var _elapsed := 0.0


func _ready() -> void:
	layer = 45
	hide()
	set_process(false)
	_label = UiFonts.make_label("", &"maquina", 24, Color("#ffe3b6"))
	_label.add_theme_constant_override("outline_size", 6)
	_label.position = Vector2(28, 22)
	add_child(_label)


func _input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key != null and key.pressed and not key.echo and key.keycode == KEY_F8:
		visible = not visible
		set_process(visible)
		_times.clear()
		_elapsed = 0
		_previous = Time.get_ticks_usec()
		_label.text = "Tomando muestras…    F8 · Cerrar"
		get_viewport().set_input_as_handled()


func _process(_delta: float) -> void:
	var now := Time.get_ticks_usec()
	var ms: float = (now - _previous) * .001
	_previous = now
	var level := get_parent()
	var zone := "Consigna"
	if level is SurfaceLevel:
		zone = level.interiors.inside.get(multiplayer.get_unique_id(), "")
		if zone.is_empty():
			var camera := get_viewport().get_camera_3d()
			var pos := CityPlan.to_plan(camera.global_position) if camera else Vector2.ZERO
			zone = (
				"Calle %d/%d · viento %d"
				% [floori(pos.x / 160), floori(pos.y / 160), level.env.weather.wind]
			)
	if zone != _place:
		_times.clear()
		_elapsed = 0
		_place = zone
	if FrontDesk.inspecting:
		return
	_times.append(ms)
	_elapsed += ms
	if _elapsed < 5000 or _times.size() < 2:
		return
	var fps := 1000.0 * _times.size() / _elapsed
	_times.sort()
	var median := _times[floori(_times.size() * .5)]
	var slow := _times[ceili(_times.size() * .95) - 1]
	_label.text = (
		"%s   ·   %.1f FPS   ·   mediana %.1f ms   ·   P95 %.1f ms   ·   F8"
		% [_place, fps, median, slow]
	)
	var data := FileAccess.open(
		FILE, FileAccess.READ_WRITE if FileAccess.file_exists(FILE) else FileAccess.WRITE
	)
	if data:
		data.seek_end()
		if data.get_length() == 0:
			data.store_csv_line(
				[
					"Hora",
					"GPU",
					"Ventana",
					"Escala",
					"Modo",
					"Zona",
					"Jugadores",
					"FPS",
					"Mediana_ms",
					"P95_ms",
					"Muestras"
				]
			)
		data.store_csv_line(
			[
				Time.get_datetime_string_from_system(),
				RenderingServer.get_video_adapter_name(),
				str(get_window().size),
				str(Settings.render_scale),
				Settings.scaling_mode,
				_place,
				str(multiplayer.get_peers().size() + 1),
				"%.2f" % fps,
				"%.2f" % median,
				"%.2f" % slow,
				str(_times.size())
			]
		)
		data.close()
	_times.clear()
	_elapsed = 0

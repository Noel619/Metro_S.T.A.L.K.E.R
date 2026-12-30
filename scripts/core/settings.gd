extends Node
## Ajustes del jugador (no de la partida). Se guardan en user://ajustes.cfg.
##
## El equipo de referencia es un Ryzen 7 8700G con su gráfica integrada, así
## que el escalado 3D (FSR 2) está disponible desde el principio.

signal changed

const DEFAULT_PATH: String = "user://ajustes.cfg"
const SCALING_MODES: Dictionary = {
	"nativo": Viewport.SCALING_3D_MODE_BILINEAR,
	"fsr": Viewport.SCALING_3D_MODE_FSR,
	"fsr2": Viewport.SCALING_3D_MODE_FSR2,
}

## Ruta del archivo. Los tests la cambian para no tocar los ajustes reales.
var settings_path: String = DEFAULT_PATH

var scaling_mode: String = "nativo"
var render_scale: float = 1.0
var fullscreen: bool = false
var vsync: bool = true
var mouse_sensitivity: float = 0.25
var invert_y: bool = false
## Accesibilidad: trazo vivo más suave.
var reduce_line_boil: bool = false
var clean_text := false
var paper_scale := 1.0
var captions := false
var steady_view := false
var bindings: Dictionary = {}
var original_keys: Dictionary = {}

## Ondas de tinta en el suelo.
var sound_ripples: bool = false
var interaction_cues := true
var ambient_lines := true
var volumes: Dictionary = {
	"Master": 1.0,
	"Musica": 0.8,
	"Ambiente": 1.0,
	"Efectos": 1.0,
	"Interfaz": 0.8,
	"Voz": 1.0,
}


func _ready() -> void:
	for action: String in [
		"move_forward",
		"move_back",
		"move_left",
		"move_right",
		"lean_left",
		"lean_right",
		"sprint",
		"jump",
		"crouch",
		"flashlight",
		"interact",
		"watch"
	]:
		for event in InputMap.action_get_events(action):
			if event is InputEventKey:
				original_keys[action] = int(event.physical_keycode)
				break
	bindings = original_keys.duplicate()
	load_settings()
	apply()


func load_settings() -> void:
	var config: ConfigFile = ConfigFile.new()
	if config.load(settings_path) != OK:
		return
	scaling_mode = str(config.get_value("video", "scaling_mode", scaling_mode))
	if not SCALING_MODES.has(scaling_mode):
		scaling_mode = "nativo"
	render_scale = clampf(float(config.get_value("video", "render_scale", render_scale)), 0.5, 1.0)
	fullscreen = bool(config.get_value("video", "fullscreen", fullscreen))
	vsync = bool(config.get_value("video", "vsync", vsync))
	mouse_sensitivity = float(config.get_value("controles", "mouse_sensitivity", mouse_sensitivity))
	invert_y = bool(config.get_value("controles", "invert_y", invert_y))
	reduce_line_boil = bool(config.get_value("accesibilidad", "reduce_line_boil", reduce_line_boil))
	clean_text = bool(config.get_value("accesibilidad", "clean_text", clean_text))
	interaction_cues = bool(config.get_value("accesibilidad", "interaction_cues", interaction_cues))
	ambient_lines = bool(config.get_value("accesibilidad", "ambient_lines", ambient_lines))
	captions = bool(config.get_value("accesibilidad", "captions", captions))
	steady_view = bool(config.get_value("accesibilidad", "steady_view", steady_view))
	for action: String in original_keys:
		var code := int(config.get_value("teclas", action, original_keys[action]))
		if code != bindings[action]:
			rebind(action, code)
	paper_scale = clampf(config.get_value("accesibilidad", "paper_scale", paper_scale), .82, 1.1)
	sound_ripples = bool(config.get_value("accesibilidad", "sound_ripples", sound_ripples))
	for bus_name: String in volumes:
		volumes[bus_name] = clampf(
			float(config.get_value("audio", bus_name, volumes[bus_name])), 0.0, 1.0
		)


func save_settings() -> Error:
	var config: ConfigFile = ConfigFile.new()
	config.set_value("video", "scaling_mode", scaling_mode)
	config.set_value("video", "render_scale", render_scale)
	config.set_value("video", "fullscreen", fullscreen)
	config.set_value("video", "vsync", vsync)
	config.set_value("controles", "mouse_sensitivity", mouse_sensitivity)
	config.set_value("controles", "invert_y", invert_y)
	config.set_value("accesibilidad", "reduce_line_boil", reduce_line_boil)
	for key in [
		"clean_text",
		"captions",
		"paper_scale",
		"sound_ripples",
		"steady_view",
		"interaction_cues",
		"ambient_lines"
	]:
		config.set_value("accesibilidad", key, get(key))
	for action: String in bindings:
		config.set_value("teclas", action, bindings[action])
	for bus_name: String in volumes:
		config.set_value("audio", bus_name, volumes[bus_name])
	return config.save(settings_path)


## Aplica los ajustes al juego en marcha.
func apply() -> void:
	var viewport: Viewport = get_viewport()
	viewport.scaling_3d_mode = SCALING_MODES[scaling_mode]
	viewport.scaling_3d_scale = render_scale
	if DisplayServer.get_name() != "headless":
		DisplayServer.window_set_vsync_mode(
			DisplayServer.VSYNC_ENABLED if vsync else DisplayServer.VSYNC_DISABLED
		)
		if fullscreen:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	for bus_name: String in volumes:
		var bus_index: int = AudioServer.get_bus_index(bus_name)
		if bus_index >= 0:
			AudioServer.set_bus_volume_db(bus_index, linear_to_db(volumes[bus_name]))
	changed.emit()


## Se cambia solo la primera tecla. Los botones del mando y Ctrl se conservan.
func rebind(action: String, code: int) -> bool:
	if (
		not bindings.has(action)
		or code <= 0
		or (
			code
			in [
				KEY_ESCAPE,
				KEY_TAB,
				KEY_CTRL,
				KEY_I,
				KEY_J,
				KEY_P,
				KEY_B,
				KEY_V,
				KEY_G,
				KEY_H,
				KEY_M,
				KEY_1,
				KEY_2,
				KEY_3
			]
		)
		or (code >= KEY_F1 and code <= KEY_F12)
	):
		return false
	var other: Variant = bindings.find_key(code)
	if other == action:
		return true
	if other != null:
		_replace(other, bindings[action])
	_replace(action, code)
	return true


func _replace(action: String, code: int) -> void:
	for event in InputMap.action_get_events(action):
		if event is InputEventKey and event.physical_keycode == bindings[action]:
			InputMap.action_erase_event(action, event)
	var replacement := InputEventKey.new()
	replacement.physical_keycode = code as Key
	InputMap.action_add_event(action, replacement)
	bindings[action] = code

class_name PlayerOptics
extends Node
## Lo que se mira (F3-05, docs/SUPERFICIE.md 4.2), en el equipo de quien lo controla:
## - El reloj de pulsera: con R se levanta la muñeca y se leen las agujas (la hora de
##   la partida).
## - Los prismáticos: con ellos en la mano, el botón derecho los lleva a los ojos:
##   mucho aumento, el borde de las dos lentes y el ratón más lento.

const ZOOM_FOV: float = 11.0
const ZOOM_SPEED: float = 5.0
const WATCH_MODEL: String = "res://assets/models/reloj_puesto.glb"
const MASK_SHADER: String = "res://assets/shaders/prismaticos.gdshader"
## Dónde se ve la muñeca levantada (en el marco de la cámara) y lo que tarda en subir.
const WATCH_UP: Vector3 = Vector3(.015, -.013, -.178)
const WATCH_DOWN: Vector3 = Vector3(-.082, -.38, -.245)
const WATCH_SECONDS: float = 0.25

var player: Player
## De 0 a 1: los prismáticos en los ojos.
var zoom: float = 0.0
var ambient_risk := 0.

var _watch: Node3D
var _hour_hand: Node3D
var _minute_hand: Node3D
var _raised: float = 0.0
var _mask: CanvasLayer
var _filter: Label3D
var _dose: Label3D
var _mask_on := false
var _seconds := 0
var _exposure := 0


func setup(owner_player: Player) -> void:
	player = owner_player
	name = "Mirar"


## Está mirando por los prismáticos (o empezando a hacerlo).
func looking_through() -> bool:
	return zoom > 0.05


## Lo que se frena el ratón con los prismáticos (el aumento).
func look_scale() -> float:
	var camera: Camera3D = get_viewport().get_camera_3d()
	return camera.fov / Player.FOV if camera != null else 1.0


func _process(delta: float) -> void:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null or player == null:
		return
	var captured: bool = (
		Input.mouse_mode == Input.MOUSE_MODE_CAPTURED or DisplayServer.get_name() == "headless"
	)
	var reading := (
		FrontDesk.inspecting
		or NotebookView.is_open()
		or CloseUp.is_open()
		or LockpickView.is_open()
	)
	captured = captured and not reading and not player.condition.dead
	var held: Carryable = player.held_item()
	var binoculars: bool = held != null and held.state.data.tool == &"prismaticos"
	var wants_zoom: bool = binoculars and captured and Input.is_action_pressed(&"use_secondary")
	zoom = move_toward(zoom, 1.0 if wants_zoom else 0.0, delta * ZOOM_SPEED)
	camera.fov = lerpf(Player.FOV, ZOOM_FOV, smoothstep(0.0, 1.0, zoom))
	_show_mask(zoom > 0.6)
	var wants_watch: bool = captured and Input.is_action_pressed(&"watch") and zoom <= 0.0
	_raised = (
		move_toward(_raised, 1.0 if wants_watch else 0.0, delta / WATCH_SECONDS)
		if not reading
		else 0.
	)
	var show_hands := (
		zoom < .6 and _raised < .23 and not NotebookView.is_open() and not FrontDesk.inspecting
	)
	if player.arms() != null:
		player.arms().visible = show_hands
	if held != null and held.visual() != null:
		held.visual().visible = show_hands
	_update_watch(camera)


func _update_watch(camera: Camera3D) -> void:
	if _raised <= 0.0:
		if _watch != null:
			_watch.visible = false
		return
	if _watch == null:
		_watch = (load(WATCH_MODEL) as PackedScene).instantiate()
		_watch.name = "Reloj"
		camera.add_child(_watch)
		_hour_hand = _watch.find_child("aguja_horas", true, false) as Node3D
		_minute_hand = _watch.find_child("aguja_minutos", true, false) as Node3D
		if player.surface_rules:
			_cuff()
	_watch.visible = true
	var up: float = smoothstep(0.0, 1.0, _raised)
	_watch.position = WATCH_DOWN.lerp(WATCH_UP, up)
	# El antebrazo entra desde la izquierda. Las doce miran al eje X del modelo.
	var roll := deg_to_rad(106. + 19. * (1. - up))
	_watch.basis = (
		Basis(Vector3.RIGHT, -.18) * Basis(Vector3.BACK, roll) * Basis(Vector3.RIGHT, PI / 2)
	)
	var minutes: float = GameState.minute
	if _hour_hand != null:
		_hour_hand.rotation.y = -PI / 2 - TAU * fmod(minutes / 60.0, 12.0) / 12.0
	if _minute_hand != null:
		_minute_hand.rotation.y = -PI / 2 - TAU * fmod(minutes, 60.0) / 60.0


## Sólo el receptor de la medida monta el lector sobre el puño.
func set_air(mask: bool, dose: float, risk: float, seconds: float) -> void:
	_mask_on = mask
	_seconds = int(seconds)
	_exposure = int(dose)
	ambient_risk = risk
	if is_instance_valid(_filter):
		_refresh_air()


func _cuff() -> void:
	var parts = preload("res://scripts/world/quarters/detail.gd").new(_watch, "Filtro")
	var center := Vector3(0, .011, -.071)
	parts.box(center, Vector3(.041, .011, .063), Color("#846447"))
	parts.box(center + Vector3.UP * .005, Vector3(.037, .003, .059), Color("#242623"))
	parts.box(center + Vector3.UP * .006, Vector3(.032, .003, .055), Color("#091814"))
	for x in [-1, 1]:
		for z in [-1, 1]:
			parts.box(
				center + Vector3(.017 * x, .007, .028 * z),
				Vector3(.002, .002, .002),
				Color("#c8b798")
			)
	parts.finish()
	_filter = _display(.007)
	_dose = _display(-.007)
	_refresh_air()


func _display(x: float) -> Label3D:
	var line := Label3D.new()
	line.position = Vector3(x, .020, -.071)
	line.rotation = Vector3(-PI / 2, -PI / 2, 0)
	line.font = UiFonts.get_font(&"maquina")
	line.font_size = 68
	line.pixel_size = .00015
	line.outline_size = 0
	line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_watch.add_child(line)
	return line


func _refresh_air() -> void:
	_filter.text = ("%s %02d:%02d" % ["F" if _mask_on else "–", _seconds / 60, _seconds % 60])
	_dose.text = "D %03d" % _exposure
	_filter.modulate = Color("#ff7654") if _mask_on and _seconds <= 10 else Color("#bcffb1")
	_dose.modulate = Color("#ff7654") if _exposure >= 65 else Color("#ffca75")


func _show_mask(shown: bool) -> void:
	if _mask == null:
		if not shown:
			return
		_mask = CanvasLayer.new()
		_mask.name = "Lentes"
		_mask.layer = 5
		var rect: ColorRect = ColorRect.new()
		rect.set_anchors_preset(Control.PRESET_FULL_RECT)
		rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var material: ShaderMaterial = ShaderMaterial.new()
		material.shader = load(MASK_SHADER)
		var size: Vector2 = get_viewport().get_visible_rect().size
		material.set_shader_parameter("aspect", size.x / maxf(size.y, 1.0))
		rect.material = material
		_mask.add_child(rect)
		add_child(_mask)
	_mask.visible = shown

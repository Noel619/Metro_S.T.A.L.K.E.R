class_name Reticle
extends CanvasLayer
## Sólo asoma una marca al alcance de la mano.

const DOT: String = "res://assets/ui/icono_punto.svg"
const ICON_SIZE: float = 33.0

var _image: TextureRect
var _current: String = ""
var _age := 0.


func _ready() -> void:
	layer = 10
	_image = TextureRect.new()
	_image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_image.set_anchors_preset(Control.PRESET_CENTER)
	add_child(_image)
	show_target(null)


## Muestra el icono de lo que se tiene delante, o lo apaga si no hay nada.
func show_target(target: Interactable) -> void:
	show_icon(target.icon_path() if target != null else DOT)


## Muestra un icono (se apaga con [constant DOT]).
func show_icon(path: String) -> void:
	if path == _current:
		return
	_current = path
	_age = 0.
	_image.modulate.a = 0.
	if path == DOT:
		return
	var size := ICON_SIZE
	_image.texture = load(path)
	_image.custom_minimum_size = Vector2(size, size)
	_image.size = Vector2(size, size)
	_image.position = -Vector2(size, size) / 2.0


func _process(delta: float) -> void:
	var p := get_parent() as Player
	var available := (
		p and not p.condition.dead and not p.inspecting and not p.working and not p.pack.is_busy()
	)
	visible = (
		available
		and not FieldHelp.is_open()
		and Settings.interaction_cues
		and _current != DOT
		and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
		and not (
			FrontDesk.inspecting
			or CloseUp.is_open()
			or NotebookView.is_open()
			or LockpickView.is_open()
			or Input.is_action_pressed(&"watch")
			or (p.optics and p.optics.looking_through())
		)
	)
	if visible:
		_age += delta
		_image.modulate.a = .86 * smoothstep(.06, .22, _age) * (1. - smoothstep(1.25, 2., _age))

extends RefCounted
## Tipografía común para palabras sobre la escena. Sin fondos en los controles.
const MILK := Color("#f3e9d2")
const BRASS := Color("#f6bb76")
const SMOKE := Color("#100e0cf5")
const GRAPHITE := Color("#312d29")
const SEAL := Color("#913527")


static func text(
	control: Control, face: StringName, points: int, tint := MILK, shadow := true
) -> void:
	control.add_theme_font_override("font", UiFonts.get_font(face))
	control.add_theme_font_size_override("font_size", points)
	control.add_theme_color_override("font_color", tint)
	if shadow:
		control.add_theme_color_override("font_shadow_color", SMOKE)
		control.add_theme_color_override("font_outline_color", Color("#100f0eb8"))
		control.add_theme_constant_override("shadow_offset_x", 1)
		control.add_theme_constant_override("shadow_offset_y", 2)
		control.add_theme_constant_override("outline_size", 5)


static func button(
	node: Button, face: StringName, points: int, tint := MILK, on_paper := false
) -> void:
	text(node, face, points, tint, not on_paper)
	node.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var highlight := SEAL if on_paper else BRASS
	for kind in [
		"font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"
	]:
		node.add_theme_color_override(kind, highlight)
	for state in ["normal", "hover", "pressed", "hover_pressed", "focus", "disabled"]:
		node.add_theme_stylebox_override(state, StyleBoxEmpty.new())


static func caption(parent: Node, bottom: float, points := 31) -> Label:
	var node := Label.new()
	parent.add_child(node)
	node.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	node.offset_left = -708
	node.offset_right = 708
	node.offset_top = -bottom - 86
	node.offset_bottom = -bottom
	node.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	node.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	node.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text(node, &"texto_negrita", points)
	return node


static func shade(parent: Node, horizontal: bool) -> TextureRect:
	var fade := TextureRect.new()
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ramp := GradientTexture2D.new()
	ramp.gradient = Gradient.new()
	ramp.gradient.offsets = PackedFloat32Array([0., .29, .58, 1.])
	ramp.gradient.colors = PackedColorArray(
		[Color("#080d11fa"), Color("#0d1116ce"), Color("#0c101442"), Color("#0b121600")]
	)
	ramp.fill_from = Vector2.ZERO if horizontal else Vector2.DOWN
	ramp.fill_to = Vector2.RIGHT if horizontal else Vector2.ZERO
	ramp.width = 512
	ramp.height = 512
	fade.texture = ramp
	fade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	parent.add_child(fade)
	fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return fade

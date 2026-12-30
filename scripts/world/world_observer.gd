class_name WorldObserver
extends CanvasLayer
## F4. Solo para el anfitrión y separado del cuaderno.
var _paper: Control


func _ready() -> void:
	layer = 32
	_paper = Control.new()
	_paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_paper)
	_paper.draw.connect(_paint)


func _process(_delta: float) -> void:
	if visible:
		_paper.queue_redraw()


func _paint() -> void:
	var font := ThemeDB.fallback_font
	var sim := GameState.ecology
	var ink := Color("#e2dabd")
	_paper.draw_rect(Rect2(50, 55, 1270, 690), Color("#141920ed"))
	_paper.draw_string(
		font,
		Vector2(80, 100),
		(
			"F4    /    DÍA %d    %s    ·    %s"
			% [GameState.day, GameState.time_text(), Ecology.phase(GameState.hour())]
		),
		0,
		-1,
		25,
		ink
	)
	for i in 9:
		_paper.draw_line(Vector2(85 + i * 90, 150), Vector2(85 + i * 90, 690), Color("#414a53"))
	for j in 7:
		_paper.draw_line(Vector2(85, 150 + j * 90), Vector2(805, 150 + j * 90), Color("#414a53"))
	for row: Array in sim.roads.values():
		for section: Array in row:
			var route := PackedVector2Array()
			for xy: Array in section:
				route.append(Vector2(85 + xy[0] * .45, 690 - xy[1] * .45))
			_paper.draw_polyline(route, Color("#655547"), 1.25)
	for id: String in sim.actors:
		var a: Dictionary = sim.actors[id]
		var p := Vector2(85, 690) + Ecology.point(a) * Vector2(.45, -.45)
		_paper.draw_circle(p, 5, Color("#ea9e63"))
		if sim.local.has(id):
			_paper.draw_arc(p, 8, 0, TAU, 16, Color("#c0e4da"), 1.5)
		_paper.draw_string(
			font, p + Vector2(8, -5), id + " · " + a.get("local_mode", a.mode), 0, -1, 14, ink
		)
	var line := 0
	for text: String in sim.journal.slice(-19):
		_paper.draw_string(font, Vector2(826, 148 + line * 29), text, 0, 480, 15, ink)
		line += 1

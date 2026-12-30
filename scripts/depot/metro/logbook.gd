extends Node3D
## Libreta de turno local. Dos superficies del cuaderno real, sin modificar los dibujos de Tab.
const Leaf = preload("res://scripts/depot/metro/leaf.gd")
const Shifts = preload("res://scripts/depot/metro/shifts.gd")
const Voices = preload("res://scripts/depot/metro/voices.gd")
var leaves: Array = []
var turn: Node
var page := -1
var _raised := 0.
var _flip := 0.
var _minute := -1


func bind(camera: Camera3D, owner_turn: Node) -> void:
	turn = owner_turn
	camera.add_child(self)
	var model := preload("res://assets/models/cuaderno_abierto.glb").instantiate()
	NotebookView._freeze(model)
	add_child(model)
	for node: Node3D in model.find_children("lapiz*", "Node3D", true, false):
		node.hide()
	for side in 2:
		var surface := (
			model.find_child(NotebookView.PAGE_NODES[side], true, false) as MeshInstance3D
		)
		var viewport := SubViewport.new()
		viewport.disable_3d = true
		viewport.size = Vector2i(800, 1200)
		add_child(viewport)
		var leaf := Leaf.new()
		leaf.side = side
		viewport.add_child(leaf)
		leaves.append(leaf)
		var paper := StandardMaterial3D.new()
		paper.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		paper.albedo_texture = viewport.get_texture()
		paper.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
		surface.material_override = paper
	_place()


func read(index: int) -> void:
	var changed := page != index
	if changed:
		_flip = 0. if page < 0 or Settings.steady_view else 1.
		Soundscape.page(get_tree())
	page = index
	_minute = int(GameState.minute)
	var entries := []
	var d := GameState.day
	match page:
		0:
			for i in Shifts.ARRIVALS.size():
				var t := Shifts.visit_time(d, i)
				var crew: Array = Shifts.PAIRS[Shifts.arrival_day(d, i)]
				var delay := _minute - t
				var state := ""
				if delay >= 0:
					state = "llegando"
				if delay >= 22:
					state = "en el bar"
				if delay >= 109:
					state = "de vuelta"
				if delay >= 133:
					state = "salieron"
				entries.append(
					["%02d:%02d" % [t / 60, t % 60], crew[2], crew[0] + " y " + crew[1], state]
				)
		1:
			for phase in [1, 2, 3]:
				for sender: String in Voices.MAIL:
					if turn._stage(sender) != phase:
						continue
					var mail: Array = Voices.MAIL[sender]
					var task: String = [mail[2], "Volver con " + sender, "Entregado"][phase - 1]
					var where: String = (
						turn._where(mail[0] if phase == 1 else sender) if phase != 3 else ""
					)
					entries.append([sender + "  /  " + mail[0], task, where])
		2:
			for who: String in Voices.PEOPLE:
				var history: Dictionary = turn.station.world.state_of("charla_" + who)
				if history.is_empty():
					continue
				var bits := int(history.get("temas", 0))
				var count := (bits & 1) + ((bits >> 1) & 1) + ((bits >> 2) & 1)
				var role: String = Voices.PEOPLE[who][0]
				if (
					who in turn.station.value("bajas", [])
					and (
						who == "Zoya"
						or preload("res://scripts/world/companies.gd").VISITORS.has(who)
					)
				):
					role = "No regresó"
				entries.append([who, role, count, 3 if turn._linked(who) else 2])
	for leaf in leaves:
		leaf.index = page
		leaf.rows = entries
		leaf.queue_redraw()
		leaf.get_parent().render_target_update_mode = SubViewport.UPDATE_ONCE


func _process(dt: float) -> void:
	_raised = move_toward(_raised, 1., dt * 4.5)
	_flip = move_toward(_flip, 0., dt * 4.)
	_place()
	if _minute != int(GameState.minute):
		read(page)


func _place() -> void:
	var lift := 1. if Settings.steady_view else 1. - pow(1. - _raised, 3.)
	position = Vector3(-.003, -.004 - .25 * (1. - lift), -.194 / Settings.paper_scale)
	rotation = Vector3(1.47, -.03 + .092 * sin(PI * _flip), -.025 - .12 * (1. - lift))

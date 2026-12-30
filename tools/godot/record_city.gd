extends SceneTree


## Un día reproducible sin escena de jugador. Posiciones en metros y sucesos reales.
func _initialize() -> void:
	run.call_deferred()


func run() -> void:
	var sim = load("res://scripts/world/ecology.gd").new()
	var seeds := OS.get_cmdline_user_args()
	if not seeds.is_empty():
		for value in seeds:
			if not value.is_valid_int():
				push_error("Se esperaba un número de semilla")
				quit(1)
				return
			sim.reset(value.to_int())
			sim.advance(1, 0)
			sim.advance(31, 0)
			print("Semilla ", value, " · ", sim.totals)
			for person in sim.history.fallen:
				var body: Dictionary = sim.history.fallen[person]
				print(
					person,
					" · responsable ",
					body.killer,
					" · saqueador ",
					body.looter if body.looter != "" else "ninguno"
				)
		quit()
		return
	sim.reset()
	var people: Array = []
	var events: Array = []
	var frames: Array = []
	for key: String in sim.actors:
		var a: Dictionary = sim.actors[key]
		if a.has("members") or a.kind == "jauría":
			people.append(
				[
					key,
					a.get("faction", "Jauría"),
					a.members[0].name if a.has("members") else key.capitalize(),
					a.kind
				]
			)
	for minute in 1440:
		sim.advance(1, minute)
		var row: Array = []
		for p: Array in people:
			var unit: Dictionary = sim.actors[p[0]]
			row.append([roundi(unit.x), roundi(unit.y)])
		frames.append(row)
		var prefix := "D1  %02d:%02d   " % [minute / 60, minute % 60]
		for entry: String in sim.journal:
			if entry.begins_with(prefix):
				var message := entry.trim_prefix(prefix).get_slice("  ·", 0)
				if (
					"encara" in message
					or "hirió" in message
					or "cebo" in message
					or "ahuyentó" in message
					or "vendó" in message
				):
					var xy := entry.get_slice("·  ", 1).split(" / ")
					events.append([minute, message, int(xy[0]), int(xy[1])])
	var file := FileAccess.open("user://dia.json", FileAccess.WRITE)
	file.store_string(JSON.stringify([people, frames, events]))
	print(file.get_path_absolute())
	file.close()
	sim.advance(31, 0)
	print("30 días ", sim.totals)
	quit()

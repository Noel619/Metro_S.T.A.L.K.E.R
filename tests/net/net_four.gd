extends SceneTree
## Comprueba la sala completa y un cambio de saldo común desde cuatro procesos.
var _level: Node
var _sent := false
var _done := false
var _seconds := 0.0


func _initialize() -> void:
	_start.call_deferred()


func _start() -> void:
	await process_frame
	var script: Script = load("res://scripts/depot/depot_level.gd")
	script.set("continue_saved", false)
	_level = load("res://scenes/depot/deposito.tscn").instantiate()
	root.add_child(_level)
	current_scene = _level


func _process(delta: float) -> bool:
	_seconds += delta
	if _done or _level == null:
		return false
	if _seconds > 55:
		print("No llegó la sala completa o el saldo compartido")
		quit(1)
		return false
	var slots := []
	for p: Node in _level.players():
		slots.append(p.slot)
	slots.sort()
	if slots != [0, 1, 2, 3] or _level.local_player() == null:
		return false
	var state := root.get_node("GameState")
	if _level.multiplayer.is_server() and not _sent:
		_sent = true
		_level.world.set_values("anden", {"fusible": true, "luz": true, "llave": true})
		var talk = _level.station.get_node("Anden/Voces")
		talk.respond("Ania", "start")
		talk.respond("Ania", "1")
		talk.respond("Ania", "accept")
		state.add_rubles(714)
		state.push()
	if state.rubles == state.STARTING_RUBLES + 714 and _level.items.items().size() == 29:
		if _level.station.get_node("Anden").gate.visible:
			return false
		if _level.world.value("recados_anden", "Ania", 0) != 1:
			return false
		_done = true
		print("Sala completa, saldo y objetos sincronizados. Puesto ", _level.local_player().slot)
		_tour(_level.local_player().slot)
	return false


func _tour(slot: int) -> void:
	var host: bool = slot == 0
	var me: Node = _level.local_player()
	var peer: int = me.peer_id
	if host:
		_level.exit.set_value("abierta", true)
	while not _level.exit.is_open():
		await physics_frame
	var offset := Vector3(5 + 3 * (slot / 2), 4.2, 1.5 + 1.4 * (slot % 2))
	me.position = _level.exit._origin + offset
	if not await _arrive("SurfaceLevel", peer, slot):
		return
	if not await _shared_locker(host, slot):
		quit(1)
		return
	if host:
		current_scene.world.set_values("compuerta", {"abierta": true})
		current_scene.hatch.snap()
		await create_timer(3).timeout
		current_scene.world.set_values("compuerta", {"abierta": false})
		current_scene.hatch.snap()
	if not await _arrive("DepotLevel", peer, slot):
		return
	await create_timer(3 - slot * .45).timeout
	if current_scene.station.get_node("Anden").gate.visible:
		print("La guardia perdió el pase en el puesto ", slot)
		quit(1)
		return
	if (
		current_scene.world.value("charla_Ania", "temas", 0) != 2
		or current_scene.world.value("recados_anden", "Ania", 0) != 1
	):
		quit(1)
		return
	print("Pase y recado de Ania conservados en el puesto ", slot)
	root.get_node("NetSession").leave()
	quit()


func _arrive(kind: String, peer: int, slot: int) -> bool:
	var start := Time.get_ticks_msec()
	while Time.get_ticks_msec() < start + 350000:
		await physics_frame
		if current_scene == null or current_scene.get_script().get_global_name() != kind:
			continue
		if current_scene.players().size() < 4 or current_scene.local_player() == null:
			continue
		if (
			current_scene.local_player().peer_id != peer
			or current_scene.local_player().slot != slot
		):
			print("Se ha intercambiado el puesto ", slot)
			quit(1)
			return false
		print(kind, " · cuatro jugadores · puesto ", slot)
		return true
	print("No llegaron los cuatro a ", kind)
	quit(1)
	return false


## Se simulan cuatro peticiones simultáneas al árbitro que entrega el lote.
## Todos deben recibir la misma mochila y el cierre de la taquilla.
func _shared_locker(host: bool, slot: int) -> bool:
	var state := root.get_node("GameState")
	var world: Node = current_scene.world
	var id := "BLQ-07"
	if host:
		var lockers := load("res://scripts/world/lockers.gd")
		var awards := 0
		for player: Node in current_scene.players():
			var result: String = lockers.claim(current_scene, player, id)
			if result.begins_with("botin_"):
				awards += 1
		if awards != 1:
			print("Entregas incorrectas: ", awards)
			return false
	var start := Time.get_ticks_msec()
	while Time.get_ticks_msec() - start < 30000:
		var count := 0
		for i in 4:
			count += state.pack(i).entries.size()
		if count == 1 and world.value("taquillas", id, false):
			print("Un único lote en cuatro mochilas · puesto ", slot)
			return true
		await physics_frame
	print("Se perdió el estado de la taquilla en el puesto ", slot)
	return false

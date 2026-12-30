extends CanvasLayer
## Cambios de escena con transición.
##
## Fundido a negro al abandonar el refugio. En cooperativo, el anfitrión decide el cambio.

signal scene_changed(path: String)

const FADE_TIME: float = 0.35
const FADE_COLOR: Color = Color("#080a0d")

var _cover: ColorRect
var _busy: bool = false
var _released := false
var _ready_peers: Dictionary = {}


func _ready() -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	_cover = ColorRect.new()
	_cover.color = FADE_COLOR
	_cover.modulate.a = 0.0
	_cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cover.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_cover)


## Cambia de escena. En cooperativo, solo el anfitrión puede pedirlo.
func go_to(path: String) -> void:
	if not multiplayer.is_server():
		push_warning("Solo el anfitrión cambia de escena.")
		return
	_go_to_everywhere.rpc(path)


@rpc("authority", "call_local", "reliable")
func _go_to_everywhere(path: String) -> void:
	if _busy:
		return
	_busy = true
	_released = false
	_ready_peers.clear()
	# Cada equipo monta la ciudad entera en el hilo principal. Durante esa
	# carga ninguno puede contestar a los paquetes de mantenimiento de ENet.
	_loading_timeout(true)
	await _fade_to(1.0)
	# El anfitrión retira primero los objetos que replicaba. El acuse viaja
	# por el mismo canal fiable que las bajas. Hasta entonces el invitado
	# conserva los nodos que reciben esas bajas y los últimos movimientos.
	if multiplayer.get_peers().size() > 0:
		var scene := get_tree().current_scene
		if scene != null:
			scene.process_mode = Node.PROCESS_MODE_DISABLED
			for sync: MultiplayerSynchronizer in scene.find_children(
				"*", "MultiplayerSynchronizer", true, false
			):
				if sync.is_multiplayer_authority():
					sync.public_visibility = false
			# Deja drenar la última actualización no fiable antes del acuse.
			await get_tree().create_timer(.22).timeout
		if multiplayer.is_server():
			var start := Time.get_ticks_msec()
			while not _all_waiting() and Time.get_ticks_msec() - start < 15000:
				await get_tree().process_frame
			# Los sincronizadores de cada objeto son hijos del cuerpo. La baja
			# debe hacerse desde la raíz que conoce el MultiplayerSpawner.
			var items := get_tree().get_first_node_in_group(WorldItems.GROUP) as WorldItems
			if items != null:
				items.clear()
			if scene != null:
				for dog: Node in get_tree().get_nodes_in_group(&"perros"):
					dog.queue_free()
				for player: Node in get_tree().get_nodes_in_group(Player.GROUP):
					player.queue_free()
			await get_tree().process_frame
			await get_tree().process_frame
			_release_guests.rpc()
		else:
			_waiting.rpc_id(1)
			var deadline := Time.get_ticks_msec() + 15000
			while (
				not _released and Time.get_ticks_msec() < deadline and not multiplayer.is_server()
			):
				await get_tree().process_frame
	var err: Error = get_tree().change_scene_to_file(path)
	if err != OK:
		push_error("No se pudo cargar la escena %s (%s)." % [path, error_string(err)])
	await get_tree().process_frame
	await _fade_to(0.0)
	_loading_timeout(false)
	_busy = false
	scene_changed.emit(path)


func _fade_to(alpha: float) -> void:
	var tween: Tween = create_tween()
	tween.tween_property(_cover, "modulate:a", alpha, FADE_TIME)
	await tween.finished


## Se amplía la espera solo para la transición. Al volver al juego se recuperan
## los tres valores por defecto de ENet (límite de intentos, mínimo y máximo en ms).
func _loading_timeout(loading: bool) -> void:
	var enet: ENetMultiplayerPeer = multiplayer.multiplayer_peer as ENetMultiplayerPeer
	if enet == null:
		return
	for peer: ENetPacketPeer in enet.host.get_peers():
		if loading:
			peer.set_timeout(32, 120000, 180000)
		else:
			peer.set_timeout(32, 5000, 30000)


@rpc("authority", "call_remote", "reliable")
func _release_guests() -> void:
	_released = true


@rpc("any_peer", "call_remote", "reliable")
func _waiting() -> void:
	if multiplayer.is_server() and _busy:
		_ready_peers[multiplayer.get_remote_sender_id()] = true


func _all_waiting() -> bool:
	for peer: int in multiplayer.get_peers():
		if not _ready_peers.has(peer):
			return false
	return true

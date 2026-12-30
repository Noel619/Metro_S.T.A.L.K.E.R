extends CanvasLayer
## Cambios de escena con transición.
##
## De momento la transición es un fundido a papel. En la Fase 1 pasará a ser un
## fundido "dibujado". En cooperativo, el anfitrión decide el cambio y todos los
## jugadores lo siguen.

signal scene_changed(path: String)

const FADE_TIME: float = 0.35
const PAPER_COLOR: Color = Color("#F2E6CF")

var _cover: ColorRect
var _busy: bool = false
var _host_left: bool = false


func _ready() -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	_cover = ColorRect.new()
	_cover.color = PAPER_COLOR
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
	_host_left = false
	var guest: bool = not multiplayer.is_server()
	if guest:
		# Dejar de enviar el movimiento del jugador antes de que desaparezca en el
		# anfitrión. Los objetos siguen recibiendo los últimos cambios del mundo.
		var scene: Node = get_tree().current_scene
		if scene != null:
			for sync: MultiplayerSynchronizer in scene.find_children(
				"*", "MultiplayerSynchronizer", true, false
			):
				if sync.is_multiplayer_authority():
					sync.public_visibility = false
	await _fade_to(1.0)
	# El anfitrión retira primero el botín y los jugadores. La orden de cambiar
	# viaja detrás de esas bajas en el mismo canal fiable, aunque el fundido de
	# este equipo termine antes. Al desconectarse se vuelve a modo individual.
	while guest and not _host_left and not multiplayer.is_server():
		await get_tree().process_frame
	var err: Error = get_tree().change_scene_to_file(path)
	if err != OK:
		push_error("No se pudo cargar la escena %s (%s)." % [path, error_string(err)])
	if not guest and not multiplayer.get_peers().is_empty():
		_release_scene.rpc()
		var peer: ENetMultiplayerPeer = multiplayer.multiplayer_peer as ENetMultiplayerPeer
		if peer != null:
			peer.host.flush()
	await get_tree().process_frame
	await _fade_to(0.0)
	_busy = false
	scene_changed.emit(path)


@rpc("authority", "call_remote", "reliable")
func _release_scene() -> void:
	_host_left = true


func _fade_to(alpha: float) -> void:
	var tween: Tween = create_tween()
	tween.tween_property(_cover, "modulate:a", alpha, FADE_TIME)
	await tween.finished

class_name Exposure
extends CanvasLayer
## Dosis por puesto, aire del plano y consumibles de la mochila. El anfitrión
## calcula el riesgo, la mezcla y el vaho solo se muestran a quien lo sufre.
var level: SurfaceLevel
var fields: Array[Dictionary] = []
var _time := 0.0
var _veil: ShaderMaterial
var _note: Label
var _hint_time := 0.0
var _click := 0.0
var _breath := 0.0
var _last_filter := -1


func _ready() -> void:
	level = get_parent() as SurfaceLevel
	var dangers: Dictionary = level.plan.data.peligros
	for k in ["rastro_radiactivo", "mascara"]:
		for zone: Dictionary in dangers[k]:
			for contour: Array in zone.forma:
				fields.append(
					{
						"points": CityPlan.ring(contour),
						"dose": int(zone.get("nivel", 0)),
						"air": k == "mascara"
					}
				)
	var pane := ColorRect.new()
	pane.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pane.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_veil = ShaderMaterial.new()
	_veil.shader = preload("res://assets/shaders/mascara.gdshader")
	pane.material = _veil
	add_child(pane)
	_note = preload("res://scripts/ui/ink.gd").caption(self, 143)


func _exit_tree() -> void:
	StyleDirector.radiation = 0


func _unhandled_key_input(event: InputEvent) -> void:
	if FrontDesk.inspecting:
		return
	if not event.is_pressed() or event.is_echo() or NotebookView.is_open() or CloseUp.is_open():
		return
	var key: Key = (event as InputEventKey).keycode
	if key in [KEY_M, KEY_G, KEY_V, KEY_H]:
		_act.rpc_id(1, key)
		get_viewport().set_input_as_handled()


static func locate(bag: Backpack, id: String) -> int:
	for i in bag.entries.size():
		if str(bag.entries[i].estado.id) == id:
			return i
	return -1


static func state(slot: int) -> Dictionary:
	var key := "aire_" + str(slot)
	if not GameState.flags.has(key):
		GameState.flags[key] = {"on": false, "filter": 0.0, "dose": 0.0, "gas": 0.0}
	return GameState.flags[key]


@rpc("any_peer", "call_local", "reliable")
func _act(key: int) -> void:
	if not multiplayer.is_server():
		return
	var peer := multiplayer.get_remote_sender_id()
	var p := Player.find(get_tree(), 1 if peer == 0 else peer)
	if p == null or p.condition.dead:
		return
	var bag := GameState.pack(p.slot)
	var s := state(p.slot)
	var room: String = level.interiors.inside.get(p.peer_id, "")
	var msg := ""
	match key:
		KEY_M:
			if not s.on and locate(bag, "mascara") < 0 and locate(bag, "mascara_militar") < 0:
				msg = "Guarda una máscara en la mochila."
			else:
				s.on = not s.on
				msg = "Máscara puesta" if s.on else "Máscara retirada"
		KEY_G:
			var i := locate(bag, "pastillas_antirradiacion")
			if i >= 0 and float(s.dose) > 0:
				bag.take(i)
				s.dose = maxf(0, float(s.dose) - 50)
				msg = "La dosis ha bajado."
			else:
				msg = "Necesitas pastillas en la mochila y una dosis que tratar."
		KEY_V:
			var nails := locate(bag, "clavos")
			if not Interiors.RESIDENTS.has(room):
				msg = "No se oyen vibraciones en la estructura."
			elif level.world.value("sellos", room, false):
				msg = "Trampilla sellada."
			elif (
				(
					p.position.distance_to(
						level.interiors.rooms[room].position + Vector3(2.67, 0, 3.86)
					)
					< 2.3
				)
				and nails >= 0
				and locate(bag, "martillo") >= 0
			):
				bag.take(nails)
				level.world.set_value("sellos", room, true)
				level.stimuli.make_noise(p.position, 42, &"martillo", p.peer_id)
				msg = "Trampilla clavada. Ya no llegan golpes del sótano."
			elif locate(bag, "estetoscopio") >= 0:
				msg = (
					"Golpes en las bajantes. Vibra al %d %%. Detente antes del 74 %%."
					% int(level.interiors.vibration(p.peer_id))
				)
			else:
				msg = "Acércate a la trampilla con clavos y martillo o escucha con el estetoscopio."
		KEY_H:
			if room.is_empty() or room.begins_with("via_"):
				msg = "Busca un portal para esconder suministros."
			else:
				var cache: Array = level.world.value("escondites", room, []).duplicate(true)
				if p.held_item() != null:
					cache.append(p.held_item().state.to_dict())
					level.items.remove_item(p.held_item())
					msg = "Provisiones ocultas en el portal. H con las manos vacías para recuperar."
				elif not cache.is_empty():
					var state_item := ItemState.from_dict(cache.back())
					if bag.auto_place(state_item):
						cache.pop_back()
						msg = "Recuperado del escondite · " + state_item.data.display_name
					else:
						msg = "La mochila está llena."
				else:
					msg = "Lleva el objeto en la mano y pulsa H para ocultarlo aquí."
				level.world.set_value("escondites", room, cache)
		_:
			return
	GameState.set_pack(p.slot, bag)
	_hint.rpc_id(p.peer_id, msg)


@rpc("authority", "call_local", "reliable")
func _hint(message: String) -> void:
	_note.text = message
	_hint_time = 4


func danger(at: Vector2) -> Vector2:
	var dose := 0.0
	var air := 0.0
	for field: Dictionary in fields:
		if Geometry2D.is_point_in_polygon(at, field.points):
			dose = maxf(dose, field.dose)
			air = maxf(air, float(field.air))
	for focus: Dictionary in level.plan.data.peligros.focos:
		if at.distance_to(Vector2(focus.pos[0], focus.pos[1])) < float(focus.radio):
			dose = maxf(dose, focus.nivel)
	return Vector2(dose, air)


func _process(delta: float) -> void:
	_hint_time -= delta
	_note.visible = (
		_hint_time > 0
		and not CloseUp.is_open()
		and not NotebookView.is_open()
		and not FrontDesk.inspecting
	)
	_time -= delta
	if _time > 0:
		return
	_time = 1
	if multiplayer.is_server():
		for p: Player in level.players():
			if not p.condition.dead:
				_expose(p)


func _expose(p: Player) -> void:
	var bag := GameState.pack(p.slot)
	var s := state(p.slot)
	var origin := p.position
	var id: String = level.interiors.inside.get(p.peer_id, "")
	if level.interiors.doors.has(id):
		origin = level.interiors.doors[id].pos
	var hazard := danger(CityPlan.to_plan(origin))
	var military := locate(bag, "mascara_militar") >= 0
	if not military and locate(bag, "mascara") < 0:
		s.on = false
	if s.on and float(s.filter) <= 0 and hazard.y > 0:
		var i := locate(bag, "filtro")
		if i < 0:
			i = locate(bag, "filtro_carbon")
		if i >= 0:
			var cartridge := bag.take(i)
			s.filter = 270 if cartridge.data.id == &"filtro_carbon" else 145
			GameState.set_pack(p.slot, bag)
	var protected: bool = s.on and float(s.filter) > 0
	if protected and hazard.y > 0:
		s.filter = maxf(0, s.filter - 1)
	var old: float = s.dose
	s.dose = minf(120, s.dose + hazard.x * (.043 if military and protected else .11))
	s.gas = clampf(s.gas + (1.0 if hazard.y > 0 and not protected else -2.0), 0, 50)
	if s.gas >= 50 or s.dose >= 120:
		level.wounds.kill(p)
		return
	if s.gas > 0 and hazard.y > 0 and not protected:
		if int(s.gas) % 11 == 4:
			level.stimuli.make_noise(p.eye_position(), 26, &"tos", p.peer_id)
		if int(s.gas) in [1, 14, 30, 40, 47]:
			_warning.rpc_id(p.peer_id, "¡Aire tóxico!", "M  ·  Máscara y filtro")
	elif old < 65 and s.dose >= 65:
		_warning.rpc_id(p.peer_id, "Náuseas y mareo.", "G  ·  Antirradiación")
	_feedback.rpc_id(p.peer_id, s.on, float(s.dose), hazard.x, float(s.filter))


@rpc("authority", "call_local", "reliable")
func _warning(symptom: String, action: String) -> void:
	_hint(symptom + ("   " + action if Settings.interaction_cues else ""))


@rpc("authority", "call_local", "unreliable_ordered")
func _feedback(mask: bool, dose: float, risk: float, seconds: float) -> void:
	var p := level.local_player()
	if p == null:
		return
	if p.optics:
		p.optics.set_air(mask, dose, risk, seconds)
	StyleDirector.radiation = clampf(dose / 120, 0, 1)
	_veil.set_shader_parameter("sickness", smoothstep(50, 120, dose))
	_veil.set_shader_parameter("wet", 1.0 if mask else 0.0)
	_breath -= 1
	if mask and _breath <= 0:
		_breath = 6
		Soundscape.sound(get_tree(), p.eye_position(), 4, &"aliento")
	if mask and seconds > 0 and int(seconds) != _last_filter:
		for mark in [3, 10, 30]:
			if seconds <= mark and (_last_filter > mark or _last_filter < 0):
				_hint("Filtro  ·  %d s" % seconds)
				break
	_last_filter = int(seconds)
	_click -= 1
	if risk > 0 and _click <= 0:
		_click = 3.0 / risk
		Soundscape.sound(get_tree(), p.eye_position(), 4, &"contador")

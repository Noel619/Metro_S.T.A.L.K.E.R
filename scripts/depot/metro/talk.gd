extends CanvasLayer
## Cada persona conserva los recuerdos del grupo. El anfitrión valida el
## encuentro físico y el paso exacto del recado antes de cambiar el mundo.
const Voices = preload("res://scripts/depot/metro/voices.gd")
const Shifts = preload("res://scripts/depot/metro/shifts.gd")
const Ink = preload("res://scripts/ui/ink.gd")
const Book = preload("res://scripts/depot/metro/logbook.gd")
const TIP = 5
var station
var speaker := ""
var hint: Label
var card: Control
var focus := ""
var _day: int
var _page := 0
var _actions: Array = []
var _previous_mode: Input.MouseMode
var _next_check := 0.
var _lease := 0.
var _pending := ""
var _client: Customer
var _customers: Dictionary = {}
var _book: Node3D
var _answers: Array[Button] = []
var _selected := 0
var _last_focus := ""
var _age := 0.
var _fade: Tween


func _ready() -> void:
	station = get_parent()
	layer = 26
	hint = Ink.caption(self, 56, 27)
	card = Control.new()
	add_child(card)
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	card.hide()


func _exit_tree() -> void:
	if is_instance_valid(_book):
		_book.queue_free()
	if card and card.visible:
		FrontDesk.inspecting = false
		Input.mouse_mode = _previous_mode


func _free_to_talk() -> bool:
	return (
		Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
		and not FrontDesk.inspecting
		and not CloseUp.is_open()
		and not NotebookView.is_open()
		and not LockpickView.is_open()
	)


func _shops() -> void:
	_customers.clear()
	for customer: Customer in get_tree().get_nodes_in_group(&"vecinos_comercio"):
		if not customer.walking and not customer.is_queued_for_deletion():
			_customers[Voices.CLIENTS.get(String(customer.data.id), "")] = customer


func _actor(who: String) -> Node3D:
	return station.crowd.actors.get(who, _customers.get(who))


func _distance(p: Player, who: String, aim: bool) -> float:
	var a := _actor(who)
	var job: String = station.crowd.jobs.get(who, "")
	if not is_instance_valid(a) or not a.is_visible_in_tree() or job == "sleep":
		return INF
	var spot := a.global_position + Vector3.UP * 1.34
	if job == "sick":
		spot = a.global_position + Vector3(-1.12, .18, 0)
	var eye := p.eye_position()
	var d := eye.distance_to(spot)
	if d > 3.65:
		return INF
	var angle := p.look_direction().dot(eye.direction_to(spot))
	if aim and angle < .86:
		return INF
	var ray := PhysicsRayQueryParameters3D.create(eye, spot, 1, [p.get_rid()])
	if not p.get_world_3d().direct_space_state.intersect_ray(ray).is_empty():
		return INF
	return d + (1. - angle) * 13. if aim else d


func nearest(p: Player) -> String:
	_shops()
	var best := INF
	var found := ""
	for who: String in Voices.PEOPLE:
		var d := _distance(p, who, true)
		if d < best:
			best = d
			found = who
	return found


func _process(delta: float) -> void:
	_age += delta
	_next_check -= delta
	if _next_check > 0.:
		return
	_next_check = .1
	var p := Player.find(get_tree(), multiplayer.get_unique_id())
	station.crowd.target = p
	hint.visible = false
	if not p or p.condition.dead or (card.visible and _day != GameState.day):
		if card.visible:
			_close()
		return
	if card.visible:
		if speaker != "":
			_shops()
			if is_inf(_distance(p, speaker, false)):
				_close()
			elif GameState.minute >= _lease:
				_request.rpc_id(1, speaker, "keep")
				_lease = GameState.minute + 4.
		return
	focus = nearest(p) if _free_to_talk() and not Input.is_action_pressed(&"watch") else ""
	if focus != _last_focus:
		_last_focus = focus
		_age = 0.
	if (
		focus != ""
		and not FieldHelp.is_open()
		and Settings.interaction_cues
		and station._duration <= 0
		and station._focus == ""
		and _age < 2.7
	):
		hint.offset_bottom = -137 if Settings.captions else -56
		hint.offset_top = hint.offset_bottom - 86
		hint.text = "H   ·   " + focus
		hint.modulate.a = smoothstep(.16, .38, _age) * (1. - smoothstep(1.8, 2.7, _age))
		hint.visible = true


func _input(event: InputEvent) -> void:
	if card.visible and event is InputEventMouseButton and event.pressed:
		var wheel: int = event.button_index
		if wheel in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			_step(-1 if wheel == MOUSE_BUTTON_WHEEL_UP else 1)
			get_viewport().set_input_as_handled()
		elif speaker == "" or wheel == MOUSE_BUTTON_RIGHT:
			if wheel == MOUSE_BUTTON_RIGHT:
				_close()
			elif wheel == MOUSE_BUTTON_LEFT:
				_step(-1 if event.position.x < get_viewport().get_visible_rect().size.x * .5 else 1)
			get_viewport().set_input_as_handled()
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	var k: int = event.keycode
	if card.visible:
		get_viewport().set_input_as_handled()
		if k in [KEY_ESCAPE, KEY_F7, KEY_H]:
			_close()
		elif k >= KEY_1 and k <= KEY_5:
			_choose(k - KEY_1)
		elif k in [KEY_LEFT, KEY_UP, KEY_A]:
			_step(-1)
		elif k in [KEY_RIGHT, KEY_DOWN, KEY_D]:
			_step(1)
		elif k in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE] and speaker != "":
			_choose(_selected)
	elif _free_to_talk():
		var p := Player.find(get_tree(), multiplayer.get_unique_id())
		if not p or p.condition.dead:
			return
		if k == KEY_H:
			focus = nearest(p)
			if focus != "":
				get_viewport().set_input_as_handled()
				_pending = focus
				_request.rpc_id(1, focus, "start")
		elif k == KEY_F7:
			get_viewport().set_input_as_handled()
			_journal(0)


func _step(step: int) -> void:
	if speaker == "":
		_journal(_page + step)
	else:
		_select(posmod(_selected + step, _answers.size()))


func _close() -> void:
	if speaker != "":
		if is_instance_valid(_client):
			_client.set_meta("hablando", false)
		_client = null
		_request.rpc_id(1, speaker, "bye")
	speaker = ""
	_pending = ""
	station.crowd.talking = ""
	card.hide()
	if is_instance_valid(_book):
		_book.queue_free()
		_book = null
		Soundscape.page(get_tree())
	FrontDesk.inspecting = false
	Input.mouse_mode = _previous_mode


func _open() -> void:
	if not card.visible:
		_previous_mode = Input.mouse_mode
		_day = GameState.day
		FrontDesk.inspecting = true
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		hint.hide()
		card.show()
	for child in card.get_children():
		card.remove_child(child)
		child.queue_free()
	_answers.clear()


func _select(idx: int) -> void:
	_selected = idx
	for i in _answers.size():
		var btn := _answers[i]
		var seen: bool = _actions[i].size() > 2 and _actions[i][2]
		var ink: Color = Ink.BRASS if i == idx else (Color("#b4b1a9") if seen else Ink.MILK)
		btn.add_theme_color_override("font_color", ink)
		btn.text = ("›   " if i == idx else "    ") + str(i + 1) + "    " + _actions[i][1]


func _choose(idx: int) -> void:
	if idx < 0 or idx >= _actions.size():
		return
	if speaker == "":
		_journal(idx)
	else:
		_request.rpc_id(1, speaker, _actions[idx][0])


func _stage(who: String) -> int:
	return int(station.world.value("recados_anden", who, 0))


func _mail(who: String) -> String:
	for author: String in Voices.MAIL:
		if _stage(author) == 1 and Voices.MAIL[author][0] == who:
			return author
	return who if _stage(who) == 2 else ""


func _linked(who: String) -> bool:
	if not Voices.LINKS.has(who):
		return false
	var link: Array = Voices.LINKS[who]
	return (int(station.world.value("charla_" + link[0], "temas", 0)) & int(link[1])) != 0


func _options(who: String) -> Array:
	var bio: Array = Voices.PEOPLE[who]
	var bits := int(station.world.value("charla_" + who, "temas", 0))
	var out := []
	for i in 2:
		out.append([str(i), bio[2 + i * 2], bool(bits & (1 << i))])
	if who == "Zoya" or station.value("viajes", {}).has(who):
		out.append(["trip", "¿Cómo te fue ahí arriba?"])
		var p := Player.find(get_tree(), multiplayer.get_unique_id())
		if _has_bandage(p) and who not in station.value("equipados", []):
			out.append(["bandage", "Toma mi venda para la próxima salida."])
	if who in ["Lev", "Sasha"]:
		out.append(["outside", "¿Qué se oye por la radio de arriba?"])
	if _linked(who):
		out.append(["link", Voices.LINKS[who][2], bool(bits & 4)])
	var author := _mail(who)
	if author == who:
		out.append(["finish", "Traigo la respuesta de " + Voices.MAIL[who][0] + "."])
	elif author != "":
		out.append(["deliver", "Te traigo un recado de " + author + "."])
	elif Voices.MAIL.has(who) and bits > 0 and _stage(who) == 0:
		out.append(["offer", "¿Puedo hacer algo por ti?"])
	return out


func _hold(who: String, peer: int, stop: bool) -> void:
	if not station.crowd.actors.has(who):
		var visitor := _actor(who) as Customer
		if is_instance_valid(visitor):
			visitor.listening_until = 0 if stop else Time.get_ticks_msec() + 14500
		return
	var key := "pausa_" + who
	var old: Dictionary = station.world.state_of(key)
	var now := GameState.minute
	var delay := 0.
	if int(old.get("dia", 0)) == GameState.day:
		if float(old.hasta) > now and int(old.peer) != peer:
			return
		delay = station.crowd.delay(old, now)
	if stop and int(old.get("peer", 0)) != peer:
		return
	station.world.set_values(
		key,
		{
			"peer": peer,
			"dia": GameState.day,
			"inicio": now,
			"hasta": now + (0 if stop else 7),
			"retraso": delay
		}
	)


@rpc("any_peer", "call_local", "reliable")
func _request(who: String, action: String) -> void:
	var peer := multiplayer.get_remote_sender_id()
	var p := Player.find(get_tree(), peer)
	if not p or not Voices.PEOPLE.has(who):
		return
	_shops()
	if action == "bye":
		_hold(who, peer, true)
		return
	if p.condition.dead or is_inf(_distance(p, who, false)):
		return
	_hold(who, peer, false)
	if action == "keep":
		return
	var answer := _offer_bandage(who, p) if action == "bandage" else respond(who, action)
	if answer != "":
		_reply.rpc_id(peer, who, answer, action)


func _has_bandage(p: Player) -> bool:
	if not p or not p.held_item():
		return false
	var state := p.held_item().state
	return (
		state.data.id == &"vendas"
		and state.contamination <= 0.
		and state.condition > 0.
		and not state.bagged
	)


func _offer_bandage(who: String, p: Player) -> String:
	if not multiplayer.is_server() or not _has_bandage(p):
		return ""
	if not GameState.ecology.history.offer(GameState.ecology, who):
		return ""
	station.consume_held(p)
	station._sync_courier()
	return "La guardo en el bolsillo de fuera. Con los guantes no puedo abrir la mochila."


func respond(who: String, action: String) -> String:
	var bio: Array = Voices.PEOPLE[who]
	var key := "charla_" + who
	var history: Dictionary = station.world.state_of(key)
	var bits := int(history.get("temas", 0))

	if action == "outside" and who in ["Lev", "Sasha"]:
		return GameState.ecology.report()
	if action == "start":
		return _greet(who, bits, history)
	if action == "link" and _linked(who):
		station.world.set_value(key, "temas", bits | 4)
		return Voices.LINKS[who][3]
	if action in ["0", "1"]:
		var i := int(action)
		station.world.set_value(key, "temas", bits | (1 << i))
		var change := Voices.change(who, station)
		if change != "" and ((who == "Yuri" and i == 0) or (who in ["Dina", "Lidia"] and i == 1)):
			return change
		return bio[3 + i * 2]
	return _offer(who, bits, action)


func _traveler(who: String) -> String:
	var trip: Dictionary = station.value("viajes", {}).get(who, {})
	if trip.is_empty() or trip.story != "":
		return trip.get("story", "")
	if trip.loss != "":
		return "Hice el camino de vuelta en silencio. Echo de menos a %s." % trip.loss
	if trip.hurt > 0:
		return "Me duele al respirar. Ya le he pedido a Lidia que me mire."
	if trip.cargo <= 0:
		return "Alguien llegó antes. Ni rastro de lo que buscaba."
	if trip.delivered <= 0:
		return "Ya no cabe nada en el almacén. Guardé la carga para otra vez."
	return _delivery(who)


func _delivery(who: String) -> String:
	match who:
		"Matvéi":
			return "Llegaron las vendas. Lidia las guarda para los que vuelven sangrando."
		"Yegor":
			return "Trajimos las vendas debajo del abrigo. Ni una mancha de hollín."
		"Semyón":
			return "Hay filtros nuevos en el mercado. A veinticinco, hasta que se acaben."
		"Klim":
			return "Probé los filtros antes de entregarlos. Mira, por fin tengo la lengua rosa."
		"Román":
			return "Dejé las pilas con Yuri. Pregúntale si te guarda una."
	return "Llevé el hierro al taller. Yuri ya estaba cortando clavos cuando salí."


func _journey() -> String:
	var visit: Dictionary = station.value("zoya", {})
	if visit.is_empty():
		return ""
	if visit.story != "":
		return visit.story
	if visit.hurt > 0:
		return "Llegué a la escalera por mi pie. Lo que pasó después tendrás que preguntárselo a Lidia."
	if visit.doses > 0:
		return "Traje las ampollas enteras. Lidia las ha guardado para los que no pueden pagar."
	if visit.cargo > 0:
		return "El armario ya estaba lleno. Por una vez he podido dejar algo en la reserva."
	return "Ni una gasa. Alguien había abierto hasta los sobres pequeños."


func _greet(who: String, bits: int, history: Dictionary) -> String:
	var key := "charla_" + who
	var bio: Array = Voices.PEOPLE[who]
	var later := bits != 0 and int(history.get("dia", GameState.day)) < GameState.day
	var change := Voices.change(who, station)
	station.world.set_values(key, {"dia": GameState.day, "cambio": change})
	if change != "" and history.get("cambio", "") != change:
		return change
	if who == "Zoya" and station.value("zoya", {}).get("hurt", 0) > 0:
		return "No le digas a Lidia que ya me he puesto las botas. Me va a reñir."
	if later and not history.get("novedad", false):
		station.world.set_value(key, "novedad", true)
		return bio[6]
	if _stage(who) == 3:
		return Voices.MAIL[who][4]
	if _stage(who) == 1:
		return Voices.MAIL[who][1]
	return change if change != "" else bio[1]


func _offer(who: String, bits: int, action: String) -> String:
	if action == "trip":
		return _journey() if who == "Zoya" else _traveler(who)
	if action == "offer" and Voices.MAIL.has(who) and bits and _stage(who) == 0:
		return Voices.MAIL[who][1]
	if action == "accept" and Voices.MAIL.has(who) and bits and _stage(who) == 0:
		station.world.set_value("recados_anden", who, 1)
		return Voices.THANKS[who]
	return _deliver(who, action)


func _deliver(who: String, action: String) -> String:
	var author := _mail(who)
	if author == "":
		return ""
	if action == "deliver" and author != who:
		station.world.set_value("recados_anden", author, 2)
		return Voices.MAIL[author][3]
	if action == "finish" and author == who:
		station.world.set_value("recados_anden", author, 3)
		GameState.add_rubles(TIP)
		GameState.record("encargo", "Recado de " + author, TIP)
		return Voices.MAIL[author][4]
	return ""


@rpc("authority", "call_local", "reliable")
func _reply(who: String, words: String, action: String = "") -> void:
	if speaker != who and (_pending != who or card.visible or not _free_to_talk()):
		return
	_pending = ""
	speaker = who
	if action in ["accept", "deliver"]:
		Soundscape.page(get_tree())
	_lease = GameState.minute + 4.
	station.crowd.talking = who
	var a := _actor(who)
	if a is Customer:
		_client = a
		a.set_meta("hablando", true)
	_actions = _options(who)
	if Voices.MAIL.has(who) and _stage(who) == 0 and words == Voices.MAIL[who][1]:
		_actions = [["accept", "Cuenta conmigo."], ["start", "Ahora no puedo."]]
	_open()
	var shade := Ink.shade(card, false)
	shade.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	shade.offset_top = -450
	shade.modulate.a = .86
	var foot := 42 + _actions.size() * 44
	var quote := Ink.caption(card, foot + 14, 34)
	quote.text = words
	var name_tag := Ink.caption(card, foot + 107, 26)
	name_tag.text = who
	Ink.text(name_tag, &"rotulo", 26, Ink.BRASS)
	for i in _actions.size():
		var btn := Button.new()
		card.add_child(btn)
		btn.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
		btn.offset_left = -595
		btn.offset_right = 595
		btn.offset_top = -foot + 44 * i
		btn.offset_bottom = btn.offset_top + 44
		Ink.button(btn, &"texto_negrita", 29)
		btn.focus_mode = Control.FOCUS_NONE
		btn.mouse_entered.connect(_select.bind(i))
		btn.pressed.connect(_choose.bind(i))
		_answers.append(btn)
	_select(0)
	if _fade:
		_fade.kill()
	card.modulate.a = 0.
	_fade = create_tween()
	_fade.tween_property(card, "modulate:a", 1., .14)


func _journal(page: int) -> void:
	var camera := get_viewport().get_camera_3d()
	if not camera:
		return
	_pending = ""
	_page = posmod(page, 3)
	_actions = ["Llegadas", "Recados", "Conocidos"]
	if not is_instance_valid(_book):
		_open()
		_book = Book.new()
		_book.bind(camera, self)
	_book.read(_page)


func _where(who: String) -> String:
	if who == "Zina":
		return "Puesto de sopa"
	if who in Voices.CLIENTS.values():
		return "Ventanilla"
	var actor: Node3D = station.crowd.actors.get(who)
	if not actor or not actor.visible:
		return "Ver llegadas"
	var pos := actor.position
	if station.crowd.jobs.get(who) in ["walk", "soup", "haul"]:
		return "En camino"
	return _area(pos)


func _area(pos: Vector3) -> String:
	if pos.z < 10.:
		return "Pasillo"
	if pos.z > 21.:
		return "Coche 03" if pos.x < 0 else "Coche 05"
	if pos.x > 26.:
		return "Turbina"
	if pos.x < -23. and pos.z > 15.:
		return "Guardia"
	if pos.z > 15.4:
		return "Andén"
	return _counter(pos.x)


func _counter(x: float) -> String:
	if x < -15.:
		return "Enfermería"
	if x < -6.:
		return "Bar"
	if x < 0.:
		return "Comedor"
	return "Mercado" if x < 15. else "Taller"

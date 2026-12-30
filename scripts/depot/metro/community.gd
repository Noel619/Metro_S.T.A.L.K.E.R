extends Fixture
## Las decisiones del barrio se guardan junto con la consigna. El horario y
## la puesta en escena se deducen del reloj común, incluso al regresar de arriba.
const Teams = preload("res://scripts/world/companies.gd")
const Shifts = preload("res://scripts/depot/metro/shifts.gd")
const Platform = preload("res://scripts/depot/metro/platform.gd")
const Crowd = preload("res://scripts/depot/metro/neighbours.gd")
const Air = preload("res://scripts/depot/metro/ambient.gd")
const POOR := "No hay suficientes rublos en la caja."
const DESKS = {
	"sopa": [Vector3(-2.7, 1.22, 14.46), "GUISO   8 ₽", "Comer  ·  8 ₽"],
	"filtro": [Vector3(2.7, 1.22, 14.46), "FILTRO  40 ₽", "Comprar  ·  40 ₽"],
	"cura": [Vector3(-17.76, 1.26, 14.07), "CURAS   15 ₽", "Tratamiento  ·  15 ₽"],
	"pieza": [Vector3(17.76, 1.26, 14.07), "YURI", "Recoger fusible"],
	"central": [Vector3(37.54, 1.42, 17.5), "TURBINA  2", "Instalar fusible"],
	"pase": [Vector3(-24.37, 1.32, 16.49), "PASES", "Pedir pase"],
	"reserva": [Vector3(-37.69, 1.42, 17.5), "RESERVA", "Recoger suministros"],
	"camas": [Vector3(-10.6, 1.37, 24.12), "MANTAS   12 ₽", "Donar mantas  ·  12 ₽"],
	"familia": [Vector3(10.6, 1.37, 24.12), "VERA", "Preguntar por Antón"],
	"auxilio": [Vector3(-21.54, 1.08, 11.92), "FONDO   20 ₽", "Pagar curas  ·  20 ₽"]
}
var board: Array[Label3D] = []
var gate: StaticBody3D
var crowd: Node3D
var air: Node3D
var conversations
var _message: Label
var _market: Label3D
var _cost: Label3D
var _duration := 0.
var _glance := 0.
var _focus := ""
var _renewed: Node3D
var _aid: Node3D
var _vials: Array[Node3D] = []
var _pilot: StandardMaterial3D
var _last_day := -1
var _last_visit_check := -2
var _cooldown: Dictionary = {}


func _init() -> void:
	fixture_id = "anden"


func build(passage: Node3D) -> void:
	var site = Platform.new(self, "Anden")
	site.build(passage)
	var tavern = preload("res://scripts/depot/metro/tavern.gd").new(self, "Bar")
	tavern.furnish()
	var notices = Platform.new(self, "Turnos")
	for id: String in DESKS:
		var p: Vector3 = DESKS[id][0]
		var turn := 0.
		if id in ["camas", "familia"]:
			turn = PI
		if id == "central":
			turn = -PI / 2
		if id == "reserva":
			turn = PI / 2
		var box := BoxShape3D.new()
		box.size = Vector3(1.24, .68, .21)
		var area := add_reach_area(box, p, "Servicio_" + id)
		area.rotation.y = turn
		var ink = Platform.new(area, id)
		ink.panel(
			Vector3.ZERO,
			1.09,
			str(DESKS[id][1]),
			false,
			ink.JADE if id != "auxilio" else ink.RED,
			.38
		)
		if id == "filtro":
			_market = area.get_child(-1) as Label3D
		if id == "cura":
			_cost = area.get_child(-1) as Label3D
		if id in ["camas", "familia", "reserva"]:
			ink.box(Vector3(0, 0, -.12), Vector3(.97, .29, .23), ink.WOOD)
		elif id == "auxilio":
			ink.box(Vector3(0, -.62, 0), Vector3(.045, .89, .045), ink.METAL)
			ink.box(Vector3(0, -1.05, 0), Vector3(.43, .06, .25), ink.METAL)
		elif id != "central":
			ink.box(Vector3(0, -.28, -.124), Vector3(.08, .22, .32), ink.METAL)
		ink.finish()
		add_use(area, &"usar", id).focus_changed.connect(_aim.bind(id))
	_generator(notices)
	_gate(notices)
	notices.finish()
	_changes()
	_dispensary()
	var canvas := CanvasLayer.new()
	add_child(canvas)
	canvas.layer = 5
	_message = preload("res://scripts/ui/ink.gd").caption(canvas, 87)
	crowd = Crowd.new()
	crowd.name = "Vecindario"
	add_child(crowd)
	air = Air.new()
	air.name = "Ambiente"
	add_child(air)
	conversations = preload("res://scripts/depot/metro/talk.gd").new()
	conversations.name = "Voces"
	add_child(conversations)
	_refresh()


func _generator(site: RefCounted) -> void:
	site.box(Vector3(37.76, 1.47, 17.5), Vector3(.21, 1.92, 1.64), site.JADE)
	_pilot = StandardMaterial3D.new()
	_pilot.emission_enabled = true
	_pilot.emission_energy_multiplier = 2.6
	for z in [17.13, 17.5, 17.87]:
		var lens := MeshInstance3D.new()
		var bulb := SphereMesh.new()
		bulb.radius = .08
		bulb.height = .16
		lens.mesh = bulb
		lens.position = Vector3(37.61, 2.08, z)
		lens.material_override = _pilot
		add_child(lens)
	for i in 8:
		site.box(Vector3(37.635, .88, 16.98 + .146 * i), Vector3(.087, .41, .062), site.INK)
		site.box(Vector3(37.58, .93, 16.98 + .146 * i), Vector3(.11, .12, .073), site.GOLD)


func _gate(site: RefCounted) -> void:
	gate = StaticBody3D.new()
	gate.name = "RejaReserva"
	add_child(gate)
	gate.position = Vector3(-29, 0, 17.5)
	var block := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(.13, 3.14, 3.4)
	block.shape = box
	block.position.y = 1.56
	gate.add_child(block)
	var steel = Platform.new(gate, "Reja")
	for i in range(-8, 9):
		steel.box(Vector3(0, 1.54, i * .18), Vector3(.054, 3.08, .058), steel.METAL)
	for y in [.1, 1., 2.05, 3.04]:
		steel.box(Vector3(0, y, 0), Vector3(.13, .1, 3.33), steel.RUST)
	steel.finish()
	for i in [-1, 1]:
		site.box(Vector3(-29, 1.5, 17.5 + i * 1.49), Vector3(.36, 3, .18), site.GOLD)
	var panel := Node3D.new()
	panel.position = Vector3(.11, 1.66, 0)
	panel.rotation.y = PI * .5
	gate.add_child(panel)
	var stop = Platform.new(panel, "Alto")
	stop.panel(Vector3.ZERO, 2.23, "ALTO   •   PIDE PASE", false, stop.RED, .45)
	stop.finish()


func _changes() -> void:
	_renewed = Node3D.new()
	add_child(_renewed)
	var house = Platform.new(_renewed, "Abrigo")
	for i in 6:
		var x: float = -18.6 + [0, 3, 6, 10, 13, 16][i]
		house.box(Vector3(x + .23, .68, 23.79), Vector3(1.28, .14, .79), house.RED)
		house.box(Vector3(x + .23, .48, 23.34), Vector3(1.28, .5, .07), house.RED)
		house.box(Vector3(x + .23, .54, 23.29), Vector3(1.23, .046, .04), house.GOLD)
	house.panel(Vector3(-10.6, 1.95, 24.16), 2.5, "GRACIAS, VECINO", true, house.RUST, .36)
	house.finish()
	_aid = Node3D.new()
	add_child(_aid)
	var clinic = Platform.new(_aid, "Botiquin")
	clinic.panel(Vector3(-20, 1.43, 10.68), 2.3, "ALTA MÉDICA", false, clinic.JADE, .45)
	for i in 3:
		clinic.prop("botiquin", Vector3(-18.3 + i * .41, 1.05, 13.39))
	clinic.finish()


## El estante de Lidia es también el inventario visible de la última entrega.
func _dispensary() -> void:
	var rack = Platform.new(self, "Botica")
	rack.box(Vector3(-17.23, 1.64, 10.50), Vector3(2.79, 1.23, .09), rack.WOOD)
	for x in [-18.54, -15.92]:
		rack.box(Vector3(x, 1.66, 10.63), Vector3(.087, 1.39, .31), rack.JADE)
	for y in [1.07, 1.62, 2.24]:
		rack.box(Vector3(-17.23, y, 10.64), Vector3(2.71, .058, .32), rack.JADE)
		rack.box(Vector3(-17.23, y + .035, 10.79), Vector3(2.71, .067, .029), rack.METAL)
	for i in 10:
		var p := Vector3(-18.29 + i * .235, 1.655, 10.645)
		var height := .12 + (i % 4) * .04
		rack.box(
			p + Vector3.UP * height * .5,
			Vector3(.19, height, .235),
			rack.CREAM if i % 3 else rack.PAPER
		)
		rack.box(
			p + Vector3(0, height * .55, .121),
			Vector3(.168, .033, .01),
			rack.RED if i % 3 else rack.PATINA
		)
	rack.prop("vendas", Vector3(-16.21, 1.106, 10.64), .27)
	rack.prop("botiquin", Vector3(-18.23, 1.106, 10.62), .18)
	rack.prop("libro_cuentas", Vector3(-17.98, 1.044, 13.52), .37)
	rack.prop("taza_esmaltada", Vector3(-18.65, 1.04, 13.55), .21)
	rack.cable(Vector3(-18.64, 2.41, 10.55), Vector3(-15.81, 2.78, 10.53), .23)
	rack.rod(Vector3(-16.21, 2.72, 10.54), Vector3(-16.21, 2.41, 11.37), .049, rack.METAL)
	rack.lamp(Vector3(-16.21, 2.16, 11.37), Color("#ffdcb0"), .86, 2.6, true)
	rack.box(Vector3(-16.21, 2.44, 11.37), Vector3(.37, .054, .28), rack.JADE)
	rack.finish()
	for i in 4:
		var vial := Node3D.new()
		vial.name = "Dosis%d" % (i + 1)
		add_child(vial)
		_vials.append(vial)
		vial.position = Vector3(-17.79 + i * .35, 1.105, 10.653)
		var dose = Platform.new(vial, "Ampollas")
		dose.box(Vector3(0, .066, 0), Vector3(.30, .132, .19), dose.PAPER)
		for j in 3:
			var p := Vector3(-.09 + j * .09, .187, 0)
			dose.box(p, Vector3(.063, .12, .074), dose.PATINA)
			dose.box(p + Vector3.UP * .088, Vector3(.033, .068, .037), dose.PATINA)
			dose.box(p + Vector3.UP * .128, Vector3(.04, .022, .04), dose.GOLD)
		for size: Vector3 in [Vector3(.097, .029, .01), Vector3(.029, .097, .01)]:
			dose.box(Vector3(0, .062, .097), size, dose.RED)
		dose.finish()


func _refresh() -> void:
	if gate == null:
		return
	var opened := bool(value("llave", false))
	_pilot.emission = Color("#76ffba") if value("luz", false) else Color("#ff4d24")
	gate.visible = not opened
	gate.collision_layer = 0 if opened else 1
	_renewed.visible = has_changed("abrigo")
	for i in _vials.size():
		_vials[i].visible = i < value("dosis", 0)
	if _market:
		_market.text = "FILTRO  %d ₽" % _filter_price()
	if _cost:
		_cost.text = "CURAS   GRATIS" if _sponsored() else DESKS.cura[1]
	_aid.visible = has_changed("rescate")
	for i in board.size():
		var t := Shifts.visit_time(GameState.day, i)
		var crew: Array = Shifts.PAIRS[Shifts.arrival_day(GameState.day, i)]
		board[i].text = "%02d:%02d   %-8s" % [t / 60, t % 60, crew[2]]


func has_changed(key: String) -> bool:
	return int(value(key, 999999)) < GameState.day


func _aim(active: bool, id: String) -> void:
	if active:
		if id != _focus:
			_glance = 0.
		_focus = id
	elif _focus == id:
		_focus = ""


func _process(delta: float) -> void:
	if not _message:
		return
	if is_authority() and _last_visit_check != GameState.ecology.tick:
		_last_visit_check = GameState.ecology.tick
		_sync_courier()
	if _last_day != GameState.day:
		_last_day = GameState.day
		_refresh()
	_duration -= delta
	_glance += delta
	_message.offset_bottom = -137 if Settings.captions else -72
	_message.offset_top = _message.offset_bottom - 86
	_message.modulate.a = 1.
	if _duration <= 0:
		_message.text = ""
		if _focus != "" and Settings.interaction_cues and _glance < 3.4:
			_message.modulate.a = (
				smoothstep(.1, .32, _glance) * (1. - smoothstep(2.7, 3.4, _glance))
			)
			_message.text = (
				OS.get_keycode_string(Settings.bindings.interact) + "   ·   " + _prompt(_focus)
			)
		elif _focus == "" and crowd and not conversations.hint.visible:
			_message.text = crowd.overheard

	_message.visible = (
		not FieldHelp.is_open()
		and not FrontDesk.inspecting
		and not CloseUp.is_open()
		and not NotebookView.is_open()
		and not LockpickView.is_open()
		and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
		and not Input.is_action_pressed(&"watch")
	)


## Sólo viaja por red el parte del regreso. El exterior sigue en el anfitrión.
func _sync_courier() -> void:
	var sim := GameState.ecology
	var courier: Dictionary = sim.actors.get("savia", {})
	var visit: Dictionary = {}
	if courier.get("mode", "") == "descanso" and courier.has("visit") and courier.until > sim.tick:
		visit = courier.visit.merged({"until": courier.until}, true)
	var supplied := []
	var visits := {}
	for traveler: String in Teams.VISITORS:
		var spec: Array = Teams.VISITORS[traveler]
		var unit: Dictionary = sim.actors.get(spec[0], {})
		if unit.get("mode", "") != "descanso" or unit.until <= sim.tick:
			continue
		var person := traveler.trim_suffix(" del Norte")
		if not unit.get("visit", {}).has(person):
			continue
		var info: Dictionary = unit.visit[person].duplicate()
		info.until = unit.until
		info.post = spec[3]
		info.delay = 2.3 if person == Teams.ROSTER[spec[0]][2] else 0.
		visits[traveler] = info
	for unit: Dictionary in sim.actors.values():
		if unit.kind != "viajeros":
			continue
		for member: Dictionary in unit.members:
			if member.get("bandage", false):
				supplied.append(Teams.alias_for(member.name))
	var losses := []
	for traveler: String in sim.history.fallen:
		losses.append(Teams.alias_for(traveler))
	var state := {
		"bajas": losses,
		"equipados": supplied,
		"zoya": visit,
		"dosis": sim.medicine,
		"viajes": visits,
		"suministros": sim.history.stores.duplicate()
	}
	for field: String in state:
		if value(field, null) != state[field]:
			set_values(state)
			break


func _filter_price() -> int:
	return 25 if value("suministros", {}).get("filtros", 0) > 0 else 40


func _sponsored() -> bool:
	return has_changed("abrigo") or value("dosis", 0) > 0


func _prompt(id: String) -> String:
	var hint: String = DESKS[id][2]
	if id == "filtro":
		hint = "Comprar  ·  %d ₽" % _filter_price()
	if id == "cura" and _sponsored():
		hint = "Tratamiento gratuito"
	if id == "pase" and not value("luz", false):
		hint = "Consultar a la guardia"
	if id == "central" and value("luz", false):
		hint = "Comprobar el circuito de emergencia"
	if id == "pieza" and value("fusible", false):
		hint = "Preguntar a Yuri por el circuito"
		var stock: Dictionary = value("suministros", {})
		if value("luz", false) and (stock.get("pilas", 0) > 0 or stock.get("hierro", 0) > 0):
			hint = "Recoger una pila" if stock.get("pilas", 0) > 0 else "Recoger clavos"
	if id == "camas" and value("abrigo", 0):
		hint = "Leer la nota de los vecinos"
	if id == "auxilio" and value("rescate", 0):
		hint = "Consultar el parte médico"
	if int(value(id + "_dia", 0)) == GameState.day:
		hint = "Consultar el siguiente reparto"
	return hint


func _on_used(p: Player, action: StringName) -> void:
	var id := String(action)
	if not DESKS.has(id) or p.condition.dead or p.held_item() != null:
		return
	var here := p.eye_position()
	var to: Vector3 = DESKS[id][0]
	if here.distance_to(to) > Player.REACH + .34:
		return
	var ray := PhysicsRayQueryParameters3D.create(here, to, 1, [p.get_rid()])
	if not get_world_3d().direct_space_state.intersect_ray(ray).is_empty():
		return
	if Time.get_ticks_msec() < int(_cooldown.get(p.peer_id, 0)):
		return
	_cooldown[p.peer_id] = Time.get_ticks_msec() + 450
	_reply.rpc_id(p.peer_id, visit(p, id))


@rpc("authority", "call_local", "reliable")
func _reply(words: String) -> void:
	_message.text = words
	_duration = 5.4
	Soundscape.page(get_tree())


func _pay(price: int, concept: String) -> bool:
	if not GameState.try_spend(price):
		return false
	if price > 0:
		GameState.record("compra", concept, -price)
	return true


func visit(p: Player, id: String) -> String:
	if not multiplayer.is_server():
		return ""
	var day := GameState.day
	if int(value(id + "_dia", 0)) == day:
		return "Ya se repartió la ración de hoy. Vuelve mañana."
	var result := ""
	match id:
		"sopa":
			result = _guiso(day)
		"filtro", "reserva":
			result = _reparto(p, id, day)
		"cura":
			result = _consulta(p)
		"pieza":
			result = _taller(p, day)
		"central":
			result = _central(id)
		"pase":
			result = _guardia()
		"camas":
			result = _mantas(day)
		"auxilio":
			result = _intervencion(day)
		"familia":
			result = _familia()
	return result


func _guiso(day: int) -> String:
	if GameState.fed_today >= 1.:
		return "Ya has comido. Deja algo para la cola."
	if not _pay(8, "Guiso del andén"):
		return POOR
	GameState.eat(.75)
	set_value("sopa_dia", day)
	return "Elena   ·   Hoy lleva patata. Come antes de que se enfríe."


func _reparto(p: Player, id: String, day: int) -> String:
	var store := id == "reserva"
	if store and not value("llave", false):
		return "Necesitas el pase de la guardia."
	var stock: Dictionary = GameState.ecology.history.stores
	var price := 25 if stock.get("filtros", 0) > 0 else 40
	if not store and GameState.rubles < price:
		return POOR
	var product := &"filtro" if not store or day % 2 == 0 else &"vendas"
	if not world_items().give(p, product):
		return "Necesitas las manos libres."
	if not store:
		_pay(price, "Filtro del mercado")
	if product == &"filtro" and stock.get("filtros", 0) > 0:
		stock.filtros -= 1
		_sync_courier()
	set_value(id + "_dia", day)
	return "Reparto   ·   " + ("Vendas" if product == &"vendas" else "Filtro de máscara")


func _consulta(p: Player) -> String:
	var health := Exposure.state(p.slot)
	if health.dose <= 0 and health.gas <= 0 and p.condition.blood >= 1 and not p.condition.bleeding:
		return "Lidia   ·   Estás bien. Si puedes ayudar al herido, mira el fondo médico."
	var stock: Dictionary = GameState.ecology.history.stores
	var covered: bool = (
		(p.condition.bleeding or p.condition.blood < 1.) and stock.get("vendas", 0) > 0
	)
	var delivery := not has_changed("abrigo") and GameState.ecology.medicine > 0
	covered = covered and not delivery and not has_changed("abrigo")
	if delivery:
		GameState.ecology.medicine -= 1
		_sync_courier()
	elif covered:
		stock.vendas -= 1
		_sync_courier()
	elif not _pay(0 if has_changed("abrigo") else 15, "Enfermería"):
		return POOR
	health.dose = maxf(0, health.dose - 25.)
	health.gas = 0.
	p.condition.wounds.clear()
	p.condition.set_state.rpc(1., false, false)
	GameState.push()
	if covered:
		return "Lidia   ·   La venda la trajeron los Ferroviarios. Hoy invita la casa."
	if delivery:
		return "Lidia   ·   Esto lo trajo Zoya. Guarda el dinero y descansa."
	return "Lidia   ·   Heridas cerradas. La dosis ha bajado. Descansa."


func _taller(p: Player, day: int) -> String:
	if value("luz", false):
		var stock: Dictionary = GameState.ecology.history.stores
		for job: String in ["pilas", "hierro"]:
			if stock.get(job, 0) <= 0:
				continue
			var product := &"pila_petaca" if job == "pilas" else &"clavos"
			if not world_items().give(p, product):
				return "Necesitas las manos libres."
			stock[job] -= 1
			set_value("pieza_dia", day)
			_sync_courier()
			return (
				"Yuri   ·   Una pila de Román."
				if job == "pilas"
				else "Yuri   ·   Clavos hechos con el hierro de Galina."
			)
		return "Yuri   ·   La central aguanta gracias a ti. Ve a la guardia."
	set_value("fusible", true)
	return "Yuri   ·   Llevas el fusible. Instálalo al fondo del túnel este, junto al taller."


func _central(id: String) -> String:
	if value("luz", false):
		return "Circuito estable. La guardia tiene tu pase, al oeste."
	if not value("fusible", false):
		return "Fusible fundido. Pide uno a Yuri en el taller."
	set_value("luz", true)
	Soundscape.sound(get_tree(), DESKS[id][0], 16, &"palanca")
	return "Luz restablecida. Recoge tu pase en la guardia al otro extremo del andén."


func _guardia() -> String:
	if not value("luz", false):
		return "Sasha   ·   Ayuda a Yuri con la luz en el taller del este y te abro la reserva."
	set_value("llave", true)
	return "Sasha   ·   Te recuerdo. Pasa al túnel oeste y recoge el suministro del día."


func _mantas(day: int) -> String:
	if value("abrigo", 0):
		return (
			"Lidia   ·   Gracias por las mantas. Desde mañana las curas corren de mi cuenta."
			if not has_changed("abrigo")
			else "Lidia   ·   Dormimos calientes. En la enfermería no tendrás que pagar."
		)
	if not _pay(12, "Mantas del dormitorio"):
		return POOR
	set_value("abrigo", day)
	return "Esta noche coserán las mantas. Vuelve mañana a ver a Lidia."


func _intervencion(day: int) -> String:
	if value("rescate", 0):
		return (
			"Vera   ·   Ayer le diste otra oportunidad. Está en el coche 05."
			if has_changed("rescate")
			else "Lidia   ·   Está estable. Mañana podrá ir a casa."
		)
	if not _pay(20, "Curas de Antón"):
		return POOR
	set_value("rescate", day)
	return "Lidia   ·   Guardaré las vendas para Antón. Su familia vive en el coche 05."


func _familia() -> String:
	if has_changed("rescate"):
		if value("premio", false):
			return "Vera   ·   Antón vuelve a caminar. Aquí tienes una familia."
		GameState.add_rubles(28)
		GameState.record("encargo", "Regreso de Antón", 28)
		set_value("premio", true)
		return "Vera   ·   Trajiste a mi hermano de vuelta. Toma su paga de campo.   +28 ₽"
	return "Vera   ·   Antón está herido. Pregunta por el fondo médico junto a la camilla."

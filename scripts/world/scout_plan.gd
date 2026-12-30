class_name ScoutPlan
extends RefCounted
## El planificador recibe solo pruebas percibidas, nunca una referencia al jugador.
const VALID := ["ruido", "vista", "puerta", "huellas", "tiza", "ausencia", "rastro", "señuelo"]
var evidence: Array = []
var memory: Dictionary = {}
var next_id := 1
var history: Array = []
var _alerts: Dictionary = {}
var _search_id := -1
var _bearing := Vector2.UP


## Requiere además la prueba de oclusión del nivel. Al caminar de espaldas al
## viajero solo se le distingue a quemarropa o tras girarse hacia un ruido.
static func can_spot(
	facing: Vector2, offset: Vector2, reach: float, lamp: bool, alert: bool
) -> bool:
	var distance := offset.length()
	if distance > reach and not lamp:
		return false
	if distance <= 2.8:
		return true
	var limit := -.2 if alert else (.0 if lamp else .32)
	return facing.dot(offset / distance) >= limit


func alerted(now: float) -> bool:
	for clue: Dictionary in evidence:
		if clue.kind in ["vista", "ruido", "señuelo"] and now - clue.time < 5.:
			return true
	return false


func escape(origin: Vector2, now: float) -> Vector2:
	for i in range(evidence.size() - 1, -1, -1):
		var clue: Dictionary = evidence[i]
		if clue.kind not in ["ruido", "señuelo"]:
			continue
		var age: float = now - clue.time
		if age > 4.:
			break
		if age > 2.4:
			return origin
		var away := (origin - Vector2(clue.where)).normalized()
		return origin + (Vector2.UP if away.is_zero_approx() else away) * 7.
	return Vector2.INF


func observe(kind: String, position: Vector2, seconds: float, exact := false) -> void:
	if not VALID.has(kind) or not position.is_finite():
		return
	var key := "%d_%d" % [floori(position.x / 18), floori(position.y / 18)]
	if (
		not exact
		and evidence.size() > 0
		and evidence.back().kind == kind
		and evidence.back().tile == key
		and seconds - float(evidence.back().time) < 1.5
	):
		if kind == "vista":
			# El último punto visto sigue al viajero incluso dentro de la misma manzana.
			evidence.back().where = position
			evidence.back().time = seconds
		return
	if kind == "vista" or kind == "huellas":
		var visit: Dictionary = memory.get(key, {"hits": 0, "last": -90})
		if seconds - float(visit.last) > 45:
			visit.hits += 1
			visit.last = seconds
			memory[key] = visit
	evidence.append({"kind": kind, "where": position, "tile": key, "time": seconds, "id": next_id})
	next_id += 1
	if evidence.size() > 18:
		evidence.pop_front()


func decide(now: float, fatigue: float, fear: float) -> Dictionary:
	var best: Dictionary = {}
	var score := -1.0
	for e: Dictionary in evidence:
		var age := now - float(e.time)
		var weight := float(
			(
				{
					"vista": 12,
					"huellas": 6,
					"ruido": 8,
					"puerta": 5,
					"tiza": 4,
					"ausencia": 3,
					"rastro": 7,
					"señuelo": 9
				}
				. get(e.kind, 0)
			)
		)
		var lifetime := 14. if e.kind == "vista" else (7.5 if e.kind == "ruido" else 24.)
		if age >= 0 and age < lifetime and weight - age * .46 > score:
			score = weight - age * .46
			best = e
	if best.is_empty():
		return {}
	var mode := "investigar"
	if fatigue > 92 or fear > .7:
		mode = "retirada"
	elif best.kind == "vista" and now - float(best.time) < 2.2:
		mode = "rodear"
	elif int(memory.get(best.tile, {}).get("hits", 0)) >= 2:
		mode = "emboscada"
	var task := {
		"mode": mode,
		"where": best.where,
		"why": best.id,
		"kind": best.kind,
		"time": now,
		"observed": best.time
	}
	history.append(task.duplicate())
	if history.size() > 60:
		history.pop_front()
	return task


## Descompone una orden en dos tareas complementarias. El relevo cambia quién
## cubre y quién busca. Los puntos se calculan a partir de la última prueba.
static func split(task: Dictionary, origin: Vector2, relay: bool) -> Array[Vector2]:
	var point: Vector2 = task.where
	var forward := origin.direction_to(point)
	if forward == Vector2.ZERO:
		forward = Vector2.UP
	var flank := forward.orthogonal()
	var goals: Array[Vector2] = [point, point + flank * 3]
	match task.mode:
		"retirada":
			goals = [origin - forward * 9, origin - forward * 8 + flank * 2]
		"emboscada":
			goals = [point + flank * 4, point - flank * 4 + forward * 3]
		"rodear":
			goals = [point, point + forward * 2.4 - flank * 2.7]
		"investigar":
			goals[1] = point - forward * 3.8 + flank * 1.8
	if relay:
		goals.reverse()
	return goals


func justified(task: Dictionary) -> bool:
	if task.is_empty() or not history.has(task):
		return false
	for entry: Dictionary in evidence:
		if entry.id == task.why:
			return (
				entry.where == task.where
				and entry.kind == task.kind
				and task.observed == entry.time
				and task.time >= entry.time
				and task.time - entry.time < 24
			)
	return false


## Red jerárquica de tareas. Las dos ramas producen acciones con el mismo
## origen sensorial. Una salida observada también conserva su propia prueba.
func tactics(task: Dictionary, origin: Vector2, relay: bool, armed: bool, bait: bool) -> Array:
	if not justified(task) or task.mode in ["avisar", "atacar"]:
		return []
	var exit_record: Dictionary = {}
	for e: Dictionary in evidence:
		var age: float = task.time - e.time
		if e.kind == "puerta" and age >= 0 and age < 24 and e.where.distance_to(task.where) < 12:
			exit_record = e
	var approach: Vector2 = task.where if exit_record.is_empty() else exit_record.where
	var pair := split(task, origin, false)
	if task.mode == "investigar" and task.kind == "vista":
		# Un eje fijo evita que los objetivos giren con el explorador al pasar
		# junto al último contacto. El vigía sigue cubriendo la puerta si la vio.
		if _search_id != task.why:
			_search_id = task.why
			_bearing = origin.direction_to(task.where)
			if _bearing.is_zero_approx():
				_bearing = Vector2.UP
		var open := smoothstep(3., 9., task.time - task.observed)
		var side := _bearing.orthogonal()
		pair[0] = task.where + (_bearing * 4. - side * 5.) * open
		pair[1] = task.where - _bearing * 2.8 + side * (2. + 4. * open)
	var order := {"why": task.why, "exit": exit_record.get("id", 0)}
	var sequence: Array = []
	if task.mode == "emboscada" and not armed:
		sequence.append(_action("acercarse", approach, order))
		sequence.append(_action("tender", approach, order))
		if bait:
			sequence.append(_action("cebar", approach, order))
	var point := pair[1]
	if not exit_record.is_empty() and task.mode != "retirada":
		point = approach.move_toward(origin, 1.1)
	var main := _action("buscar", pair[0], order)
	var guard := _action("cubrir", point, order)
	if task.mode == "retirada":
		main.verb = "retroceder"
		guard.verb = "retroceder"
	elif task.mode == "rodear" and exit_record.is_empty():
		guard.verb = "flanquear"
	elif task.mode == "emboscada":
		main.verb = "esperar"
	sequence.append(guard if relay else main)
	sequence.append(main if relay else guard)
	return sequence


static func _action(verb: String, point: Vector2, reason: Dictionary) -> Dictionary:
	return {"verb": verb, "pos": point, "why": reason.why, "exit": reason.exit}


## No se guardan Vector2 en JSON. El reloj absoluto descarta las pistas viejas.
func remember(now: float) -> Array:
	var entries := []
	for e: Dictionary in evidence:
		if now - e.time < 24:
			entries.append([e.kind, e.where.x, e.where.y, e.time])
	return entries


func recall(entries: Array, now: float) -> void:
	for e: Array in entries:
		if e.size() == 4 and now >= e[3] and now - e[3] < 24:
			observe(e[0], Vector2(e[1], e[2]), e[3])


## Se exige visión directa también al atacar. Un aviso a un viajero no
## autoriza el golpe al compañero que entra en escena después.
func contact(
	observer: String, peer: int, at: Vector2, now: float, distance: float, clear: bool, reach: float
) -> String:
	var tag := "%s/%d" % [observer, peer]
	if not clear or distance > reach or not at.is_finite():
		_alerts.erase(tag)
		return ""
	var first: float = _alerts.get(tag, -INF)
	var elapsed := now - first
	if elapsed < .9:
		return ""
	observe("vista", at, now, true)
	var verdict := "avisar" if elapsed >= 2.0 else "atacar"
	if verdict == "avisar":
		_alerts[tag] = now
	else:
		_alerts.erase(tag)
	var proof: Dictionary = evidence.back()
	history.append(
		{
			"mode": verdict,
			"peer": peer,
			"observer": observer,
			"where": at,
			"why": proof.id,
			"kind": "vista",
			"observed": proof.time,
			"time": now
		}
	)
	if history.size() > 60:
		history.pop_front()
	return verdict

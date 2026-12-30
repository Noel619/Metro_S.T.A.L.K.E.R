extends RefCounted
## Memoria de movimiento de la manada. Solo dos vistas sucesivas del mismo
## viajero permiten anticiparlo. Un aviso repetido no rejuvenece la observación.
var clock := 0.0
var samples := {}
var received := {}
var axis := Vector3.FORWARD
var turn := 1.0


func observe(p: Percept) -> void:
	var source := p.origin()
	if not received.has(source.id):
		received[source.id] = clock
	if p.sense != Percept.SIGHT or p.kind != &"presa" or p.subject == 0:
		return
	var row: Dictionary = samples.get(p.subject, {})
	var velocity := Vector3.ZERO
	if not row.is_empty():
		var dt := clock - float(row.at)
		if dt < .075:
			return
		var previous: Vector3 = row.point
		var change := p.position - previous
		change.y = 0.
		if dt <= .55 and change.length() <= 9. * dt:
			velocity = (change / dt).limit_length(7.)
	samples[p.subject] = {"point": p.position, "velocity": velocity, "at": clock}


func prune() -> void:
	for key in received.keys():
		if clock - float(received[key]) > 25.:
			received.erase(key)
	for peer in samples.keys():
		if clock - float(samples[peer].at) > 4.:
			samples.erase(peer)


func age(p: Percept) -> float:
	var first := p.origin()
	if received.has(first.id):
		return clock - float(received[first.id])
	return maxf(0., Stimuli.clock() - first.time)


func velocity_of(p: Percept, limit := .65) -> Vector3:
	var first := p.origin()
	var row: Dictionary = samples.get(first.subject, {})
	if first.sense != Percept.SIGHT or row.is_empty() or age(p) > limit:
		return Vector3.ZERO
	if clock - float(row.at) > limit:
		return Vector3.ZERO
	return row.velocity


func contact(p: Percept) -> bool:
	var source := p.origin()
	if source.sense == Percept.SIGHT:
		return source.kind == &"presa" and age(p) <= 1.15
	return source.sense == Percept.SMELL and age(p) <= 2.2


func priority(p: Percept, current: Percept) -> float:
	var seen := p.origin().sense == Percept.SIGHT and age(p) < .48
	var same := current != null and p.subject != 0 and p.subject == current.subject
	return p.certainty + (.28 if seen else 0.) + (.12 if same else 0.)


func begin(p: Percept, approach: Vector3) -> void:
	var velocity := velocity_of(p, 2.4)
	axis = velocity.normalized() if velocity.length() > .7 else approach
	turn *= -1.


func sector(index: int, elapsed: float) -> Vector3:
	var side := axis.cross(Vector3.UP) * turn
	var stage := smoothstep(2., 8., elapsed)
	if index == 0:
		return axis * stage * 4.5
	if index <= 2:
		var span := (2.6 + 4.5 * stage) * (1. if index == 1 else -1.)
		return side * span + axis * stage * 2.
	return -axis * (3.5 + (index - 3) * 1.3) + side * ((index - 4) * 2.7)


func intercept(p: Percept, index: int, approach: Vector3, gap: float) -> Vector3:
	if index == 0:
		return p.position
	var velocity := velocity_of(p)
	var front := velocity.normalized() if velocity.length() > 1. else approach
	var flank := front.cross(Vector3.UP) * (1. if index % 2 == 1 else -1.)
	var shift := velocity * (.65 if index <= 2 else .22) + flank * (2. + .47 * index)
	return p.position + shift * smoothstep(2., 10., gap)

extends RefCounted
## Señales de ocupación y de bajas enviadas dentro del radio de cada jugador.
const Teams = preload("res://scripts/world/companies.gd")
const Art = preload("res://scripts/world/quarters/detail.gd")


## El servidor mantiene la cobertura física para todos los grupos incluso
## si el anfitrión está fuera de alcance. La réplica visual no la duplica.
static func sync_cover(d, out: Dictionary, defenses: Dictionary) -> void:
	for code: String in defenses.keys():
		if not out.has(code):
			defenses[code].queue_free()
			defenses.erase(code)
	for code: String in out:
		if not code.begins_with("puesto/") or defenses.has(code):
			continue
		var node := cover(code)
		var dir: Vector2 = out[code][4]
		node.rotation.y = atan2(-dir.x, dir.y)
		node.position = out[code][0]
		d.add_child(node)
		defenses[code] = node


static func cover(code: String) -> StaticBody3D:
	var root := StaticBody3D.new()
	root.collision_layer = 1
	root.collision_mask = 0
	for side in [-1., 1.]:
		if side > 0 and code.ends_with("/2"):
			break
		for upper in [false, true]:
			var col := CollisionShape3D.new()
			var box := BoxShape3D.new()
			box.size = Vector3(1.31, .48, .12) if upper else Vector3(1.27, .85, .49)
			col.shape = box
			col.position = (
				Vector3(side * 1.65, 1.09, .13) if upper else Vector3(side * 1.68, .425, .39)
			)
			root.add_child(col)
	return root


static func report(d, sim, out: Dictionary) -> void:
	for dead: String in sim.history.fallen:
		var body: Dictionary = sim.history.fallen[dead]
		if sim.tick - body.time > 4320:
			continue
		var pos: Vector3 = d.level.plan.ground_point(sim.point(body), .08)
		if d._nearest(pos, d.level.players()) == null:
			continue
		pos.y = d._height(pos)
		var code := "cuerpo/%s/%s/%d" % [body.key, dead, int(body.looter != "")]
		out[code] = [pos, "caído", ""]
	for zone: String in sim.claims:
		var flag: Dictionary = sim.claims[zone]
		if flag.get("level", 1) < 2 or flag.until <= sim.tick:
			continue
		if d._nearest(d.level.plan.ground_point(sim.point(flag), .1), d.level.players()) == null:
			continue
		var closest := 32.0
		var portal := ""
		var map: Dictionary = d.level.interiors.doors
		for id: String in map:
			if id.begins_with("via_") or map[id].data.get("superficie", 0) < 95:
				continue
			var dist: float = CityPlan.to_plan(map[id].pos).distance_to(sim.point(flag))
			if dist < closest:
				closest = dist
				portal = id
		if portal == "":
			continue
		var door: Dictionary = map[portal]
		var code := "puesto/%s/%s/%d" % [portal, flag.owner, flag.level]
		var here: Vector3 = door.pos
		here.y = d._height(here)
		out[code] = [here, "puesto", "", false, CityPlan.to_plan(-door.face)]


static func make(kind: String, key: String) -> Node3D:
	var root := Node3D.new()
	var parts := key.split("/")
	var art = Art.new(root, key)
	if kind == "puesto":
		var color := Color(Teams.COLORS[parts[2]])
		for side in [-1., 1.]:
			if side > 0 and parts[3] == "2":
				break
			for i in 4:
				for j in 2:
					var x: float = side * (1.32 + .61 * j + .11 * (i % 2))
					art.box(
						Vector3(x, .11 + .21 * i, .39),
						Vector3(.6, .216, .49),
						Color("#75664f") if (j + i) % 2 else Color("#898065"),
						.025 * sin(i + j)
					)
					art.box(Vector3(x, .11 + .21 * i, .643), Vector3(.49, .019, .015), art.WOOD)
			for x in [1.15, 2.15]:
				art.box(Vector3(side * x, .71, .096), Vector3(.083, 1.42, .1), art.WOOD)
			for i in 3:
				art.box(
					Vector3(side * 1.65, .93 + i * .145, .15),
					Vector3(1.31, .124, .057),
					color if i == 1 else art.WOOD,
					.035 * side
				)
			art.box(Vector3(side * 1.65, 1.36, .095), Vector3(1.29, .045, .18), art.SNOW)
	else:
		var body := Node3D.new()
		root.add_child(body)
		var actor := PlayerAvatar.patrol(parts[2] == Teams.ROSTER[parts[1]][2])
		var alias := Teams.alias_for(parts[2])
		if Teams.VISITORS.has(alias):
			actor.variant = Teams.VISITORS[alias][1]
			actor.cloth_color = Color(Teams.VISITORS[alias][2])
		elif alias == "Zoya":
			actor.variant = "chica"
			actor.cloth_color = Color(Teams.COLORS.Errantes)
		else:
			actor.cloth_color = Color(Teams.COLORS[Teams.ROSTER[parts[1]][0]])
		actor.mask_visible = false
		actor.expression = &"parpadeo"
		actor.backpack_visible = false
		actor.bag_visible = false
		actor.process_mode = Node.PROCESS_MODE_DISABLED
		body.add_child(actor)
		body.rotation.y = posmod(hash(alias), 360) * PI / 180.
		actor.rotation.x = PI * .5
		actor.position = Vector3(0, .175, -.9)
		if parts[3] == "0":
			var satchel = Art.new(body, "Bolsa")
			satchel.box(Vector3(.49, .102, .11), Vector3(.32, .204, .41), art.WOOD, .07)
			for z in [-.03, .25]:
				satchel.box(Vector3(.49, .109, z), Vector3(.35, .21, .04), art.METAL, .07)
			satchel.finish()
	art.finish()
	return root


static func trace(root: Node3D, kind: String) -> void:
	if kind == "carroña":
		var remains := Wildlife.new()
		remains.rabbit = true
		remains.rotation.z = 1.52
		remains.position.y = .045
		root.add_child(remains)
		remains.set_process(false)
		for i in 5:
			var patch := Interiors._box(
				root,
				Vector3(.11 * i - .32, -.105, .12 * sin(i)),
				Vector3(.19, .028, .24),
				Color("#532d28"),
				false
			)
			patch.rotation.y = 1.72 * i
		return
	if kind == "campamento":
		Interiors._prop(root, "maletas", Vector3(-.66, 0, .4))
		Interiors._prop(root, "hornillo", Vector3(.5, .06, -.3))
		Interiors._prop(root, "lata_vacia", Vector3(.74, .05, .22))
		Interiors._prop(root, "botella_marron", Vector3(.24, .03, .28))
		Interiors._prop(root, "caja_madera", Vector3(-.52, 0, -1.2))
		Interiors._prop(root, "quinque", Vector3(-.52, .78, -1.2))
		var lamp := OmniLight3D.new()
		lamp.light_color = Color("#ffc075")
		lamp.position = Vector3(-.52, 1.16, -1.2)
		lamp.light_energy = 1.7
		lamp.omni_range = 5.5
		root.add_child(lamp)
		return
	if kind == "alarma":
		Interiors._box(root, Vector3(0, .19, 0), Vector3(2.9, .023, .023), Color("#9a7148"), false)
		for x in [-1.45, 1.45]:
			Interiors._box(
				root, Vector3(x, .21, 0), Vector3(.045, .47, .045), Color("#5b4538"), false
			)
		for i in 3:
			Interiors._prop(root, "lata_vacia", Vector3((i - 1) * .16, .065, .08))

## Un solo Llamador por territorio. En la galería conserva lo que ha oído,
## se delata al acercarse al señuelo y retrocede ante luz o varios viajeros.

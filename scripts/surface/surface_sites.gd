class_name SurfaceSites
extends Node3D
## Los sitios de La Plaza (F3-14, docs/SUPERFICIE.md 9): pone lo que se usa en los
## edificios del kit ([KitMinor] y [PlazaBlock]): sus puertas, cada una con su cierre,
## y sus escaleras; y, la primera vez que se sube en la partida, el botín donde puede
## haberlo. También lo que no es de ningún edificio del kit: las señales de la Jauría (los
## huesos roídos donde come) y la marca de tu padre.
##
## Las puertas y las escaleras se ponen igual en todos los equipos (mismo nombre, mismo
## sitio), así que se nombran por la red; cómo está cerrada cada puerta sale de su nombre
## (siempre igual) y lo que se le haga se guarda en el mundo ([DepotWorld]). El botín lo
## pone el anfitrión una vez por partida: el mundo recuerda que ya está ("botin").

## Lo que puede haber en cada clase de sitio, con su peso.
const LOOT: Dictionary = {
	"correos":
	{"paquete_correos": 5.0, "papeles": 2.0, "cinta_aislante": 1.0, "radio_bolsillo": 0.6},
	"gastronom":
	{
		"azucar": 3.0,
		"lata_conserva": 3.0,
		"leche_condensada": 1.0,
		"tarro_pepinillos": 1.5,
		"salo": 1.0
	},
	"camara": {"reloj_bolsillo": 1.0, "medalla": 1.0, "reloj_pulsera": 1.0},
	"archivo": {"papeles": 4.0, "billetes": 1.0, "pila_petaca": 1.0, "despertador": 0.5},
	"trastienda": {"bolsa_plastico": 1.5, "jabon": 1.0, "lata_espadines": 1.0, "cerillas": 1.0},
	"vivienda":
	{
		"velas": 2.0,
		"taza_esmaltada": 2.0,
		"marco_foto": 2.0,
		"reloj_pulsera": 0.6,
		"vendas": 1.0,
		"manoplas": 1.0,
		"camara_fotos": 0.25
	},
	"sotano":
	{"alicates": 1.0, "llave_inglesa": 1.0, "clavos": 3.0, "hornillo": 0.6, "chatarra_cobre": 1.5},
	"azotea": {"cuerda": 2.0, "cinta_aislante": 1.0, "brujula": 0.5},
	"sanitario":
	{"yodo": 2.0, "vendas": 3.0, "analgesicos": 1.5, "antibioticos": 0.5, "insulina": 0.2},
	"reserva":
	{"filtro": 2.0, "linterna": 1.0, "botiquin": 1.0, "pila_petaca": 2.0, "ganzuas": 0.4},
	"quiosco":
	{
		"papeles": 4.0,
		"cerillas": 3.0,
		"lata_conserva": 2.0,
		"bolsa_plastico": 1.5,
		"billetes": 1.2,
		"botella_verde": 1.0,
		"etiqueta": 1.0,
		"radio_bolsillo": 0.3,
	},
	"tienda":
	{
		"trapo": 3.0,
		"lata_conserva": 3.0,
		"vendas": 1.5,
		"aguja_hilo": 1.0,
		"botas": 1.0,
		"cuerda": 1.0,
		"mascara": 0.8,
		"pan": 0.6,
		"linterna": 0.5,
		"botiquin": 0.4,
	},
	"trastero":
	{
		"lena": 3.0,
		"lata_conserva": 2.0,
		"botella_marron": 2.0,
		"bombilla": 1.2,
		"destornillador": 1.2,
		"cuerda": 1.0,
		"cubo": 1.0,
		"martillo": 0.8,
		"chatarra_cobre": 0.8,
		"cepillo_alambre": 0.6,
		"palanca": 0.3,
	},
	"palomar": {"papeles": 2.0, "lata_vacia": 2.0, "prismaticos": 1.0},
	"transformador": {"chatarra_cobre": 4.0, "bombilla": 1.0, "destornillador": 0.8},
}
## Lo que hay siempre en algunos sitios (clase -> índice del sitio -> objeto): los
## prismáticos del palomero, colgados en su altillo.
const FIXED: Dictionary = {"palomar": {2: "prismaticos"}}
## Lo que se queda vacío de cada clase (de cada sitio donde podría haber algo).
const EMPTY: Dictionary = {
	"quiosco": 0.3, "tienda": 0.35, "trastero": 0.45, "palomar": 0.2, "transformador": 0.35
}
## Un hallazgo característico, incluido en el cupo. El resto se sortea sin reemplazo.
const SPECIAL: Dictionary = {"PLZ-01": "correos", "PLZ-05": "gastronom", "PLZ-07": "camara"}
const LEGACY_PREFIX: String = "PLZ-"
const WORLD_ID: String = "botin"
## Las puertas se dejan de dibujar desde aquí (de lejos las tapa el volumen del edificio).
const DOOR_RANGE: float = 160.0
## Donde come la Jauría: en el plano, cuántos montones de huesos y en qué radio.
const BONE_SITES: Array[Dictionary] = [
	{"centro": Vector2(220.0, 98.0), "montones": 6, "radio": 24.0},
	{"centro": Vector2(265.0, 170.0), "montones": 4, "radio": 30.0},
	{"centro": Vector2(300.0, 250.0), "montones": 3, "radio": 18.0},
]

var city: City
var world: DepotWorld
var items: WorldItems
var doors: Array[SurfaceDoor] = []
var ladders: Array[Climbable] = []


func setup(surface_city: City, surface_world: DepotWorld, surface_items: WorldItems) -> void:
	city = surface_city
	world = surface_world
	items = surface_items
	name = "Sitios"


func _ready() -> void:
	if city == null:
		return
	var ids: Array = city.kit_models.keys()
	ids.sort()
	for id: Variant in ids:
		var model: Node3D = city.kit_models[id]
		for door: Dictionary in model.get_meta(&"kit_puertas", []):
			_add_door(model, door)
		for ladder: Dictionary in model.get_meta(&"kit_trepables", []):
			var climbable: Climbable = Climbable.make(ladder["pie"], ladder["tamano"])
			model.add_child(climbable)
			ladders.append(climbable)
	_add_bones()


## Cómo empieza cerrada la puerta [param id] (de entre [param weights]): su cierre y si
## está abierta. Sale de su nombre: siempre la misma.
static func initial_state(id: String, weights: Dictionary) -> Dictionary:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = hash(id + ":cierre")
	var lock: String = _pick(weights, rng)
	return {"cierre": lock, "abierta": lock.is_empty() and rng.randf() < 0.5}


## El botín de un sitio de la clase [param kind] con [param rng]: un objeto o "".
static func roll_loot(kind: String, rng: RandomNumberGenerator) -> String:
	if rng.randf() < float(EMPTY.get(kind, 0.5)):
		return ""
	return _pick(LOOT.get(kind, {}), rng)


func _add_door(model: Node3D, spec: Dictionary) -> void:
	var start: Dictionary = initial_state(spec["id"], spec["cierres"])
	var door: SurfaceDoor = SurfaceDoor.new()
	door.initial_lock = StringName(start["cierre"])
	door.initial_open = start["abierta"]
	door.lock_point = spec["punto"]
	var meshes: Dictionary = {
		"candado": city.kit_mesh("candado"), "cadena": city.kit_mesh("cadena")
	}
	door.setup(spec["id"], spec["bisagra"], spec["tamano"], city.kit_mesh(spec["pieza"]), meshes)
	for visual: Node in door.find_children("*", "GeometryInstance3D", true, false):
		(visual as GeometryInstance3D).visibility_range_end = DOOR_RANGE
	model.add_child(door)
	doors.append(door)


## En el anfitrión: abre a los perros la planta baja y el paso de sus puertas
## abiertas (las cerradas los dejan fuera); cuando una puerta se abre o se cierra, su paso
## cambia con ella.
func carve(nav: CityNav) -> void:
	if nav == null:
		return
	var by_id: Dictionary = {}
	var tunnel: Node = city.get_node_or_null("PasoSubterraneo")
	if tunnel != null:
		for mouth: Transform3D in tunnel.get_meta(&"bocas", []):
			var midpoint: Vector3 = mouth * Vector3(PlazaPassage.LENGTH * 0.5, 0, 0)
			nav.block_box(
				CityPlan.to_plan(midpoint),
				Vector2(PlazaPassage.LENGTH + 0.6, PlazaPassage.WIDTH + 0.6),
				CityPlan.to_plan(mouth.basis.x).angle()
			)
	for door: SurfaceDoor in doors:
		by_id[door.fixture_id] = door
	for id: Variant in city.kit_models:
		carve_model(nav, city.kit_models[id], by_id)


## Lo mismo para un edificio ([param by_id]: sus puertas por su id).
static func carve_model(nav: CityNav, model: Node3D, by_id: Dictionary) -> void:
	for polygon: PackedVector2Array in model.get_meta(&"kit_interiores", []):
		nav.open_polygon(polygon)
	for obstacle: PackedVector2Array in model.get_meta(&"kit_obstaculos", []):
		nav.block_polygon(obstacle)
	for passage: Dictionary in model.get_meta(&"kit_pasos", []):
		nav.set_points(passage["llegada"], false)
		var gap: PackedVector2Array = passage["hueco"]
		var door: SurfaceDoor = by_id.get(passage["puerta"]) as SurfaceDoor
		nav.set_points(gap, door != null and not door.is_open())
		if door != null:
			door.refreshed.connect(func() -> void: nav.set_points(gap, not door.is_open()))


## Las existencias son los propios objetos de WorldItems. Se guarda qué sitios se
## repartieron, incluso los vacíos. Así se pueden abrir barrios en partidas antiguas
## sin regenerar lo que ya se llevaron ni repetir la tirada al dormir.
func seed_loot() -> void:
	if world == null or items == null or not NetSession.is_authority():
		return
	var state: Dictionary = world.state_of(WORLD_ID)
	var legacy: bool = state.get("sembrado", false) and not state.has("sitios")
	var seed_value: int = int(state["semilla"]) if state.has("semilla") else randi()
	var done: Dictionary = state.get("sitios", {}).duplicate()
	var ids: Array = city.kit_models.keys()
	ids.sort()
	for id: String in ids:
		if done.has(id):
			continue
		var model: Node3D = city.kit_models[id]
		var points: Array = model.get_meta(&"kit_botin", [])
		if points.is_empty():
			continue
		done[id] = true
		if legacy and id.begins_with(LEGACY_PREFIX) and id not in PlazaBlock.BLOCKS:
			continue
		for pick: Dictionary in stock(id, points, seed_value):
			var at: Vector3 = model.global_transform * (pick["punto"] as Vector3)
			var turn: Basis = Basis(Vector3.UP, pick["giro"])
			items.spawn_item(StringName(pick["objeto"]), Transform3D(turn, at + Vector3.UP * 0.04))
	world.set_values(WORLD_ID, {"sembrado": true, "semilla": seed_value, "sitios": done})


## Una semilla por sitio: añadir otro edificio no mueve el botín de los demás.
static func stock(id: String, points: Array, seed_value: int) -> Array[Dictionary]:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = hash("%s:%d" % [id, seed_value])
	var large: bool = id in PlazaBlock.BLOCKS
	var outer: bool = not id.begins_with(LEGACY_PREFIX)
	var budget: int = rng.randi_range(4, 6) if large else rng.randi_range(1, 2)
	if outer:
		budget += 1
	var candidates: Array[int] = []
	var priority: Array[int] = []
	var result: Array[Dictionary] = []
	for index: int in points.size():
		var kind: String = points[index]["tipo"]
		var fixed: Dictionary = FIXED.get(kind, {})
		if fixed.has(index):
			result.append({"punto": points[index]["punto"], "objeto": fixed[index], "giro": 0.0})
		elif kind == SPECIAL.get(id, ""):
			priority.append(index)
		else:
			candidates.append(index)
	# Primero el objetivo de la expedición. El resto de los huecos compiten por
	# el mismo cupo, haya dos estantes o cien.
	if not priority.is_empty():
		candidates.append(priority.pop_at(rng.randi_range(0, priority.size() - 1)))
	while not candidates.is_empty() and result.size() < budget:
		var first: bool = result.is_empty()
		var slot: int = (
			candidates.size() - 1
			if first and SPECIAL.has(id)
			else rng.randi_range(0, candidates.size() - 1)
		)
		var spot: Dictionary = points[candidates.pop_at(slot)]
		var kind: String = spot["tipo"]
		if id.begins_with("HOS-"):
			kind = "sanitario"
		elif outer and first:
			kind = "reserva"
		var item: String = _pick(LOOT[kind], rng) if first else roll_loot(kind, rng)
		if kind == "correos" and first:
			item = "paquete_correos"
		if not item.is_empty():
			result.append({"punto": spot["punto"], "objeto": item, "giro": rng.randf() * TAU})
	return result


## Los huesos roídos donde come la Jauría: una malla repetida, sobre el suelo.
func _add_bones() -> void:
	var mesh: Mesh = city.kit_mesh("huesos")
	if mesh == null:
		return
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = hash("huesos")
	var spots: Array[Transform3D] = []
	for site: Dictionary in BONE_SITES:
		for _pile: int in int(site["montones"]):
			var plan: Vector2 = (
				(site["centro"] as Vector2)
				+ Vector2.from_angle(rng.randf() * TAU) * (sqrt(rng.randf()) * float(site["radio"]))
			)
			var where: Vector3 = CityPlan.to_world(plan, city.surface_height(plan))
			spots.append(
				Transform3D(Basis(Vector3.UP, rng.randf() * TAU), where + Vector3.UP * 0.01)
			)
	var multimesh: MultiMesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = mesh
	multimesh.instance_count = spots.size()
	for index: int in spots.size():
		multimesh.set_instance_transform(index, spots[index])
	var bones: MultiMeshInstance3D = MultiMeshInstance3D.new()
	bones.name = "Huesos"
	bones.multimesh = multimesh
	bones.visibility_range_end = 120.0
	add_child(bones)


static func _pick(weights: Dictionary, rng: RandomNumberGenerator) -> String:
	var total: float = 0.0
	for key: Variant in weights:
		total += float(weights[key])
	var roll: float = rng.randf() * total
	for key: Variant in weights:
		roll -= float(weights[key])
		if roll <= 0.0:
			return String(key)
	return ""

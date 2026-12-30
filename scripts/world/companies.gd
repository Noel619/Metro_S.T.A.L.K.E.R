extends RefCounted
## Cuadrillas y caminantes. El índice de cada integrante no cambia al guardar.
const Detail = preload("res://scripts/world/quarters/detail.gd")
const MAGAZINE := 3
const ROSTER := {
	"relevo": ["Remachadores", "Antón", "Kirill", "cable"],
	"planta": ["Remachadores", "Tania", "Serguéi", "carbón"],
	"centro": ["Cuervos", "Ilya", "Misha", "medicinas"],
	"peaje": ["Puente", "Arkadi", "Vadim", "combustible"],
	"ceniza": ["Cuervos", "Fedot", "Gleb", "comida"],
	"correo": ["Ferroviarios", "Matvéi", "Yegor", "vendas"],
	"savia": ["Errantes", "Zoya", "", "medicinas"],
	"hollin": ["Deshollinadores", "Semyón", "Klim", "filtros"],
	"niebla": ["Errantes", "Román", "", "pilas"],
	"torre": ["Desertores", "Ósip", "Rostislav", "cartuchos"],
	"abedul": ["Errantes", "Galina", "", "hierro"],
	"tiza": ["Desertores", "Pável", "Denís", "cartuchos"]
}
## La archivera de la estación y la recuperadora del norte comparten nombre.
const VISITORS := {
	"Matvéi": ["correo", "chico", "508683", "correo1"],
	"Yegor": ["correo", "relojero", "619e9a", "correo2"],
	"Semyón": ["hollin", "chatarrero", "7d854b", "filtros1"],
	"Klim": ["hollin", "chico", "938b4c", "filtros2"],
	"Román": ["niebla", "relojero", "9c927f", "pilas"],
	"Galina del Norte": ["abedul", "chica", "998370", "hierro"]
}
const COLORS := {
	"Remachadores": "ac552e",
	"Cuervos": "593c4a",
	"Puente": "dba746",
	"Ferroviarios": "508683",
	"Deshollinadores": "7d854b",
	"Desertores": "61718d",
	"Errantes": "9c927f"
}
const FRIENDS := ["Ferroviarios/Remachadores", "Deshollinadores/Ferroviarios"]
const ENEMIES := ["Desertores/Puente", "Desertores/Remachadores", "Puente/Remachadores"]
const ZONES := [
	["la plaza", 330, 305],
	["los garajes", 183, 182],
	["el puente", 520, 329],
	["el mercado", 600, 487],
	["la fábrica", 1160, 610],
	["el centro", 938, 1004],
	["las vías del norte", 319, 977],
	["el barrio obrero", 442, 755]
]


static func enlist(key: String, a: Dictionary) -> void:
	if not ROSTER.has(key):
		return
	var row: Array = ROSTER[key]
	a.unit = key
	a.faction = row[0]
	a.job = row[3]
	a.members = []
	for name: String in [row[1], row[2]]:
		if name != "":
			a.members.append(
				{"name": name, "hurt": 0, "ammo": 6 if a.kind == "saqueadores" else 0, "memory": []}
			)
	a.cargo = 0
	a.delivered = 0
	a.reserve = 2
	a.medic = 1


static func pair(a: String, b: String) -> String:
	return a + "/" + b if a < b else b + "/" + a


static func relation(a: String, b: String) -> String:
	if a == b:
		return "propia"
	var link := pair(a, b)
	if link in FRIENDS:
		return "aliada"
	if a == "Cuervos" or b == "Cuervos" or link in ENEMIES:
		return "hostil"
	return "neutral"


static func place(at: Vector2) -> String:
	var best := INF
	var zone := ""
	for row: Array in ZONES:
		var d := at.distance_squared_to(Vector2(row[1], row[2]))
		if d < best:
			zone = row[0]
			best = d
	return zone


## ammo incluye lo que queda en el cargador. Los tiempos son minutos
## absolutos para poder abandonar la escena y continuar tras el guardado.
static func ready(p: Dictionary, tick: int) -> bool:
	if p.get("reload", 0) > tick or p.hurt >= 2 or p.ammo <= 0:
		return false
	if p.has("reload"):
		p.erase("reload")
		p.loaded = mini(MAGAZINE, p.ammo)
	return true


static func shoot(p: Dictionary, tick: int) -> bool:
	if not ready(p, tick) or p.get("next_shot", 0) > tick:
		return false
	p.loaded = mini(p.get("loaded", MAGAZINE), p.ammo) - 1
	p.ammo -= 1
	p.next_shot = tick + 1
	if p.loaded == 0 and p.ammo > 0:
		p.reload = tick + 2
	return true


static func armed(a: Dictionary) -> bool:
	for person: Dictionary in a.get("members", []):
		if person.hurt < 2 and person.ammo > 0:
			return true
	return false


static func injuries(a: Dictionary) -> int:
	var worst := 0
	for person: Dictionary in a.get("members", []):
		worst = maxi(worst, person.hurt)
	return worst


static func strength(a: Dictionary) -> int:
	var total := 0
	for person: Dictionary in a.members:
		total += 1 if person.hurt < 2 else 0
		if person.ammo > 0:
			total += 1
	return total


static func remember(a: Dictionary, what: String, tick: int) -> void:
	for p: Dictionary in a.get("members", []):
		p.memory.append([tick, what])
		if p.memory.size() > 5:
			p.memory.pop_front()


static func recover(a: Dictionary) -> void:
	for p: Dictionary in a.members:
		p.hurt = maxi(0, int(p.hurt) - 1)
		if a.kind == "saqueadores":
			p.ammo = mini(6, int(p.ammo) + 2)
			p.loaded = mini(MAGAZINE, p.ammo)
			p.erase("reload")
			p.erase("next_shot")
	a.medic = 1
	a.reserve = mini(2, int(a.reserve) + 1)
	a.delivered += a.cargo
	a.cargo = 0


static func label(a: Dictionary) -> String:
	if a.has("members"):
		return a.members[0].name if not a.members.is_empty() else a.faction
	return (
		{
			"jauría": "La jauría",
			"llamador": "El Llamador",
			"inquilino": "El Inquilino",
			"fauna": "una presa"
		}
		. get(a.kind, a.kind)
	)


static func share(a: Dictionary, b: Dictionary) -> String:
	for p: Dictionary in b.members:
		if p.hurt > 0 and a.medic > 0:
			p.hurt -= 1
			a.medic -= 1
			p.erase("unattended")
			p.friend = label(a)
			p.story = "%s se paró a vendarme. Le debo una." % p.friend
			return "%s vendó a %s" % [label(a), p.name]
	if a.reserve > 0 and b.hunger > 35:
		a.reserve -= 1
		b.hunger = maxf(0., b.hunger - 35.)
		return "%s dio comida a %s" % [label(a), label(b)]
	return ""


## La misma bolsa sanitaria identifica a Zoya en la calle y al llegar al andén.
static func satchel(actor: PlayerAvatar) -> void:
	var mount := BoneAttachment3D.new()
	mount.bone_name = "Hips"
	actor.get_skeleton().add_child(mount)
	var bag = Detail.new(mount, "Botica")
	bag.box(Vector3(.208, -.055, .073), Vector3(.134, .215, .227), Color("#775a41"))
	bag.box(Vector3(.222, .018, .073), Vector3(.124, .091, .245), bag.WOOD)
	bag.box(Vector3(.281, -.065, .073), Vector3(.012, .139, .139), bag.PAPER)
	for size: Vector3 in [Vector3(.014, .092, .035), Vector3(.014, .034, .092)]:
		bag.box(Vector3(.286, -.065, .073), size, bag.RED)
	bag.finish()


static func alias_for(person: String) -> String:
	return "Galina del Norte" if person == "Galina" else person


static func dispatch_bag(actor: PlayerAvatar, person: String) -> void:
	var mount := BoneAttachment3D.new()
	mount.bone_name = "Hips"
	actor.get_skeleton().add_child(mount)
	var bag = Detail.new(mount, person)
	var leather := Color("#684434")
	bag.box(Vector3(.20, -.086, .039), Vector3(.135, .236, .273), leather)
	bag.box(Vector3(.21, -.012, .04), Vector3(.13, .102, .29), actor.cloth_color)
	bag.box(Vector3(.282, -.04, .04), Vector3(.013, .056, .047), bag.GOLD)
	for z in [-.04, .12]:
		bag.box(Vector3(.275, -.095, z), Vector3(.016, .215, .028), bag.WOOD)
	if VISITORS[person][0] == "correo":
		bag.box(Vector3(.219, .066, .043), Vector3(.085, .16, .174), bag.PAPER, .07)
		bag.box(Vector3(.222, .083, .043), Vector3(.089, .028, .181), bag.RED)
	bag.finish()


## Los Desertores llevan la carabina corta del depósito de tranvías.
static func carbine(person: String) -> bool:
	return person in ["Ósip", "Rostislav", "Pável", "Denís"]

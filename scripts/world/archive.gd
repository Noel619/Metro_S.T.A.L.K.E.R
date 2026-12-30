class_name Archive
extends RefCounted
## Expediente compartido. Cada hoja se lee en el lugar donde quedó la copia.
const CHAPTERS := [
	[
		"BLQ-07",
		"Mineros 7",
		(
			"Partí hacia el oeste. En la avenida de Mineros, busca el "
			+ "portal verde del bloque 7, al norte de la calzada. Mira en la "
			+ "farmacia."
		)
	],
	[
		"BLQ-ESC",
		"Escuela 21",
		(
			"Su receta llevaba una fecha imposible. La médica había "
			+ "evacuado la farmacia dos días antes. Los enfermos pasaron a la"
			+ " escuela, al norte del bloque."
		)
	],
	[
		"AVM-01",
		"Mercado Central",
		(
			"Registro de la escuela. Mi padre no ingresó como paciente. "
			+ "Firmó como conductor del último camión. Destino al nordeste de"
			+ " la plaza, el viejo mercado."
		)
	],
	[
		"OBR-10",
		"Parque de bomberos 2",
		(
			"Una foto en un puesto vacío. El camión con los niños tiene una"
			+ " rueda menos. Al dorso, una flecha al sureste. Los bomberos "
			+ "del Barrio Obrero les dieron otro coche."
		)
	],
	[
		"IND-18",
		"Refugio de la fábrica",
		(
			"Parte de guardia. Al conductor le sangraba la nariz. Aun así "
			+ "cruzó hacia el este, al refugio de defensa civil de la "
			+ "fábrica. Allí quedaron máscaras y filtros."
		)
	],
	[
		"HOS-01",
		"Hospital 3",
		(
			"El refugio está vacío. En el libro de traslados hay ocho "
			+ "nombres y siete camas reservadas en el hospital, al noroeste, "
			+ "al otro lado del río. Alguien se quedó atrás."
		)
	],
	[
		"CEN-HOT",
		"Hotel Tumán",
		(
			"La última niña llegó a pie. Dijo que el conductor le dio su "
			+ "máscara y se fue en busca de la emisora del hotel, en el "
			+ "centro, al este del hospital."
		)
	],
	[
		"ZC-01",
		"Edificio Partido",
		(
			"En la radio del hotel quedó una cinta. «Aún funciona la sirena"
			+ " del Instituto. Si la enciendo sabrán por dónde salir». Ve al "
			+ "este, al edificio partido junto al cráter. Lleva máscara, "
			+ "filtros y pastillas."
		)
	],
	[
		"casa",
		"La última transmisión",
		(
			"Encontré su reloj junto a la manivela. La sirena del Instituto"
			+ " nunca fue automática. Papá la sostuvo hasta que pasó el "
			+ "último grupo. En la tapa grabó siete rayas y mi nombre. Debo "
			+ "llevarlo a casa."
		)
	],
	[
		"fin",
		"Siete nombres",
		(
			"El reloj ha vuelto a la consigna. A las siete, siete personas "
			+ "bajan del andén. Una de ellas deja una flor en la mesa. Por "
			+ "primera vez sé por qué no volvió. Mañana abriré la persiana."
		)
	]
]


static func stage() -> int:
	return clampi(int(GameState.flags.get("archivo", 0)), 0, CHAPTERS.size() - 1)


static func recover(code: String) -> bool:
	if (
		not GameState.multiplayer.is_server()
		or stage() >= CHAPTERS.size() - 1
		or CHAPTERS[stage()][0] != code
	):
		return false
	var index := stage()
	GameState.flags["archivo"] = index + 1
	GameState.record("archivo", CHAPTERS[index][1], 0)
	GameState.push()
	return true


static func sheet(title: String, body: String, footer: String = "") -> Dictionary:
	var labels: Array = []
	var lines: Array[String] = []
	var line := ""
	for word: String in body.split(" "):
		if UiFonts.get_font(&"manuscrita").get_string_size(line + word, 0, -1, 29).x > 404:
			lines.append(line)
			line = ""
		line += word + " "
	lines.append(line)
	var size := 32
	while UiFonts.get_font(&"rotulo").get_string_size(title, 0, -1, size).x > 400 and size > 16:
		size -= 1
	labels.append(DispatchBoard._label(title, 55, 64, size, "rotulo", "#34485a"))
	for i in lines.size():
		labels.append(
			DispatchBoard._label(lines[i], 52, 139 + i * 40, 29, "manuscrita", "#292d34", -1)
		)
	size = 18 if footer.length() < 38 else 15
	labels.append(DispatchBoard._label(footer, 52, 571, size, "maquina", "#8a3e34"))
	return {"svg": "recado_nota", "ancho_m": .32, "rotulos": labels}


static func read(tree: SceneTree) -> void:
	var pages: Array = []
	for i in stage() + 1:
		var c: Array = CHAPTERS[i]
		var note: String = "Destino  ·  " + str(c[1]) if i < 8 else c[1]
		var footer := "ARCHIVO   %02d    ·    A / D    ·    F" % [i + 1]
		if i == 9:
			footer = "TUMANSK    ·    FIN    /    F PARA SEGUIR"
		var page := sheet(note, c[2], footer)
		var level := tree.current_scene as SurfaceLevel
		if i == stage() and level != null and i <= 8 and level.local_player() != null:
			var text := _bearing(level, c[0])
			page.rotulos.append(DispatchBoard._label(text, 52, 514, 21, "maquina", "#34485a"))
		pages.append(page)
	CloseUp.open(tree, pages, stage())


static func _bearing(level: SurfaceLevel, code: String) -> String:
	var p := level.local_player()
	var room: String = level.interiors.inside.get(p.peer_id, "")
	var here := p.position if room == "" else level.interiors.doors[room].pos as Vector3
	var goal := level.vestibule_point(2.8, 2.5)
	if code != "casa":
		goal = level.interiors.doors[code].pos
	var delta := CityPlan.to_plan(goal) - CityPlan.to_plan(here)
	if delta.length() < 6:
		return "AQUÍ  /  " + ("PUERTA DEL METRO" if code == "casa" else "TABLÓN DEL BAJO")
	var compass := ["E", "NE", "N", "NO", "O", "SO", "S", "SE"]
	var dir: String = compass[posmod(roundi(delta.angle() * 4 / PI), 8)]
	return "RUMBO   %s    /    %d m" % [dir, roundi(delta.length())]

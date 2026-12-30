extends RefCounted
## Coordenadas de trabajo y de estancia. Las rutas se interpolan en metros
## por segundo a partir del reloj de la estación, también al volver de arriba.
const ARRIVALS := [435, 625, 824, 1030, 1225]
const PAIRS := [
	["Ania", "Boris", "Dársena"], ["Olga", "Timur", "Abedules"], ["Nina", "Arsen", "Línea Sur"]
]
const CREW := [
	["Ania", "chica", "d95c36"],
	["Boris", "chatarrero", "bc5535"],
	["Olga", "vecina", "bd9a43"],
	["Timur", "chico", "d9a82d"],
	["Nina", "vendedora", "5399b5"],
	["Arsen", "relojero", "4c9cbc"]
]
const POSTS := {
	"correo1": [-10.46, 15.84, -1.15, "drink_standing"],
	"correo2": [-9.11, 16.38, 1.18, "talk"],
	"filtros1": [17.13, 16.45, -1.61, "check"],
	"filtros2": [18.38, 16.45, 1.49, "talk"],
	"pilas": [7.82, 15.63, .15, "write"],
	"hierro": [12.43, 22.13, -1.33, "talk"],
	"botica": [-16.40, 11.31, 0, "sick"],
	"té": [-9.03, 15.36, 2.44, "drink_standing"],
	"llegada": [14.03, 6.7, 1.57, "watch"],
	"herido": [12.78, 6.11, 1.65, "cough"],
	"diario": [-.23, 8.31, 3.14, "write"],
	"inventario": [20.72, 22.19, 3.14, "lift"],
	"práctica": [7.39, 14.56, 0, "fix"],
	"guardia": [-25.15, 16.91, 1.57, "radio"],
	"escalera": [14.16, 6.03, 1.57, "watch"],
	"puesto": [-2.32, 12.83, 3.14, "stir"],
	"fogón": [-1.4, 12.21, 0, "stir"],
	"mesa": [-4.1, 12.85, 3.14, "serve"],
	"carga": [9.2, 14.36, 0, "lift"],
	"fardos": [3.82, 12.16, 0, "lift"],
	"muelle": [22.76, 22.48, 3.14, "lift"],
	"control": [-18.12, 12.8, 3.14, "write"],
	"cama": [-22.21, 12.29, .12, "check"],
	"consulta": [-20.61, 14.3, -.63, "talk"],
	"bobina": [17.82, 12.49, 0, "fix"],
	"torno": [22.4, 12.2, 0, "fix"],
	"central": [35.47, 17.45, -1.56, "fix"],
	"costura": [-15.95, 22.82, 3.14, "write"],
	"tela": [-9.8, 22.89, 3.14, "fold"],
	"alumno": [8.52, 14.55, 0, "fix"],
	"señal": [24.62, 19.56, 3.14, "signal"],
	"archivo": [12.91, 7.54, .39, "write"],
	"notas": [.92, 8.31, 3.14, "write"],
	"pagos": [-8.37, 4.92, 0, "write"],
	"radio": [-23.11, 17.08, .46, "radio"],
	"filtros": [2.24, 12.91, 3.14, "serve"],
	"cajón": [1.02, 11.97, 0, "fold"],
	"hermano": [8.91, 22.67, 3.14, "cough"],
	"música": [10.97, 22.48, -1.57, "talk"],
	"sereno": [-17.75, 22.64, 3.14, "watch"],
	"libro": [-8.56, 22.45, 3.14, "write"],
	"hermana": [11.99, 22.67, 1.57, "talk"],
	"moneda": [16.9, 22.61, 3.14, "fold"],
	"dina": [7.28, 18.93, -1.57, "argue"],
	"luka": [8.58, 18.9, 1.57, "talk"],
	"conteo": [10.1, 14.54, 0, "write"],
	"envío": [21.79, 22.2, 3.14, "write"],
	"fila1": [-3.74, 15.09, 0, "wait"],
	"fila2": [-3.71, 15.98, 0, "wait"],
	"fila3": [-3.72, 16.89, 0, "wait"],
	"taburete": [-6.68, 14.67, 1.57, "drink"],
	"silla": [-6.68, 13.06, 1.57, "drink"],
	"fondo": [-11.32, 12.94, -1.57, "drink"],
	"barra": [-11.32, 14.53, -1.57, "drink"],
	"bar": [-9., 11.64, 3.14, "serve"],
	"banco": [-13.41, 19.79, 0, "sit"],
	"banco2": [-16.4, 19.79, 0, "sit"],
	"reposo": [13.37, 19.79, 0, "sit"],
	"mate": [16.42, 19.79, 0, "sit"],
	"fiebre": [-22.08, 11.31, 0, "sick"],
	"catre": [-17.81, 23.75, 0, "sleep"],
	"manta": [13.4, 23.75, 0, "sleep"],
	"andén": [-2.27, 18.84, 1.57, "watch"],
	"carta": [-5.29, 18.83, -1.57, "write"],
	"puerta": [25.12, 21.33, -1.57, "watch"]
}
# Nodos seguros en los cruces. Se sale de cada recinto antes de cambiar de ala.
const THRESHOLDS := {
	"correo1": [[-10.46, 16.84]],
	"correo2": [[-9.11, 17.08]],
	"filtros1": [[17.13, 16.8]],
	"filtros2": [[18.38, 16.96]],
	"pilas": [[7.82, 16.9]],
	"hierro": [[15.1, 22.37], [15.1, 18.6]],
	"botica": [[-16.49, 12.31], [-20., 12.59], [-20., 17.05]],
	"té": [[-9., 16.84]],
	"llegada": [[11.2, 6.65], [11.2, 11.97], [12.11, 17.21]],
	"herido": [[11.24, 6.24], [11.24, 11.95], [12.14, 16.71]],
	"diario": [[-6., 7.81], [-6., 16.82]],
	"inventario": [[20.72, 18.64]],
	"práctica": [[7.39, 16.34]],
	"guardia": [[-25., 18.]],
	"escalera": [[11.24, 6.24], [11.24, 11.95], [12.14, 16.71]],
	"puesto": [[-5.65, 12.27], [-5.65, 16.28]],
	"fogón": [[-5.65, 12.27], [-5.65, 16.28]],
	"mesa": [[-5.65, 12.27], [-5.65, 16.28]],
	"carga": [[9.2, 16.22]],
	"fardos": [[5.65, 12.1], [5.65, 16.28]],
	"muelle": [[22.76, 18.41]],
	"control": [[-20, 12.67], [-20, 16.93]],
	"cama": [[-20, 12.71], [-20, 16.93]],
	"consulta": [[-20., 14.77], [-20, 16.93]],
	"bobina": [[20, 12.57], [20, 16.96]],
	"torno": [[20, 12.57], [20, 16.96]],
	"central": [[25, 17.45]],
	"costura": [[-15.1, 22.41], [-15.1, 18.65]],
	"tela": [[-6.1, 22.41], [-6.1, 18.65]],
	"alumno": [[8.52, 16.34]],
	"señal": [[23.21, 18.14]],
	"archivo": [[11, 7.1], [11, 11.95], [11.68, 16.8]],
	"notas": [[-6, 7.81], [-6, 16.82]],
	"pagos": [[-6., 6.4], [-6., 16.8]],
	"radio": [[-22.81, 17.65]],
	"filtros": [[5.71, 12.4], [5.71, 16.24]],
	"cajón": [[5.71, 12.4], [5.71, 16.24]],
	"hermano": [[6.1, 22.3], [6.1, 18.51]],
	"música": [[15.1, 22.37], [15.1, 18.43]],
	"sereno": [[-15.1, 22.37], [-15.1, 18.43]],
	"libro": [[-6.1, 22.37], [-6.1, 18.61]],
	"hermana": [[15.1, 22.41], [15.1, 18.46]],
	"moneda": [[15.1, 22.41], [15.1, 18.62]],
	"conteo": [[10.1, 16.68]],
	"envío": [[21.79, 18.64]],
	"fila1": [[-4.98, 15.56], [-5.2, 16.59]],
	"fila2": [[-4.84, 16.13]],
	"taburete": [[-6.17, 14.8], [-6.27, 16.33]],
	"silla": [[-6.07, 13.06], [-6.07, 16.55]],
	"fondo": [[-12.18, 12.89], [-12.3, 16.82]],
	"barra": [[-12.16, 14.53], [-12.19, 16.78]],
	"bar": [[-12.21, 11.65], [-12.24, 16.6]],
	"banco": [[-13.41, 18.91]],
	"banco2": [[-16.4, 18.91]],
	"reposo": [[13.37, 18.95]],
	"mate": [[16.42, 18.87]],
	"fiebre": [[-22.08, 12.34], [-20, 12.64], [-20, 16.72]],
	"catre": [[-17.81, 22.44], [-15.1, 22.44], [-15.1, 18.43]],
	"manta": [[13.4, 22.34], [15.1, 22.34], [15.1, 18.43]],
	"puerta": [[23.04, 21.25], [22.89, 18.36]]
}
const ROOMS := [
	["control", "cama", "consulta", "fiebre"],
	["torno", "bobina"],
	["puesto", "fogón", "mesa"],
	["fardos", "filtros", "cajón"],
	["costura", "tela", "sereno", "libro", "catre"],
	["hermana", "hermano", "música", "moneda", "manta"],
	["fila1", "fila2", "fila3"],
	["escalera", "archivo", "notas", "diario", "pagos"],
	["barra", "fondo", "bar"],
	["silla", "taburete"]
]
const DAYS := [
	"420 guardia 522 escalera 733 radio 796 guardia 952 escalera 1181" + " mate 1235 guardia",
	"420 escalera 522 guardia 743 banco2 787 escalera 952 guardia 1165" + " radio 1235 escalera",
	(
		"420 fogón 443 puesto 506 mesa 535 fogón 600 puesto 736 bar 777"
		+ " fogón 815 mesa 902 puesto 1030 bar 1100 fogón 1205 puesto 1317"
		+ " banco"
	),
	(
		"420 carga 437 fardos 462 muelle 527 carga 552 fardos 602 carga 636"
		+ " muelle 705 reposo 769 carga 820 fardos 910 muelle 1007 carga 1079"
		+ " fardos 1160 carga 1250 mate 1320 muelle"
	),
	(
		"420 control 489 cama 558 consulta 630 control 688 cama 773 control"
		+ " 850 cama 922 consulta 1026 control 1101 cama 1195 control 1250"
		+ " consulta 1320 banco2"
	),
	(
		"420 bobina 465 central 525 torno 596 bobina 671 central 760 torno"
		+ " 810 bobina 900 central 982 reposo 1028 torno 1110 bobina 1200"
		+ " central 1270 torno 1337 mate"
	),
	(
		"420 fila1 432 taburete 486 costura 605 tela 694 fila3 705 fila2 716"
		+ " fila1 727 taburete 784 costura 929 tela 1100 fila2 1111 fila1 1122"
		+ " taburete 1191 costura 1308 tela"
	),
	(
		"420 fila2 432 fila1 443 silla 486 alumno 617 señal 680 fila1 694"
		+ " silla 750 alumno 883 señal 1041 alumno 1089 fila1 1100 silla 1164"
		+ " señal 1282 reposo"
	),
	(
		"420 fila3 432 fila2 443 fila1 454 carta 510 notas 621 archivo 681"
		+ " fila2 694 fila1 705 carta 771 notas 938 archivo 1070 fila3 1089"
		+ " fila2 1100 fila3 1111 fila2 1122 fila1 1133 carta 1220 archivo"
	),
	(
		"420 pagos 478 diario 545 radio 638 pagos 718 diario 810 archivo 883"
		+ " pagos 987 notas 1065 radio 1138 pagos 1268 notas 1360 pagos"
	),
	(
		"420 filtros 499 cajón 537 filtros 618 fardos 651 filtros 806 cajón"
		+ " 858 filtros 937 fardos 996 filtros 1104 cajón 1155 filtros 1270"
		+ " fardos 1320 cajón"
	),
	"420 herido 480 fiebre",
	(
		"420 catre 571 sereno 639 libro 725 banco 780 tela 866 sereno 943"
		+ " libro 1026 catre 1140 sereno 1256 libro 1365 sereno"
	),
	(
		"420 hermana 501 consulta 551 moneda 634 hermana 777 consulta 821"
		+ " hermana 970 moneda 1090 consulta 1142 hermana 1236 manta"
	),
	(
		"420 dina 473 conteo 542 inventario 633 dina 752 conteo 839"
		+ " inventario 917 dina 1043 conteo 1107 inventario 1194 dina 1287"
		+ " conteo"
	),
	(
		"420 luka 493 envío 585 luka 704 envío 798 luka 884 conteo 956 luka"
		+ " 1041 envío 1120 conteo 1178 luka 1260 envío 1368 luka"
	)
]
const RECOVERED := (
	"420 hermano 489 música 602 hermano 698 mate 780 música 882 hermano"
	+ " 950 banco2 1043 música 1228 hermano"
)
var paths: Dictionary = {}
var schedules: Array = []
var stamp := ""


static func arrival_day(day: int, order: int) -> int:
	return posmod(day - 1 + order, PAIRS.size())


static func visit_time(day: int, order: int) -> int:
	return ARRIVALS[order] + (0 if day == 1 else posmod(day * 17 + order * 7, 23) - 11)


static func visitors(day: int, minute: float) -> int:
	var turn := -1
	for i in ARRIVALS.size():
		var start := visit_time(day, i)
		if minute >= start and minute < start + 133:
			turn = i
	return turn


func plan(day: int, saved: bool, light: bool, blankets: bool) -> void:
	var key := str([day, saved, light, blankets])
	if stamp == key:
		return
	stamp = key
	schedules.clear()
	for i in DAYS.size():
		var spec: String = DAYS[i]
		if i == 11:
			spec = RECOVERED if saved else (spec if day == 1 else "420 fiebre")
		if i == 13 and saved:
			spec = (
				spec
				. replace("501 consulta", "501 banco")
				. replace("777 consulta", "777 reposo")
				. replace("1090 consulta", "1090 mate")
			)
		if i == 5 and light:
			spec = spec.replace("900 central", "900 práctica").replace(
				"1200 central", "1200 práctica"
			)
		if i == 6 and blankets:
			spec = spec.replace("605 tela", "605 banco2").replace("929 tela", "929 banco")
		var list := []
		var split := spec.split(" ")
		for j in range(0, split.size(), 2):
			var t := int(split[j])
			if t > 420 and i in [0, 1, 3, 4, 5, 9, 10, 12, 13, 14, 15]:
				t += posmod(day * 7 + (0 if i < 2 else i * 3) + j, 11) - 5
			list.append([t, split[j + 1]])
		schedules.append(list)


func path(a: String, b: String) -> PackedVector2Array:
	var key := a + "_" + b
	if paths.has(key):
		return paths[key]
	var start: Array = THRESHOLDS.get(a, []).duplicate()
	var end: Array = THRESHOLDS.get(b, []).duplicate()
	var middle := []
	for group: Array in ROOMS:
		if a not in group or b not in group:
			continue
		if "escalera" in group:
			middle = [[POSTS[a][0], 6.74], [POSTS[b][0], 6.74]]
		elif "fila1" in group:
			middle = []
		elif "cama" in group:
			middle = [[-20, 12.66]]
		elif "torno" in group:
			middle = [[20, 12.5]]
		elif "fondo" in group:
			middle = [[-12.18, 11.52]]
		elif "silla" in group:
			middle = [[-6.1, 14.01]]
		elif "catre" in group or "manta" in group:
			middle = [[POSTS[a][0], 22.39], [POSTS[b][0], 22.39]]
		start = []
		end = []
		break
	end.reverse()
	var line := PackedVector2Array()
	for pt in [POSTS[a]] + start + middle + end + [POSTS[b]]:
		var p := Vector2(pt[0], pt[1])
		if line.is_empty() or line[-1] != p:
			line.append(p)
	paths[key] = line
	return line


# Un punto de parada o un tramo de marcha con rumbo y distancia reales.
func sample(line: PackedVector2Array, elapsed: float, speed: float) -> Array:
	var d := elapsed * speed
	for n in range(1, line.size()):
		var diff := line[n] - line[n - 1]
		if d <= diff.length():
			var p := line[n - 1] + diff.normalized() * d
			return [p.x, p.y, atan2(-diff.x, -diff.y), "walk", speed]
		d -= diff.length()
	return []


func activity(i: int, minute: float) -> Array:
	var duty: Array = schedules[i]
	var j := 0
	while j + 1 < duty.size() and minute >= duty[j + 1][0]:
		j += 1
	var to: String = duty[j][1]
	if j > 0:
		var origin: String = duty[j - 1][1]
		var speed := .96 + .073 * (i % 4)
		if i == 11:
			speed = .64 if to == "fiebre" else .84
		var moving := sample(path(origin, to), (minute - duty[j][0]) * 2., speed)
		if not moving.is_empty():
			if i == 3 and to in ["fardos", "carga"]:
				moving[3] = "haul"
			if origin == "fila1" and to not in ["fila2", "fila3"]:
				moving[3] = "soup"
			return moving
	return POSTS[to].duplicate()


## Entra desde la escalera y vuelve por el mismo camino al salir de descanso.
func courier(visit: Dictionary, tick: float) -> Array:
	if visit.is_empty() or tick < visit.time or tick >= visit.until:
		return []
	var injured: bool = visit.hurt > 0
	var stop: String = visit.get("post", "botica" if injured else "té")
	var line := path("llegada", stop)
	var pace := .98 if injured else 1.23
	var travel := 0.
	for i in range(1, line.size()):
		travel += line[i - 1].distance_to(line[i]) / pace
	var offset: float = visit.get("delay", 0.)
	var elapsed: float = (tick - visit.time) * 2. - offset
	if elapsed < 0:
		return []
	var left: float = (visit.until - tick) * 2. - offset
	if left < 0:
		return []
	if left < travel:
		line = line.duplicate()
		line.reverse()
		elapsed = travel - left
	var moving := sample(line, elapsed, pace)
	if not moving.is_empty():
		return moving
	var rest: Array = POSTS[stop].duplicate()
	if injured and stop != "botica":
		rest[3] = "cough"
	return rest


func guest(i: int, minute: float, day: int, turn: int) -> Array:
	if turn == -1 or i / 2 != arrival_day(day, turn):
		return []
	var clock: float = (minute - visit_time(day, turn)) * 2. - (i % 2) * 2.3
	var stop := "barra" if i % 2 == 0 else "fondo"
	if clock < 0 or clock >= 262:
		return []
	var line := path("puerta", stop)
	var pace := 1.12 + .055 * (i % 2)
	if clock >= 217:
		line = line.duplicate()
		line.reverse()
		var out := sample(line, clock - 217, pace)
		return out
	var at := sample(line, clock, pace)
	return POSTS[stop].duplicate() if at.is_empty() else at

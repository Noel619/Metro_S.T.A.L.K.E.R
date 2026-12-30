extends RefCounted
## Las coordenadas son del modelo, antes del giro de transporte. Las fichas que
## comparten malla comparten también sus puntos de contacto.
enum Form { SHAFT, WRAP, CRADLE, PINCH, TRAY, BALE }
const R := &"Right"
const L := &"Left"
var turn := Basis.IDENTITY
var hands := {}
var support := {}
var side := 0.
var drop := .185
var distance := .49
var anchor := Vector3.ZERO
var aim_from_handle := false
var tip := Vector3.ZERO
var model := ""
var blend := 0.
var _return_grip := false
var _work_offset := Transform3D.IDENTITY
var _body: Node3D
var _bounds: AABB


func _init(item: Carryable) -> void:
	_body = item.body()
	_bounds = item.bounds()
	model = item.state.data.model
	tip = item.state.data.tip
	anchor = _bounds.get_center()
	_configure()
	_body = null


func _marker(id := "agarre") -> Vector3:
	var marker := _body.find_child(id, true, false) as Node3D
	assert(marker != null, model + " sin " + id)
	if marker == null:
		return anchor
	return _body.global_transform.affine_inverse() * marker.global_position


func _contact(which: StringName, point: Vector3, normal: Vector3, form: int, curl: float) -> void:
	hands[which] = {
		"point": point,
		"normal": normal.normalized(),
		"form": form,
		"curl": curl,
		"axis": Vector3.ZERO
	}


func _shaft(which: StringName, center: Vector3, axis: Vector3, radius: float, curl := .98) -> void:
	var outward := Vector3(1 if which == R else -1, 0, -.24)
	var normal := (turn.inverse() * outward).slide(axis.normalized()).normalized()
	_contact(which, center + normal * radius, normal, Form.SHAFT, curl)
	hands[which].axis = axis.normalized()
	hands[which].radius = radius


func _tool(
	axis: Vector3, radius: float, center: Vector3, direction := Vector3(-.29, .937, -.19)
) -> void:
	# El filo, la boca o la uña quedan por encima del puño, mirando al frente.
	var up := direction.normalized()
	var crossbar := Vector3(.91, .0, -.42).slide(up).normalized()
	if axis == Vector3.RIGHT:
		turn = Basis(up, crossbar.cross(up), crossbar)
	else:
		turn = Basis(crossbar, (-up).cross(crossbar), -up)
	anchor = center
	aim_from_handle = true
	side = .188
	distance = .405
	drop = .163
	_shaft(R, center, axis, radius)


func _wrap(center: Vector3, radius: float, curl := .57) -> void:
	anchor = center
	side = .135
	distance = .414
	drop = .158
	_contact(R, center + Vector3.RIGHT * radius, Vector3.RIGHT, Form.WRAP, curl)


func _both(x: float, y: float, z: float, curl := .32, cradle := .0) -> void:
	for s in [-1., 1.]:
		_contact(
			L if s < 0 else R, Vector3(x * s, y, z), Vector3(s, -cradle, .09), Form.CRADLE, curl
		)


func _flat(point: Vector3, angle := 40., thickness := .02) -> void:
	# Índice y corazón por debajo, pulgar sobre el borde cercano.
	turn = Basis(Vector3.RIGHT, deg_to_rad(angle))
	anchor = point
	side = .156
	drop = .163
	distance = .39
	# El pulgar debe salir por el canto de los paquetes gruesos.
	var thick := thickness > .028
	var normal := Vector3(.32 if thick else 0., -1, 0)
	_contact(R, point, normal, Form.TRAY if thick else Form.PINCH, .03)
	hands[R].width = thickness


func _configure() -> void:
	match model:
		"palanca":
			_tool(Vector3.RIGHT, .009, _marker() - Vector3(.086, 0, 0), Vector3(-.34, .926, -.164))
			_shaft(L, Vector3(.063, .009, 0), Vector3.RIGHT, .009)
			tip = Vector3(.173, .009, -.101)
			support = hands[L]
			hands.erase(L)
		"cizalla":
			var up := Vector3(0, .57, -.82).normalized()
			turn = Basis(up, Vector3.RIGHT.cross(up), Vector3.RIGHT)
			anchor = (_marker() + _marker("agarre_2")) * .5
			_shaft(L, _marker(), Vector3(1, 0, .13), .014)
			_shaft(R, _marker("agarre_2"), Vector3(1, 0, -.13), .014)
			tip = Vector3(.20, .016, 0)
			aim_from_handle = true
			distance = .413
			drop = .17
		"martillo":
			_tool(Vector3.FORWARD, .014, _marker())
			tip = Vector3(.05, .015, -.125)
		"navaja", "alicates", "destornillador", "cepillo_alambre", "llave_inglesa":
			var size := .014 if model in ["destornillador", "alicates"] else .009
			_tool(Vector3.RIGHT, size, _marker(), Vector3(-.33, .9, -.29))
			if tip == Vector3.ZERO:
				tip = Vector3(_bounds.end.x, anchor.y, 0)
		"escoba", "fregona":
			turn = Basis(Vector3.BACK, -.49) * Basis(Vector3.RIGHT, .053)
			anchor = Vector3(0, .81, 0)
			_shaft(R, Vector3(0, .975, 0), Vector3.UP, .014)
			_shaft(L, Vector3(0, .624, 0), Vector3.UP, .014)
			distance = .528
			drop = .185
			aim_from_handle = true
		"cepillo":
			turn = Basis(Vector3.UP, 1.18)
			anchor = Vector3(0, .065, 0)
			_contact(R, Vector3(0, .075, 0), Vector3.UP, Form.BALE, .71)
			side = .14
			distance = .43
		"cubo":
			turn = Basis(Vector3.UP, 1.29)
			anchor = Vector3(0, .375, 0)
			_contact(R, anchor, Vector3.UP, Form.BALE, 1.03)
			side = .22
			drop = .133
		"bolsa_basura":
			_wrap(Vector3(0, .439, 0), .029, .82)
			turn = Basis(Vector3.UP, -1.25)
			hands[R].normal = turn.inverse() * Vector3.RIGHT
			hands[R].point = anchor + hands[R].normal * .032
			side = .23
			drop = .122
			distance = .51
		"mascara":
			_both(.07, .137, .01, .51, .14)
			distance = .462
			drop = .148
			turn = Basis(Vector3.RIGHT, -.12)
		"taza_esmaltada":
			_wrap(Vector3(.060, .045, 0), .003, .94)
			side = .18
		"samovar":
			_both(.167, .219, 0, .89)
		"microscopio":
			_contact(R, Vector3(.017, .064, -.03), Vector3.RIGHT, Form.WRAP, .79)
			_contact(L, Vector3(-.044, 0, .014), Vector3.DOWN, Form.TRAY, .26)
			drop = .119
		"cuerda":
			turn = Basis(Vector3.RIGHT, 1.15)
			anchor = Vector3(0, 0, 0)
			_both(.149, .023, .028, .78)
			drop = .14
		"chatarra_cobre":
			turn = Basis(Vector3.RIGHT, .95)
			_both(.097, .022, .013, .76)
			hands[L].point = Vector3(-.09, .027, .012)
		"prismaticos":
			_both(.084, .028, -.017, .66)
			anchor = Vector3(0, .027, -.015)
			distance = .394
			turn = Basis(Vector3.RIGHT, .28)
		"camara_fotos":
			_both(.068, .038, .001, .49)
			distance = .395
			turn = Basis(Vector3.UP, PI)
			var contact: Dictionary = hands[L]
			hands[L] = hands[R]
			hands[R] = contact
		"dosimetro":
			_both(.064, .033, .054, .50)
			turn = Basis(Vector3.RIGHT, .91)
			distance = .425
			drop = .145
		"radio_bolsillo":
			_both(.074, .048, .009, .47)
			distance = .38
			drop = .135
		"marco_foto":
			_both(.067, .056, -.003, .32)
			distance = .38
			drop = .115
		"cuaderno", "icono":
			_both(.079 if model == "cuaderno" else .10, .012, .058, .41)
			turn = Basis(Vector3.RIGHT, .98)
			distance = .4
			drop = .112
		"caja_carton", "caja_carton_grande", "caja_carton_pequena", "caja_madera", "bidon", "radio":
			var half := _bounds.size * .5
			_both(
				half.x * (.973 if model != "caja_madera" else 1.),
				anchor.y - half.y * .24,
				anchor.z + half.z * .69,
				.26,
				.14
			)
			distance = .51 + maxf(0, half.z - .11)
			drop = .156 + maxf(0, half.y - .12) * .65
			if model == "bidon":
				_both(.252, .39, .141, .18)
			if model == "radio":
				_both(.22, .212, .069, .27)
				anchor.y = .14
				drop = .163
		"carton_plegado":
			_both(.302, .014, .128, .38, .77)
			turn = Basis(Vector3.RIGHT, .44)
			distance = .575
		"bateria_coche":
			_both(.12, .036, .032, .33, .68)
			drop = .208
		"botas":
			_both(.105, .095, .035, .45, .22)
		"lena":
			_both(.18, .009, .022, .41, .94)
		"paquete_correos", "botiquin":
			_both(
				_bounds.size.x * (.5 if model == "botiquin" else .484),
				_bounds.size.y * .26,
				.032,
				.42,
				.38
			)
		"papeles", "manoplas", "trapo", "gorro_orejeras":
			_both(_bounds.size.x * .414, _bounds.size.y * .28, .038, .49, .71)
			if model == "papeles":
				_both(.143, .01, .036, .32, 1.4)
			elif model == "trapo":
				_both(.106, .035, .029, .52, .81)
			elif model == "gorro_orejeras":
				_both(.083, .05, .036, .42, .61)
			turn = Basis(Vector3.RIGHT, .44)
		"sopa", "hornillo", "quinque", "despertador", "filtro", "tarro_pepinillos":
			var sizes := {
				"sopa": Vector3(.07, .045, 0),
				"hornillo": Vector3(.079, .04, 0),
				"quinque": Vector3(.062, .036, 0),
				"despertador": Vector3(.052, .068, 0),
				"filtro": Vector3(.052, .035, 0),
				"tarro_pepinillos": Vector3(.048, .06, 0)
			}
			var at: Vector3 = sizes[model]
			_both(at.x, at.y, 0, .46, .24)
			drop = .138
			distance = .419
		"botella_verde", "botella_marron", "botella_rota":
			_wrap(Vector3(0, .046 if model == "botella_rota" else .112, 0), .037, .59)
		"lata", "leche_condensada", "lata_vacia":
			_wrap(Vector3(0, _bounds.size.y * .45, 0), .038, .56)
		"linterna":
			_wrap(Vector3(0, .051, 0), .032, .64)
		"yodo", "aguja_hilo", "pila_petaca", "valvulas":
			var radius := .03 if model == "pila_petaca" else .015 if model == "yodo" else .018
			_wrap(Vector3(0, .031, 0), radius, .81)
		"bombilla", "bombilla_fundida":
			turn = Basis(Vector3.BACK, 1.42)
			anchor = Vector3(-.038, .032, 0)
			_shaft(R, anchor, Vector3.RIGHT, .014, .75)
			side = .144
			distance = .373
			drop = .147
		"tiza":
			_flat(Vector3(.023, 0, 0), 40., .012)
			turn = Basis(Vector3.RIGHT, .67) * Basis(Vector3.UP, 2.52)
			aim_from_handle = true
			tip = Vector3(.056, .006, 0)
		"brujula", "reloj_pulsera", "podometro":
			_flat(Vector3(.008, 0, .021), 51., .01)
		"reloj_bolsillo", "medalla":
			_flat(Vector3(.012, 0, .016), 53., .012)
		"etiqueta":
			_flat(Vector3(.037, .0, .012), 48., .003)
		"billetes", "bolsa_plastico", "ganzuas", "cerillas", "cinta_aislante":
			_flat(Vector3(_bounds.size.x * .27, .001, .011), 39., _bounds.size.y)
		"jeringa", "botiquin_militar", "analgesicos", "pastillas_antirradiacion":
			_flat(Vector3(_bounds.size.x * .27, .001, .011), 39., _bounds.size.y)
		"pan":
			_flat(Vector3(.044, .006, -.01), 19., _bounds.size.y)
		"salo", "azucar":
			_flat(Vector3(.047, 0., -.01), 19., _bounds.size.y)
		"jabon", "antibioticos", "insulina":
			_flat(Vector3(.024, .001, 0), 24., _bounds.size.y)
		"lata_espadines", "vendas", "velas", "clavos":
			_flat(Vector3(.024, .001, 0), 24., _bounds.size.y)
		_:
			# Los futuros modelos sin definir aún conservan la búsqueda geométrica.
			pass


func update(player: Player, delta: float) -> void:
	blend = move_toward(blend, 1. if player.working else 0., delta * 5.8)
	player.arms().grip.bracing = player.working
	if player.inspecting:
		_return_grip = true
	elif _return_grip and not hands.is_empty():
		var rest := turn.get_rotation_quaternion()
		player.hold_rotation = player.hold_rotation.slerp(rest, 1. - exp(-13. * delta)).normalized()
		if absf(player.hold_rotation.dot(rest)) > .99999:
			player.hold_rotation = rest
			_return_grip = false


## Mantener la uña en la misma lama. El tirón describe un arco alrededor
## de ella. La proyección conserva el punto de mira incluso a distancia.
func pry(hold: Transform3D, eye: Transform3D, target: Vector3, pull: float) -> void:
	var local := eye.affine_inverse() * target
	var hook := local.limit_length(.62)
	var shaft := Vector3(-.72, .46 + .38 * pull, -.46 + .13 * pull).normalized()
	var back := Vector3.BACK.slide(shaft).normalized()
	var basis := Basis(shaft, back.cross(shaft), back)
	var action := Transform3D(basis, hook - basis * tip)
	_work_offset = hold.affine_inverse() * eye * action


func aim_at(hold: Transform3D, aim: Vector3) -> void:
	var point := hold.affine_inverse() * aim
	if not aim_from_handle:
		var target := tip if tip != Vector3.ZERO else _bounds.get_center()
		_work_offset = Transform3D(Basis.IDENTITY, (point - target).limit_length(.32))
		return
	var tool := tip - anchor
	var reach := point - anchor
	if reach.length_squared() < .0001 or tool.length_squared() < .0001:
		return
	var orientation := Basis(Quaternion(tool.normalized(), reach.normalized()))
	var push := (reach - orientation * tool).limit_length(.19)
	_work_offset = Transform3D(orientation, anchor + push - orientation * anchor)


func at_work(hold: Transform3D) -> Transform3D:
	# Interpolar el puño y la rotación por separado evita que el mango
	# describa un arco al empezar o terminar un gesto.
	var t := smoothstep(0., 1., blend)
	var result := Transform3D.IDENTITY.interpolate_with(_work_offset, t)
	result.origin = anchor.lerp(_work_offset * anchor, t) - result.basis * anchor
	return hold * result

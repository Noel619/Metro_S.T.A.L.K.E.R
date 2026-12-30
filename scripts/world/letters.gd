extends RefCounted
## Objetos, rótulo y memoria que deja cada barrio junto al paso a las escaleras.
const RECORDS := {
	"PLZ":
	[
		"ПОЧТА",
		"paquete_correos",
		"caja_etiquetas",
		(
			"El último tren salió con dos vagones de cartas. Todavía me traen "
			+ "paquetes a la ventanilla. Los acepto. No me atrevo a decirles que han "
			+ "levantado la vía."
		)
	],
	"BLQ":
	[
		"ДОМКОМ",
		"samovar",
		"taza_esmaltada",
		(
			"Si os despertáis y aquí hace frío, subid al cuarto. Ania ha unido tres "
			+ "estufas al mismo tubo. Llevad una silla. Las nuestras ya las quemamos."
		)
	],
	"AVM":
	[
		"РЫНОК",
		"tarro_pepinillos",
		"lata_espadines",
		(
			"Precios de hoy. Una vela por un kilo de patatas. Dos por un litro de "
			+ "leche. Si el vendedor empieza a toser en el paso subterráneo, miradle "
			+ "los pies antes de acercaros."
		)
	],
	"OBR":
	[
		"МАСТЕРСКАЯ",
		"martillo",
		"llave_inglesa",
		(
			"No arranques el generador hasta que veas luz en el otro extremo del "
			+ "puente. Ayer volvió a encenderse una ventana. Esta vez conté hasta seis."
		)
	],
	"IND":
	[
		"СМЕНА  3",
		"radio",
		"alicates",
		(
			"Se ha parado la sirena de la fábrica. Los del tercer turno siguen "
			+ "llegando a las seis. Se sientan en la escalera y esperan a que alguien "
			+ "reparta los cascos."
		)
	],
	"PHO":
	[
		"ПАРК",
		"camara_fotos",
		"gorro_orejeras",
		(
			"Anoche las cadenas de las sillas empezaron a tintinear. No era un motor. "
			+ "Con el viento del norte la rueda todavía gira un poco."
		)
	],
	"HOS":
	[
		"ПРИЁМ",
		"botiquin_militar",
		"vendas",
		(
			"Cada mañana cambio la fecha en las pulseras de los que no han venido a "
			+ "buscar. Si alguien pregunta por una niña con una manopla azul, está en "
			+ "el sótano."
		)
	],
	"CEN":
	[
		"ГОСТИНИЦА",
		"reloj_bolsillo",
		"marco_foto",
		(
			"Habitación 16. Han devuelto la llave por debajo de la puerta, con la "
			+ "misma nota de ayer. El ascensor lleva cuatro inviernos parado. Hoy se "
			+ "encendió el botón."
		)
	],
	"ZC":
	[
		"ДОЗИМЕТРИЯ",
		"dosimetro",
		"jeringa",
		(
			"El contador de la entrada se quedó mudo a mediodía. Cambié la pila y "
			+ "volvió a chasquear. El chico que quitó el cordón ya había cruzado el "
			+ "patio."
		)
	]
}

const POOL := [
	"gasa",
	"fusible",
	"bobina",
	"fotografia",
	"carta",
	"cruz",
	"mapas",
	"alambre",
	"valvula",
	"foco",
	"libro",
	"brujula_militar",
	"medallon",
	"filtro",
	"clavos",
	"vendas",
	"papeles",
	"lata_conserva",
	"cuerda",
	"pila_petaca",
	"martillo",
	"navaja"
]

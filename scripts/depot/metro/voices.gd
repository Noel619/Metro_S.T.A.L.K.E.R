extends RefCounted
## Historias ligadas al nombre de cada persona. Una pregunta no elegida
## queda disponible al volver. El recuerdo se desbloquea al cambiar de día.
const PEOPLE = {
	"Matvéi":
	[
		"Correo de la vía este",
		"Si ves a mi hermana, dile que el sobre llegó seco.",
		"¿Por qué llevas dos sellos?",
		"Uno es de goma. El otro es una patata. Me la talló Yegor cuando cerraron correos.",
		"¿Y si nadie recoge una carta?",
		"La llevo encima tres inviernos. Después la leo en voz alta al pasar por la dirección.",
		"Me preguntaron por la carta del quinto. Veinte años y aún se acuerdan del piso."
	],
	"Yegor":
	[
		"Aprendiz de señales",
		"No me quito el reloj. El cierre está soldado.",
		"¿Quién lo soldó?",
		"Yo. A los once años, con la correa puesta. Matvéi todavía se ríe.",
		"¿Qué escuchas?",
		"El raíl. Cuando cruje por el frío parece que alguien viene a recogernos.",
		"He vuelto a ponerlo en hora. Esta vez con el reloj de la cocina."
	],
	"Semyón":
	[
		"Maestro de conductos",
		"No toques la manga, que lo dejas todo negro.",
		"¿Siempre trabajaste en esto?",
		"Antes desatascaba chimeneas. El último cliente me pagó con un canario.",
		"¿Qué pasó con el canario?",
		"Se lo quedó la del comedor. En la cocina vive mejor que yo.",
		"Klim ha silbado hoy. Un instante pensé que había vuelto el pájaro."
	],
	"Klim":
	[
		"Ayudante de Semyón",
		"¿Te importa si me quedo de este lado? Del otro oído apenas oigo.",
		"¿Fue un disparo?",
		"Una válvula. Semyón se tumbó sobre mí para que el agua no me quemara la cara.",
		"¿Qué llevas cosido ahí?",
		"Un trozo de filtro limpio. Lo comparo con los que intentan venderme.",
		"Estoy enseñándole a Semyón a hablar con las manos. Sólo aprende los insultos."
	],
	"Román":
	[
		"Recuperador de pilas",
		"Si una radio dice tu nombre, espera a que lo repita.",
		"¿Te ha pasado?",
		"Con la voz de mi padre. Me quedé junto al aparato hasta que se agotó la última pila.",
		"¿Por eso las buscas?",
		"Por si vuelve a llamar. Y porque Yuri paga hasta por las gastadas.",
		"Anoche sólo se oía el mar. Me dormí con los cascos puestos."
	],
	"Galina del Norte":
	[
		"Herrera de las vías",
		"Aquí hay otra Galina. Si buscas a la de los papeles, sigue de largo.",
		"¿Qué fabricas?",
		"Bisagras. Antes hacía patines, pero ya nadie se fía del hielo.",
		"¿De dónde sale el hierro?",
		"De las vías muertas. Las vivas las dejo en paz, por si vuelve el último tren.",
		"Le hice un patín a Kolya. Dice que le falta otro. Qué exigente."
	],
	"Zoya":
	[
		"Correo de la botica",
		"Si vas a sentarte, déjame el lado de la puerta. Tengo que ver la escalera.",
		"¿Por qué sales sola?",
		"Antes iba con mi madre. Caminaba muy deprisa. Todavía doy dos pasos de más al llegar al cruce.",
		"¿Qué hay en la bolsa?",
		"Un termómetro roto y un dedal. Las ampollas las llevo dentro del abrigo, contra la piel.",
		"Lidia me ha cosido un bolsillo por dentro. Hoy he podido volver con las dos manos libres."
	],
	"Sasha":
	[
		"Guardia del oeste",
		(
			"Deja las manos donde las vea. Perdona. Se me ha quedado la frase"
			+ " hasta para pedir el pan."
		),
		"¿Qué vigilas?",
		(
			"La puerta está bien. Vigilo a Lev. Va por la cuarta noche sin"
			+ " dormir y apunta dos veces al mismo hombre."
		),
		"¿Qué llevas en la manga?",
		(
			"Una campanilla del trineo de mi hija. Si me duermo de pie me"
			+ " delata. Si viene ella, me conoce."
		),
		"Anoche cubrí una hora de Lev. Me dejó una manzana en el casco."
	],
	"Lev":
	[
		"Relevo de la escalera",
		"A los que bajan les miro las botas. La cara la pueden poner como quieran.",
		"¿Qué dicen las mías?",
		(
			"Que has pisado carbón. Si fuera sal, te pediría que no pasaras del"
			+ " felpudo. Se nos oxida hasta el pan."
		),
		"¿Quién te enseñó?",
		(
			"Mi mujer, revisora del tranvía. Sabía en qué parada subiría cada"
			+ " uno por la tierra del dobladillo."
		),
		"Hoy he barrido yo. Debajo del banco había dos billetes del ocho," + " todavía sin picar."
	],
	"Elena":
	[
		"Cocina del andén",
		"Prueba esto. Sin mentir. ¿A qué sabe?",
		"A domingo.",
		(
			"Mi padre decía eso cuando no había carne. Le ponía una hoja de"
			+ " laurel y nos mandaba a buscar el hueso."
		),
		"A agua caliente.",
		(
			"¡Por fin alguien! Zina me ha cambiado la sal por azúcar dos veces."
			+ " Mañana etiqueto los botes."
		),
		"He apartado un plato para la última guardia. Esta vez lleva laurel de verdad."
	],
	"Piotr":
	[
		"Mozo del mercado",
		"Pon la oreja aquí. Si tintinea es de la farmacia. Si huele a manzana, también.",
		"¿Y si no suena?",
		(
			"Son cartas. Las envuelvo en trapos y las marco como vidrio. Es la"
			+ " única manera de que las traten bien."
		),
		"¿Quién te escribe a ti?",
		(
			"Nadie. Me escribo yo en la estación del río y me espero aquí. A"
			+ " veces me adelanto al correo."
		),
		"Ha llegado mi carta. Puse que me perdonaba una deuda. Qué buen tipo."
	],
	"Lidia":
	[
		"Enfermería",
		(
			"Si vienes por Antón, háblale del tiempo que hace. Aquí dentro todos"
			+ " le preguntan por la pierna."
		),
		"¿Ya eras médica?",
		(
			"Veterinaria de guardia. Me trajeron a la primera persona en la"
			+ " puerta de una nevera. Nadie me pidió el título."
		),
		"¿Cómo puedo ayudar?",
		(
			"Al pie de la cama está el fondo de curas. Y si vas al coche 03,"
			+ " mira cómo duermen. Las mantas también curan."
		),
		(
			"Alguien dejó una manzana en mi mesa. La he partido en ocho, como"
			+ " hacíamos en la facultad."
		)
	],
	"Yuri":
	[
		"Electricista de turno",
		"¿Oyes ese zumbido? Si cambia de tono mientras hablamos, suelta la barandilla.",
		"¿Qué se ha roto?",
		(
			"La turbina dos aguanta. Se fundió el puente del cuadro. Recoge el"
			+ " fusible en mi mesa y sigue el túnel del taller."
		),
		"¿Cómo aprendiste?",
		(
			"Montaba las luces del teatro. Una vez hice nevar con papel de"
			+ " oficina. Ahora daría un mes de sueldo por un patio seco."
		),
		"Anoche soñé con el teatro. Aplaudían cuando se encendían las luces del pasillo."
	],
	"Mila":
	[
		"Costurera del coche 03",
		(
			"No tires ese hilo. Con cuatro como ese hago un ojal y con dos"
			+ " ojales salvo un abrigo."
		),
		"¿De dónde sale tanta tela?",
		(
			"Del telón del cine. Si descoses una manta todavía puedes leer"
			+ " SALIDA DE EMERGENCIA al revés."
		),
		"¿Qué estás cosiendo?",
		(
			"Un bolsillo por dentro de cada manta. Para guardar la foto que uno"
			+ " mira antes de dormir."
		),
		"Te he guardado un retal. Si ves a Vera, dile que el azul no destiñe."
	],
	"Kolya":
	[
		"Aprendiz de señales",
		"Una raya por cada tren que no llega. Voy a tener que buscar otra pared.",
		"¿Esperas a alguien?",
		(
			"A mi abuelo. Bajó a cambiar una aguja y me dejó la gorra. Me está"
			+ " empezando a quedar pequeña."
		),
		"¿Me enseñas el código?",
		(
			"Dos destellos, vía libre. Tres, alguien a pie. Si ves cuatro soy"
			+ " yo, que me he equivocado."
		),
		(
			"Esta madrugada vi tres luces. Eran los del río. Les pedí que la"
			+ " próxima vez buscasen una gorra igual."
		)
	],
	"Galina":
	[
		"Archivera",
		"Firma aquí. Es broma. Ayer le pedí la firma a un gato. Me dejó" + " media pata de hollín.",
		"¿Qué archivas?",
		(
			"Los ruidos de arriba. Los apunto como puedo. La lluvia eran"
			+ " puntitos. Para el viento tuve que inventar una letra."
		),
		"¿Me dejas leer?",
		(
			"Página doce. Una bicicleta frena sobre grava. Lo apuntamos tres"
			+ " personas en barrios distintos, a la misma hora."
		),
		(
			"He puesto la huella del gato en la portada. Primer tomo de Historia"
			+ " Natural del Andén."
		)
	],
	"Raisa":
	[
		"Antigua revisora",
		"¿Billete? No te asustes. Es lo primero que me sale cuando alguien me mira así.",
		"¿Aún haces la ronda?",
		(
			"Hasta el buzón y vuelta. Antes tardaba cuarenta y cinco minutos."
			+ " Ahora, si me entretengo, dos."
		),
		"¿Cuál era tu parada favorita?",
		(
			"Los Abedules. Un señor se subía con un acordeón sin fuelle. Le"
			+ " dejaba pasar porque no podía tocarlo."
		),
		"Encontré el sacabocados. Con un poco de aceite todavía hace estrellas."
	],
	"Nikolai":
	[
		"Puesto de filtros",
		(
			"Antes vendía perfumes. Ahora me gano el pan asegurándome de que la"
			+ " gente no huela nada."
		),
		"¿Cómo compruebas los filtros?",
		(
			"Miro el sello y la fecha. Me fío más del óxido de la tapa que de la"
			+ " palabra del proveedor."
		),
		"¿Qué olor echas de menos?",
		(
			"La cáscara de mandarina sobre un radiador. Una gota y toda la casa"
			+ " sabía que era diciembre."
		),
		"Elena me ha traído una cáscara seca. La guardo en la lata que pone tornillos."
	],
	"Antón":
	[
		"Explorador del coche 05",
		"Si viene Vera, dile que yo entré andando. Lo de después ya se lo cuento yo.",
		"¿Dónde te pasó?",
		(
			"Bajo el puente. Oí a un crío pedir ayuda. Cuando volví a oírlo"
			+ " respiró en el mismo sitio de la frase. Corrí tarde."
		),
		"¿Qué trajiste?",
		(
			"Una cajita de música para mi hermana. Se ha perdido la llave. La"
			+ " hago girar con el canto de una moneda."
		),
		(
			"Vera descifró el mecanismo. Ahora tengo que aprender a dormir con"
			+ " un vals de tres notas."
		)
	],
	"Ilya":
	[
		"Sereno de los coches",
		(
			"Si hablo bajo es por los del turno de mañana. Me pasé diez años"
			+ " odiando a quien me despertaba."
		),
		"¿Por qué haces noches?",
		(
			"Era proyeccionista. A esta hora terminaba la segunda sesión y yo"
			+ " veía los créditos con la señora de la limpieza."
		),
		"¿Aún ves películas?",
		(
			"Las cuento al apagar la luz. Cada noche cambio el final. Ayer el"
			+ " tren se detuvo a tiempo."
		),
		"Te perdiste el estreno. Alguien hizo el ruido de la lluvia con un" + " puñado de arroz."
	],
	"Vera":
	[
		"Vecina del coche 05",
		(
			"Mi hermano siempre vuelve con algo inútil. Una cuchara torcida, una"
			+ " postal. No sabes cómo espero esas tonterías."
		),
		"¿Cómo reconozco a Antón?",
		(
			"Lleva mi bufanda. Le cosí una V por dentro y una A por fuera para"
			+ " que la gente supiera a quién devolvernos."
		),
		"¿Qué tienes ahí?",
		(
			"Una moneda de diez. Nuestro padre la dobló cerrando una puerta."
			+ " Desde entonces trae suerte. Eso dice Antón."
		),
		(
			"He dejado la puerta del cinco sin echar. Si vuelves tarde hay sitio"
			+ " para una persona más."
		)
	],
	"Dina":
	[
		"Delegada del dormitorio",
		"Luka dice que faltan dos cajas. Yo digo que sobra un lápiz en su bolsillo.",
		"¿Siempre discutís?",
		(
			"Desde que aprendimos a contar. De pequeños nos repartíamos hasta"
			+ " los agujeros de los calcetines."
		),
		"¿Qué falta en el dormitorio?",
		(
			"Mantas. Mira la placa del coche 03. Si juntamos doce rublos, Mila"
			+ " tiene trabajo para esta noche."
		),
		"Había una caja dentro de otra. De momento voy a dejar que Luka se disculpe."
	],
	"Luka":
	[
		"Contable del andén",
		"Uno, dos… ¿Por dónde iba? No pasa nada, llevo toda la vida empezando otra vez.",
		"¿Qué cuentas?",
		(
			"Cajas de medicinas. En el libro hay doce, aquí diez. Dina dice que"
			+ " las mire por dentro. Como si fueran muñecas rusas."
		),
		"¿Te gusta el trabajo?",
		(
			"Me gusta el último número. Cuando cuadra, cierro el libro y durante"
			+ " un segundo todo está en su sitio."
		),
		"He encontrado una caja. La otra la usé yo de asiento. No se lo digas a Dina."
	],
	"Ania":
	[
		"Cartógrafa · Dársena",
		"Traigo el mapa en el forro. No lo despliego hasta que se me" + " descongelen los botones.",
		"¿Qué hay al otro lado del río?",
		(
			"Un barrio de chimeneas bajas. En una sale humo los martes. He"
			+ " marcado todos los martes que me quedan."
		),
		"¿Por qué el hilo rojo?",
		(
			"Las rutas seguras van cosidas. El carbón se borra con la nieve. Mi"
			+ " madre lee mis mapas con la yema del dedo."
		),
		"Pasamos por la chimenea. Era una panadería. Ya sé por qué sólo" + " amasan los martes."
	],
	"Boris":
	[
		"Buzo · Dársena",
		"La primera ronda la pago yo si alguien me quita estas botas.",
		"¿Buceas en invierno?",
		(
			"Abajo el agua no se mueve. Lo malo es volver a encontrar el"
			+ " agujero. Ania me lleva atado como a un perro."
		),
		"¿Qué hay bajo el hielo?",
		(
			"Un autobús con la luz de parada encendida. Sé que es un reflejo."
			+ " Igual le hago señas cada vez."
		),
		"Recuperé el letrero del autobús. Ahora cuelga sobre la puerta de nuestra cocina."
	],
	"Olga":
	[
		"Cartera · Abedules",
		"No te sientes encima de la saca. Ahí dentro hay dos bodas y un indulto.",
		"¿Cómo llegaste a ser cartera?",
		(
			"La primera semana buscaba a mi hermana. Luego todos me daban"
			+ " nombres. Aprendí a ordenarlos por parada."
		),
		"¿Me llevarías una carta?",
		(
			"A lápiz y sin sobre. Los sobres se los quedan en el control. Los"
			+ " dibujos pasan siempre."
		),
		(
			"Me siguió un perro tres estaciones. En el collar llevaba una"
			+ " dirección y una lista de la compra."
		)
	],
	"Timur":
	[
		"Explorador · Abedules",
		"¿Me guardas la silla? Con la mochila puesta tardo un minuto en dar la vuelta.",
		"¿Por qué esos cascabeles?",
		(
			"Los ato a las puertas que dejo atrás. Si suenan mientras estoy"
			+ " dentro, salgo por otro lado."
		),
		"¿Viajas con Olga?",
		(
			"Desde que me entregó una carta en medio de un tiroteo. Decía que"
			+ " volviese pronto. Y aquí estamos."
		),
		"Probé lo de la silla en casa. Resulta que la mochila pesa más que yo."
	],
	"Nina":
	[
		"Operadora · Línea Sur",
		"Si oyes silbar mi radio, apártate. Al que llama le da vergüenza que le oigan.",
		"¿Con quién hablas?",
		"Un maquinista sin tren. Cada tarde me dicta el parte de una vía que" + " ya no existe.",
		"¿Cómo sabes que es él?",
		(
			"Antes de cortar da dos golpecitos. Como llamaba mi hermano a la"
			+ " puerta cuando venía a por azúcar."
		),
		"Hoy dio tres golpes. Dice que mañana va a venir andando."
	],
	"Arsen":
	[
		"Sanitario · Línea Sur",
		"¿Tienes pulso? Bien. Ya podemos hablar de otra cosa.",
		"¿Por qué llevas dos relojes?",
		(
			"Uno marca los turnos del hospital. El otro se paró cuando nació mi"
			+ " hijo. Me sé la hora de memoria y aun así lo miro."
		),
		"¿Qué traes en el estuche?",
		(
			"Gafas. Catorce pares de graduaciones distintas. En cada parada"
			+ " alguien vuelve a leer el periódico."
		),
		"Me quedan doce pares. Una mujer leyó la etiqueta del frasco y se echó a reír."
	],
	"Zina":
	[
		"Puesto de sopa",
		"Tú llevas la consigna. Cuando encuentres una cuchara con un agujero, es mía.",
		"¿Para qué una cuchara rota?",
		(
			"Era de mi padre. La usaba para sacar la espuma del caldo. La buena"
			+ " la reservaba para los domingos."
		),
		"¿Qué hay hoy?",
		(
			"Pan a cuatro y sopa a diez. Deja el dinero en la tabla. Si ves a"
			+ " Elena, dile que la sal está en la lata azul."
		),
		(
			"¿Te acuerdas de la cuchara? Estaba en la caja del impuesto. Hasta"
			+ " eso me han querido cobrar."
		)
	],
	"Gleb":
	[
		"Chatarrero",
		"A mí me gustan las cosas rotas. Por lo menos no esconden lo que les pasa.",
		"¿Qué andas buscando?",
		(
			"Una bobina para el generador. El cobre nuevo brilla demasiado."
			+ " Prefiero el que ya ha pasado un invierno."
		),
		"¿Qué no venderías?",
		"La hebilla de mi padre. Una vez me dieron por ella una semana de" + " pan. Pasé hambre.",
		"Arreglé la hebilla con un trozo de antena. Ahora, si me agacho," + " sintonizo el sur."
	],
	"Mijaíl":
	[
		"Guardia civil",
		"Tengo cinco minutos antes de la lista. Si me ves mirar la puerta, no es por ti.",
		"¿Qué reloj buscas?",
		(
			"El del capitán. Tenía grabada la fecha de su boda. Su mujer dice"
			+ " que ya no recuerda el día."
		),
		"¿Por qué tanta prisa?",
		(
			"Estoy enseñando a leer a uno de los reclutas. Si llego tarde"
			+ " empieza la carta sin mí."
		),
		"Hoy el chico leyó mi apellido de un tirón. Lo malo es que era una multa."
	],
	"Yuri Pávlovich":
	[
		"Maestro",
		"He puesto deberes a los adultos. A los pequeños ya les sobra trabajo.",
		"¿Qué enseñas?",
		(
			"Geografía. Empezamos por los nombres de las calles. Ahora dibujamos"
			+ " la ciudad de memoria."
		),
		"¿Qué pasó con tu libreta?",
		(
			"Se quedó en la escuela 21. Tiene una página por alumno y un hueco"
			+ " en blanco para los que vuelvan."
		),
		"Han dibujado el río de dos colores. Un lado para cada orilla. No" + " pienso corregirlo."
	],
	"Sofía":
	[
		"Enfermera",
		"¿Puedo apoyar el bolso aquí? Llevo el turno entero oyendo cómo" + " chocan los frascos.",
		"¿Qué te falta?",
		(
			"Suero sin abrir. Busca en el archivo del hospital. Allí guardábamos"
			+ " cajas debajo de las historias clínicas."
		),
		"¿Cómo descansas?",
		(
			"Cuento las bombillas del túnel hasta quedarme dormida. Hace meses"
			+ " que no paso de la doce."
		),
		"Anoche llegué a dieciséis. Yuri está cambiando las bombillas."
	],
	"Irina":
	[
		"Telegrafista",
		"Tengo las yemas negras de cinta. Si te dejo una huella en el mostrador, perdona.",
		"¿Qué transmites?",
		(
			"Listas. Al final de cada una añado una palabra bonita que me sé de"
			+ " memoria. Hoy toca ciruela."
		),
		"¿Para qué la batería?",
		(
			"Para no perder el último turno de radio. Es cuando contestan los"
			+ " que trabajan de noche."
		),
		"Hoy me han contestado con otra palabra. Albaricoque."
	],
	"Lev Abrámovich":
	[
		"Relojero",
		(
			"Me aparto del reloj de la pared por educación. Lleva siete minutos"
			+ " de ventaja y no me ha pedido opinión."
		),
		"¿Por qué la cámara?",
		(
			"Era de mi hija. Vendía prensa en la plaza. Si queda película, deja"
			+ " la tapa cerrada, por favor."
		),
		"¿Arreglas radios?",
		(
			"Si me dejan una tarde con ellas. Primero les quito el polvo. A"
			+ " veces es suficiente con que alguien las escuche."
		),
		"He conseguido papel de revelado. Ahora me da miedo encender la luz."
	],
	"Piotr Ivánovich":
	[
		"Tornero",
		(
			"Si oyes que hablo solo es que estoy midiendo. Las cifras se me"
			+ " escapan si no las digo en voz alta."
		),
		"¿Qué pieza necesitas?",
		(
			"La bobina del torno del este. Reconocerás mi puesto por las marcas"
			+ " de tiza en el suelo."
		),
		"¿Qué fabricabas?",
		(
			"Ejes de locomotora. La última semana hice ciento veinte peonzas."
			+ " Aún me deben el material."
		),
		"Hoy he visto una de mis peonzas en el andén. Sigue girando derecha."
	],
	"Nadia":
	[
		"Lavandería",
		(
			"Si buscas algo en los bolsillos, hazlo antes de darme la ropa."
			+ " Luego todo es de la lavandería."
		),
		"¿Qué has encontrado?",
		(
			"Tres dientes de leche, una llave y una nota que decía que la llave"
			+ " estaba debajo del felpudo."
		),
		"¿Para quién es el botiquín?",
		(
			"Para la guardería. El que teníamos lo gastamos jugando a los"
			+ " médicos hasta que hizo falta de verdad."
		),
		"Han devuelto la llave. Ahora falta encontrar la puerta."
	]
}
const CLIENTS = {
	"vendedora": "Zina",
	"chatarrero": "Gleb",
	"guardia": "Mijaíl",
	"maestro": "Yuri Pávlovich",
	"medica": "Sofía",
	"operadora": "Irina",
	"relojero": "Lev Abrámovich",
	"tornero": "Piotr Ivánovich",
	"vecina": "Nadia"
}

# Persona que puede completar una historia → origen, tema escuchado, pregunta y réplica.
const LINKS = {
	"Olga":
	[
		"Timur",
		2,
		"Timur me contó lo del tiroteo. ¿Quién firmaba?",
		(
			"Yo. La escribí allí mismo, tumbada detrás de un coche. Me faltó"
			+ " valor para poner «vuelve a casa conmigo»."
		)
	],
	"Timur":
	[
		"Olga",
		1,
		"¿Llegasteis a encontrar a la hermana de Olga?",
		(
			"Sí. Estaba buscándola a ella. Nos cruzamos dos veces en la"
			+ " oscuridad antes de reconocer el silbido."
		)
	],
	"Ania":
	[
		"Boris",
		2,
		"¿Has visto la luz del autobús de Boris?",
		(
			"El otro día bajé yo. Hay una tira de espejo en el parabrisas. Le"
			+ " dije que el conductor le había devuelto el saludo."
		)
	],
	"Boris":
	[
		"Ania",
		1,
		"¿Has visto la chimenea de los martes?",
		(
			"La que echa humo a las seis. Todos los martes espero a que salga"
			+ " antes de meterme al agua. Me da calor."
		)
	],
	"Ilya":
	[
		"Mila",
		1,
		"Mila hace mantas con el telón. ¿Te duele?",
		(
			"Me dio una esquina con un agujero de proyector. Cuando encienden"
			+ " las luces del coche, tengo una luna en la cama."
		)
	],
	"Mila":
	[
		"Ilya",
		2,
		"¿Vas a las sesiones de Ilya?",
		(
			"Me sé de memoria las de amor. A veces dejo caer las tijeras para"
			+ " tapar el beso. Le da mucha vergüenza hacerlo."
		)
	],
	"Lev":
	[
		"Sasha",
		2,
		"¿Has oído alguna vez la campanilla de Sasha?",
		"La llevo yo en las rondas malas. No se lo digas. Su hija cosió dos iguales."
	],
	"Zina":
	[
		"Elena",
		2,
		"Elena dice que le cambiaste la sal.",
		"¡Una vez! La segunda fue ella, para que los niños se acabasen la calabaza."
	],
	"Vera":
	[
		"Antón",
		2,
		"¿Te enseñó Antón la caja de música?",
		(
			"Cuando nací me la puso al lado de la cuna. Llevo años haciendo como"
			+ " que no sé de dónde ha salido."
		)
	],
	"Arsen":
	[
		"Nina",
		2,
		"¿Has oído los dos golpes en la radio?",
		(
			"Una vez contesté yo. El hombre me pidió que le describiera cómo se"
			+ " peina Nina ahora. Estuvimos una hora."
		)
	],
	"Galina":
	[
		"Nikolai",
		2,
		"¿También archiváis olores?",
		(
			"Me trajo una cáscara envuelta en algodón. Abrimos el paquete en"
			+ " enero. Ahí tienes la primera página del invierno."
		)
	],
	"Yuri":
	[
		"Irina",
		2,
		"¿Le queda batería a Irina?",
		(
			"Le hice un cargador con la dinamo de una bici. Si el parte llega"
			+ " cada vez más despacio, es que me canso."
		)
	]
}

## El recado sólo se cierra cuando su destinatario responde. Sin caducidad.
const THANKS = {
	"Ania": "Espera, llévate este trocito de hilo. Si ve el color, sabrá que vienes de mi parte.",
	"Boris": "Gracias. Y si pregunta por el dueño de la gorra… dile que yo también sigo buscando.",
	"Olga": "Toma. Cuidado con la estrella, que se engancha en la tela del bolsillo.",
	"Timur": "Como Ilya se ponga a contarte la película entera, dile que el tren ya sale.",
	"Nina": "A las nueve en punto. Voy a dejar la frecuencia libre por si contesta alguien.",
	"Arsen": "El estuche abre por el costado. Galina se va a reír cuando vea la montura.",
	"Dina": "Tú fíjate en la cara que pone. Eso sí me lo tienes que contar.",
	"Sasha": "Si te dice que no tiene sueño, pregúntale quién ronca en la garita.",
	"Zina": "¡Eh! Si te ofrece probar el caldo, primero que lo pruebe ella.",
	"Gleb": "Dile que se lleve también el carrete. Que me lo devuelva cuando pueda."
}

const MAIL = {
	"Ania":
	[
		"Mila",
		"¿Le dices a Mila que aún llevo su hilo rojo? La costura aguantó hasta el río.",
		"Decirle que el mapa resistió",
		(
			"¿Ania sigue cosiendo? Entonces todavía hay una ruta al río. Le he"
			+ " guardado la madeja entera."
		),
		"Mila me mandó el resto del carrete. Ya puedo dibujar la otra orilla."
	],
	"Boris":
	[
		"Kolya",
		(
			"Encontré una gorra de señales junto a la esclusa. Dentro pone K."
			+ " Que no deje de buscar."
		),
		"Hablar con Kolya de la gorra",
		(
			"La K la bordé yo. Era lo primero que aprendí a escribir. Dile al"
			+ " buzo que mire bajo el andén viejo."
		),
		(
			"Kolya tenía razón. Encontramos huellas en la sala de bombas. Dos"
			+ " personas, botas distintas."
		)
	],
	"Olga":
	[
		"Raisa",
		"Llevo meses paseando un sobre con una estrella perforada. ¿Conoces" + " a una revisora?",
		"Llevar el sobre a Raisa",
		(
			"Es mi billete. Mi marido lo metió en una carta cuando cerraron la"
			+ " línea. Mira, aún tiene un viaje."
		),
		"Raisa me ha enviado la mitad del billete. El último viaje nos lo repartimos."
	],
	"Timur":
	[
		"Ilya",
		"En Abedules discuten cómo acababa la película del tren. Pregunta al" + " proyeccionista.",
		"Preguntarle a Ilya por el final",
		(
			"En la copia que llegó aquí faltaba el último rollo. Diles que el"
			+ " maquinista saltó. Es mi final favorito."
		),
		(
			"Todo Abedules aplaudió cuando saltó el maquinista. Hasta los que"
			+ " sabían que era mentira."
		)
	],
	"Nina":
	[
		"Vera",
		(
			"Reconocí tres notas en la radio. Dile a Vera que a las nueve toque"
			+ " su cajita junto al micro."
		),
		"Avisar a Vera de la emisión",
		(
			"Las tres primeras notas son de casa. Le tocaré las tres siguientes."
			+ " Sólo mi padre sabría acabar la frase."
		),
		(
			"Contestaron con el último compás. La voz era de un hombre mayor."
			+ " Vera tiene que oír esto."
		)
	],
	"Arsen":
	[
		"Galina",
		"En el fondo del estuche hay gafas de leer. Acércaselas a la que" + " escribe los sonidos.",
		"Entregar las gafas a Galina",
		(
			"¡Hay dos agujas en ese reloj! Espera un momento. Quiero leer mis"
			+ " propias notas en voz alta."
		),
		"Galina me ha mandado una página. Nunca había oído llover con los ojos."
	],
	"Dina":
	[
		"Luka",
		"Dile a Luka que mire debajo del taburete antes de pedir otra inspección.",
		"Pasarle la pista a Luka",
		(
			"¡La caja de vendas! Estaba sentado encima. Como se lo cuentes a"
			+ " Dina, mañana cuentas tú."
		),
		"Luka ha numerado los asientos. Hace dos días que no discutimos. Es rarísimo."
	],
	"Sasha":
	[
		"Lev",
		(
			"¿Le puedes decir a Lev que mañana le cubro la primera ronda? Si se"
			+ " lo digo yo, se ofende."
		),
		"Llevarle el relevo a Lev",
		"Vale. Sólo una hora. Déjale esta manzana donde guarda el casco.",
		"Dormí después del turno. Lev se acordó de devolverme el favor."
	],
	"Zina":
	[
		"Elena",
		"Dile a mi hermana que en la lata azul hay sal. AZUL. Y que me" + " devuelva el cucharón.",
		"Recordárselo a Elena",
		(
			"¿Azul? Llevo dos meses endulzando el caldo. El cucharón lo tiene"
			+ " ella detrás de la oreja."
		),
		"Mira qué bien sabe la sopa desde que nos pasas los recados."
	],
	"Gleb":
	[
		"Yuri",
		(
			"Dile al electricista que el cobre viejo está limpio. No tiene que"
			+ " pagarme hasta el deshielo."
		),
		"Avisar a Yuri del cobre",
		"Eso nos da para otra línea. La primera bombilla va a ir encima de su mesa.",
		"Me ha llegado una lámpara con mi nombre. No pienso venderla."
	]
}


static func change(who: String, station: Node) -> String:
	if station.has_changed("rescate"):
		match who:
			"Vera":
				return (
					"Antón ya cruza el coche solo. Dice que le devuelva la bufanda"
					+ " cuando vuelva a nevar."
				)
			"Antón":
				return "Hoy llegué hasta la puerta sin agarrarme. Mañana voy a intentar llegar al banco."
			"Lidia":
				return (
					"Esta mañana la cama de Antón estaba vacía. Qué gusto me ha dado"
					+ " tener que hacerla."
				)
	if station.has_changed("abrigo"):
		match who:
			"Mila":
				return "¿Has visto las mantas rojas? Por fin he gastado el telón entero."
			"Dina":
				return "Anoche nadie me pidió que le cediera la chaqueta. Gracias por las mantas."
			"Ilya":
				return "Con las mantas nuevas se durmieron antes de los créditos. Qué descanso."
	if station.value("luz", false):
		match who:
			"Yuri":
				return "Desde que cambiaste el fusible la aguja no se mueve. Puedo ir a enseñar a Kolya."
			"Luka":
				return "Han vuelto las luces. Ya no tengo excusa para equivocarme con las cuentas."
			"Sasha":
				return "Yuri dice que te debemos una. Pide el pase en el puesto de guardia."
	return ""

# Las rutas de los vivos · Tumansk 0.2.12

## Dónde observarlo

Pregunta a Lev o Sasha por la radio. Los dos guardias pueden contar el último suceso reciente del simulador. Si sales de día, observa desde lejos el recorrido entre la plaza y la avenida. Por allí pasan el correo de los Ferroviarios, los Cuervos, la Compañía del Puente y viajeros sin escolta. El horario de los cruces depende de lo que haya sucedido antes. Los disparos pueden alertar a otros grupos y espantar aves. La posición de un campamento y los colores junto a una ruta dan pistas sobre quién pasó por allí.

## El regreso de Zoya

Zoya sale sola de la plaza hacia los garajes. La reconocerás por la bolsa con una cruz. Cuando regresa, deja de estar en la calle y aparece en el rellano del metro. Camina hasta el bar o la segunda cama de la enfermería, según sus heridas. Al terminar el descanso vuelve a la escalera. El trayecto entre los dos niveles sigue siendo una transición. Pulsa H y pregúntale cómo le fue. Puede recordar una persecución, un señuelo, una herida o el resultado de la búsqueda.

Lidia guarda hasta cuatro cajas de ampollas en el estante. Cada caja cubre una consulta que de otro modo costaría 15 rublos. Una visita sin dolencias conserva la reserva. Si ya donaste mantas y las curas son gratuitas, también se conserva. Las existencias se comparten en cooperativo y se guardan con la ciudad.

## Los otros seis viajeros

Matvéi y Yegor traen el correo. Semyón y Klim buscan filtros. Román vuelve con pilas y Galina del Norte con hierro. Pregúntales por su viaje con H cuando estén descansando. Si tienes en la mano una venda en buen estado, limpia y sin embolsar, puedes entregársela a uno de los siete. Sale de tu inventario y se guarda con esa persona hasta que reciba otra herida. Si la usa, al volver te dirá dónde. Las heridas anteriores requieren tratamiento.

Mientras queden filtros de las expediciones, cada filtro cuesta 25 rublos en vez de 40. Las vendas de los correos sirven para las consultas por pérdida de sangre o hemorragia cuando no hay una cura gratuita ni ampollas disponibles. En el taller con corriente se pueden recoger pilas o clavos hechos con el hierro, una vez al día. Hay espacio para seis unidades de cada suministro, además del estante de Zoya. Las existencias se guardan y se comparten con los demás jugadores.

## Fuego cruzado y bajas

Las patrullas armadas pueden combatir en varios frentes. Cada pareja de grupos mantiene su propio enfrentamiento. Si llegan refuerzos, cada tirador elige entre los enemigos que puede ver. Si una patrulla abandona la pelea, los otros grupos conservan sus enfrentamientos. El recuerdo del agresor influye en la elección de blanco durante dos días. Tres heridas entre dos bandas, separadas por un día como máximo entre impactos, provocan una tregua de ocho horas.

Cerca del jugador, el anfitrión comprueba el recorrido de cada proyectil por tramos, con tiempo de vuelo y gravedad. La carabina de los Desertores dispara a 295 m/s con mayor dispersión y menor retroceso que el fusil de 360 m/s. Los puestos pueden cambiar de manos, reforzarse y quedar abandonados. En los portales cercanos con espacio para un puesto, primero se protege un lado con tablas y después el otro. El hueco central sigue expuesto.

Las heridas repetidas sin auxilio pueden ser mortales. El superviviente hereda la ruta y recuerda a quien perdió. Si no queda nadie, cesan los viajes. El cadáver permanece hasta tres días. Una patrulla puede descubrir una mochila a catorce metros. Si uno de sus tiradores vio caer a la víctima de su disparo, recuerda el punto durante una hora y puede volver desde 36 metros. Debe acercarse al cuerpo y detenerse dos minutos de juego para retirar munición, provisiones y carga una sola vez. Cerca del jugador debe tener el paso visible. La muerte se conserva aunque el cuerpo desaparezca. El libro del andén marca las ausencias de los viajeros conocidos.

## Cuando te dan el alto

Los Cuervos amenazan a desconocidos hasta 31 metros. Las otras patrullas armadas defienden un perímetro de 12 metros. Son valores iniciales de equilibrio. Importan la dirección de la mirada, la noche, el clima, la postura y la linterna. Si rompes la línea de visión o cambian de objetivo, tienen que volver a apuntar. Si un tercero se cruza, el tirador intenta desplazarse de lado. Un rival armado que está cerca puede atraer el fuego aunque el jugador siga a la vista.

Cada tirador sale con un máximo de seis cartuchos en dos cargas. Al vaciar el cargador busca cobertura si puede encontrarla en cinco metros. La recarga bloquea el tiro durante dos minutos del mundo, entre dos y cuatro segundos reales según el reloj. Cada impacto quita un 26 % de sangre y abre una hemorragia del 0,5 % por segundo. Con vendas o botiquín en la mano, mantén pulsado el botón izquierdo durante tres segundos.

Si una pareja conserva su botiquín, quien se mantiene en condiciones de ayudar se acerca al herido y lo venda antes de retirarse. La distancia y los obstáculos pueden frustrar el intento. Lejos del jugador se estima el tiempo de aproximación.

## Hoja de ruta

El alcance de esta entrega es una primera simulación jugable. **Parcial** indica que el sistema funciona para los casos descritos y tiene trabajo por delante.

| Fase | Estado | Implementado | Pendiente |
|---|---|---|---|
| 1. Entidades y percepción | Parcial | El tirador local compara jugadores y rivales visibles por distancia, peligro y continuidad. La Jauría compara presas de la ciudad con contactos de jugador. | Unificar totalmente los sentidos, el daño y las decisiones de objetivo de jugadores y NPC. |
| 2. Identidad y memoria | Parcial | 21 personas iniciales en 12 unidades. Memoria del agresor, ayudas, pérdidas permanentes y sucesión dentro de una pareja. | Rescate a distancia, reemplazos y relaciones que evolucionen a largo plazo. |
| 3. Facciones y territorio | Parcial | Siete afiliaciones, control temporal en ocho zonas, represalias y treguas entre bandas. | Pactos negociados, extorsión y reputación. |
| 4. Depredación | Parcial | Las manadas priorizan a solitarios. Un caminante que recuerda una persecución puede dejar comida. Los aliados prestan ayuda. | Heridas por perro, competencia entre manadas, caza en interiores y representación íntegra de la segunda jauría. |
| 5. Combate | Parcial | Varias patrullas simultáneas, avisos, fusiles y carabinas, proyectiles locales, cobertura, venda y recarga. | Rendición, maniobras coordinadas y daño colateral. El combate lejano sigue siendo probabilístico. |
| 6. Expediciones | Parcial | Recorridos de ida y vuelta, tres caminantes solos, correos y expediciones en pareja. | Selección autónoma de destinos según escasez, escoltas y búsqueda de desaparecidos. |
| 7. Ocupación | Parcial | Puestos fortificados por etapas en portales, con cobertura física, cambios de control y abandono. | Guarniciones interiores, construcción libre, asedio y daños en las defensas. |
| 8. Recursos | Parcial | Reservas locales, pérdida de carga y entregas que cambian el precio de los filtros, las consultas y el material disponible en el taller. | Extender el intercambio al resto del inventario de la consigna y simular rutas de comercio alternativas. |
| 9. Consecuencias | Parcial | Bajas persistentes, cadáveres hasta 72 horas, saqueo entre NPC y rastros de actividad. | Saqueo de cadáveres por el jugador, degradación del escenario y búsqueda de desaparecidos. |
| 10. Estación | Parcial | Noticias de la radio, siete viajeros con regreso, diálogos de viaje, vendas personales y ausencias en el libro. | Peticiones de socorro, encargos derivados y más reacciones de los vecinos ante una pérdida. |
| 11. Atmósfera | Parcial | Las detonaciones nacen en enfrentamientos, se atenúan con la distancia, el viento y los muros y entran en el sistema de ruidos. | Fogatas visibles a distancia, luces en interiores, humo y voces por banda. |
| 12. Validación | Parcial | Ensayo autónomo de 30 días, guardado intermedio, encuentros controlados y pruebas locales de red. | Comparar más semillas, medir rendimiento con más población y verificar cooperativo prolongado. |

## Cómo reproducir la prueba

Con Godot 4.7.2, desde la carpeta del proyecto, ejecuta los comandos siguientes.

```sh
godot --headless --editor --import
godot --headless -s tools/godot/record_city.gd
godot --headless -s tools/godot/record_city.gd -- 0 1 2 3 4 5
bash tools/test_game.sh test_fronts.gd test_fire_control.gd test_sociedad.gd test_ecology.gd test_threats.gd test_jauria.gd test_exterior_vivo.gd test_perception.gd test_distractions.gd test_wounds.gd test_surface_body.gd
bash tools/test_game.sh test_life.gd test_platform.gd test_immersion.gd
bash tools/test_game.sh test_story.gd
```

Sin argumentos, el ensayo usa la semilla 0 y guarda en `user://dia.json` las posiciones por minuto de las personas agrupadas y las dos jaurías, junto con los encuentros del primer día. Las partidas nuevas tienen su propia semilla. El estado se conserva en el guardado. Las partidas antiguas inicializan los nuevos grupos al cargar.

En 30 días sin jugador con la semilla 0 hubo 327 disputas, 1.047 disparos, 374 heridas, 218 curas de pareja, 195 cacerías, 60 treguas, 62 refuerzos de puestos y 494 entregas. Se sumaron cuatro frentes adicionales a enfrentamientos en curso. Hubo una baja permanente y ningún saqueo espontáneo. En la prueba controlada de saqueo, una patrulla puede registrar el cuerpo una sola vez, incluso al volver a cargar. El segundo comando de simulación repite el mes con seis semillas distintas y muestra responsables y saqueadores.

| Semilla | Frentes adicionales | Bajas permanentes | Saqueos | Entregas |
|---|---:|---:|---:|---:|
| 0 | 4 | 1 | 0 | 494 |
| 1 | 3 | 0 | 0 | 515 |
| 2 | 2 | 1 | 0 | 468 |
| 3 | 5 | 2 | 1 | 422 |
| 4 | 5 | 2 | 1 | 413 |
| 5 | 7 | 2 | 2 | 485 |

En estos seis meses independientes hubo ocho bajas y cuatro saqueos. En la semilla 4 la patrulla de Fedot encontró a una víctima de la jauría. En la 3 registró a una víctima de sus propios disparos. Los cuatro saqueos correspondieron a la misma patrulla, la de los Cuervos que cruza la plaza. Hace falta revisar las rutas y el riesgo en otros barrios antes de generalizar estos resultados.

Para observar los regresos en esta simulación, el primer día Zoya está en la enfermería a las 10:26, Matvéi y Yegor están en el bar a las 12:02 y Semyón y Klim en el taller a las 15:11. El tercer día se puede ver a Zoya en el bar a las 16:41. Los horarios cambian al intervenir o empezar con otra semilla.

La simulación lejana avanza en minutos de juego. Calcula los desplazamientos ordinarios sobre el grafo y aproxima las maniobras cortas. Cerca de los jugadores o de la manada de Volga, la escena actualiza los cuerpos en el mundo y comprueba obstáculos. Cada encuentro tiene un único responsable de resolución. La distancia intermedia solo aporta algunas señales como el sonido. Falta el tercer nivel completo de detalle.

Las jaurías y los civiles mantienen un único enfrentamiento formal por grupo. La simulación de proyectiles todavía no incluye rebotes ni penetración. Queda por equilibrar la pérdida de población en campañas largas y comprobar si los viajeros solitarios reciben suficiente ayuda.

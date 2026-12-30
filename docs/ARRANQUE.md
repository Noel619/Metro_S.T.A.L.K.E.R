# Tumansk 0.2.7 · A la espalda

## Cómo llevar el equipo

Con un objeto en la mano, pulsa **I** para guardarlo. Vuelve a pulsar **I** con las manos libres para ver la mochila. Haz clic sobre una pieza para soltarla. El reloj sigue corriendo. En superficie sigues teniendo que arrodillarte.

![La palanca y la máscara en la mochila abierta](capturas/equipo/Costado.jpg)

| Lugar | Qué admite | Cómo se comporta |
| --- | --- | --- |
| Costado izquierdo | Palanca y cizalla | Dos pares de cinchas independientes. Puedes sacar una herramienta dejando la otra atada. |
| Arriba a la derecha | Cuerda enrollada | Si ya llevas máscara, el amarre pasa por el centro del rollo y lo fija arriba. |
| Costado derecho | Una máscara civil o militar | Cuelga de una argolla. Con la máscara puesta en superficie, el gancho queda libre a la vista. Usa **M** para quitártela. |
| Bajo el cinturón | Un bulto, por ejemplo unas botas, una batería o una caja | Dos correas lo abrazan transversalmente. Si ya hay un bulto, conservas el siguiente en la mano. |
| Interior | 30 casillas | Arrastra para mover. El botón derecho gira la pieza. El acolchado sigue reduciendo el ruido de los objetos sueltos. |
| Cinturón | Tres piezas pequeñas | Acceso con **1**, **2** y **3**. |

![Las cinco sujeciones ocupadas](capturas/equipo/Completa.jpg)

Los anclajes son automáticos. Están representados en la mochila que abres en primera persona. Todo lo transportado suma peso y los objetos bien sujetos dejan de traquetear. La palanca y la cizalla mantienen su proporción mutua. Se limita el tamaño de los bultos más voluminosos en esta vista para no ocultar el cinturón. La cámara estable elimina la oscilación y abrevia la extracción.

Al leer una partida anterior, cada primera pieza compatible se traslada a su anclaje. Las copias adicionales se quedan donde estaban hasta que las retires. Guardar una caja cerrada o la basura ya no permite tachar su tarea.

## Primer turno · evaluación de diseño

**Estimación de madurez de la zona inicial, 7 sobre 10.** El tramo desde la consigna hasta la primera salida y el regreso tiene sistemas suficientes para jugarlo. Reservaría aproximadamente un tercio del trabajo de esta zona para orientación, ritmo, consecuencias y pruebas. Es una estimación de diseño. No representa horas medidas ni el porcentaje de desarrollo de la campaña.

![Inicio, pasillo, andén, bar, viviendas y comedor](capturas/equipo/Estacion.jpg)

### Lo que encuentra el jugador

El reloj avanza medio minuto por segundo. Estos son los tiempos de una nueva partida en el primer día, sin detener el reloj ni saltar de día.

| Hora | Tiempo real desde el inicio | Oportunidad |
| --- | --- | --- |
| 07:00 | Inicio | El tablero y la mesa quedan en el centro de la vista. La salida a superficie ya está disponible. |
| 07:15 | 30 s | Entran Ania y Boris, de Dársena. |
| Hacia las 07:37 | Unos 74 s | Los dos viajeros llegan al bar. Puedes seguir el recado de Ania hasta Mila. |
| 07:49 | 98 s | Primer corte de luz si sigue fundido el fusible. Dura unos 12 segundos reales. |
| 09:00 | 4 min | Pueden empezar a llegar clientes si la persiana está abierta y la consigna no está precintada. |
| 18:00 | 22 min | Ya se puede dormir y ver las consecuencias de las ayudas al día siguiente. |
| 19:00 y 20:00 | 24 y 26 min | Termina la atención del mostrador y después cierra el acceso de subida. |

### Dónde funciona

- **Atmósfera.** El andén concentra la mejor composición. Desde el extremo oeste, los vagones azules, la pizarra iluminada y el comedor al fondo orientan sin flechas. Los cambios de luz se entienden mejor cuando el jugador puede repararlos. Conseguir el fusible de Yuri, restablecer la central y pedir el pase a la guardia da acceso a la reserva.
- **Oficio.** Desatascar la persiana, trabajar sobre una pieza, ponerle precio y vendérsela a alguien forman una cadena clara. La lista de ocho tareas permite organizar la tienda a tu ritmo. Se puede comerciar sin completarla entera.
- **Regreso.** Puedes salir, volver a la consigna con el día en curso y encontrar cambios en las rutinas. Hay cinco entradas de viajeros el primer día repartidas entre tres parejas. Los recados pendientes dan motivos para volver a buscarlas. Donar mantas y pagar asistencia tienen consecuencias posteriores.

### Qué desarrollaría a continuación

1. **Orientar los primeros 90 segundos.** Desde la mesa inicial se ve el tablero, pero la persiana y el banco quedan fuera de ese encuadre. La puerta y los puestos de madera cortan la vista hacia el andén. Haría sonar la persiana con un tirón desde fuera, repetiría en la muesca la pintura saltada de la palanca y dejaría pasar por la puerta una voz de la expedición recién llegada. El usuario podría seguir el sonido o dedicarse al taller.
2. **Dar una decisión al primer negocio.** Con 150 ₽ iniciales, 20 ₽ de impuesto diario y un filtro de 40 ₽, probaría un cliente que necesite ese filtro antes de la primera salida. Venderlo, guardarlo o conseguir otro debe tener una consecuencia que se aprecie al volver. Evitaría convertir las ocho tareas en requisitos para abrir.
3. **Dar continuidad al segundo día.** Tras tres grupos distintos empiezan las repeticiones. Variaría la mercancía, el estado físico y la conversación de regreso según una decisión anterior. Llevaría más transacciones del andén a las manos del personaje. Comprar con una tecla ante una placa resulta menos convincente que cobrar en el mostrador.
4. **Comprobarlo con personas.** Observaría cinco primeras partidas sin explicar el recorrido. Registraría tiempo hasta la primera acción elegida, atasco ante la persiana, primera charla, venta y regreso con botín. Probaría además tres días seguidos en solitario y en pareja, distintos formatos de pantalla y una GPU modesta.

### Alcance de la revisión

Se inspeccionaron escenas renderizadas en Godot, reglas del reloj y recorridos automatizados. Las capturas usan posiciones y horas preparadas para poder comparar las zonas. Las pruebas de acciones validan el funcionamiento del sistema, pero no miden diversión ni facilidad para descubrir un gesto. La reproducción con Vulkan por software tampoco permite estimar los fotogramas por segundo en el PC de un jugador.

[Conversaciones y llegadas](VIDAS.md) · [Servicios del andén](ANDEN.md) · [Reloj y controles](INMERSION.md)

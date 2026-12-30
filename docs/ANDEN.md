# Tumansk 0.2.7 · Al otro lado de los arcos

[Cómo leer la estación y el reloj · guía visual de la interfaz](INMERSION.md)

[El último andén · conversaciones, recados y viajeros](VIDAS.md)

Pulsa **H** cerca de un vecino para conversar y **F7** para consultar los horarios. En el bar entre el comedor y la enfermería puedes conocer a las expediciones de Dársena, Abedules y Línea Sur.

La estación de metro es el hogar del grupo. Puedes entrar en el andén desde el primer día. Sal de la consigna por la puerta lateral y cruza cualquiera de los cuatro arcos. Compartes el dinero, los encargos del barrio y los repartos con el resto del equipo. La atención médica se aplica a quien la solicita.

![Andén frente al mercado](capturas/anden/Anden.jpg)

## Cómo orientarte

Desde la consigna, busca los rótulos sobre los arcos. La enfermería está al lado de la administración y el taller hacia la escalera de superficie. Frente a los puestos verás los coches 03 y 05. Los servicios se usan con **F** y las manos libres, mirando las placas pequeñas. Comprueba la acción y el precio antes de pulsar. El horario del comercio de la consigna sigue igual.

| Lugar | Qué se puede hacer |
| --- | --- |
| Comedor | Comer un guiso por 8 ₽. Alimenta tres cuartas partes de la ración básica y se reparte una vez al día. |
| Mercado | Comprar un filtro de máscara por 40 ₽. Hay uno por día para el grupo. |
| Enfermería | Tratar las heridas, recuperar la sangre y reducir la dosis hasta 25 puntos por 15 ₽. Si estás bien, Lidia no cobra. |
| Taller | Recoger el fusible de Yuri. Se guarda como parte del encargo y no ocupa la mano. |
| Generadores | Seguir el túnel del taller hasta el cuadro de la turbina. Al repararlo, los pilotos cambian de rojo a verde y terminan los apagones. |
| Guardia y reserva | Pedir el pase tras la reparación. Cruzar la reja del túnel oeste y retirar el lote del fondo. Los días impares hay vendas y los pares, un filtro. |
| Dormitorio del coche 03 | Financiar las mantas por 12 ₽. Al día siguiente aparecen en las literas y Lidia ofrece tratamiento gratuito. |
| Coche 05 y fondo médico | Hablar con Vera. Si aportas 20 ₽ al fondo médico junto a la cama de Antón, busca a ambos en el coche 05 al día siguiente. La familia entrega 28 ₽ una sola vez. |

## La vida del andén

Dieciséis vecinos siguen el reloj de la partida. En el primer día Antón empieza a caminar desde la escalera a las ocho. Otros llevan mercancía, hacen cola, discuten el reparto o se relevan entre la guardia y la escalera. Los diálogos breves están escritos y aparecen cerca de quien habla. Se reutilizan personajes y animaciones del juego. Los vecinos siguen itinerarios predeterminados y dejan libre el paso al jugador.

| Comedor y mercado | Coche 05 |
| --- | --- |
| ![Comedor](capturas/anden/Comedor.jpg) | ![Coche de las familias](capturas/anden/Vagon.jpg) |
| ![Enfermería](capturas/anden/Medico.jpg) | ![Generador](capturas/anden/Turbina.jpg) |

## Qué cambia al volver

| Antes | Después |
| --- | --- |
| ![Coche 03 el primer día](capturas/anden/Coche.jpg) | ![Coche 03 tras financiar el abrigo](capturas/anden/Dia2.jpg) |

Los cortes dejan luces de emergencia junto a las puertas y en el centro del andén. La consigna sigue siendo utilizable. Las decisiones y los suministros se guardan con el depósito mediante el sistema habitual. El anfitrión comprueba la distancia y la línea de visión antes de autorizar el gasto o entregar el pedido.

## Verificación en Godot 4.7.2

- Ejecuta `bash tools/test_game.sh test_platform.gd test_depot.gd test_depot_play.gd test_depot_systems.gd test_sortie.gd` para comprobar pasos, colisiones, alcance de los servicios, reparto, cambios de día y regreso.
- Ejecuta `bash tools/test_four.sh` para recorrer el trayecto con cuatro procesos. La prueba comprueba el pase cooperativo al partir y al volver.
- En una partida de prueba, comprueba el primer apagón a las 07:49, el relevo, el recorrido del herido, el precio de las curas y la alimentación al día siguiente. Para conservar la partida habitual utiliza otro perfil de sistema. Firmar otra escritura sustituye el progreso.

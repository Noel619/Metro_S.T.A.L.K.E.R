# Las manos de la consigna

## Prueba en la estación

Recoge la palanca del banco con **F**. Pulsa **I** para atarla al lateral izquierdo de la mochila. Con las manos vacías, abre la mochila con **I** y haz clic en la barra. Al subir la mano, el gancho queda libre por encima del puño.

Mira la persiana atascada. Mantén el botón izquierdo y tira del ratón hacia abajo varias veces. El puño derecho baja y el izquierdo sujeta la barra más cerca de la curva. Suelta el botón para volver a llevarla con una mano. Una vez desatascada, la persiana se abre con **F**.

Mantén el botón derecho y mueve el ratón para examinar una pieza. Al soltarlo vuelve a la postura de transporte. Los instrumentos que tienen un modo de uso propio conservan sus controles.

## Cómo se eligieron los apoyos

Las 134 fichas de objetos utilizan 87 modelos. Las fichas que comparten geometría usan los mismos puntos de apoyo. Para las herramientas que incluyen marcas de agarre se usan esas referencias del modelo. En la palanca el puño se desplaza hacia el extremo recto para dejar más brazo de palanca.

- En la cizalla, cada mano cierra sobre un mango. En la escoba y la fregona se separan a lo largo del palo.
- La taza se sujeta por el asa y el cubo por el arco. Los dedos rodean el cuerpo de las botellas.
- Los objetos finos descansan sobre los dedos y el pulgar se acerca al borde. En paquetes gruesos se abre hacia un lado.
- Las dos manos sostienen las cajas y la batería. En el microscopio, una mano soporta la base y la otra estabiliza el cuerpo.

Los ajustes se ven en primera persona. Los personajes de los compañeros conservan su animación general de carga. Para objetivos alejados, el gancho se alinea con el punto de mira dentro del alcance visual de los brazos. La colisión y la distancia de interacción siguen a cargo de la física del juego.

## Pruebas

Ejecuta `bash tools/test_game.sh test_carry_poses.gd test_grip.gd` tras importar el proyecto con Godot 4.7.2. Se comprueban los puntos de contacto sobre los triángulos de cada modelo con 3 mm de tolerancia, el cambio de mano de apoyo, el pivote de la palanca, la vuelta tras inspeccionar y las restricciones de transporte. La medida se refiere a los puntos de apoyo definidos en la pieza. La piel de cada dedo se evalúa visualmente.

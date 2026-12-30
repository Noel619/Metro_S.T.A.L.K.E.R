# El vuelo de las cornejas · Tumansk 0.2.9

## Una vuelta por la superficie

Sal de día y busca una calle despejada. Espera a que una bandada se pose en un solar o en una cubierta baja. Puedes rodearla despacio o tirar algo ruidoso al otro lado. Si los pájaros levantan el vuelo, escucha de dónde vienen los graznidos. Allí es donde una patrulla o la Jauría puede ir a mirar. Un perro que se acerque a las aves también puede delatarse.

Si la Jauría te ve correr, rompe el contacto tras una esquina y cambia de dirección. Los dos primeros perros que se separan de la Vieja barren los lados del último punto conocido. Dejar pisadas o sangre, moverte a favor del viento o derribar una lata puede echar a perder la maniobra.

Fíjate en hacia dónde mira el vigía cuando su compañero se acerca a una puerta. Si llevas la linterna encendida será más fácil que te descubra. Los dos se reparten la búsqueda y todavía pueden tender una emboscada en un lugar que hayas frecuentado.

De noche, detente después de caminar por grava o de manipular una compuerta. El Llamador espera una pausa antes de devolver el sonido. Una linterna cercana o dos viajeros juntos pueden hacer que se retire y guarde silencio.

## Qué ocurre en la simulación

- **Jauría.** Para anticipar el movimiento necesita dos observaciones visuales próximas del mismo viajero. El cálculo caduca a los 0,65 segundos. Perder la vista durante 1,15 segundos da paso a la búsqueda si falta una pista de olor reciente. Un aviso entre perros conserva la antigüedad de la observación original. La búsqueda puede durar 14 segundos y un indicio nuevo puede desviarla. El ataque comprueba el alcance y los obstáculos al empezar y al cerrar las mandíbulas.
- **Patrullas.** El campo visual depende de la orientación, la alerta, la postura del viajero, la hora y el tiempo. A menos de 2,8 metros, si hay visibilidad y el alcance lo permite, pueden descubrir a alguien a su espalda. Cuando se detienen, giran para observar. La última posición vista se conserva como pista hasta 14 segundos. Las órdenes de radio de los saqueadores quedan fuera de sus pistas de ruido.
- **Llamador.** En el exterior y en las galerías, los sonidos reconocidos retrasan la respuesta. Pasado el intervalo de escucha, la criatura puede imitar el último sonido que ha aprendido si ha terminado su pausa y se siente segura.
- **Fauna.** Las liebres y las ratas se alejan de un ruido, se quedan quietas y retoman su camino si no detectan otro peligro. La animación de patas, orejas y hocico sigue la velocidad. Las ratas mueven la cola por segmentos.
- **Cornejas.** Hasta cuatro bandadas locales, con entre dos y seis ejemplares cada una. El anfitrión comprueba la superficie y la trayectoria de vuelo, la hora, el viento y los obstáculos. Envía las llegadas y salidas a los demás equipos. Cada equipo anima el vuelo y reproduce el graznido espacial. La bandada distante de la ciudad sigue su propia ruta.

## Pruebas

La batería específica está en [test_exterior_vivo.gd](../tests/unit/test_exterior_vivo.gd). Incluye una escena mínima con estímulos de sonido, un perro y una bandada. La chapa queda fuera del alcance del perro. El graznido sí llega a su oído y activa la investigación sin asignarle un viajero como presa.

```sh
bash tools/test_game.sh test_exterior_vivo.gd test_jauria.gd test_perception.gd test_distractions.gd test_ecology.gd test_threats.gd test_surface_body.gd test_wounds.gd
bash tools/test_game.sh test_story.gd
```

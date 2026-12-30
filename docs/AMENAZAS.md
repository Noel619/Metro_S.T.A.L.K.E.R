# Tumansk 0.2.2 · Amenazas en 3D

[Ver las nuevas animaciones](capturas/movimiento.mp4) · [Presentación de los modelos](capturas/amenazas.mp4) · [Guía de juego](INVIERNO.md)

Abre **Amenazas en 3D** en la portada. La galería carga los mismos modelos que la partida en un almacén del andén 7. Se puede entrar antes de firmar la escritura y sin modificar el guardado.

| Acción | Control |
|---|---|
| Inspeccionar desde otro ángulo | Mantén pulsado el botón izquierdo y arrastra. Q y E giran el modelo. |
| Acercarte o alejarte | Rueda o teclas + y − |
| Recuperar el encuadre inicial | R |
| Cambiar de modelo | Nombre, A y D o flechas horizontales |
| Cambiar de acción y reproducirla | Flechas superiores de la galería o teclas ↑ y ↓ |
| Alternar movimiento y reposo | Ver en acción o F |
| Detener y reanudar la pose | Espacio o botón de pausa |
| Regresar a la portada | Esc |

## El Llamador

| Piel, nudillos y patas traseras | Boca y saco gular |
|---|---|
| ![Llamador](capturas/amenaza_0.jpg) | ![Detalle del Llamador](capturas/amenaza_detalle_0.jpg) |

Al correr, el Llamador apoya las patas en diagonal y desplaza el peso de un lado al otro. Antes de la embestida baja el pecho, echa el cuerpo atrás y abre la boca. El aviso dura aproximadamente un segundo. El esqueleto de 17 huesos dirige la mandíbula y el saco gular durante la imitación. En la galería puedes ver el gesto sin atraer a otras criaturas.

## El Inquilino

| Salida por el conducto | Postura de escucha |
|---|---|
| ![Inquilino](capturas/amenaza_1.jpg) | ![Detalle del Inquilino](capturas/amenaza_detalle_1.jpg) |

La parte inferior permanece oculta en la bajante. Primero aparecen los dedos, se fijan las palmas y los brazos levantan el tronco. A los 1,3 segundos una mano sale hacia el jugador mientras la otra sostiene el peso. La cabeza gira antes que los hombros. Al reproducir la aparición se mantiene la duración del encuentro de 4,6 segundos. En la galería el ciclo se repite.

## La Jauría

![La Vieja con la placa al cuello](capturas/amenaza_2.jpg)

| El Pardo al acecho | El Negro al trote |
|---|---|
| ![El Pardo](capturas/amenaza_3.jpg) | ![El Negro](capturas/amenaza_4.jpg) |

En la galería puedes seleccionar la mordida, el acecho, el paso, el trote, el galope, el olfateo, el aullido, el gruñido, la vigilancia, la comida y el descanso. Cada pelaje tiene variaciones de orejas, cola y cabeza. La Vieja conserva la oreja partida. El Pardo tiene bultos en el lomo y el Negro presenta calvas en los flancos. Los tres llevan nuevos mechones, colmillos, garras y un collar con placa. Las tres fichas representan los pelajes de los seis perros de la manada.

## Los Saqueadores

| Patrulla de registro | Vigía |
|---|---|
| ![Respirador y radio](capturas/amenaza_detalle_5.jpg) | ![Prismáticos y morral](capturas/amenaza_6.jpg) |

El Saqueador lleva la mano al transmisor. El Vigía se lleva los prismáticos a los ojos, recorre el horizonte y vuelve a colgárselos al pecho. Ambos interrumpen el gesto si deben caminar o correr. En el registro destaca el perfil del casco y los filtros de la máscara. El vigía lleva gorro, bufanda levantada y prismáticos. Las herramientas del cinturón son detalles visuales. Se mantienen las reglas de combate.

## En la ciudad

Estas tres tomas de revisión usan la iluminación del nivel, con los enemigos colocados para la cámara. En una partida, sus posiciones dependen de la simulación.

![Imitación en el colector](capturas/amenaza_cauce.jpg)

| El Inquilino junto a la trampilla | La pareja de patrulla |
|---|---|
| ![Salida por la bajante](capturas/amenaza_huesped.jpg) | ![Equipo de patrulla](capturas/amenaza_relevo.jpg) |

## Archivos y verificación

Los siete GLB están en `assets/models`. Para abrir la galería en Godot 4.7.2, importa el proyecto, pulsa F5 y accede desde la portada. Los dos mutantes tienen esqueleto y pesos en GLB. Sus gestos se calculan en Godot mediante `caller.gd`, `tenant.gd` y `limb.gd`. En un visor GLB externo se verán en su pose de reposo. Los tres perros y las patrullas incluyen los movimientos en sus GLB. El archivo `tools/blender/gestos.py` añade las variaciones y resuelve la posición de las manos y los prismáticos. El sombreado de tinta y los materiales de ropa se aplican al importar en Godot.

El paquete independiente de modelos incluye una copia de las animaciones de los dos mutantes a 30 muestras por segundo. Para generar esas copias ejecuta `godot --headless -s tools/godot/poses.gd` seguido de `python tools/blender/exportar_amenazas.py`. Los archivos se guardan en `build/GLB`. Importados en Blender 4.3.2, los siete archivos contienen 66 acciones en total, contando las variaciones que comparten secuencias de movimiento.

Para volver a generar los modelos, ejecuta `python tools/blender/amenazas.py` desde la raíz con las bases originales de personas y perros presentes. La receta se ha probado con Python 3.12, NumPy 2.5.3, SciPy 1.18.1, scikit-image 0.26.0 y fast-simplification 0.2.0. Al jugar no se necesita Python.

Las pruebas específicas se ejecutan con `bash tools/test_game.sh test_threats.gd` y `bash tools/test_game.sh test_jauria.gd`. Se revisaron las siete fichas con Vulkan por software. El vídeo de 27 segundos usa una cámara de presentación en el almacén y una mezcla de efectos de la partida.

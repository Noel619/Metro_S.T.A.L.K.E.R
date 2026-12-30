# Comprobaciones de Tumansk 0.2

[Guía de juego y estado de cada fase](INVIERNO.md)

Godot 4.7.2, Linux x86-64. El resultado reúne las ejecuciones por archivo. Se repitieron los grupos de historia y ecología después de los cambios en las galerías y las alarmas. Para reproducir la batería en una instalación nueva, importa los recursos con `godot --headless --editor --import` y ejecuta `make test`.

## Resultado de las comprobaciones automáticas

| Comprobación | Resultado observado | Alcance |
|---|---|---|
| Funciones y escenas | 192 pruebas superadas en 30 archivos | Procesos aislados, paso fijo. En un único proceso quedan avisos de recursos retenidos al salir. |
| Estilo | 217 archivos sin problemas de formato o análisis estático | GDScript con `make lint`. |
| Portales | 232 de 232 | Suelo de aproximación y rayo de interacción desde la calle. |
| Galerías | 10 de 10, 1.488 muestras de suelo correctas | Dos trazados longitudinales despejados y material esperado a intervalos de un metro. |
| Interiores | 25 de 25 puntos de interacción | Muestra de nueve distritos y cinco distribuciones. |
| Historia | Ocho tablones, regreso y desenlace | Posicionamiento asistido. Se subieron y bajaron dos plantas de Mineros 7 con el controlador de movimiento. |
| Simulación | 30 días de reloj con reanudación | Se comparó con una copia restaurada a mitad del periodo. |
| Dos participantes | Caja, limpieza, venta y expedición al quiosco | Dos procesos locales, incluido el retorno con la cámara. |
| Cuatro participantes | Ida y vuelta y un único lote de botín | Cuatro procesos locales y peticiones simultáneas de taquilla simuladas por el anfitrión. |
| Exportaciones | Linux arrancó y cargó la superficie. Godot leyó el paquete de Windows en Linux. | Se compararon los ejecutables extraídos de ZIP, tar y DEB con los exportados. El instalador de Windows está pendiente de ejecución en ese sistema. |

Las capturas proceden de Vulkan por software. Hace falta medir en la Radeon 780M, observar una campaña sin ayuda y comprobar la accesibilidad, el equilibrio y la cooperación en máquinas separadas. El recuento de pruebas no sustituye esas sesiones.

## Desglose

| Archivo | Pruebas superadas |
|---|---:|
| [test_access.gd](../tests/unit/test_access.gd) | 6 |
| [test_backpack.gd](../tests/unit/test_backpack.gd) | 4 |
| [test_building_kit.gd](../tests/unit/test_building_kit.gd) | 10 |
| [test_chalk.gd](../tests/unit/test_chalk.gd) | 1 |
| [test_city_build.gd](../tests/unit/test_city_build.gd) | 24 |
| [test_city_geometry.gd](../tests/unit/test_city_geometry.gd) | 7 |
| [test_city_plan.gd](../tests/unit/test_city_plan.gd) | 10 |
| [test_climb.gd](../tests/unit/test_climb.gd) | 3 |
| [test_depot.gd](../tests/unit/test_depot.gd) | 5 |
| [test_depot_play.gd](../tests/unit/test_depot_play.gd) | 9 |
| [test_depot_systems.gd](../tests/unit/test_depot_systems.gd) | 8 |
| [test_distractions.gd](../tests/unit/test_distractions.gd) | 4 |
| [test_ecology.gd](../tests/unit/test_ecology.gd) | 14 |
| [test_game_state.gd](../tests/unit/test_game_state.gd) | 4 |
| [test_grid_clip.gd](../tests/unit/test_grid_clip.gd) | 3 |
| [test_grip.gd](../tests/unit/test_grip.gd) | 14 |
| [test_instruments.gd](../tests/unit/test_instruments.gd) | 3 |
| [test_items.gd](../tests/unit/test_items.gd) | 6 |
| [test_jauria.gd](../tests/unit/test_jauria.gd) | 3 |
| [test_minor_buildings.gd](../tests/unit/test_minor_buildings.gd) | 6 |
| [test_net_session.gd](../tests/unit/test_net_session.gd) | 4 |
| [test_notebook.gd](../tests/unit/test_notebook.gd) | 6 |
| [test_perception.gd](../tests/unit/test_perception.gd) | 8 |
| [test_plaza_sites.gd](../tests/unit/test_plaza_sites.gd) | 3 |
| [test_save_system.gd](../tests/unit/test_save_system.gd) | 4 |
| [test_settings.gd](../tests/unit/test_settings.gd) | 3 |
| [test_sortie.gd](../tests/unit/test_sortie.gd) | 2 |
| [test_story.gd](../tests/unit/test_story.gd) | 2 |
| [test_surface_body.gd](../tests/unit/test_surface_body.gd) | 13 |
| [test_wounds.gd](../tests/unit/test_wounds.gd) | 3 |

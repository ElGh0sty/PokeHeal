# Arquitectura y cómo ampliar el juego

La regla de este proyecto: **el contenido vive en datos (JSON, PNG, texto) y el código solo da las reglas**. Casi todo lo que el equipo quiere cambiar (mapas, historia, animaciones, Pokémon, ataques, objetos) se cambia sin programar.

## Piezas

| Pieza | Dónde | Qué hace |
|---|---|---|
| Estado global | `scripts/autoload/juego.gd` | Equipo, mochila, dinero, banderas de historia, misión, punto de cura. Lo que se guarda. |
| Datos | `scripts/autoload/datos.gd` | Carga todos los JSON de `datos/`. |
| Eventos | `scripts/autoload/eventos.gd` | Ejecuta listas de acciones escritas en JSON (diálogo, elegir, dar objeto, combate...). |
| Interfaz | `scripts/ui/interfaz.gd` | Diálogos, menús, mochila, equipo, tienda, opciones. |
| Tema visual | `scripts/autoload/accesibilidad.gd` | Colores, tamaño de letra, estilos. Cambiar `crear_tema()` cambia TODA la interfaz. |
| Mundo | `scripts/mundo/mundo.gd` | Carga mapas, colisiones, repisas, NPCs, puertas, zonas, encuentros. |
| Personajes | `jugador.gd`, `npc.gd`, `comun/actor_sprite.gd` | Movimiento y animación (la animación sale de `datos/animaciones/actores.json`). |
| Combate | `scripts/combate/combate.gd`, `animador.gd` | Turnos y animaciones de ataque (de `datos/animaciones/combate.json`). |
| Reglas | `scripts/nucleo/` | `Criatura` (nivel, estadísticas) y `LogicaCombate` (fórmulas). Sin interfaz, fáciles de probar. |

## Recetas

### Añadir la animación de «espera» (stand-by) al personaje
1. Dibuja una hoja PNG con el mismo formato que `assets/jugador/ethan.png`: una fila por dirección (abajo, izquierda, arriba, derecha) y un fotograma por columna, celdas de 32x32. Guárdala, por ejemplo, como `assets/jugador/ethan_espera.png`.
2. En `datos/animaciones/actores.json`, en el actor `ethan`, renombra `_espera_ejemplo` a `espera` y ajusta `frames`, `fps` y `tras` (segundos parado antes de que empiece).
Listo. El mismo mecanismo sirve para cualquier otra animación (`saludar`, `nadar`, `montar_bici`): el código la pide por nombre con `sprite.reproducir("nombre", dir)`.

### Cambiar el sprite o la hoja de un personaje o NPC
Los NPC usan `assets/npcs/<id>.png` con el perfil estándar. Para uno con animaciones propias, añade una entrada en `actores` de `actores.json` con su `hoja` y su `perfil`. Para una hoja con otro tamaño de celda o más fotogramas, define un perfil nuevo en `perfiles` (`celda`, `direcciones`, `animaciones`).

### Añadir o cambiar la animación de un ataque
En `datos/animaciones/combate.json` crea una animación con pasos (`mover`, `proyectil`, `tinte`, `sacudir`, `fx` con una hoja de efectos...) y en `datos/movimientos.json` ponle `"animacion": "<id>"` al movimiento. Los pasos disponibles están documentados al inicio de `scripts/combate/animador.gd`. Si un movimiento no tiene animación se usa la de su categoría.

### Añadir un Pokémon, movimiento u objeto
- Pokémon: entrada en `datos/especies.json` y sprites en `assets/pokemon/<id>/frente.png` y `espalda.png` (dos fotogramas de 80x80 en fila).
- Movimiento: entrada en `datos/movimientos.json`. Si cambia estadísticas usa `efecto`; si absorbe vida, `drena`.
- Objeto: `datos/objetos.json` con `tipo` `curacion`, `captura` o `clave`.

### Crear un mapa exterior
Ver `docs/MUNDO.md`. Se dibuja en RPG Maker XP, se convierte con `tools/convertir_mapas.py` y se completa con `datos/mundo/<id>.json`.

### Crear un interior (casa, tienda, gimnasio)
1. Copia un archivo de `datos/fuentes/` (por ejemplo `casa_jugador.txt`) y dibuja el cuarto con letras. La leyenda de arriba dice qué es cada letra.
2. Ejecuta `python3 tools/mapa_ascii.py <id>` para generar `datos/mapas/<id>.json`.
3. Crea `datos/mundo/<id>.json` con sus NPCs y una `puerta` en la casilla del felpudo que lleve afuera.
4. En el mapa exterior añade una `puerta` en la casilla de la entrada que lleve al interior.
Si consiguen un tileset de interiores mejor, reemplacen `assets/mapas/interior.png` respetando los índices (o generen otro tileset con su ficha en `datos/tilesets/`).

### Repisas, paredes finas y colisiones
- Las repisas se detectan por el índice de tile (`REPISAS` en `tools/convertir_mapas.py`) y se saltan hacia su dirección; desde los otros lados son un muro. Para añadir otro tipo, agrega su índice ahí.
- Las paredes finas por dirección (un borde que se cruza solo en un sentido) vienen de los pasajes del mapa de RPG Maker (`bloqueo`) y ya las respeta el movimiento.
- Con F3 se ven las casillas bloqueadas.

### Fondos de combate, bases y paneles
- Los fondos están en `datos/combate_fondos.json` (imagen 960x540 + bases). Un mapa elige el suyo con `"fondo_combate": "ciudad"` en `datos/mundo/<id>.json`; sin esa clave, los exteriores usan `pasto` y los interiores `interior`. Para arte propio: reemplaza los PNG de `assets/combate/` (o añade una entrada nueva en el JSON). `tools/generar_fondos.py` redibuja los de ejemplo.
- Cada Pokémon se apoya solo sobre su base con las medidas de `datos/sprites_pokemon.json`. Tras añadir o cambiar sprites ejecuta `python3 tools/medir_sprites.py`. El test avisa si una especie no tiene medidas.
- Los paneles de PS usan el arte del pack (`assets/ui/panel_*.png`, con las barras vaciadas por `tools/ajustar_paneles.py`). `datos/combate_ui.json` dice dónde va cada cosa (nombre, nivel, barras, PS) en píxeles del PNG: para otro panel solo se cambia la imagen y esas cifras. El código está en `scripts/combate/panel_combate.gd`. Las Poké Balls del equipo son `indicador_equipo.gd`.
- Los sprites de espalda vienen cortados por abajo a propósito: por eso el combate dibuja una franja inferior (`SUELO_Y` en `combate.gd`) que tapa el corte. Si cambias la altura de esa franja, cambia esa constante.
- El menú de acciones y de movimientos es una cuadrícula de 2 columnas (`Interfaz.menu(..., columnas)`).

### Efectos del mundo (hierba, polvo, agua)
`scripts/mundo/efectos.gd` genera efectos cortos que se borran solos (`Efectos.hojas(padre, posicion)`); `hierba_pies.gd` dibuja la hierba que tapa los pies. Para un efecto nuevo (polvo al correr, salpicaduras) copia `hojas` y cambia colores y forma, y llámalo desde `jugador.gd` donde termina el paso.

### Cambiar el aspecto de la interfaz
Todo sale de `scripts/autoload/accesibilidad.gd`: funciones de color (`color_fondo`, `color_borde`, `color_seleccion`...) y `crear_tema()`. Para reemplazar los recuadros por arte propio, usen `StyleBoxTexture` en `_panel_estilo`. El combate usa `PanelCombate`, que toma los mismos colores.

### Añadir una mecánica nueva al mundo
1. Si es algo que se dispara por una casilla, una zona o un NPC: añade una **acción** en `Eventos._accion` y úsala desde JSON.
2. Si cambia reglas del combate: `LogicaCombate` (fórmulas) o `Combate` (flujo).
3. Si es un efecto de perspectiva (visión reducida, sonido apagado...): `scripts/mundo/perspectiva.gd`.

## Probar que nada se rompió
```
godot --headless --path . --import
godot --headless --path . res://tests/prueba_juego.tscn
```
Debe terminar con `RESULTADO: TODO BIEN`. Al añadir una mecánica nueva, agreguen su comprobación en `tests/prueba_juego.gd`.

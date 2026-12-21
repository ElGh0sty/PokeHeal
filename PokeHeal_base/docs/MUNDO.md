# Cómo añadir y editar mundo

Cada mapa tiene dos archivos con el mismo nombre (`pueblo_paleta`, `ruta_1`, `ciudad_verde`):

- `datos/mapas/<id>.json`: dibujo y colisiones. Se **genera** con `tools/convertir_mapas.py` a partir del pack de RPG Maker XP. No se edita a mano.
- `datos/mundo/<id>.json`: lo que **pasa** en el mapa. Este sí se edita.

## Campos de `datos/mundo/<id>.json`

- `nombre`: texto que aparece al entrar.
- `musica`: nombre del archivo en `assets/audio/musica` sin extensión.
- `conexiones`: pasar de un mapa a otro por el borde. `{"lado": "norte", "mapa": "ruta_1", "desde": 24, "hasta": 25, "desplazamiento": 0}`. `lado` es el borde por el que sales; `desde` y `hasta` son las casillas de ese borde donde funciona.
- `puertas`: teletransportes por casilla (para interiores). `{"x": 19, "y": 6, "mapa": "casa_ramiro", "a": [5, 8], "dir": "arriba"}`.
- `npcs`: `{"id", "nombre", "sprite": "npc_00", "x", "y", "dir", "dialogo": [acciones]}`. Opciones extra: `entrenador` (id de `entrenadores.json`) y `vision`, `vaga` y `radio`, `visible_si` y `oculto_si` (banderas), `no_girar`.
- `carteles`: `{"x", "y", "texto"}` o `{"x", "y", "acciones": [...]}`.
- `objetos`: objeto en el suelo. `{"id", "x", "y", "objeto", "cantidad", "acciones": [...]}`.
- `encuentros`: `{"hierba": {"tasa": 0.14, "lista": [{"especie": "016", "min": 2, "max": 4, "peso": 55}]}}`.
- `zonas`: rectángulos con eventos o efectos. `{"x", "y", "w", "h", "acciones": [...], "una_vez": true, "si": {...}, "perspectiva": "vision_reducida"}`.

Usa **F3** en el juego para ver las coordenadas de cada casilla y cuáles están bloqueadas.

## Añadir un mapa nuevo

1. Ten el mapa en el pack de RPG Maker XP y añade su id en `tools/convertir_mapas.py`.
2. Ejecuta el script (necesita Python con `rubymarshal` y `Pillow`) para generar `datos/mapas/<id>.json`.
3. Crea `datos/mundo/<id>.json` y enlázalo con `conexiones` desde un mapa vecino.

## Sprites disponibles

- `assets/npcs/npc_00.png` a `npc_79.png`: 80 personajes (hoja de 3 pasos por 4 direcciones).
- `assets/jugador/ethan.png` y `lyra.png`.
- `assets/pokemon/<id>/`: 27 especies con frente y espalda.
- `assets/entrenadores/frente_000..121.png`: retratos para combates de entrenador (en `entrenadores.json`, campo `sprite`).

## Interiores, repisas y mostradores

- Los interiores se dibujan con letras en `datos/fuentes/*.txt` (ver `docs/ARQUITECTURA.md`) y se convierten con `python3 tools/mapa_ascii.py`.
- Un mapa declara su `tileset` (`exterior` o `interior`). El mapa de un interior no necesita nada más; sus puertas, NPCs y música van en `datos/mundo/<id>.json`.
- Una `puerta` se activa al pisar su casilla y lleva a `a: [x, y]` del mapa indicado. En el exterior suele ser la casilla de la entrada; en el interior, el felpudo.
- Los mostradores (`mostrador`) dejan hablar con quien está detrás: el jugador mira al mostrador y el NPC contesta.
- Las repisas se saltan desde el lado correcto (hacia abajo en las del pack) y son muro desde los demás lados.

## Límites conocidos

- El pack no trae tileset de interiores: `interior.png` es arte propio y sencillo, hecho para reemplazarse.
- Las casas de Ciudad Verde y Pueblo Paleta que no tienen puerta en `datos/mundo` siguen siendo decorativas.
- La hierba alta es transitable y genera encuentros.

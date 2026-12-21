# Cómo escribir narrativa y eventos (JSON)

Todo diálogo, misión, regalo o combate es una **lista de acciones**. Una acción es un texto (se muestra como diálogo) o un objeto con una sola clave que indica qué hacer. Las listas se usan en `datos/mundo/<mapa>.json` (NPCs, carteles, objetos, zonas) y en `datos/entrenadores.json`.

En cualquier texto, `{jugador}` se reemplaza por el nombre que eligió quien juega.

## Acciones disponibles

| Acción | Ejemplo | Qué hace |
|---|---|---|
| texto | `"Hola, {jugador}."` | Muestra un diálogo con el nombre del NPC. |
| `decir` | `{"decir": ["Línea 1", "Línea 2"], "orador": "Voz"}` | Varias líneas, con orador opcional. |
| `elegir` | `{"pregunta": "¿Ayudas?", "elegir": [{"texto": "Sí", "acciones": [...]}, {"texto": "No", "acciones": [...]}]}` | Menú de opciones; cada una ejecuta sus acciones. |
| `si` | `{"si": {"bandera": "x"}, "entonces": [...], "sino": [...]}` | Condición. Claves: `bandera`, `no_bandera`, `objeto`, `equipo`, `dinero_min`. |
| `bandera` | `{"bandera": "hablo_con_ana"}` o `{"bandera": "n", "valor": 3}` | Guarda progreso de la historia. |
| `dar_objeto` | `{"dar_objeto": ["pocion", 2]}` | Entrega objetos (ids en `objetos.json`). |
| `quitar_objeto` | `{"quitar_objeto": ["rampa", 1]}` | Quita objetos. |
| `dar_pokemon` | `{"dar_pokemon": ["004", 5]}` | Entrega un Pokémon (id de especie y nivel). |
| `dinero` | `{"dinero": 300}` | Suma (o resta con número negativo). |
| `curar` | `{"curar": true, "punto": true}` | Cura al equipo; con `punto` guarda ese lugar como refugio si pierdes. |
| `mision` | `{"mision": "Busca la rampa."}` | Cambia la misión que se ve arriba a la izquierda. |
| `tienda` | `{"tienda": ["pocion", "pokeball"]}` | Abre una tienda con esos objetos. |
| `combate` | `{"combate": {"salvaje": ["016", 3]}}` o `{"combate": {"entrenador": "mateo", "npc": "mateo"}}` | Inicia un combate. |
| `teletransportar` | `{"teletransportar": {"mapa": "ruta_1", "x": 24, "y": 30, "dir": "arriba"}}` | Mueve al jugador (con fundido). |
| `retroceder` | `{"retroceder": true}` | Da un paso atrás (para bloquear un paso con un diálogo). |
| `perspectiva` | `{"perspectiva": "vision_reducida", "activo": true}` | Activa o apaga un efecto de perspectiva. |
| `npc` | `{"npc": "ana", "accion": "mover", "x": 10, "y": 8}` | `accion`: `mirar` (con `dir`), `mover`, `mirar_jugador`. |
| `sonido` / `musica` | `{"sonido": "objeto"}` / `{"musica": "ruta_1"}` | Efecto o música (archivos en `assets/audio`). |
| `esperar` | `{"esperar": 1.5}` | Pausa en segundos. |

## Añadir un efecto de perspectiva nuevo

Los efectos viven en `scripts/mundo/perspectiva.gd`. Añade un caso en `activar` con su propio shader o filtro y úsalo desde un evento (`perspectiva`) o desde una zona del mapa (campo `"perspectiva"`).

## Niveles
- `{"completar_nivel": N}`: marca el nivel N como completado y lleva al inicio del siguiente (ver `docs/EQUIPO.md`).
- `{"ir_nivel": N}`: salta al inicio del nivel N.

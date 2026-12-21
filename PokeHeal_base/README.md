# PokéHeal — Pokémon: Echoes of the Future (base del proyecto en Godot 4)

Juego 2D de rol visto desde arriba, con combate clásico por turnos. Proyecto de Interacción Hombre-Máquina (UTEQ). Esta es la **base técnica**: las mecánicas principales ya funcionan y el equipo puede dedicarse a crear mapas, niveles y narrativa sin tocar el motor.

## Cómo abrirlo

1. Instala **Godot 4.4** (o superior 4.x) desde godotengine.org.
2. Abre Godot, pulsa *Importar* y elige el archivo `project.godot` de esta carpeta.
3. La primera vez Godot importa los recursos (tarda un minuto). Después pulsa F5.

## Controles

| Acción | Teclado | Ratón / pantalla táctil |
|---|---|---|
| Moverse | Flechas o WASD | Clic en una casilla: el personaje camina hasta allí |
| Correr | Mantener Shift | — |
| Hablar, leer, aceptar | Z, Enter o Espacio | Clic |
| Cancelar | X o Retroceso | — |
| Menú de pausa | Esc o C | Botón «Menú» |
| Ayuda para desarrollo | F3 | Muestra casillas bloqueadas, hierba y coordenadas |

**Equipo:** cada integrante tiene su nivel en `datos/niveles/nivel_N/`; las reglas de trabajo y de Git están en **`docs/EQUIPO.md`**.

Para ampliar el juego (animaciones, interiores, ataques, interfaz) lee **`docs/ARQUITECTURA.md`**: tiene una receta para cada cosa.

## Qué incluye

- **Exploración**: movimiento por casillas, correr, clic para caminar (búsqueda de ruta), colisiones reales del mapa original, capas que se dibujan sobre el jugador (copas de árbol, techos).
- **Mapas conectados**: Pueblo Paleta, Ruta 1 y Ciudad Verde, que se enlazan por los bordes con un fundido, más **7 interiores** (casas, laboratorio, Centro Pokémon, tienda) con puertas.
- **Repisas** que se saltan con un arco desde el lado correcto y son muro desde los demás, y **colisiones por dirección**.
- **Combate**: fondos por mapa, Pokémon apoyados sobre su base, paneles de PS ordenados, Poké Balls del equipo rival y propio en combates de entrenador.
- **Hierba** con hojas al pisar y briznas sobre los pies.
- **Animaciones por datos**: parado, caminar, correr y espera (stand-by) de los personajes, y animaciones de ataque de los Pokémon, todo en `datos/animaciones/`.
- **NPCs y carteles** que hablan, curan, venden o retan a combate; pueden vagar, mirar al jugador y aparecer o desaparecer según el progreso.
- **Entrenadores** con línea de visión: te ven, aparece «!» y caminan hacia ti.
- **Combate completo**: Luchar, Mochila, Pokémon y Huir. Tabla de 17 tipos, prioridad, precisión, críticos, cambios de estadísticas, absorber vida, experiencia, subir de nivel, aprender movimientos, evolución, captura con sacudidas, huida, premio en dinero y derrota con regreso al último punto de cura.
- **Narrativa por datos**: diálogos, elecciones, misiones, regalos y combates se escriben en archivos JSON (ver `docs/EVENTOS.md`).
- **Perspectiva**: efecto de visión reducida («visión de túnel») que se activa por zonas del mapa. Pensado para añadir más barreras que viva quien juega.
- **Accesibilidad**: tamaño de texto 100/125/150 %, alto contraste, velocidad del texto, reducir movimiento, volumen de música y efectos, juego completo con teclado o ratón.
- **Guardado** en `user://partida.json` (menú de pausa → Guardar partida) y pantalla de título con Continuar.
- **27 especies**, 17 movimientos, 6 objetos y un objeto clave, todos en `datos/`.

## Estructura

```
datos/               Contenido del juego en JSON (se edita sin programar)
  especies.json  movimientos.json  objetos.json  entrenadores.json  tipos.json
  mapas/             Mapas convertidos desde el pack (generados, no editar a mano)
  mundo/             Qué hay en cada mapa: NPCs, carteles, objetos, hierba, zonas, conexiones, puertas
  niveles/           Una carpeta por nivel (mapas, mundo, entrenadores) y niveles.json
  animaciones/       actores.json (personajes) y combate.json (ataques)
  fuentes/           Interiores dibujados con letras
  tilesets/          Fichas de los tilesets
assets/              Sprites, tileset, UI, música y efectos
escenas/             principal.tscn (arranque), mundo.tscn, combate.tscn
scripts/
  autoload/          Estado global: Juego, Datos, Eventos, Audio, Guardado, Accesibilidad
  mundo/             Mundo, Jugador, Npc, Perspectiva, depuración
  combate/           Combate por turnos
  nucleo/            Criatura (estadísticas, nivel, movimientos) y LogicaCombate (fórmulas)
  ui/                Interfaz: diálogos, menús, mochila, equipo, tienda, opciones
tools/               Scripts de Python que prepararon los recursos (no hacen falta para jugar)
tests/               Pruebas automáticas y capturas de pantalla
docs/                EQUIPO.md, ARQUITECTURA.md, EVENTOS.md, MUNDO.md
```

## Pruebas

```
godot --headless --path . --import
godot --headless --path . res://tests/prueba_juego.tscn
```

La prueba recorre una partida entera con un «robot» que pulsa por la persona: valida los datos, elige inicial, completa la misión de la rampa, cruza mapas, gana a un entrenador, captura, huye, pierde y comprueba que guardar y cargar conservan todo. Termina con `RESULTADO: TODO BIEN`.

## Qué falta (a propósito, para el equipo)

Más mapas y niveles, más narrativa, el gimnasio, más especies y movimientos, arte propio para la interfaz y los interiores, y probar la exportación a Windows y web.

## Créditos

Ver `CREDITOS.txt`. Proyecto académico sin fines de lucro; los sprites, mapas y música provienen de recursos de aficionados y de The Spriters Resource, y pertenecen a sus autores y a sus dueños originales.

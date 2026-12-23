# Trabajo en equipo: niveles y Git

## Quién hace qué

| Nivel | Responsable | Carpeta de datos | Carpeta de imágenes |
|---|---|---|---|
| 1 | Angelo Espinoza | `datos/niveles/nivel_1/` | `assets/niveles/nivel_1/` |
| 2 | Yerai Chalacan | `datos/niveles/nivel_2/` | `assets/niveles/nivel_2/` |
| 3 | Luis Yepez | `datos/niveles/nivel_3/` | `assets/niveles/nivel_3/` |
| 4 | Jordy Rivas | `datos/niveles/nivel_4/` | `assets/niveles/nivel_4/` |

La lista y el orden están en `datos/niveles.json` (título y punto de entrada de cada nivel; cambien el título cuando lo definan). La base compartida (Pueblo Paleta, Ruta 1, Ciudad Verde y los interiores) es la demo y no pertenece a ningún nivel.

**Regla de oro:** cada quien edita solo su carpeta de nivel. Así Git casi nunca da conflictos.

## Empiecen desde la plantilla (no desde cero)
Cada nivel ya trae dos mapas que funcionan: un inicio y una sala de ejemplo con un NPC con elección, un entrenador, un objeto, un cartel, una zona de un solo uso y la salida del nivel. Lean el `README.md` de su carpeta, prueben con **F4** y vayan cambiando esos archivos.

## Qué hay en la carpeta de cada nivel
- `fuentes/` mapas de interiores dibujados con letras. Se convierten con `python3 tools/mapa_ascii.py`.
- `mundo/` NPCs, puertas, zonas y eventos de cada mapa.
- `mapas/` lo genera la herramienta; no se edita a mano.
- `entrenadores.json` entrenadores del nivel.
- `README.md` con lo básico.

Todos los ids (mapas, NPCs, entrenadores) llevan el prefijo del nivel (`n1_`, `n2_`...) para no chocar.

## Cómo probar tu nivel
1. Abre el proyecto en el editor de Godot y ejecútalo (F5).
2. Dentro del juego, pulsa **F4** y elige tu nivel. F4 solo funciona al ejecutar desde el editor, no en el juego exportado.
3. Pulsa **F3** para ver coordenadas y casillas bloqueadas.
4. La salida de cada nivel es una zona con `{"completar_nivel": N}`; lleva al inicio del siguiente nivel.

## Qué comparte todo el equipo (cuidado)
Estos archivos los usan todos. Antes de tocarlos avisen al grupo, y hagan el cambio en una rama pequeña y rápida:
`datos/especies.json`, `datos/movimientos.json`, `datos/objetos.json`, `datos/tipos.json`, `scripts/`, `project.godot`.
Para Pokémon nuevos y cosas así, pidan el cambio a la persona que quede de "dueña" del código compartido, o háganlo en una rama aparte y avisen.

## Git, paso a paso
Una rama por tarea; nadie sube directo a `main`.

```
git checkout main
git pull
git checkout -b n1-mapa-bosque        # nombre: nivel + tarea
# ...trabajar...
git add .
git commit -m "Nivel 1: mapa del bosque"
git push -u origin n1-mapa-bosque
```
Luego, en GitHub, pulsa "Compare & pull request" y pide que otra persona lo revise y lo una (Merge).

Antes de pedir el merge:
- Ejecuta `godot --headless --path . res://tests/prueba_juego.tscn`; debe terminar con `RESULTADO: TODO BIEN`.
- Abre el juego y recorre tu nivel con F4.
- Si Godot reimportó muchos archivos de otros niveles, no pasa nada: la carpeta `.godot/` no se sube.

## Si algo sale mal
- **Conflicto de Git:** no uses `--force`. Avisen al grupo y lo resuelven juntos.
- **Dos personas necesitan la misma escena o script:** que lo haga una, suba el cambio, y la otra haga `git pull` antes de seguir.
- **Archivos `.uid` e `.import`:** Godot los crea solo; súbanlos con el resto (`git add .`).

## Crear un nivel nuevo
```
python3 tools/crear_nivel.py 5 "Nombre Apellido" "Título del nivel"
python3 tools/mapa_ascii.py n5_inicio n5_sala
```

#!/usr/bin/env python3
"""Crea la carpeta de trabajo de un nivel con una plantilla COMPLETA y funcional (2 mapas con ejemplos de NPC con
elección, entrenador, objeto, cartel, zonas y salida) y lo registra en datos/niveles.json.
Uso:  python3 tools/crear_nivel.py 5 "Nombre Apellido" "Título del nivel"   [--forzar]
Cada nivel vive en datos/niveles/nivel_N/ y sus imágenes en assets/niveles/nivel_N/.
Quien lo hace solo toca esas carpetas, así no se pisan los cambios en Git."""
import json, sys
from pathlib import Path
R = Path(__file__).resolve().parent.parent
args = [a for a in sys.argv[1:] if not a.startswith("--")]
n = int(args[0]); resp = args[1]; titulo = args[2] if len(args) > 2 else "Nivel %d (por definir)" % n
base = R / ("datos/niveles/nivel_%d" % n)
hub, sala = "n%d_inicio" % n, "n%d_sala" % n
if (base / "mundo" / (hub + ".json")).exists() and "--forzar" not in sys.argv:
    sys.exit("El nivel %d ya existe. Usa --forzar solo si quieres borrar su plantilla y empezar de nuevo." % n)
for c in ("mundo", "mapas", "fuentes"): (base / c).mkdir(parents=True, exist_ok=True)
(R / ("assets/niveles/nivel_%d" % n)).mkdir(parents=True, exist_ok=True)
(R / ("assets/niveles/nivel_%d/.gitkeep" % n)).write_text("")
leyenda = (R / "datos/fuentes/casa_jugador.txt").read_text(encoding="utf-8").split("\n---\n")[0]
def fuente(nombre, filas): (base / "fuentes" / (nombre + ".txt")).write_text(leyenda + "\n---\n" + "\n".join(filas) + "\n", encoding="utf-8")
def escribir(ruta, d): json.dump(d, open(ruta, "w", encoding="utf-8"), ensure_ascii=False, indent=1)

# ---- Mapas dibujados con letras (la leyenda está dentro del .txt)
fuente(hub, ["WWWWWWWWWWWW", "ZVZZPCZZVZZZ", "............", "..s......s..", "............",
             "....rrrr....", "....rrrr....", "............", "nnnnndnnnnnn"])
fuente(sala, ["WWWWWWWWWWWWWW", "ZVZZPCZZVZZZVZ", "..............", ".s..........s.", "..............",
              "..mc..........", "............;.", "..............", "..............", "nnnnnndnnnnnnn"])

# ---- Qué pasa en cada mapa
escribir(base / "mundo" / (hub + ".json"), {"nombre": "Nivel %d - inicio" % n, "musica": "pueblo_paleta",
  "puertas": [{"x": 5, "y": 8, "mapa": sala, "a": [6, 8], "dir": "arriba"}],
  "npcs": [{"id": "n%d_guia" % n, "nombre": "Guía", "sprite": "npc_00", "x": 5, "y": 3, "dir": "abajo",
    "dialogo": ["Este es el nivel %d: «%s»." % (n, titulo), "Responsable: %s." % resp,
      "Los dos mapas de este nivel son una PLANTILLA: cámbialos a tu gusto.",
      "Pasa por la puerta de abajo para ver los ejemplos de la sala siguiente."]}]})
escribir(base / "mundo" / (sala + ".json"), {"nombre": "Nivel %d - sala de ejemplo" % n, "musica": "pueblo_paleta",
  "puertas": [{"x": 6, "y": 9, "mapa": hub, "a": [5, 7], "dir": "arriba"}],
  "carteles": [{"x": 5, "y": 1, "texto": "EJEMPLO DE CARTEL. Se edita en datos/niveles/nivel_%d/mundo/%s.json" % (n, sala)}],
  "objetos": [{"id": "n%d_pocion" % n, "x": 2, "y": 8, "objeto": "pocion", "cantidad": 1,
    "acciones": ["(Ejemplo de objeto en el suelo: aquí puedes añadir un mensaje.)"]}],
  "npcs": [
    {"id": "n%d_maestro" % n, "nombre": "Maestro", "sprite": "npc_01", "x": 7, "y": 3, "dir": "abajo",
     "dialogo": [
       {"si": {"bandera": "n%d_maestro_hablo" % n},
        "entonces": ["Ya sabes lo básico. Derrota al entrenador y sal por la baldosa oscura."],
        "sino": ["Hola, {jugador}. Soy un NPC de ejemplo con una elección.",
          {"pregunta": "¿Quieres que te dé una poción para el combate?",
           "elegir": [
             {"texto": "Sí, gracias", "acciones": [{"dar_objeto": ["pocion", 1]}, {"sonido": "objeto"}, "Aquí tienes."]},
             {"texto": "No hace falta", "acciones": ["Como prefieras."]}]},
          {"bandera": "n%d_maestro_hablo" % n},
          {"mision": "Derrota al entrenador y sal por la baldosa oscura."},
          "Una conversación es una lista de acciones: ver docs/EVENTOS.md."]}]},
    {"id": "n%d_rival" % n, "nombre": "Entrenador", "sprite": "npc_30", "x": 9, "y": 6, "dir": "izquierda",
     "entrenador": "n%d_ejemplo" % n, "vision": 4}],
  "zonas": [
    {"x": 6, "y": 8, "w": 1, "h": 1, "una_vez": True,
     "acciones": ["(Zona de ejemplo: este mensaje sale una sola vez al pisar esta casilla.)"]},
    {"x": 12, "y": 6, "w": 1, "h": 1,
     "acciones": [{"si": {"bandera": "derrotado_n%d_rival" % n},
       "entonces": [{"completar_nivel": n}],
       "sino": ["La salida está cerrada: derrota al entrenador primero.", {"retroceder": True}]}]}]})
escribir(base / "entrenadores.json", {"n%d_ejemplo" % n: {"nombre": "Entrenador de ejemplo", "sprite": "frente_005",
  "equipo": [{"especie": "019", "nivel": 3}], "dinero": 50,
  "antes": ["¡Combatamos! (Texto que dice antes de la batalla.)"],
  "despues": ["Buen combate. (Texto que dice al perder.)"],
  "ya_derrotado": ["Ya me ganaste. (Texto cuando vuelves a hablarle.)"]}})
(base / "README.md").write_text("""# Nivel %d: %s
Responsable: %s

Todo lo de este nivel va en esta carpeta y en `assets/niveles/nivel_%d/`. **No crees archivos en blanco: parte de esta plantilla.**

## Qué trae la plantilla (ya funciona)
- `%s` (mapa de arranque): un guía y una puerta hacia la sala.
- `%s` (sala de ejemplo) con todo lo básico:
  - **NPC con elección** (el Maestro): `si`, `elegir`, `dar_objeto`, `bandera`, `mision`.
  - **Entrenador** con visión (id `n%d_rival`) y su ficha en `entrenadores.json`.
  - **Objeto en el suelo**, **cartel** y una **zona de un solo uso**.
  - **Salida del nivel**: la baldosa oscura llama a `{"completar_nivel": %d}` si derrotaste al entrenador.
- Prueba todo: ejecuta el juego desde Godot y pulsa **F4** para saltar a tu nivel.

## Cómo hacer tu nivel a partir de esto
1. Cambia el título en `datos/niveles.json`.
2. Edita el dibujo del mapa en `fuentes/*.txt` (cada letra es un tile; la leyenda está arriba del archivo) y conviértelo con `python3 tools/mapa_ascii.py`.
3. Edita `mundo/*.json`: NPCs, carteles, objetos, zonas y puertas (referencia en `docs/MUNDO.md` y `docs/EVENTOS.md`).
4. Para más mapas: copia un `.txt` y un `.json` con otro id (siempre con prefijo `n%d_`) y enlázalos con `puertas`.
5. Si usas imágenes propias, ponlas en `assets/niveles/nivel_%d/`.
6. El último mapa debe terminar con `{"completar_nivel": %d}`.

## Carpetas
- `fuentes/` dibujos de mapas con letras. `mundo/` eventos. `mapas/` lo genera la herramienta (no se edita).
- `entrenadores.json`: entrenadores del nivel (ids con prefijo `n%d_`).
""" % (n, titulo, resp, n, hub, sala, n, n, n, n, n, n), encoding="utf-8")
reg = R / "datos/niveles.json"
d = json.load(open(reg, encoding="utf-8")) if reg.exists() else {"_ayuda": "Orden de los niveles. 'inicio' es donde aparece el jugador al entrar al nivel.", "niveles": []}
d["niveles"] = [x for x in d["niveles"] if x["numero"] != n]
d["niveles"].append({"numero": n, "id": "nivel_%d" % n, "titulo": titulo, "responsable": resp,
                     "inicio": {"mapa": hub, "x": 5, "y": 6, "dir": "arriba"}})
d["niveles"].sort(key=lambda x: x["numero"])
escribir(reg, d)
print("nivel", n, "creado. Convierte los mapas con: python3 tools/mapa_ascii.py", hub, sala)

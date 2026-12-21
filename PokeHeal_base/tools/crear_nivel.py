#!/usr/bin/env python3
"""Crea la carpeta de trabajo de un nivel con un mapa de arranque de ejemplo y lo registra en datos/niveles.json.
Uso:  python3 tools/crear_nivel.py 5 "Nombre Apellido" "Título del nivel"
Cada nivel vive en datos/niveles/nivel_N/ (mundo/, mapas/, fuentes/, entrenadores.json) y sus imágenes en
assets/niveles/nivel_N/. Quien lo hace solo toca esas carpetas, así no se pisan los cambios en Git."""
import json, sys
from pathlib import Path
R = Path(__file__).resolve().parent.parent
n = int(sys.argv[1]); resp = sys.argv[2]; titulo = sys.argv[3] if len(sys.argv) > 3 else "Nivel %d (por definir)" % n
base = R / ("datos/niveles/nivel_%d" % n)
for c in ("mundo", "mapas", "fuentes"): (base / c).mkdir(parents=True, exist_ok=True)
(R / ("assets/niveles/nivel_%d" % n)).mkdir(parents=True, exist_ok=True)
(R / ("assets/niveles/nivel_%d/.gitkeep" % n)).write_text("")
mid = "n%d_inicio" % n
leyenda = (R / "datos/fuentes/casa_jugador.txt").read_text(encoding="utf-8").split("\n---\n")[0]
filas = ["WWWWWWWWWWWW", "ZVZZPCZZVZZZ", "............", "..s......s..", "............",
         "....rrrr....", "....rrrr....", "............", "nnnnndnnnnnn"]
(base / "fuentes" / (mid + ".txt")).write_text(leyenda + "\n---\n" + "\n".join(filas) + "\n", encoding="utf-8")
mundo = {"nombre": "Nivel %d - inicio" % n, "musica": "pueblo_paleta",
  "zonas": [{"x": 5, "y": 8, "w": 1, "h": 1, "acciones": [{"completar_nivel": n}]}],
  "npcs": [{"id": "guia", "nombre": "Guía", "sprite": "npc_00", "x": 5, "y": 3, "dir": "abajo",
    "dialogo": ["Este es el nivel %d: «%s»." % (n, titulo), "Responsable: %s." % resp,
      "Edita este mapa (datos/niveles/nivel_%d/fuentes/%s.txt) o crea los tuyos." % (n, mid),
      "Cuando el nivel esté listo, la salida de abajo lleva al siguiente."]}]}
json.dump(mundo, open(base / "mundo" / (mid + ".json"), "w", encoding="utf-8"), ensure_ascii=False, indent=1)
if not (base / "entrenadores.json").exists(): (base / "entrenadores.json").write_text("{}\n")
(base / "README.md").write_text("""# Nivel %d: %s
Responsable: %s

Todo lo de este nivel va en esta carpeta y en `assets/niveles/nivel_%d/`.

- `fuentes/` mapas dibujados con letras (interiores). Conviértelos con `python3 tools/mapa_ascii.py`.
- `mundo/` NPCs, puertas, zonas y eventos de cada mapa (ver docs/MUNDO.md y docs/EVENTOS.md).
- `mapas/` lo genera la herramienta; no se edita a mano.
- `entrenadores.json` los entrenadores del nivel. Usa ids con prefijo `n%d_` para no chocar con otros niveles.
- Los ids de mapa llevan el prefijo `n%d_`.
- Punto de entrada: mapa `%s` (ver datos/niveles.json). El último mapa debe llamar a la acción `{"completar_nivel": %d}`.
- Para probarlo: ejecuta el juego desde el editor y pulsa **F4** para saltar a tu nivel.
""" % (n, titulo, resp, n, n, n, mid, n), encoding="utf-8")
reg = R / "datos/niveles.json"
d = json.load(open(reg)) if reg.exists() else {"_ayuda": "Orden de los niveles. 'inicio' es donde aparece el jugador al entrar al nivel.", "niveles": []}
d["niveles"] = [x for x in d["niveles"] if x["numero"] != n]
d["niveles"].append({"numero": n, "id": "nivel_%d" % n, "titulo": titulo, "responsable": resp,
                     "inicio": {"mapa": mid, "x": 5, "y": 6, "dir": "arriba"}})
d["niveles"].sort(key=lambda x: x["numero"])
json.dump(d, open(reg, "w", encoding="utf-8"), ensure_ascii=False, indent=1)
print("nivel", n, "creado; convierte el mapa con: python3 tools/mapa_ascii.py", mid)

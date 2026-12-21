"""Convierte mapas del Remastered Kanto Johto Map Pack (RPG Maker XP) a JSON para Godot.
Uso: python3 tools/convertir_mapas.py "<carpeta del pack>"
Requiere: pip install rubymarshal pillow
Genera: datos/mapas/<id>.json y assets/mapas/tileset.png (tileset + autotiles)."""
import json, struct, sys
from pathlib import Path
from rubymarshal.reader import load
from PIL import Image

pack = Path(sys.argv[1]); raiz = Path(__file__).resolve().parent.parent
MAPAS = {55: "pueblo_paleta", 10: "ruta_1", 56: "ciudad_verde"}
TILESET_ID = 21
# Tiles que son repisas (se saltan en la direccion indicada y chocan desde los demas lados).
# Para anadir otro tipo de repisa agrega su indice de tile aqui. Direcciones: 1 abajo, 2 izquierda, 3 derecha, 4 arriba.
REPISAS = {810: 1, 828: 1, 814: 1}

def tabla(v):
    raw = v._private_data
    _, x, y, z, n = struct.unpack("<5i", raw[:20])
    return struct.unpack("<%dh" % n, raw[20:20 + 2 * n])

ts = load(open(pack / "Data/Tilesets.rxdata", "rb"))[TILESET_ID].attributes
pasaje = tabla(ts["@passages"])
prioridad = tabla(ts["@priorities"])
autotiles = [a.decode() for a in ts["@autotile_names"]]

# Atlas: tileset (8 columnas) + una fila extra con el tile central de cada autotile
base = Image.open(pack / "Graphics/Tilesets/KANTO50S_OUT.png").convert("RGBA")
cols = base.width // 32; filas = base.height // 32
n_base = cols * filas
extra = Image.new("RGBA", (cols * 32, 32), (0, 0, 0, 0))
for i, nombre in enumerate(autotiles):
    ruta = next((pack / "Graphics/Autotiles").glob(nombre + ".*"))
    im = Image.open(ruta).convert("RGBA")
    extra.paste(im.crop((32, 64, 64, 96)), (i * 32, 0))
atlas = Image.new("RGBA", (cols * 32, base.height + 32), (0, 0, 0, 0))
atlas.paste(base, (0, 0)); atlas.paste(extra, (0, base.height))
atlas.save(raiz / "assets/mapas/tileset.png")

for num, nombre in MAPAS.items():
    m = load(open(pack / ("Data/Map%03d.rxdata" % num), "rb")).attributes
    _, w, h, d, n = struct.unpack("<5i", m["@data"]._private_data[:20])
    ids = tabla(m["@data"])
    capas = []; altas = []          # altas: 1 = se dibuja por encima del jugador (copas de arboles, techos)
    bloqueado = [0] * (w * h)
    bloqueo = [0] * (w * h)         # mascara de direcciones que NO se pueden tomar desde la casilla: abajo 1, izquierda 2, derecha 4, arriba 8
    repisa = [0] * (w * h)
    for z in range(d):
        capa = []; alta = []
        for k, t in enumerate(ids[z * w * h:(z + 1) * w * h]):
            if t >= 384: idx = t - 384
            elif t >= 48: idx = n_base + (t // 48 - 1)
            else: idx = -1
            capa.append(idx); alta.append(1 if (t >= 48 and prioridad[t] > 0) else 0)
            if t >= 48 and (pasaje[t] & 0x10) == 0: bloqueo[k] |= pasaje[t] & 15
            if t >= 48 and (pasaje[t] & 15) == 15: bloqueado[k] = 1
            if idx in REPISAS: repisa[k] = REPISAS[idx]
        capas.append(capa); altas.append(alta)
    json.dump({"id": nombre, "w": w, "h": h, "capas": capas, "altas": altas, "bloqueado": bloqueado, "bloqueo": bloqueo, "repisa": repisa, "tileset": "exterior"},
              open(raiz / ("datos/mapas/%s.json" % nombre), "w"), separators=(",", ":"))
    print(nombre, w, h, d, sum(bloqueado), "bloqueadas")
print("tileset", cols, filas, "autotiles desde", n_base)

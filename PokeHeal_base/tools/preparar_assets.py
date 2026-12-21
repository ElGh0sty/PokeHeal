"""Recorta las hojas de sprites de recursos/ y las deja listas para Godot en assets/.
Uso: python3 tools/preparar_assets.py "<carpeta ASSETS de Recursos_Proyecto_IHM>"
Requiere: pillow numpy scipy y (solo para los Pokémon) tesseract-ocr."""
import sys, json, difflib, re, glob
from pathlib import Path
import numpy as np
from PIL import Image
from scipy import ndimage as ndi
sys.path.insert(0, str(Path(__file__).parent))
from _indice_pokemon import indice

A = Path(sys.argv[1]); R = Path(__file__).resolve().parent.parent / "assets"
def buscar(carpeta, texto): return next((A / carpeta).glob("*" + texto + "*"))
def sin_fondo(im, bg, tol=0):
    a = np.array(im.convert("RGBA")); d = np.abs(a[..., :3].astype(int) - np.array(bg)).sum(axis=2) <= tol
    a[d, 3] = 0; return Image.fromarray(a)

# ---------- Personajes de overworld: bloque de 3 columnas x 4 filas (abajo, izquierda, arriba, derecha)
def bloque(img, caja, bg):
    """Devuelve una hoja 96x128 (3x4 celdas de 32x32) con el personaje del bloque `caja`."""
    x0, y0, x1, y1 = caja
    sub = np.array(img.convert("RGB").crop(caja))
    m = np.any(sub != np.array(bg), axis=2)
    lineas = m.mean(axis=1) >= 0.6                   # lineas separadoras de la hoja
    m[lineas] = False
    l, n = ndi.label(ndi.binary_dilation(m, iterations=1))
    cajas = [(s[1].start, s[0].start, s[1].stop, s[0].stop) for s in ndi.find_objects(l)]
    cajas = [c for c in cajas if (c[2] - c[0]) >= 10 and (c[3] - c[1]) >= 14]
    cajas.sort(key=lambda c: c[1])
    filas = []
    for c in cajas:                                   # agrupa por fila segun la coordenada Y
        if filas and abs(c[1] - filas[-1][0][1]) < 10: filas[-1].append(c)
        else: filas.append([c])
    if len(filas) < 4: return None
    filas = filas[:4]
    hoja = Image.new("RGBA", (96, 128), (0, 0, 0, 0))
    rgba = sin_fondo(img.convert("RGB").crop(caja), bg)
    arr = np.array(rgba); arr[lineas, 3] = 0; rgba = Image.fromarray(arr)
    for f, fila in enumerate(filas):
        ux0 = min(c[0] for c in fila); ux1 = max(c[2] for c in fila)
        uy0 = min(c[1] for c in fila); uy1 = max(c[3] for c in fila)
        ancho = (ux1 - ux0) / 3
        for k in range(3):
            fx0 = int(round(ux0 + k * ancho)); fx1 = int(round(ux0 + (k + 1) * ancho))
            cel = rgba.crop((fx0, uy0, fx1, uy1))
            bb = cel.getbbox()
            if bb is None: continue
            cel = cel.crop(bb)
            ox = k * 32 + (32 - cel.width) // 2
            oy = f * 32 + 31 - cel.height
            hoja.alpha_composite(cel, (ox, oy))
    return hoja

(R / "jugador").mkdir(parents=True, exist_ok=True); (R / "npcs").mkdir(exist_ok=True)
for nombre, clave, caja in [("ethan", "Ethan", (0, 0, 86, 118)), ("lyra", "Lyra", (0, 0, 118, 126))]:
    img = Image.open(buscar("JUGADOR", clave)).convert("RGB")
    h = bloque(img, caja, img.getpixel((0, 0)))
    h.save(R / "jugador" / (nombre + ".png"))

# Hoja de entrenadores: 10x8 bloques de 3x4 celdas de 32x32. Las celdas no estan en orden de direccion:
# (columna, fila) de [parado, paso 1, paso 2] para cada direccion.
ORDEN = {"abajo": [(2, 1), (2, 2), (2, 3)], "izquierda": [(0, 1), (0, 2), (0, 3)],
         "arriba": [(0, 0), (2, 0), (1, 3)], "derecha": [(1, 0), (1, 1), (1, 2)]}
def limpiar_celda(celda, bg):
    a = np.array(celda.convert("RGB")); m = np.all(a == np.array(bg), axis=2)
    lin = (~m).mean(axis=1) >= 0.7
    lin[2:-2] = False; m[lin] = True                 # lineas separadoras solo en los bordes de la celda
    col = (~m).mean(axis=0) >= 0.7
    col[2:-2] = False; m[:, col] = True
    l, _ = ndi.label(m)
    borde = set(np.unique(np.concatenate([l[0], l[-1], l[:, 0], l[:, -1]]))) - {0}
    fondo = np.isin(l, list(borde)) | m
    return Image.fromarray(np.dstack([a, np.where(fondo, 0, 255).astype(np.uint8)]), "RGBA")
img = Image.open(buscar("NPCS", "Trainers (Overworld)")).convert("RGB")
W = img.width / 10; n = 0
for fila in range(8):
    for col in range(10):
        x0 = int(col * W) + 1; y0 = fila * 128
        bg = img.getpixel((x0 + 1, y0 + 1))
        hoja = Image.new("RGBA", (96, 128), (0, 0, 0, 0))
        for f, d in enumerate(("abajo", "izquierda", "arriba", "derecha")):
            for k, (cc, cr) in enumerate(ORDEN[d]):
                cel = limpiar_celda(img.crop((x0 + 32 * cc, y0 + 32 * cr, x0 + 32 * cc + 32, y0 + 32 * cr + 32)), bg)
                hoja.alpha_composite(cel, (32 * k, 32 * f))
        if hoja.getbbox() is None: continue
        hoja.save(R / "npcs" / ("npc_%02d.png" % n)); n += 1
print("NPCs", n)

# ---------- Pokémon de combate: frente.png y espalda.png (2 fotogramas de 80x80)
ROSTER = {1: "BULBASAUR", 2: "IVYSAUR", 4: "CHARMANDER", 5: "CHARMELEON", 7: "SQUIRTLE", 8: "WARTORTLE", 10: "GCARTERPII", 11: "METAPOD",
          13: "WEEDLE", 16: "PIDGEY", 17: "PIDGEOTTO", 19: "RATTATA", 20: "RATICATE", 21: "SPEAROW", 25: "PIKACHU", 26: "RAICHU",
          41: "ZUBAT", 43: "ODDISH", 50: "DIGLETT", 74: "GEODUDE", 129: "NAGIKARI", 133: "EEVEE", 152: "CHIKORITA", 155: "CYNDAQUIL",
          158: "TOTODILE", 161: "SENTRET", 163: "HOOTHOOT"}
cache = Path(__file__).parent / "_cache_indice.json"
if cache.exists(): indices = json.load(open(cache))
else:
    indices = {}
    for g, clave in [(1, "1st"), (2, "2nd")]:
        indices[str(g)] = indice(str(buscar("POKEMON/COMBATE", clave)))
    json.dump(indices, open(cache, "w"), ensure_ascii=False)
def limpiar(celda):
    a = np.array(celda.convert("RGB")); bg = a[0, 0]
    m = np.all(a == bg, axis=2); l, _ = ndi.label(m)
    borde = set(np.unique(np.concatenate([l[0], l[-1], l[:, 0], l[:, -1]]))) - {0}
    fondo = np.isin(l, list(borde))
    out = np.dstack([a, np.where(fondo, 0, 255).astype(np.uint8)])
    return Image.fromarray(out, "RGBA")
(R / "pokemon").mkdir(exist_ok=True)
sheets = {1: Image.open(buscar("POKEMON/COMBATE", "1st")).convert("RGB"), 2: Image.open(buscar("POKEMON/COMBATE", "2nd")).convert("RGB")}
bloques = []
for g in ("1", "2"):
    for b in indices[g]:
        t = re.sub(r"[^A-Z0-9 ]", "", b["txt"].upper())
        m = re.match(r"^\d{2,4}\s*([A-Z\.\- ]+)", t)
        if m: bloques.append((int(g), m.group(1).strip(), b))
faltan = []
for num, nombre in ROSTER.items():
    g = 1 if num <= 151 else 2
    cand = [(difflib.SequenceMatcher(None, nombre, n).ratio() + (0.3 if len(n) >= 4 and nombre.startswith(n[:4]) else 0), b) for gg, n, b in bloques if gg == g]
    sc, b = max(cand, key=lambda c: c[0])
    if sc < 0.8: faltan.append((num, nombre, sc)); continue
    d = R / "pokemon" / ("%03d" % num); d.mkdir(exist_ok=True)
    for tira, idxs in (("frente", (0, 1)), ("espalda", (2, 3))):
        tira_img = Image.new("RGBA", (160, 80), (0, 0, 0, 0))
        for k, i in enumerate(idxs):
            x = b["x"] + 81 * i; y = b["y"]
            tira_img.alpha_composite(limpiar(sheets[g].crop((x, y, x + 80, y + 80))), (80 * k, 0))
        tira_img.save(d / (tira + ".png"))
print("Pokémon sin encontrar:", faltan)

# ---------- Interfaz y objetos
UI = "INTERFAZ - OBJETOS"
(R / "ui").mkdir(exist_ok=True); (R / "bases").mkdir(exist_ok=True); (R / "objetos").mkdir(exist_ok=True); (R / "entrenadores").mkdir(exist_ok=True)

def quitar_borde(im, claro=False):
    """Hace transparente el color de fondo conectado al borde (por defecto, el del pixel (0,0))."""
    a = np.array(im.convert("RGBA")); bg = a[0, 0, :3]
    m = np.all(a[..., :3] == bg, axis=2) if not claro else np.all(a[..., :3] >= 240, axis=2)
    l, _ = ndi.label(m)
    borde = set(np.unique(np.concatenate([l[0], l[-1], l[:, 0], l[:, -1]]))) - {0}
    a[np.isin(l, list(borde)), 3] = 0
    return Image.fromarray(a)

# Paneles de vida (HP Bars): el jugador y el rival
hp = Image.open(buscar(UI, "HP Bars")).convert("RGB")
quitar_borde(hp.crop((6, 90, 140, 140))).save(R / "ui/panel_jugador.png")
quitar_borde(hp.crop((154, 90, 280, 130))).save(R / "ui/panel_rival.png")

# Bases de combate: columna izquierda (jugador, 260x36) y cuadricula (rival, 132x68)
bases = Image.open(buscar(UI, "Battle Bases"))
ba = np.array(bases.convert("RGBA")); m = ba[..., 3] > 0
l, _ = ndi.label(ndi.binary_dilation(m, iterations=2))
ob = [(s[1].start, s[0].start, s[1].stop, s[0].stop) for s in ndi.find_objects(l)]
jug = sorted([o for o in ob if o[2] - o[0] == 260 and o[0] < 100], key=lambda o: o[1])
riv = sorted([o for o in ob if o[2] - o[0] == 132 and o[3] - o[1] == 68], key=lambda o: (o[0], o[1]))
for k, o in enumerate(jug[:16]): quitar_borde(bases.convert("RGBA").crop(o), claro=True).save(R / "bases" / ("jugador_%02d.png" % k))
for k, o in enumerate(riv[:16]): quitar_borde(bases.convert("RGBA").crop(o), claro=True).save(R / "bases" / ("rival_%02d.png" % k))

# Objetos
items = Image.open(buscar(UI, "Items")).convert("RGB")
for nombre, cx in (("pocion", 73), ("superpocion", 105), ("hiperpocion", 122)):
    quitar_borde(items.crop((cx - 8, 20, cx + 9, 48)), claro=True).resize((34, 56), Image.NEAREST).save(R / "objetos" / (nombre + ".png"))
pb = Image.open(buscar(UI, "Poke Balls")).convert("RGBA")
for nombre, col in (("pokeball", 3), ("superball", 2), ("ultraball", 1)):
    quitar_borde(pb.crop((16 * col, 96, 16 * col + 16, 112))).resize((48, 48), Image.NEAREST).save(R / "objetos" / (nombre + ".png"))

# Entrenadores de combate (celdas de 80x80)
HDR = np.array([50, 97, 168])
def celdas(ruta):
    img = Image.open(ruta).convert("RGB"); a = np.array(img)
    l, _ = ndi.label(~np.all(a == HDR, axis=2))
    cs = sorted([(s[1].start, s[0].start) for s in ndi.find_objects(l) if (s[1].stop - s[1].start, s[0].stop - s[0].start) == (80, 80)], key=lambda p: (p[1], p[0]))
    return img, cs
img, cs = celdas(buscar("NPCS", "(Back)"))
fila0 = [c for c in cs if c[1] == cs[0][1]]
for nombre, ini in (("ethan", 0), ("lyra", 5)):
    tira = Image.new("RGBA", (400, 80), (0, 0, 0, 0))
    for k in range(5):
        x, y = fila0[ini + k]; tira.alpha_composite(limpiar(img.crop((x, y, x + 80, y + 80))), (80 * k, 0))
    tira.save(R / "entrenadores" / (nombre + "_espalda.png"))
img, cs = celdas(buscar("NPCS", "(Front)"))
for k, (x, y) in enumerate(cs[:120]): limpiar(img.crop((x, y, x + 80, y + 80))).save(R / "entrenadores" / ("frente_%03d.png" % k))
print("OK interfaz")

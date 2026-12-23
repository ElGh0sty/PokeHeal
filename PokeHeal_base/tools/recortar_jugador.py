"""Recorta las hojas de Ethan y Lyra con ventanas fijas (sin cortar los fotogramas anchos).
Uso: python3 tools/recortar_jugador.py "<carpeta ASSETS>"
Salida: assets/jugador/<nombre>.png, hoja de 96x128 (3 fotogramas x 4 filas: abajo, izquierda, arriba, derecha), celdas de 32x32."""
import sys, glob
from pathlib import Path
import numpy as np
from scipy import ndimage as ndi
from PIL import Image

# (clave, x de inicio de las 3 ventanas, ancho de ventana, bandas verticales de cada direccion)
CONFIG = {
    "ethan": ("Ethan", [4, 25, 46], 21, [(3, 32), (32, 60), (60, 88), (88, 116)]),
    "lyra": ("Lyra", [3, 32, 61], 29, [(2, 32), (32, 62), (62, 92), (92, 120)]),
}

def quitar_motas(v, minimo=15):
    """Borra pixeles sueltos que pertenecen al fotograma vecino."""
    a = np.array(v)
    etiquetas, n = ndi.label(a[..., 3] > 0, structure=np.ones((3, 3)))
    for i in range(1, n + 1):
        if (etiquetas == i).sum() < minimo: a[etiquetas == i, 3] = 0
    return Image.fromarray(a, "RGBA")

def separar_fotogramas(banda, esperados=3, hueco=2):
    """Localiza los fotogramas de una fila por los huecos vacios entre ellos (las celdas de la hoja no son regulares).
    Devuelve [(x0, x1)] o None si no encuentra el numero esperado."""
    a = np.array(banda)[..., 3] > 0
    ocupadas = a.any(axis=0)
    tramos, x = [], 0
    while x < len(ocupadas):
        if ocupadas[x]:
            ini = x
            vacios = 0
            while x < len(ocupadas) and vacios <= hueco:
                vacios = 0 if ocupadas[x] else vacios + 1
                x += 1
            tramos.append((ini, x - vacios))
        else: x += 1
    tramos = [t for t in tramos if t[1] - t[0] >= 8]
    return tramos if len(tramos) == esperados else None

def centro_cabeza(v, filas=8):
    a = np.array(v)[..., 3] > 0
    ys = np.where(a.any(axis=1))[0]
    xs = np.where(a[ys[0]:ys[0] + filas].any(axis=0))[0]
    return (xs[0] + xs[-1]) / 2.0

def hoja(origen, xs, ancho, bandas):
    img = Image.open(origen).convert("RGB")
    fondo = np.array(img.getpixel((0, 0)))
    a = np.array(img)
    rgba = np.dstack([a, np.where(np.all(a == fondo, axis=2), 0, 255).astype(np.uint8)])
    img = Image.fromarray(rgba, "RGBA")
    salida = Image.new("RGBA", (96, 128), (0, 0, 0, 0))
    for fila, (y0, y1) in enumerate(bandas):
        banda = quitar_motas(img.crop((xs[0] - 3, y0, xs[-1] + ancho + 3, y1)))
        tramos = separar_fotogramas(banda)
        if tramos is None:
            print("  aviso: fila %d sin huecos claros, se usan ventanas fijas" % fila)
            tramos = [(x - xs[0] + 3, x - xs[0] + 3 + ancho) for x in xs]
        ventanas = [quitar_motas(banda.crop((t0, 0, t1, banda.height)), 40) for t0, t1 in tramos]
        base = max(v.getbbox()[3] for v in ventanas)      # los pies de los 3 fotogramas comparten base
        for k, v in enumerate(ventanas):
            ox = k * 32 + 16 - int(round(centro_cabeza(v)))   # cabeza siempre en el centro de la celda
            ox = min(max(ox, k * 32), k * 32 + 32 - v.width)
            oy = fila * 32 + 31 - (base - 1)
            salida.alpha_composite(v, (ox, oy))
    return salida

if __name__ == "__main__":
    A = Path(sys.argv[1]); destino = Path(__file__).resolve().parent.parent / "assets" / "jugador"
    destino.mkdir(parents=True, exist_ok=True)
    for nombre, (clave, xs, ancho, bandas) in CONFIG.items():
        origen = glob.glob(str(A / "JUGADOR" / ("*" + clave + "*")))[0]
        hoja(origen, xs, ancho, bandas).save(destino / (nombre + ".png"))
        print("ok", nombre)

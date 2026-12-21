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

def hoja(origen, xs, ancho, bandas):
    img = Image.open(origen).convert("RGB")
    fondo = np.array(img.getpixel((0, 0)))
    a = np.array(img)
    rgba = np.dstack([a, np.where(np.all(a == fondo, axis=2), 0, 255).astype(np.uint8)])
    img = Image.fromarray(rgba, "RGBA")
    salida = Image.new("RGBA", (96, 128), (0, 0, 0, 0))
    for fila, (y0, y1) in enumerate(bandas):
        ventanas = [quitar_motas(img.crop((x, y0, x + ancho, y1))) for x in xs]
        # la base de los pies es la misma para los 3 fotogramas de la fila
        base = max(v.getbbox()[3] for v in ventanas)
        for k, v in enumerate(ventanas):
            ox = k * 32 + (32 - ancho) // 2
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

"""Dibuja el tileset de interiores (assets/mapas/interior.png) y su ficha (datos/tilesets/interior.json).
Es arte propio y sencillo, pensado para sustituirse: cuando tengan un tileset de interiores mejor, basta con
reemplazar interior.png respetando el orden de los indices (la ficha dice cual es cada uno)."""
import json
from pathlib import Path
from PIL import Image, ImageDraw

R = Path(__file__).resolve().parent.parent
T = 32
NOMBRES = ["madera", "baldosa_clara", "baldosa_oscura", "pared", "zocalo", "alfombra", "alfombra_borde", "felpudo",
           "mesa", "silla", "cama_cabecera", "cama_pies", "estante", "planta", "tele", "mostrador",
           "maquina_curacion", "ventana", "cuadro", "negro", "escalera", "vitrina", "caja", "pc",
           "mesa_larga_izq", "mesa_larga_der", "sofa", "maceta_alta", "cartel_pared", "mapa_pared", "libros", "nevera"]
SOLIDOS = {n for n in NOMBRES} - {"madera", "baldosa_clara", "baldosa_oscura", "alfombra", "alfombra_borde", "felpudo"}

def lienzo(): return Image.new("RGBA", (T, T), (0, 0, 0, 0))
def sombra(d, x0, y0, x1, y1): d.rectangle([x0 + 2, y0 + 3, x1 + 2, y1 + 3], fill=(0, 0, 0, 55))

def madera():
    im = Image.new("RGBA", (T, T), (201, 150, 96, 255)); d = ImageDraw.Draw(im)
    for y in (0, 8, 16, 24): d.line([(0, y), (T, y)], fill=(160, 112, 66, 255))
    for x, y in ((6, 3), (20, 11), (10, 19), (26, 27)): d.line([(x, y), (x + 6, y)], fill=(215, 168, 112, 255))
    return im
def baldosa(c1, c2):
    im = Image.new("RGBA", (T, T), c1); d = ImageDraw.Draw(im)
    d.rectangle([0, 0, T - 1, T - 1], outline=c2); d.line([(1, 1), (T - 2, 1)], fill=(255, 255, 255, 120))
    return im
def pared(base=(233, 212, 168, 255)):
    im = Image.new("RGBA", (T, T), base); d = ImageDraw.Draw(im)
    for x in range(0, T, 8): d.line([(x, 0), (x, T)], fill=(222, 200, 154, 255))
    d.line([(0, 0), (T, 0)], fill=(246, 232, 200, 255))
    return im
def zocalo():
    im = pared(); d = ImageDraw.Draw(im)
    d.rectangle([0, 20, T, T], fill=(150, 100, 62, 255)); d.line([(0, 20), (T, 20)], fill=(186, 134, 88, 255)); d.line([(0, T - 1), (T, T - 1)], fill=(96, 62, 38, 255))
    return im
def ventana():
    im = pared(); d = ImageDraw.Draw(im)
    d.rectangle([5, 4, 26, 24], fill=(120, 80, 50, 255)); d.rectangle([7, 6, 24, 22], fill=(150, 210, 245, 255))
    d.line([(15, 6), (15, 22)], fill=(120, 80, 50, 255)); d.line([(7, 14), (24, 14)], fill=(120, 80, 50, 255)); d.line([(8, 7), (12, 7)], fill=(240, 250, 255, 255))
    return im
def cuadro():
    im = pared(); d = ImageDraw.Draw(im)
    d.rectangle([6, 5, 25, 21], fill=(110, 72, 40, 255)); d.rectangle([8, 7, 23, 19], fill=(170, 210, 150, 255))
    d.polygon([(8, 19), (14, 11), (19, 19)], fill=(90, 150, 90, 255)); d.ellipse([18, 8, 22, 12], fill=(250, 220, 110, 255))
    return im
def cartel_pared():
    im = pared(); d = ImageDraw.Draw(im)
    d.rectangle([4, 6, 27, 20], fill=(250, 250, 245, 255), outline=(110, 72, 40, 255))
    d.ellipse([12, 8, 20, 16], fill=(230, 60, 60, 255)); d.rectangle([12, 11, 20, 12], fill=(40, 40, 40, 255)); d.ellipse([14, 10, 18, 14], fill=(250, 250, 250, 255), outline=(40, 40, 40, 255))
    return im
def mapa_pared():
    im = pared(); d = ImageDraw.Draw(im)
    d.rectangle([3, 4, 28, 22], fill=(235, 220, 170, 255), outline=(110, 72, 40, 255))
    d.polygon([(6, 18), (11, 9), (16, 15), (20, 8), (25, 18)], fill=(130, 170, 110, 255)); d.rectangle([5, 19, 26, 20], fill=(90, 150, 220, 255))
    return im
def negro(): return Image.new("RGBA", (T, T), (18, 18, 24, 255))
def alfombra(borde=False):
    im = Image.new("RGBA", (T, T), (196, 64, 64, 255)); d = ImageDraw.Draw(im)
    if borde:
        d.rectangle([0, 0, T - 1, T - 1], outline=(240, 200, 120, 255)); d.rectangle([3, 3, T - 4, T - 4], outline=(150, 40, 40, 255))
    else:
        for x, y in ((8, 8), (24, 8), (8, 24), (24, 24), (16, 16)): d.rectangle([x - 1, y - 1, x + 1, y + 1], fill=(240, 200, 120, 255))
    return im
def felpudo():
    im = madera(); d = ImageDraw.Draw(im)
    d.rectangle([2, 6, T - 3, T - 6], fill=(156, 112, 70, 255), outline=(98, 64, 38, 255))
    for x in range(6, T - 4, 5): d.line([(x, 9), (x, T - 10)], fill=(190, 148, 100, 255))
    return im
def mesa():
    im = lienzo(); d = ImageDraw.Draw(im); sombra(d, 3, 8, 28, 26)
    d.rectangle([3, 8, 28, 24], fill=(150, 98, 56, 255), outline=(92, 58, 30, 255)); d.rectangle([5, 10, 26, 16], fill=(190, 134, 84, 255))
    d.rectangle([5, 24, 8, 29], fill=(92, 58, 30, 255)); d.rectangle([23, 24, 26, 29], fill=(92, 58, 30, 255))
    return im
def mesa_larga(izq):
    im = lienzo(); d = ImageDraw.Draw(im); x0 = 3 if izq else 0; x1 = 31 if izq else 28
    d.rectangle([x0, 11, x1, 26], fill=(150, 98, 56, 255)); d.rectangle([x0, 11, x1, 18], fill=(190, 134, 84, 255))
    d.line([(x0, 11), (x1, 11)], fill=(92, 58, 30, 255)); d.line([(x0, 26), (x1, 26)], fill=(92, 58, 30, 255))
    d.line([(x0, 11) if izq else (x1, 11), (x0, 26) if izq else (x1, 26)], fill=(92, 58, 30, 255))
    return im
def silla():
    im = lienzo(); d = ImageDraw.Draw(im); sombra(d, 8, 6, 24, 26)
    d.rectangle([8, 6, 24, 12], fill=(130, 80, 46, 255), outline=(80, 48, 26, 255)); d.rectangle([8, 14, 24, 24], fill=(176, 118, 70, 255), outline=(80, 48, 26, 255))
    return im
def cama(cabecera):
    im = lienzo(); d = ImageDraw.Draw(im); sombra(d, 3, 0, 28, T - 4)
    d.rectangle([3, 0 if cabecera else 0, 28, 31 if not cabecera else 31], fill=(120, 80, 46, 255), outline=(80, 48, 26, 255))
    d.rectangle([5, 2 if cabecera else 0, 26, 30 if not cabecera else 28], fill=(110, 170, 230, 255))
    if cabecera: d.rectangle([7, 4, 24, 12], fill=(250, 250, 250, 255), outline=(200, 200, 210, 255))
    else: d.line([(5, 8), (26, 8)], fill=(80, 130, 190, 255))
    return im
def estante():
    im = lienzo(); d = ImageDraw.Draw(im); sombra(d, 1, 2, 30, 28)
    d.rectangle([1, 2, 30, 30], fill=(130, 84, 48, 255), outline=(80, 48, 26, 255))
    for y in (10, 19): d.line([(2, y), (29, y)], fill=(80, 48, 26, 255))
    cols = [(200, 70, 70, 255), (70, 120, 200, 255), (230, 190, 70, 255), (90, 170, 100, 255)]
    for fila, y in enumerate((4, 12, 21)):
        for k in range(6): d.rectangle([3 + k * 4, y, 5 + k * 4, y + 5], fill=cols[(k + fila) % 4])
    return im
def libros():
    im = lienzo(); d = ImageDraw.Draw(im); sombra(d, 6, 14, 26, 26)
    d.rectangle([6, 14, 26, 26], fill=(240, 235, 215, 255), outline=(110, 72, 40, 255)); d.line([(16, 14), (16, 26)], fill=(110, 72, 40, 255))
    return im
def planta():
    im = lienzo(); d = ImageDraw.Draw(im); sombra(d, 9, 6, 23, 28)
    d.rectangle([10, 20, 22, 29], fill=(190, 90, 60, 255), outline=(120, 56, 36, 255))
    d.ellipse([6, 4, 26, 22], fill=(70, 160, 80, 255), outline=(40, 100, 50, 255)); d.ellipse([11, 8, 17, 14], fill=(110, 200, 110, 255))
    return im
def maceta_alta():
    im = planta(); d = ImageDraw.Draw(im); d.ellipse([10, 0, 22, 10], fill=(90, 190, 100, 255), outline=(40, 100, 50, 255)); return im
def tele():
    im = lienzo(); d = ImageDraw.Draw(im); sombra(d, 3, 8, 28, 28)
    d.rectangle([3, 8, 28, 26], fill=(60, 60, 66, 255), outline=(30, 30, 34, 255)); d.rectangle([6, 11, 25, 22], fill=(110, 200, 230, 255)); d.line([(8, 13), (14, 13)], fill=(230, 250, 255, 255))
    d.rectangle([12, 26, 19, 29], fill=(60, 60, 66, 255))
    return im
def mostrador():
    im = lienzo(); d = ImageDraw.Draw(im)
    d.rectangle([0, 8, 31, 28], fill=(236, 236, 230, 255), outline=(150, 150, 160, 255)); d.rectangle([0, 8, 31, 14], fill=(246, 246, 240, 255)); d.line([(0, 14), (31, 14)], fill=(190, 190, 200, 255))
    d.rectangle([0, 24, 31, 28], fill=(220, 90, 90, 255))
    return im
def maquina():
    im = lienzo(); d = ImageDraw.Draw(im); sombra(d, 3, 4, 28, 28)
    d.rectangle([3, 4, 28, 28], fill=(225, 225, 232, 255), outline=(120, 120, 140, 255)); d.rectangle([7, 8, 24, 16], fill=(70, 80, 100, 255))
    for k in range(3): d.ellipse([8 + k * 6, 10, 13 + k * 6, 14], fill=(240, 80, 80, 255), outline=(250, 250, 250, 255))
    d.ellipse([13, 19, 19, 25], fill=(230, 60, 60, 255), outline=(250, 250, 250, 255)); d.line([(13, 22), (19, 22)], fill=(250, 250, 250, 255))
    return im
def escalera():
    im = lienzo(); d = ImageDraw.Draw(im)
    for k in range(5): d.rectangle([2, 2 + k * 6, 29, 6 + k * 6], fill=(190 - k * 10, 140 - k * 8, 92 - k * 6, 255), outline=(90, 58, 34, 255))
    return im
def vitrina():
    im = lienzo(); d = ImageDraw.Draw(im); sombra(d, 2, 4, 29, 28)
    d.rectangle([2, 4, 29, 28], fill=(190, 225, 240, 255), outline=(90, 110, 130, 255)); d.line([(2, 16), (29, 16)], fill=(90, 110, 130, 255))
    for k, c in enumerate([(230, 70, 70, 255), (250, 250, 250, 255), (80, 120, 220, 255)]): d.ellipse([5 + k * 8, 8, 11 + k * 8, 14], fill=c, outline=(40, 40, 40, 255)); d.ellipse([5 + k * 8, 20, 11 + k * 8, 26], fill=c, outline=(40, 40, 40, 255))
    return im
def caja():
    im = lienzo(); d = ImageDraw.Draw(im); sombra(d, 6, 10, 26, 26)
    d.rectangle([6, 10, 26, 26], fill=(90, 100, 110, 255), outline=(40, 46, 52, 255)); d.rectangle([9, 12, 23, 17], fill=(150, 230, 170, 255))
    for k in range(4): d.rectangle([9 + k * 4, 20, 11 + k * 4, 22], fill=(200, 200, 210, 255))
    return im
def pc():
    im = lienzo(); d = ImageDraw.Draw(im); sombra(d, 5, 4, 26, 28)
    d.rectangle([5, 4, 26, 22], fill=(210, 210, 220, 255), outline=(80, 80, 96, 255)); d.rectangle([8, 7, 23, 18], fill=(70, 160, 230, 255)); d.rectangle([10, 24, 21, 28], fill=(150, 150, 165, 255))
    return im
def sofa():
    im = lienzo(); d = ImageDraw.Draw(im); sombra(d, 1, 6, 30, 28)
    d.rectangle([1, 6, 30, 28], fill=(90, 130, 190, 255), outline=(50, 80, 130, 255)); d.rectangle([4, 14, 27, 25], fill=(120, 160, 220, 255)); d.rectangle([1, 6, 30, 12], fill=(70, 108, 165, 255))
    return im
def nevera():
    im = lienzo(); d = ImageDraw.Draw(im); sombra(d, 5, 1, 26, 30)
    d.rectangle([5, 1, 26, 30], fill=(235, 238, 240, 255), outline=(130, 140, 150, 255)); d.line([(5, 12), (26, 12)], fill=(130, 140, 150, 255)); d.rectangle([22, 5, 23, 9], fill=(130, 140, 150, 255)); d.rectangle([22, 16, 23, 22], fill=(130, 140, 150, 255))
    return im

F = {"madera": madera, "baldosa_clara": lambda: baldosa((236, 236, 228, 255), (206, 206, 198, 255)), "baldosa_oscura": lambda: baldosa((204, 214, 222, 255), (176, 188, 200, 255)),
     "pared": pared, "zocalo": zocalo, "alfombra": alfombra, "alfombra_borde": lambda: alfombra(True), "felpudo": felpudo,
     "mesa": mesa, "silla": silla, "cama_cabecera": lambda: cama(True), "cama_pies": lambda: cama(False), "estante": estante, "planta": planta, "tele": tele,
     "mostrador": mostrador, "maquina_curacion": maquina, "ventana": ventana, "cuadro": cuadro, "negro": negro, "escalera": escalera, "vitrina": vitrina, "caja": caja, "pc": pc,
     "mesa_larga_izq": lambda: mesa_larga(True), "mesa_larga_der": lambda: mesa_larga(False), "sofa": sofa, "maceta_alta": maceta_alta,
     "cartel_pared": cartel_pared, "mapa_pared": mapa_pared, "libros": libros, "nevera": nevera}

filas = (len(NOMBRES) + 7) // 8
atlas = Image.new("RGBA", (8 * T, filas * T), (0, 0, 0, 0))
for i, n in enumerate(NOMBRES): atlas.alpha_composite(F[n](), ((i % 8) * T, (i // 8) * T))
atlas.save(R / "assets/mapas/interior.png")
ficha = {"archivo": "res://assets/mapas/interior.png", "nombres": NOMBRES, "bloqueados": [i for i, n in enumerate(NOMBRES) if n in SOLIDOS],
         "altas": [], "mostradores": ["mostrador"], "sin_suelo": ["negro"]}
json.dump(ficha, open(R / "datos/tilesets/interior.json", "w"), ensure_ascii=False, indent=1)
print("interior.png", atlas.size)

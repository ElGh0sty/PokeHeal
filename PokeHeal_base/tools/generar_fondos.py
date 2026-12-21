#!/usr/bin/env python3
"""Dibuja los fondos de combate (pixel art 240x135, se escalan x4) en assets/combate/.
Para cambiarlos por arte propio: reemplaza los PNG (960x540) y ajusta datos/combate_fondos.json."""
import math, os, random
from PIL import Image, ImageDraw
raiz = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
os.makedirs(os.path.join(raiz, "assets/combate"), exist_ok=True)
W, H = 240, 135
def mezcla(a, b, t): return tuple(int(a[i] + (b[i] - a[i]) * t) for i in range(3))
def cielo(d, h, arriba, abajo):
    for y in range(h): d.line([(0, y), (W, y)], fill=mezcla(arriba, abajo, y / h))
def nubes(d, rnd, n=5):
    for _ in range(n):
        x, y = rnd.randint(10, W - 40), rnd.randint(4, 26)
        for k in range(4):
            d.ellipse([x + k * 9, y + (k % 2) * 3, x + k * 9 + 16, y + 9 + (k % 2) * 3], fill=(250, 252, 255))
def campo(d, rnd, y0, c1, c2, mota):
    for y in range(y0, H):
        t = (y - y0) / (H - y0)
        d.line([(0, y), (W, y)], fill=mezcla(c1, c2, t))
        if (y - y0) % 7 == 3: d.line([(0, y), (W, y)], fill=mezcla(c1, c2, min(t + .08, 1)))
    for _ in range(260):
        x, y = rnd.randint(0, W - 1), rnd.randint(y0 + 2, H - 1)
        d.point((x, y), fill=mota); d.point((x, y - 1), fill=mota)
def pasto():
    rnd = random.Random(7); im = Image.new("RGB", (W, H)); d = ImageDraw.Draw(im)
    cielo(d, 62, (112, 180, 232), (196, 232, 248)); nubes(d, rnd)
    for x in range(W):   # colinas lejanas
        h = 46 + int(7 * math.sin(x / 19.0) + 4 * math.sin(x / 7.0))
        d.line([(x, h), (x, 66)], fill=(120, 184, 120))
    for x in range(0, W, 3):   # arboleda
        h = 54 + int(3 * math.sin(x / 5.0)) + rnd.randint(-2, 2)
        d.ellipse([x - 4, h - 4, x + 5, h + 8], fill=(60, 138, 82))
    campo(d, rnd, 62, (110, 190, 96), (72, 158, 76), (140, 214, 110))
    return im
def ciudad():
    rnd = random.Random(3); im = Image.new("RGB", (W, H)); d = ImageDraw.Draw(im)
    cielo(d, 60, (120, 184, 236), (204, 236, 250)); nubes(d, rnd, 4)
    x = 0
    while x < W:   # edificios lejanos
        w, h = rnd.randint(14, 28), rnd.randint(18, 38)
        c = rnd.choice([(176, 160, 190), (196, 176, 170), (160, 176, 200)])
        d.rectangle([x, 60 - h, x + w, 60], fill=c)
        for wy in range(60 - h + 4, 56, 7):
            for wx in range(x + 3, x + w - 2, 6): d.rectangle([wx, wy, wx + 2, wy + 2], fill=(236, 240, 252))
        x += w + rnd.randint(0, 4)
    campo(d, rnd, 60, (214, 206, 186), (176, 168, 150), (194, 186, 168))
    for y in range(66, H, 18): d.line([(0, y), (W, y)], fill=(160, 152, 136))
    return im
def interior():
    rnd = random.Random(5); im = Image.new("RGB", (W, H)); d = ImageDraw.Draw(im)
    for y in range(64): d.line([(0, y), (W, y)], fill=mezcla((226, 204, 160), (206, 180, 134), y / 64))
    for x in range(0, W, 40): d.line([(x, 0), (x, 64)], fill=(196, 170, 126))
    d.rectangle([0, 56, W, 64], fill=(150, 112, 80))
    campo(d, rnd, 64, (190, 142, 96), (150, 104, 70), (170, 124, 84))
    for x in range(0, W, 30): d.line([(x, 64), (x - 40 + x // 3, H)], fill=(140, 98, 66))
    return im
for n, f in (("pasto", pasto), ("ciudad", ciudad), ("interior", interior)):
    f().resize((960, 540), Image.NEAREST).save(os.path.join(raiz, "assets/combate/fondo_%s.png" % n))
print("fondos listos")

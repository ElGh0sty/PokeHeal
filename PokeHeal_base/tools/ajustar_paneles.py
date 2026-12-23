#!/usr/bin/env python3
"""Vacía las barras de PS y EXP de assets/ui/panel_*.png (el pack las trae llenas) para que el juego dibuje
la barra con el valor real encima. Es idempotente: se puede ejecutar varias veces."""
from pathlib import Path
from PIL import Image
R = Path(__file__).resolve().parent.parent / "assets/ui"
VERDES = {(24, 195, 32), (0, 146, 0)}; AZULES = {(48, 97, 219), (73, 146, 251)}
for n in ("panel_jugador", "panel_rival"):
    im = Image.open(R / (n + ".png")).convert("RGBA"); px = im.load()
    for y in range(im.height):
        for x in range(im.width):
            c = px[x, y]
            if c[3] and c[:3] in VERDES: px[x, y] = (251, 251, 251, 255)
            elif c[3] and c[:3] in AZULES: px[x, y] = (24, 40, 96, 255)
    im.save(R / (n + ".png"))
print("paneles listos")

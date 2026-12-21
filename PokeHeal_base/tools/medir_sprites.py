#!/usr/bin/env python3
"""Mide cada sprite de Pokémon (assets/pokemon/<id>/{frente,espalda}.png) y guarda en
datos/sprites_pokemon.json la fila del último píxel opaco ("pies") y si el dibujo toca
el borde inferior ("cortado"). El combate lo usa para apoyar a cada Pokémon sobre su base.
Ejecutar tras añadir o cambiar sprites:  python3 tools/medir_sprites.py"""
import glob, json, os
from PIL import Image
raiz = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
out = {}
for carp in sorted(glob.glob(os.path.join(raiz, "assets/pokemon/*"))):
    pid = os.path.basename(carp); d = {}
    for lado in ("frente", "espalda"):
        f = os.path.join(carp, lado + ".png")
        if not os.path.exists(f): continue
        im = Image.open(f).convert("RGBA"); pies = 0
        for i in range(im.width // 80):
            bb = im.crop((80 * i, 0, 80 * i + 80, 80)).getbbox()
            if bb: pies = max(pies, bb[3])
        d[lado] = {"pies": pies, "cortado": pies >= 80}
    out[pid] = d
json.dump(out, open(os.path.join(raiz, "datos/sprites_pokemon.json"), "w"), indent=0)
print(len(out), "especies medidas")

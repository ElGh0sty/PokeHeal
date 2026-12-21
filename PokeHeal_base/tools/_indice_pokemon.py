import sys, glob, json, subprocess, tempfile, re, os
import numpy as np
from PIL import Image
from scipy import ndimage as ndi
HDR = np.array([50, 97, 168])
def indice(ruta):
    img = Image.open(ruta).convert("RGB"); im = np.array(img)
    m = ~np.all(im == HDR, axis=2)
    l, n = ndi.label(m)
    celdas = {}
    for s in ndi.find_objects(l):
        x0, y0, x1, y1 = s[1].start, s[0].start, s[1].stop, s[0].stop
        if (x1 - x0, y1 - y0) == (80, 80): celdas[(x0, y0)] = 1
    inicios = []
    for (x, y) in sorted(celdas, key=lambda p: (p[1], p[0])):
        # primera fila de celdas: cabecera encima (sin celda encima)
        if (x, y - 81) in celdas: continue
        reg = im[max(0, y - 30):y - 18, x:x + 9]
        if np.any(np.any(reg != HDR, axis=2)): inicios.append((x, y))
    res = []
    for (x, y) in inicios:
        w = 0
        while (x + 81 * w, y) in celdas and not (w > 0 and (x + 81 * w, y) in inicios): w += 1
        ancho = min(w * 81, 260)
        c = img.crop((x, y - 33, x + ancho, y - 18)).resize((ancho * 4, 60), Image.LANCZOS).convert("L")
        a = np.array(c); a = np.where(a > 190, 0, 255).astype(np.uint8)   # texto blanco -> negro
        p = tempfile.mktemp(suffix=".png"); Image.fromarray(a).save(p)
        t = subprocess.run(["tesseract", p, "-", "--psm", "7"], capture_output=True, text=True).stdout.strip()
        os.remove(p)
        res.append({"x": x, "y": y, "w": w, "txt": t})
    return res
if __name__ == "__main__":
    r = indice(sys.argv[1]); json.dump(r, open(sys.argv[2], "w"), ensure_ascii=False)
    print(len(r)); print([b["txt"] for b in r[:40]])

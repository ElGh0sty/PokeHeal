"""Convierte mapas dibujados en texto (datos/fuentes/*.txt) a datos/mapas/<id>.json.
Busca en datos/fuentes y en datos/niveles/nivel_N/fuentes.
Uso: python3 tools/mapa_ascii.py            (convierte todos)   o   python3 tools/mapa_ascii.py casa_jugador

Formato de un archivo .txt:
    tileset: interior            <- ficha en datos/tilesets/<tileset>.json
    suelo: madera                <- tile de suelo que hay debajo de los objetos
    leyenda:
    W = pared                    <- un nombre solo es un tile de la capa de suelo/estructura
    r = suelo:alfombra           <- suelo distinto al de base
    b = obj:cama_cabecera        <- objeto puesto sobre el suelo de base
    ---
    WWWW
    ....
Los nombres de tiles salen de datos/tilesets/<tileset>.json ("nombres")."""
import json, sys
from pathlib import Path

R = Path(__file__).resolve().parent.parent

def convertir(ruta):
    cab, filas = ruta.read_text(encoding="utf-8").split("\n---\n")
    claves = {}; leyenda = {}
    for l in cab.splitlines():
        l = l.strip()
        if not l or l.startswith("#") or l == "leyenda:": continue
        if ":" in l and "=" not in l:
            k, v = l.split(":", 1); claves[k.strip()] = v.strip()
        elif "=" in l:
            k, v = l.split("=", 1); leyenda[k.strip()] = v.strip()
    ficha = json.load(open(R / "datos/tilesets" / (claves["tileset"] + ".json")))
    nombres = ficha["nombres"]; solidos = set(ficha["bloqueados"]); altos = set(ficha.get("altas", []))
    base = nombres.index(claves.get("suelo", nombres[0]))
    rows = [r for r in filas.splitlines() if r.strip() != ""]
    w = max(len(r) for r in rows); h = len(rows)
    mostr = []
    c0 = [-1] * (w * h); c1 = [-1] * (w * h); bloq = [0] * (w * h); alt = [0] * (w * h)
    for y, r in enumerate(rows):
        for x in range(w):
            ch = r[x] if x < len(r) else " "
            k = y * w + x
            c0[k] = base
            if ch in leyenda:
                v = leyenda[ch]
                if v.startswith("obj:"): c1[k] = nombres.index(v[4:])
                elif v.startswith("suelo:"): c0[k] = nombres.index(v[6:])
                else: c0[k] = nombres.index(v)
            elif ch not in ".":
                raise SystemExit("caracter sin leyenda %r en %s fila %d" % (ch, ruta.name, y))
            if c0[k] in solidos or (c1[k] >= 0 and c1[k] in solidos): bloq[k] = 1
            if c1[k] in altos: alt[k] = 1
            if c1[k] >= 0 and nombres[c1[k]] in ficha.get("mostradores", []): mostr.append([x, y])
    sal = {"id": ruta.stem, "w": w, "h": h, "capas": [c0, c1, [-1] * (w * h)], "altas": [[0] * (w * h), alt, [0] * (w * h)],
           "bloqueado": bloq, "bloqueo": [0] * (w * h), "repisa": [0] * (w * h), "tileset": claves["tileset"], "mostradores": mostr}
    # los mapas de un nivel (datos/niveles/nivel_N/fuentes) se generan en su carpeta hermana "mapas"
    destino = ruta.parent.parent / "mapas" if ruta.parent.parent.name.startswith("nivel_") else R / "datos/mapas"
    json.dump(sal, open(destino / (ruta.stem + ".json"), "w"), separators=(",", ":"))
    print(ruta.stem, w, h)

if __name__ == "__main__":
    fuentes = list((R / "datos/fuentes").glob("*.txt")) + list((R / "datos/niveles").glob("nivel_*/fuentes/*.txt"))
    for f in sorted(fuentes):
        if len(sys.argv) < 2 or f.stem in sys.argv[1:]: convertir(f)

# Nivel 3: Nivel 3 (por definir)
Responsable: Luis Yepez

Todo lo de este nivel va en esta carpeta y en `assets/niveles/nivel_3/`.

- `fuentes/` mapas dibujados con letras (interiores). Conviértelos con `python3 tools/mapa_ascii.py`.
- `mundo/` NPCs, puertas, zonas y eventos de cada mapa (ver docs/MUNDO.md y docs/EVENTOS.md).
- `mapas/` lo genera la herramienta; no se edita a mano.
- `entrenadores.json` los entrenadores del nivel. Usa ids con prefijo `n3_` para no chocar con otros niveles.
- Los ids de mapa llevan el prefijo `n3_`.
- Punto de entrada: mapa `n3_inicio` (ver datos/niveles.json). El último mapa debe llamar a la acción `{"completar_nivel": 3}`.
- Para probarlo: ejecuta el juego desde el editor y pulsa **F4** para saltar a tu nivel.

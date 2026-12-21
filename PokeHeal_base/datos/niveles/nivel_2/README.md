# Nivel 2: Nivel 2 (por definir)
Responsable: Yerai Chalacan

Todo lo de este nivel va en esta carpeta y en `assets/niveles/nivel_2/`.

- `fuentes/` mapas dibujados con letras (interiores). Conviértelos con `python3 tools/mapa_ascii.py`.
- `mundo/` NPCs, puertas, zonas y eventos de cada mapa (ver docs/MUNDO.md y docs/EVENTOS.md).
- `mapas/` lo genera la herramienta; no se edita a mano.
- `entrenadores.json` los entrenadores del nivel. Usa ids con prefijo `n2_` para no chocar con otros niveles.
- Los ids de mapa llevan el prefijo `n2_`.
- Punto de entrada: mapa `n2_inicio` (ver datos/niveles.json). El último mapa debe llamar a la acción `{"completar_nivel": 2}`.
- Para probarlo: ejecuta el juego desde el editor y pulsa **F4** para saltar a tu nivel.

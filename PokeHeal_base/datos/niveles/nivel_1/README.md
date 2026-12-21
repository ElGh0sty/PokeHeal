# Nivel 1: Nivel 1 (por definir)
Responsable: Angelo Espinoza

Todo lo de este nivel va en esta carpeta y en `assets/niveles/nivel_1/`.

- `fuentes/` mapas dibujados con letras (interiores). Conviértelos con `python3 tools/mapa_ascii.py`.
- `mundo/` NPCs, puertas, zonas y eventos de cada mapa (ver docs/MUNDO.md y docs/EVENTOS.md).
- `mapas/` lo genera la herramienta; no se edita a mano.
- `entrenadores.json` los entrenadores del nivel. Usa ids con prefijo `n1_` para no chocar con otros niveles.
- Los ids de mapa llevan el prefijo `n1_`.
- Punto de entrada: mapa `n1_inicio` (ver datos/niveles.json). El último mapa debe llamar a la acción `{"completar_nivel": 1}`.
- Para probarlo: ejecuta el juego desde el editor y pulsa **F4** para saltar a tu nivel.

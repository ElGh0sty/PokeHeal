# Nivel 1: Nivel 1 (por definir)
Responsable: Angelo Espinoza

Todo lo de este nivel va en esta carpeta y en `assets/niveles/nivel_1/`. **No crees archivos en blanco: parte de esta plantilla.**

## Qué trae la plantilla (ya funciona)
- `n1_inicio` (mapa de arranque): un guía y una puerta hacia la sala.
- `n1_sala` (sala de ejemplo) con todo lo básico:
  - **NPC con elección** (el Maestro): `si`, `elegir`, `dar_objeto`, `bandera`, `mision`.
  - **Entrenador** con visión (id `n1_rival`) y su ficha en `entrenadores.json`.
  - **Objeto en el suelo**, **cartel** y una **zona de un solo uso**.
  - **Salida del nivel**: la baldosa oscura llama a `{"completar_nivel": 1}` si derrotaste al entrenador.
- Prueba todo: ejecuta el juego desde Godot y pulsa **F4** para saltar a tu nivel.

## Cómo hacer tu nivel a partir de esto
1. Cambia el título en `datos/niveles.json`.
2. Edita el dibujo del mapa en `fuentes/*.txt` (cada letra es un tile; la leyenda está arriba del archivo) y conviértelo con `python3 tools/mapa_ascii.py`.
3. Edita `mundo/*.json`: NPCs, carteles, objetos, zonas y puertas (referencia en `docs/MUNDO.md` y `docs/EVENTOS.md`).
4. Para más mapas: copia un `.txt` y un `.json` con otro id (siempre con prefijo `n1_`) y enlázalos con `puertas`.
5. Si usas imágenes propias, ponlas en `assets/niveles/nivel_1/`.
6. El último mapa debe terminar con `{"completar_nivel": 1}`.

## Carpetas
- `fuentes/` dibujos de mapas con letras. `mundo/` eventos. `mapas/` lo genera la herramienta (no se edita).
- `entrenadores.json`: entrenadores del nivel (ids con prefijo `n1_`).

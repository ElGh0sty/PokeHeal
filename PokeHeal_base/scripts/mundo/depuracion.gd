extends Node2D
## Superposición de ayuda para quien desarrolla (tecla F3): casillas bloqueadas y coordenadas bajo el cursor.

var mundo: Mundo

func _process(_d: float) -> void:
	if visible: queue_redraw()

func _draw() -> void:
	if mundo == null: return
	var cam: Camera2D = mundo.jugador.camara
	var centro: Vector2 = cam.get_screen_center_position()
	var mitad: Vector2 = Vector2(480, 270) / cam.zoom
	var c0 := Vector2i(floori((centro.x - mitad.x) / 32), floori((centro.y - mitad.y) / 32))
	var c1 := Vector2i(ceili((centro.x + mitad.x) / 32), ceili((centro.y + mitad.y) / 32))
	var f := ThemeDB.fallback_font
	for y in range(c0.y, c1.y + 1):
		for x in range(c0.x, c1.x + 1):
			var c := Vector2i(x, y)
			if not mundo.dentro(c): continue
			var r := Rect2(x * 32, y * 32, 32, 32)
			if mundo.bloqueada_fija(c): draw_rect(r, Color(1, 0, 0, 0.28))
			elif mundo.libre(c) == false: draw_rect(r, Color(1, 0.6, 0, 0.3))
			if mundo.es_hierba(c): draw_rect(r, Color(0, 1, 0, 0.18))
			draw_rect(r, Color(1, 1, 1, 0.12), false)
	var m := mundo.get_global_mouse_position()
	var mc := Vector2i(floori(m.x / 32), floori(m.y / 32))
	draw_string(f, m + Vector2(10, -6), "(%d, %d)" % [mc.x, mc.y], HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color.YELLOW)

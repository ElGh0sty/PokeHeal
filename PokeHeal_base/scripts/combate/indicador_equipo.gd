class_name IndicadorEquipo
extends Control
## Fila de Poké Balls que muestra cuántos Pokémon tiene un bando: sana, debilitada o hueco vacío.
## estados: Array de int  (0 = vacío, 1 = disponible, 2 = debilitado). Dibujado por código, sin imágenes.

const R := 10.0
var estados: Array = []
var alineado_derecha := false

func poner(e: Array) -> void:
	estados = e
	custom_minimum_size = Vector2(maxf(estados.size(), 1) * (R * 2 + 6), R * 2 + 4)
	queue_redraw()

func _draw() -> void:
	var n := estados.size()
	var x0 := size.x - n * (R * 2 + 6) if alineado_derecha else 0.0
	for i in n:
		var c := Vector2(x0 + R + 2 + i * (R * 2 + 6), R + 2)
		match int(estados[i]):
			0:
				draw_circle(c, R, Color(0, 0, 0, 0.18))
				draw_arc(c, R, 0, TAU, 20, Color("3b4a6b"), 2.0)
			1: _bola(c, Color("e04040"), Color("f8f8f8"))
			_: _bola(c, Color("6a6a74"), Color("9a9aa4"))

func _bola(c: Vector2, arriba: Color, abajo: Color) -> void:
	draw_circle(c, R, abajo)
	var pts := PackedVector2Array()
	for k in range(0, 13): pts.append(c + Vector2(cos(PI + PI * k / 12.0), sin(PI + PI * k / 12.0)) * R)
	draw_colored_polygon(pts, arriba)
	draw_line(c + Vector2(-R, 0), c + Vector2(R, 0), Color("2b2b33"), 2.0)
	draw_circle(c, 3.2, Color("f8f8f8"))
	draw_arc(c, 3.2, 0, TAU, 10, Color("2b2b33"), 1.5)
	draw_arc(c, R, 0, TAU, 20, Color("2b2b33"), 2.0)

class_name HierbaPies
extends Node2D
## Briznas de hierba que tapan los pies de quien camina por hierba alta. Se dibuja por encima del sprite.
## Se activa con `activo = true`; se mece solo si el movimiento reducido está apagado.

var activo := false:
	set(v):
		activo = v
		visible = v
		set_process(v)
		queue_redraw()
var _t := 0.0

func _init() -> void:
	z_index = 1
	visible = false
	set_process(false)

func _process(d: float) -> void:
	if Accesibilidad.reducir_movimiento: return
	_t += d
	queue_redraw()

func _draw() -> void:
	var sway := 0.0 if Accesibilidad.reducir_movimiento else sin(_t * 9.0) * 1.2
	var cols := [Color("3f9a3a"), Color("56b84a"), Color("7ed56a")]
	for i in 7:
		var x := -11.0 + i * 3.7
		var alto := 5.0 + (i % 3) * 1.5
		var s := sway * (1.0 if i % 2 == 0 else -1.0)
		draw_colored_polygon(PackedVector2Array([Vector2(x - 2.4, 14), Vector2(x + 2.4, 14), Vector2(x + s, 14 - alto)]), cols[i % 3])

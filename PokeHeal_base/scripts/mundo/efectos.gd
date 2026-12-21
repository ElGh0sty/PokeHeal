class_name Efectos
extends Node2D
## Efectos visuales cortos del mundo que se destruyen solos. Uso:  Efectos.hojas(padre, posicion)
## Para otro efecto (polvo al correr, salpicaduras en agua...) copia `hojas` cambiando colores y forma.

var _p: Array = []   # cada partícula: {pos, vel, rot, vrot, vida, max, tam, col}
var _forma := "hoja"

static func hojas(padre: Node, pos: Vector2) -> void:
	if Accesibilidad.reducir_movimiento: return
	var e := Efectos.new()
	e.position = pos; e.z_index = 20
	e._forma = "hoja"
	for i in 7:
		var ang := randf_range(-PI * 0.95, -PI * 0.05)
		e._p.append({"pos": Vector2(randf_range(-8, 8), 4), "vel": Vector2(cos(ang), sin(ang)) * randf_range(35, 80),
			"rot": randf() * TAU, "vrot": randf_range(-8, 8), "vida": 0.0, "max": randf_range(0.45, 0.75),
			"tam": randf_range(3.5, 5.5), "col": [Color("56b84a"), Color("7ed56a"), Color("3f9a3a")][i % 3]})
	padre.add_child(e)

func _process(d: float) -> void:
	var vivas := false
	for q in _p:
		q["vida"] += d
		if q["vida"] < q["max"]:
			vivas = true
			q["vel"].y += 160.0 * d
			q["pos"] += q["vel"] * d
			q["rot"] += q["vrot"] * d
	if not vivas: queue_free()
	else: queue_redraw()

func _draw() -> void:
	for q in _p:
		if q["vida"] >= q["max"]: continue
		var c: Color = q["col"]
		c.a = 1.0 - pow(q["vida"] / q["max"], 2.0)
		var t: float = q["tam"]
		var pts := PackedVector2Array([Vector2(-t, 0), Vector2(0, -t * 0.6), Vector2(t, 0), Vector2(0, t * 0.6)])
		for i in pts.size(): pts[i] = pts[i].rotated(q["rot"]) + q["pos"]
		draw_colored_polygon(pts, c)

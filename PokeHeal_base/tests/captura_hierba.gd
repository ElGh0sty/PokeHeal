extends Node
## Captura de la hierba: godot --path . res://tests/captura_hierba.tscn  -> /tmp/shots/hierba*.png

func _foto(n: String) -> void:
	get_viewport().get_texture().get_image().save_png("/tmp/shots/%s.png" % n)

func _ready() -> void:
	Juego.nueva_partida("Prueba", "ethan")
	var m: Mundo = load("res://escenas/mundo.tscn").instantiate()
	add_child(m)
	await m.iniciar("ruta_1", Vector2i(24, 30), "arriba")
	var h := Vector2i(-1, -1)
	for y in range(m.alto):
		for x in range(m.ancho):
			var c := Vector2i(x, y)
			if h.x < 0 and m.es_hierba(c) and m.es_hierba(c + Vector2i(0, -1)) and m.libre(c) and m.libre(c + Vector2i(0, -1)) and m.libre(c + Vector2i(0, 1)): h = c
	print("HIERBA en ", h)
	m.jugador.poner(h + Vector2i(0, 1), "arriba")
	await get_tree().create_timer(0.3).timeout
	m.jugador._intentar_paso("arriba")
	await get_tree().create_timer(0.24).timeout
	await _foto("hierba1")
	await get_tree().create_timer(0.12).timeout
	await _foto("hierba2")
	get_tree().quit()

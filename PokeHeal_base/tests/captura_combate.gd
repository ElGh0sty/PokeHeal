extends Node
## Pantallazos del combate (xvfb): godot --path . res://tests/captura_combate.tscn

func _foto(n: String) -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png("/tmp/shots/%s.png" % n)

func _ready() -> void:
	Accesibilidad.letras_por_segundo = 0.0
	Juego.nueva_partida("Prueba", "ethan")
	Juego.dar_pokemon(Criatura.crear("004", 7))
	Juego.dar_pokemon(Criatura.crear("007", 6))
	var m: Mundo = load("res://escenas/mundo.tscn").instantiate()
	add_child(m)
	await m.iniciar("ruta_1", Vector2i(24, 30), "arriba")
	m.ejecutar_evento([{"combate": {"entrenador": "mateo", "npc": "mateo"}}])
	await get_tree().create_timer(0.7).timeout
	await _foto("combate0")
	await get_tree().create_timer(2.0).timeout
	await _foto("combate1")
	var cb := get_node_or_null("Combate")
	for n in get_children():
		if n is Combate:
			n._spr_rival.show()
	Interfaz._fin_nav(0)
	await get_tree().create_timer(0.6).timeout
	await _foto("combate2")
	Interfaz._fin_nav(0)
	await get_tree().create_timer(0.5).timeout
	await _foto("combate3")
	get_tree().quit()

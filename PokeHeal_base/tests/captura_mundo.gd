extends Node
## Capturas del mundo (xvfb): godot --path . res://tests/captura_mundo.tscn   -> /tmp/shots/

func _foto(n: String) -> void:
	await get_tree().create_timer(0.25).timeout
	get_viewport().get_texture().get_image().save_png("/tmp/shots/%s.png" % n)

func _ready() -> void:
	Juego.nueva_partida("Prueba", "ethan")
	var m: Mundo = load("res://escenas/mundo.tscn").instantiate()
	add_child(m)
	await m.iniciar("pueblo_paleta", Vector2i(24, 12), "abajo")
	await get_tree().create_timer(0.8).timeout
	for mapa in ["casa_jugador", "laboratorio", "centro_pokemon", "tienda"]:
		await m.teletransportar({"mapa": mapa, "x": 5, "y": 5, "dir": "izquierda"})
		await _foto("int_" + mapa)
	await m.teletransportar({"mapa": "ruta_1", "x": 15, "y": 4, "dir": "abajo"})
	m.jugador._intentar_paso("abajo")
	await get_tree().create_timer(0.2).timeout
	await _foto("salto")
	get_tree().quit()

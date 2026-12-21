extends Node
## Capturas de pantallas de interfaz: godot --path . res://tests/captura_ui.tscn -> /tmp/shots/ui_*.png

func _foto(n: String) -> void:
	await get_tree().create_timer(0.3).timeout
	get_viewport().get_texture().get_image().save_png("/tmp/shots/ui_%s.png" % n)

func _cerrar() -> void:
	for i in 4:
		Interfaz._fin_nav(-1)
		await get_tree().create_timer(0.1).timeout

func _ready() -> void:
	Accesibilidad.letras_por_segundo = 0.0
	Juego.nueva_partida("Prueba", "ethan")
	Juego.dar_pokemon(Criatura.crear("004", 12)); Juego.dar_pokemon(Criatura.crear("007", 9)); Juego.dar_pokemon(Criatura.crear("025", 5))
	Juego.equipo[1].hp = 8
	Juego.dar_objeto("pocion", 3); Juego.dar_objeto("poke_ball", 5)
	var m: Mundo = load("res://escenas/mundo.tscn").instantiate()
	add_child(m)
	await m.iniciar("pueblo_paleta", Vector2i(24, 12), "abajo")
	for modo in [false, true]:
		Accesibilidad.alto_contraste = modo
		Interfaz._aplicar_tema()
		var s := "ac_" if modo else ""
		Interfaz.decir("Hola, esto es un dialogo de prueba con texto un poco largo para ver cómo se parte en varias líneas dentro del cuadro.", "Profesor")
		await _foto(s + "dialogo"); await _cerrar()
		Interfaz.abrir_pausa(); await _foto(s + "pausa"); await _cerrar()
		Interfaz.pantalla_equipo(); await _foto(s + "equipo"); await _cerrar()
		Interfaz.mochila(); await _foto(s + "mochila"); await _cerrar()
		Interfaz.tienda(["pocion", "poke_ball"]); await _foto(s + "tienda"); await _cerrar()
		Interfaz.opciones(); await _foto(s + "opciones"); await _cerrar()
	get_tree().quit()

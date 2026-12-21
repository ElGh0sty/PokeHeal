extends Node
## Recorre título -> nueva partida -> mundo con el robot.
func _ready() -> void:
	Accesibilidad.reducir_movimiento = true
	Accesibilidad.letras_por_segundo = 0.0
	var p: Node = load("res://escenas/principal.tscn").instantiate()
	add_child(p)
	var t := 0.0
	while t < 12.0:
		await get_tree().create_timer(0.05).timeout
		t += 0.05
		if Interfaz._navs.size() > 0:
			Interfaz._fin_nav(0)
		elif Interfaz._esperando:
			Interfaz._siguiente.emit()
	var m := p.get_node_or_null("Mundo")
	print("MUNDO: ", m, " mapa=", Juego.mapa, " jugador=", m.jugador.casilla if m else "-")
	get_tree().quit()

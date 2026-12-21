extends Node
## Flujo general: pantalla de título -> nueva partida / continuar -> Mundo (con Combate encima cuando toca).

var _titulo: Control
var _mundo: Mundo

func _ready() -> void:
	Interfaz.hud_visible = false
	_mostrar_titulo()
	_menu_titulo()

func _mostrar_titulo() -> void:
	_titulo = Control.new()
	add_child(_titulo)
	_titulo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var fondo := ColorRect.new()
	fondo.color = Color("f3ead7")
	_titulo.add_child(fondo)
	fondo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var logo := TextureRect.new()
	logo.texture = load("res://assets/marca/logo.png")
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.position = Vector2(230, -20); logo.size = Vector2(500, 225)
	_titulo.add_child(logo)
	var pie := Label.new()
	pie.text = "Proyecto académico · Interacción Hombre-Máquina · UTEQ"
	pie.add_theme_color_override("font_color", Color("5c5340"))
	pie.position = Vector2(0, 505); pie.size = Vector2(960, 24)
	pie.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_titulo.add_child(pie)
	Audio.musica("pueblo_paleta")

func _menu_titulo() -> void:
	var inicio := 0
	while true:
		var ops: Array = []
		if Guardado.existe(): ops.append("Continuar")
		ops.append_array(["Nueva partida", "Opciones y accesibilidad", "Salir"])
		var i: int = await Interfaz.menu("", ops, false, "centro", inicio)
		inicio = maxi(i, 0)
		var t: String = ops[i]
		if t == "Continuar":
			if Guardado.cargar(): await _entrar(true); return
			await Interfaz.decir("La partida guardada está dañada."); Interfaz.cerrar_dialogo()
		elif t == "Nueva partida":
			if Guardado.existe():
				var ok: int = await Interfaz.menu("Ya hay una partida guardada. Si empiezas otra se reemplazará al guardar.", ["Empezar de nuevo", "Volver"], false)
				if ok != 0: continue
			await _nueva()
			return
		elif t.begins_with("Opciones"): await Interfaz.opciones()
		else: get_tree().quit(); return

func _nueva() -> void:
	var quien: int = await Interfaz.menu("¿Cómo es tu personaje?", ["Ethan", "Lyra"], false)
	var sprite := "ethan" if quien == 0 else "lyra"
	var nombre: String = await Interfaz.pedir_texto("¿Cómo te llamas?", "Ethan" if quien == 0 else "Lyra")
	Juego.nueva_partida(nombre, sprite)
	for h in _titulo.get_children(): h.hide()
	var negro := ColorRect.new()
	negro.color = Color.BLACK
	_titulo.add_child(negro)
	negro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for t in ["Hace tiempo, el mundo Pokémon parecía igual para todos.",
			"Pero no todos pueden recorrer los mismos caminos, ni abrir las mismas puertas.",
			"Hoy empieza tu viaje por Pueblo Paleta, y por el camino aprenderás a ver lo que antes no veías."]:
		await Interfaz.decir(t)
	Interfaz.cerrar_dialogo()
	await _entrar(false)

func _entrar(_cargada: bool) -> void:
	if is_instance_valid(_titulo): _titulo.queue_free()
	Audio.musica("")
	_mundo = load("res://escenas/mundo.tscn").instantiate()
	add_child(_mundo)
	await _mundo.iniciar(Juego.mapa, Juego.casilla, Juego.direccion)

extends CanvasLayer
## Interfaz global: cuadro de diálogo, menús, pausa, equipo, mochila, tienda, opciones y fundidos.
## Casi todo es "await": por ejemplo  `await Interfaz.decir("Hola")`  o  `var i = await Interfaz.elegir(["Sí", "No"])`.

signal _siguiente
signal _nav_fin(indice: int)

var raiz := Control.new()
var _fondo_fundido := ColorRect.new()
var _caja := PanelContainer.new()
var _lbl_orador := Label.new()
var _lbl_texto := Label.new()
var _lbl_flecha := Label.new()
var _hud := PanelContainer.new()
var _lbl_mision := Label.new()
var _boton_pausa := Button.new()
var _aviso := Label.new()

var _escribiendo := false
var _esperando := false
var _visibles := 0.0
var _navs: Array = []      # pila de listas navegables activas
var hud_visible := false : set = _set_hud

func _ready() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(raiz)
	raiz.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	raiz.mouse_filter = Control.MOUSE_FILTER_IGNORE

	_hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud.add_child(_lbl_mision)
	_lbl_mision.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lbl_mision.custom_minimum_size.x = 300
	raiz.add_child(_hud)
	_hud.position = Vector2(12, 12)
	_hud.hide()

	_boton_pausa.text = "Menú (Esc)"
	_boton_pausa.theme_type_variation = "BotonCaja"
	_boton_pausa.focus_mode = Control.FOCUS_NONE
	_boton_pausa.pressed.connect(func(): if Juego.libre(): abrir_pausa())
	raiz.add_child(_boton_pausa)
	_boton_pausa.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 12)
	_boton_pausa.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_boton_pausa.hide()

	var v := VBoxContainer.new()
	v.add_child(_lbl_orador)
	_lbl_texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lbl_texto.custom_minimum_size = Vector2(860, 64)
	v.add_child(_lbl_texto)
	_lbl_flecha.text = "▼"
	_lbl_flecha.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	v.add_child(_lbl_flecha)
	_caja.add_child(v)
	raiz.add_child(_caja)
	_caja.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE, Control.PRESET_MODE_MINSIZE, 24)
	_caja.offset_bottom = -14
	_caja.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_caja.hide()

	_aviso.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	raiz.add_child(_aviso)
	_aviso.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE, Control.PRESET_MODE_MINSIZE)
	_aviso.offset_top = 70
	_aviso.add_theme_color_override("font_color", Color.WHITE)
	_aviso.add_theme_color_override("font_outline_color", Color("1d2a44"))
	_aviso.add_theme_constant_override("outline_size", 8)
	_aviso.add_theme_font_size_override("font_size", 28)
	_aviso.hide()

	_fondo_fundido.color = Color.BLACK
	_fondo_fundido.modulate.a = 0.0
	_fondo_fundido.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_fondo_fundido)
	_fondo_fundido.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	Accesibilidad.cambio.connect(_aplicar_tema)
	Juego.mision_cambiada.connect(func(t): _lbl_mision.text = "▶ " + t; _hud.visible = hud_visible and t != "")
	_aplicar_tema()

func _aplicar_tema() -> void:
	raiz.theme = Accesibilidad.crear_tema()
	_lbl_orador.add_theme_color_override("font_color", Accesibilidad.color_titulo())
	_lbl_mision.text = "▶ " + Juego.mision if Juego.mision != "" else ""

func _set_hud(v: bool) -> void:
	hud_visible = v
	_boton_pausa.visible = v
	_hud.visible = v and Juego.mision != ""
	_lbl_mision.text = "▶ " + Juego.mision

# ====================== Diálogo ======================
func decir(texto: String, orador: String = "") -> void:
	Juego.bloquear()
	_caja.show()
	_lbl_orador.text = orador
	_lbl_orador.visible = orador != ""
	_lbl_texto.text = texto
	_lbl_flecha.hide()
	_visibles = 0.0
	_lbl_texto.visible_characters = 0
	_escribiendo = Accesibilidad.letras_por_segundo > 0.0
	if not _escribiendo: _lbl_texto.visible_characters = -1
	_esperando = true
	await _siguiente
	_esperando = false
	Juego.desbloquear()

func cerrar_dialogo() -> void:
	_caja.hide()
	_esperando = false

func _process(delta: float) -> void:
	if _escribiendo:
		_visibles += delta * Accesibilidad.letras_por_segundo
		_lbl_texto.visible_characters = int(_visibles)
		if int(_visibles) >= _lbl_texto.text.length():
			_terminar_escritura()

func _terminar_escritura() -> void:
	_escribiendo = false
	_lbl_texto.visible_characters = -1
	_lbl_flecha.show()

func _input(e: InputEvent) -> void:
	var pulsado: bool = e.is_action_pressed("aceptar") or (e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT) \
		or (e is InputEventScreenTouch and e.pressed)
	if _esperando and _navs.is_empty():
		if pulsado and not (e is InputEventKey and e.echo):
			get_viewport().set_input_as_handled()
			if _escribiendo: _terminar_escritura()
			else: _siguiente.emit()
		return
	if _navs.is_empty(): return
	var nav: Dictionary = _navs.back()
	var n: int = nav["botones"].size()
	if n == 0:
		if nav.get("texto", false): return
		if e.is_action_pressed("cancelar") or e.is_action_pressed("menu"): _fin_nav(-1)
		return
	var dentro_raton := e is InputEventMouseButton
	var cols: int = int(nav.get("columnas", 1))
	if e.is_action_pressed("arriba"):
		_mover_nav(-cols if cols > 1 else -1); get_viewport().set_input_as_handled()
	elif e.is_action_pressed("abajo"):
		_mover_nav(cols if cols > 1 else 1); get_viewport().set_input_as_handled()
	elif cols > 1 and e.is_action_pressed("izquierda"):
		_mover_nav(-1); get_viewport().set_input_as_handled()
	elif cols > 1 and e.is_action_pressed("derecha"):
		_mover_nav(1); get_viewport().set_input_as_handled()
	elif e.is_action_pressed("aceptar"):
		if not (e is InputEventKey and e.echo):
			get_viewport().set_input_as_handled()
			var b: Button = nav["botones"][nav["idx"]]
			if not b.disabled: _fin_nav(nav["idx"])
			else: Audio.sfx("cancelar")
	elif nav["cancelable"] and (e.is_action_pressed("cancelar") or e.is_action_pressed("menu")):
		get_viewport().set_input_as_handled()
		_fin_nav(-1)
	elif dentro_raton:
		pass

func _mover_nav(d: int) -> void:
	var nav: Dictionary = _navs.back()
	var n: int = nav["botones"].size()
	var idx: int = nav["idx"]
	if int(nav.get("columnas", 1)) > 1:       # cuadrícula: no da la vuelta, se queda en el borde
		var nuevo: int = idx + d
		if nuevo >= 0 and nuevo < n and (absi(d) > 1 or nuevo / int(nav["columnas"]) == idx / int(nav["columnas"])): _poner_idx(nuevo)
		return
	for i in n:
		idx = (idx + d + n) % n
		if not nav["botones"][idx].disabled or nav.get("incluir_desactivados", true): break
	_poner_idx(idx)
	Audio.sfx("mover")

func _poner_idx(idx: int) -> void:
	var nav: Dictionary = _navs.back()
	nav["idx"] = idx
	var b: Button = nav["botones"][idx]
	b.grab_focus()
	if nav["cambio"].is_valid(): nav["cambio"].call(idx)

func _fin_nav(idx: int) -> void:
	if idx >= 0: Audio.sfx("aceptar")
	elif idx == -1: Audio.sfx("cancelar")
	_nav_fin.emit(idx)

## Activa la navegación por teclado/ratón sobre una lista de botones y espera la elección.
func _lista(botones: Array, cancelable: bool, inicio: int = 0, al_cambiar: Callable = Callable(), columnas: int = 1) -> int:
	var nav := {"botones": botones, "idx": clampi(inicio, 0, maxi(botones.size() - 1, 0)), "cancelable": cancelable, "cambio": al_cambiar, "columnas": columnas}
	_navs.append(nav)
	for i in botones.size():
		var b: Button = botones[i]
		b.focus_mode = Control.FOCUS_ALL
		b.pressed.connect(func(): if _navs.size() > 0 and _navs.back() == nav and not b.disabled: _fin_nav(i))
		b.mouse_entered.connect(func(): if _navs.size() > 0 and _navs.back() == nav: _poner_idx(i))
	if botones.size() > 0: _poner_idx(nav["idx"])
	var r: int = await _nav_fin
	_navs.erase(nav)
	return r

func _boton(texto: String, desactivado: bool = false) -> Button:
	var b := Button.new()
	b.text = texto
	b.disabled = desactivado
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	return b

func _panel(posicion: String = "centro") -> PanelContainer:
	var p := PanelContainer.new()
	raiz.add_child(p)
	match posicion:
		"derecha_abajo":
			p.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, 24)
			p.offset_top = -150; p.offset_bottom = -150
			p.grow_horizontal = Control.GROW_DIRECTION_BEGIN; p.grow_vertical = Control.GROW_DIRECTION_BEGIN
		"combate":
			p.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, 14)
			p.grow_horizontal = Control.GROW_DIRECTION_BEGIN; p.grow_vertical = Control.GROW_DIRECTION_BEGIN
		"izquierda":
			p.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT, Control.PRESET_MODE_MINSIZE, 24)
			p.offset_top = 50; p.offset_bottom = 50
		_:
			p.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)
			p.grow_horizontal = Control.GROW_DIRECTION_BOTH; p.grow_vertical = Control.GROW_DIRECTION_BOTH
	return p

## Lista de opciones junto al cuadro de diálogo. Devuelve el índice elegido.
func elegir(opciones: Array, pregunta: String = "") -> int:
	Juego.bloquear()
	if pregunta != "": await decir_sin_esperar(pregunta)
	var p := _panel("derecha_abajo")
	var v := VBoxContainer.new()
	p.add_child(v)
	var bs: Array = []
	for o in opciones:
		var b := _boton(String(o)); v.add_child(b); bs.append(b)
	var i: int = await _lista(bs, false)
	p.queue_free()
	Juego.desbloquear()
	return i

func decir_sin_esperar(texto: String, orador: String = "") -> void:
	_caja.show()
	_lbl_orador.text = orador
	_lbl_orador.visible = orador != ""
	_lbl_texto.text = texto
	_lbl_texto.visible_characters = -1
	_lbl_flecha.hide()
	await get_tree().process_frame

## Menú de una sola columna en pantalla. Devuelve índice o -1 si se cancela.
func menu(titulo: String, items: Array, cancelable: bool = true, posicion: String = "izquierda", inicio: int = 0, columnas: int = 1, al_cambiar: Callable = Callable()) -> int:
	Juego.bloquear()
	var p := _panel(posicion)
	var v := VBoxContainer.new()
	p.add_child(v)
	if titulo != "":
		var t := Label.new(); t.text = titulo; t.add_theme_color_override("font_color", Accesibilidad.color_titulo()); v.add_child(t)
	var cont: Container = v
	if columnas > 1:
		var g := GridContainer.new(); g.columns = columnas
		g.add_theme_constant_override("h_separation", 8); g.add_theme_constant_override("v_separation", 6)
		v.add_child(g); cont = g
	var bs: Array = []
	for o in items:
		var b := _boton(String(o)); cont.add_child(b); bs.append(b)
		if columnas > 1: b.custom_minimum_size = Vector2(190, 0)
	var i: int = await _lista(bs, cancelable, inicio, al_cambiar, columnas)
	p.queue_free()
	Juego.desbloquear()
	return i

## En combate la caja de texto deja sitio a la derecha para el menú de acciones.
func modo_combate(activo: bool) -> void:
	_caja.offset_right = -(448.0 if activo else 24.0)
	_lbl_texto.custom_minimum_size = Vector2(380 if activo else 860, 64)

func aviso(texto: String, duracion: float = 2.0) -> void:
	_aviso.text = texto
	_aviso.show()
	await get_tree().create_timer(duracion).timeout
	_aviso.hide()

# ====================== Fundidos ======================
func fundido(alfa: float, duracion: float = 0.3) -> void:
	if Accesibilidad.reducir_movimiento: duracion = 0.05
	var tw := create_tween()
	tw.tween_property(_fondo_fundido, "modulate:a", alfa, duracion)
	await tw.finished

# ====================== Pausa ======================
func abrir_pausa() -> void:
	if not Juego.libre(): return
	Audio.sfx("aceptar")
	var inicio := 0
	while true:
		var i := await menu("Menú", ["Pokémon", "Mochila", "Misión", "Guardar partida", "Opciones y accesibilidad", "Continuar"], true, "izquierda", inicio)
		inicio = maxi(i, 0)
		match i:
			0: await pantalla_equipo("ver")
			1: await mochila("mundo")
			2: await _ver_mision()
			3: await _guardar()
			4: await opciones()
			_: return

func _ver_mision() -> void:
	await decir("Misión actual: " + (Juego.mision if Juego.mision != "" else "Ninguna por ahora."))
	cerrar_dialogo()

func _guardar() -> void:
	var ok := Guardado.guardar()
	await decir("Partida guardada. (%s · %d Pokémon · %s)" % [Juego.tiempo_texto(), Juego.equipo.size(), Juego.nombre_jugador] if ok else "No se pudo guardar la partida.")
	cerrar_dialogo()

# ====================== Equipo ======================
## modo "ver": muestra el equipo con resumen y cambio de orden. modo "elegir": devuelve el índice elegido (-1 = cancelar).
func pantalla_equipo(modo: String = "ver", titulo: String = "Tu equipo", bloqueados: Array = []) -> int:
	Juego.bloquear()
	var resultado := -1
	var inicio := 0
	while true:
		var p := _panel("centro")
		p.custom_minimum_size = Vector2(620, 0)
		var v := VBoxContainer.new(); p.add_child(v)
		var t := Label.new(); t.text = titulo; t.add_theme_color_override("font_color", Accesibilidad.color_titulo()); v.add_child(t)
		var bs: Array = []
		for i in Juego.equipo.size():
			var c: Criatura = Juego.equipo[i]
			var fila := HBoxContainer.new(); v.add_child(fila)
			var b := _boton("%s   Nv.%d   PS %d/%d%s" % [c.nombre(), c.nivel, c.hp, c.hp_max(), "  (debilitado)" if c.debilitado() else ""], i in bloqueados)
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			fila.add_child(b); bs.append(b)
			var barra := _barra_hp(c.fraccion_hp()); barra.custom_minimum_size = Vector2(120, 14); barra.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			fila.add_child(barra)
		var i: int = await _lista(bs, true, inicio)
		p.queue_free()
		if i < 0: break
		inicio = i
		if modo == "elegir":
			resultado = i; break
		var op := await menu(Juego.equipo[i].nombre(), ["Resumen", "Mover al inicio", "Volver"], true, "izquierda")
		if op == 0: await resumen(Juego.equipo[i])
		elif op == 1 and i > 0:
			Juego.cambiar_orden(0, i); inicio = 0
	Juego.desbloquear()
	return resultado

func _barra_hp(f: float) -> ProgressBar:
	var b := ProgressBar.new()
	b.min_value = 0; b.max_value = 1; b.value = f; b.show_percentage = false
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color("2ecc71") if f > 0.5 else (Accesibilidad.color_titulo() if f > 0.2 else Color("c0392b"))
	b.add_theme_stylebox_override("fill", fill)
	var bg := StyleBoxFlat.new(); bg.bg_color = Color(0, 0, 0, 0.6)
	b.add_theme_stylebox_override("background", bg)
	return b

func resumen(c: Criatura) -> void:
	var p := _panel("centro")
	p.custom_minimum_size = Vector2(700, 0)
	var h := HBoxContainer.new(); p.add_child(h)
	var img := TextureRect.new()
	var fr := Datos.fotogramas_pokemon(c.especie, "frente")
	if fr.size() > 0: img.texture = fr[0]
	img.custom_minimum_size = Vector2(160, 160)
	img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	h.add_child(img)
	var v := VBoxContainer.new(); h.add_child(v)
	var tipos: Array = c.tipos().map(func(t): return Datos.nombre_tipo(t))
	var l := Label.new()
	l.text = "%s   Nv.%d   [%s]\nPS %d/%d    Exp %d (siguiente nivel: %d)\nAtaque %d   Defensa %d   Atq.Esp %d   Def.Esp %d   Velocidad %d\n" % [
		c.nombre(), c.nivel, " / ".join(tipos), c.hp, c.hp_max(), c.experiencia, c.exp_siguiente(),
		c.stats["atq"], c.stats["def"], c.stats["atqe"], c.stats["defe"], c.stats["vel"]]
	v.add_child(l)
	for m in c.movs:
		var d := Datos.movimiento(m["id"])
		var lm := Label.new()
		lm.text = "• %s  (%s)  PP %d/%d" % [d.get("nombre", m["id"]), Datos.nombre_tipo(d.get("tipo", "normal")), m["pp"], m["pp_max"]]
		v.add_child(lm)
	var cerrar := _boton("Volver"); v.add_child(cerrar)
	await _lista([cerrar], true)
	p.queue_free()

# ====================== Mochila ======================
## contexto "mundo": se pueden usar pociones sobre el equipo. contexto "combate": devuelve el id elegido ("" = nada).
func mochila(contexto: String = "mundo") -> String:
	Juego.bloquear()
	var elegido := ""
	var inicio := 0
	while true:
		var ids: Array = Juego.mochila.keys()
		ids.sort()
		var p := _panel("centro")
		p.custom_minimum_size = Vector2(640, 0)
		var h := HBoxContainer.new(); p.add_child(h)
		var izq := VBoxContainer.new(); izq.custom_minimum_size.x = 300; h.add_child(izq)
		var der := VBoxContainer.new(); der.custom_minimum_size.x = 280; h.add_child(der)
		var t := Label.new(); t.text = "Mochila   ($%d)" % Juego.dinero; t.add_theme_color_override("font_color", Accesibilidad.color_titulo()); izq.add_child(t)
		var icono := TextureRect.new(); icono.custom_minimum_size = Vector2(64, 64); icono.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED; icono.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		der.add_child(icono)
		var desc := Label.new(); desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; der.add_child(desc)
		var bs: Array = []
		for id in ids:
			var b := _boton("%s  x%d" % [Datos.objeto(id).get("nombre", id), Juego.mochila[id]]); izq.add_child(b); bs.append(b)
		var cierre := _boton("Cerrar"); izq.add_child(cierre); bs.append(cierre)
		var al_cambiar := func(i: int):
			if i < ids.size():
				var d := Datos.objeto(ids[i])
				desc.text = String(d.get("descripcion", ""))
				icono.texture = Datos.textura("res://assets/objetos/%s.png" % ids[i])
			else:
				desc.text = ""; icono.texture = null
		var i: int = await _lista(bs, true, inicio, al_cambiar)
		p.queue_free()
		if i < 0 or i >= ids.size(): break
		inicio = i
		var id: String = ids[i]
		var d := Datos.objeto(id)
		if contexto == "combate":
			if d.get("tipo", "") in ["curacion", "captura"]:
				elegido = id; break
			await decir("Eso no se puede usar en combate."); cerrar_dialogo()
		else:
			if d.get("tipo", "") == "curacion": await _usar_pocion(id)
			else:
				await decir("No se puede usar ahora."); cerrar_dialogo()
	Juego.desbloquear()
	return elegido

func _usar_pocion(id: String) -> void:
	var d := Datos.objeto(id)
	var i := await pantalla_equipo("elegir", "¿A quién se la das?")
	if i < 0: return
	var c: Criatura = Juego.equipo[i]
	if c.debilitado() or c.hp >= c.hp_max():
		await decir("No tendría ningún efecto."); cerrar_dialogo(); return
	Juego.quitar_objeto(id)
	var r := c.curar(int(d.get("cura", 20)))
	Audio.sfx("curar")
	await decir("%s recuperó %d PS." % [c.nombre(), r]); cerrar_dialogo()

# ====================== Tienda ======================
func tienda(ids: Array) -> void:
	Juego.bloquear()
	var inicio := 0
	while true:
		var p := _panel("centro")
		p.custom_minimum_size = Vector2(560, 0)
		var v := VBoxContainer.new(); p.add_child(v)
		var t := Label.new(); t.text = "Tienda    Tienes $%d" % Juego.dinero; t.add_theme_color_override("font_color", Accesibilidad.color_titulo()); v.add_child(t)
		var bs: Array = []
		for id in ids:
			var d := Datos.objeto(id)
			var b := _boton("%s  —  $%d   (tienes %d)" % [d.get("nombre", id), d.get("precio", 0), Juego.cantidad(id)]); v.add_child(b); bs.append(b)
		var cierre := _boton("Salir"); v.add_child(cierre); bs.append(cierre)
		var desc := Label.new(); desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; v.add_child(desc)
		var i: int = await _lista(bs, true, inicio, func(k: int): desc.text = String(Datos.objeto(ids[k]).get("descripcion", "")) if k < ids.size() else "")
		p.queue_free()
		if i < 0 or i >= ids.size(): break
		inicio = i
		var id: String = ids[i]
		var precio: int = int(Datos.objeto(id).get("precio", 0))
		var q := await menu("¿Cuántos?", ["1", "5", "Cancelar"], true, "izquierda")
		var n := 1 if q == 0 else (5 if q == 1 else 0)
		if n == 0: continue
		if Juego.dinero < precio * n:
			await decir("No te alcanza el dinero."); cerrar_dialogo()
		else:
			Juego.dinero -= precio * n
			Juego.dar_objeto(id, n)
			Audio.sfx("objeto")
	Juego.desbloquear()

# ====================== Opciones y accesibilidad ======================
func opciones() -> void:
	Juego.bloquear()
	var inicio := 0
	var letras := [["100 %", 1.0], ["125 %", 1.25], ["150 %", 1.5]]
	var velocidad := [["Lento", 20.0], ["Normal", 40.0], ["Rápido", 80.0], ["Al instante", 0.0]]
	var vol := [["0 %", 0.0], ["25 %", 0.25], ["50 %", 0.5], ["75 %", 0.75], ["100 %", 1.0]]
	while true:
		var p := _panel("centro")
		p.custom_minimum_size = Vector2(520, 0)
		var v := VBoxContainer.new(); p.add_child(v)
		var t := Label.new(); t.text = "Opciones y accesibilidad"; t.add_theme_color_override("font_color", Accesibilidad.color_titulo()); v.add_child(t)
		var bs: Array = []
		var textos := [
			"Tamaño de letra: " + _etiqueta(letras, Accesibilidad.escala),
			"Velocidad del texto: " + _etiqueta(velocidad, Accesibilidad.letras_por_segundo),
			"Alto contraste: " + ("Sí" if Accesibilidad.alto_contraste else "No"),
			"Reducir movimiento: " + ("Sí" if Accesibilidad.reducir_movimiento else "No"),
			"Música: " + _etiqueta(vol, Accesibilidad.volumen_musica),
			"Efectos: " + _etiqueta(vol, Accesibilidad.volumen_efectos),
			"Volver"]
		for s in textos:
			var b := _boton(s); v.add_child(b); bs.append(b)
		var i: int = await _lista(bs, true, inicio)
		p.queue_free()
		if i < 0 or i == 6: break
		inicio = i
		match i:
			0: Accesibilidad.ajustar("escala", _siguiente_valor(letras, Accesibilidad.escala))
			1: Accesibilidad.ajustar("letras_por_segundo", _siguiente_valor(velocidad, Accesibilidad.letras_por_segundo))
			2: Accesibilidad.ajustar("alto_contraste", not Accesibilidad.alto_contraste)
			3: Accesibilidad.ajustar("reducir_movimiento", not Accesibilidad.reducir_movimiento)
			4: Accesibilidad.ajustar("volumen_musica", _siguiente_valor(vol, Accesibilidad.volumen_musica))
			5: Accesibilidad.ajustar("volumen_efectos", _siguiente_valor(vol, Accesibilidad.volumen_efectos))
	Juego.desbloquear()

func _etiqueta(lista: Array, valor: float) -> String:
	for par in lista:
		if is_equal_approx(float(par[1]), valor): return par[0]
	return str(valor)

func _siguiente_valor(lista: Array, valor: float) -> float:
	for k in lista.size():
		if is_equal_approx(float(lista[k][1]), valor): return float(lista[(k + 1) % lista.size()][1])
	return float(lista[0][1])

# ====================== Entrada de texto ======================
func pedir_texto(titulo: String, defecto: String = "", maximo: int = 12) -> String:
	Juego.bloquear()
	var p := _panel("centro")
	p.custom_minimum_size = Vector2(420, 0)
	var v := VBoxContainer.new(); p.add_child(v)
	var t := Label.new(); t.text = titulo; v.add_child(t)
	var le := LineEdit.new(); le.text = defecto; le.max_length = maximo; le.custom_minimum_size.y = 44; v.add_child(le)
	var ok := Button.new(); ok.text = "Aceptar"; ok.theme_type_variation = "BotonCaja"; v.add_child(ok)
	le.grab_focus(); le.select_all()
	var fin := func(_x = ""): _nav_fin.emit(0)
	le.text_submitted.connect(fin)
	ok.pressed.connect(fin)
	_navs.append({"botones": [], "idx": 0, "cancelable": false, "cambio": Callable(), "texto": true})
	await _nav_fin
	_navs.pop_back()
	var s := le.text.strip_edges()
	p.queue_free()
	Juego.desbloquear()
	return s if s != "" else defecto

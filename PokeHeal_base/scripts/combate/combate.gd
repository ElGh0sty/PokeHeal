class_name Combate
extends CanvasLayer
## Combate clásico por turnos (Luchar, Mochila, Pokémon, Huir). Salvajes y de entrenador.
## Se abre desde Mundo.iniciar_combate(cfg). cfg = {"salvaje": [especie, nivel]}  o  {"entrenador": id, "npc": id}
## Emite `terminado` con: "victoria", "derrota", "huida" o "captura".

signal terminado(resultado: String)

const FORCEJEO := {"nombre": "Forcejeo", "tipo": "normal", "poder": 40, "precision": 100, "pp": 1}
const COL_TEXTO := Color("303030")

var cfg: Dictionary = {}
var es_entrenador := false
var datos_entrenador: Dictionary = {}
var rival_equipo: Array[Criatura] = []
var rival: Criatura
var activo: Criatura
var participantes: Array[Criatura] = []
var intentos_huida := 0
var resultado := ""
var _terminado := false
var _hud_antes := false

# nodos
var _raiz := Control.new()
var _spr_rival := TextureRect.new()
var _spr_jugador := TextureRect.new()
var _spr_ent_rival := TextureRect.new()
var _spr_ent_jugador := TextureRect.new()
var _clip_j := Control.new()        # recorta lo que sobresale por debajo de la base del jugador
var _p_rival: PanelCombate
var _p_jugador: PanelCombate
var _bolas_rival := IndicadorEquipo.new()
var _bolas_jugador := IndicadorEquipo.new()
var _fr_rival: Array = []
var _fr_jugador: Array = []
var _t_anim := 0.0
var _fondo: Dictionary = {}

# Colocación (ver datos/combate_fondos.json para cambiar fondo y bases)
const SUELO_Y := 398.0                       # el campo acaba aquí (arriba de la franja inferior); el jugador queda recortado en este borde
const BASE_J_POS := Vector2(20, SUELO_Y - 68) # base del jugador: su borde inferior toca el suelo
const BASE_J_ESC := Vector2(1.4, 1.9)
const BASE_R_POS := Vector2(575, 105)
const BASE_R_ESC := 2.2
const ESC_JUGADOR := 2.7
const ESC_RIVAL := 2.2

# ------------------------------------------------------------------ Construcción visual
func _ready() -> void:
	add_child(_raiz)
	_raiz.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var cfg_f: Dictionary = Datos.combate_fondos.get("fondos", {})
	var id_f := String(cfg.get("fondo", Datos.combate_fondos.get("por_defecto", "pasto")))
	_fondo = cfg_f.get(id_f, cfg_f.get("pasto", {}))
	var fondo := TextureRect.new()
	fondo.texture = load(String(_fondo.get("imagen", "res://assets/combate/fondo_pasto.png")))
	fondo.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_raiz.add_child(fondo); fondo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fondo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; fondo.stretch_mode = TextureRect.STRETCH_SCALE
	var base_r := TextureRect.new()
	base_r.texture = load("res://assets/bases/%s.png" % _fondo.get("base_rival", "rival_00"))
	var tr: Vector2 = base_r.texture.get_size()
	base_r.position = BASE_R_POS; base_r.size = tr * BASE_R_ESC
	base_r.stretch_mode = TextureRect.STRETCH_SCALE; base_r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_raiz.add_child(base_r)
	var base_j := TextureRect.new()
	base_j.texture = load("res://assets/bases/%s.png" % _fondo.get("base_jugador", "jugador_00"))
	base_j.position = BASE_J_POS; base_j.size = Vector2(base_j.texture.get_size().x * BASE_J_ESC.x, 68)
	base_j.stretch_mode = TextureRect.STRETCH_SCALE; base_j.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_raiz.add_child(base_j)
	# el sprite del jugador vive en un contenedor que recorta en el suelo: los sprites de espalda
	# vienen cortados por abajo a propósito y así quedan "sentados" detrás del borde de la base.
	_clip_j.position = Vector2.ZERO; _clip_j.size = Vector2(960, SUELO_Y)
	_clip_j.clip_contents = true
	_raiz.add_child(_clip_j)
	for r in [fondo, base_r, base_j, _spr_rival, _spr_jugador, _spr_ent_rival, _spr_ent_jugador]:
		r.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_sprite_listo(_spr_rival, Vector2.ZERO, ESC_RIVAL, _raiz)
	_sprite_listo(_spr_ent_rival, Vector2.ZERO, ESC_RIVAL, _raiz)
	_sprite_listo(_spr_jugador, Vector2.ZERO, ESC_JUGADOR, _clip_j)
	_sprite_listo(_spr_ent_jugador, Vector2.ZERO, ESC_JUGADOR, _clip_j)
	_colocar(_spr_rival, true, 0)
	_colocar(_spr_ent_rival, true, 78)
	_colocar(_spr_jugador, false, 80, true)
	_colocar(_spr_ent_jugador, false, 80, true)
	_p_rival = PanelCombate.new(false)
	_p_jugador = PanelCombate.new(true)
	# franja inferior: tapa el corte de los sprites de espalda y sirve de suelo al cuadro de texto
	var franja := ColorRect.new(); franja.color = Color("1c2744")
	franja.position = Vector2(0, SUELO_Y); franja.size = Vector2(960, 540 - SUELO_Y)
	_raiz.add_child(franja)
	var filo := ColorRect.new(); filo.color = Color("3b4a6b"); filo.position = Vector2(0, SUELO_Y); filo.size = Vector2(960, 4)
	_raiz.add_child(filo)
	_raiz.add_child(_p_rival); _raiz.add_child(_p_jugador)
	_p_rival.pegar_a_pantalla(24)
	_p_jugador.pegar_a_pantalla(SUELO_Y - 150.0 + 3.0)
	_bolas_rival.position = Vector2(30, 24 + 122)
	_bolas_jugador.alineado_derecha = true
	_bolas_jugador.size = Vector2(220, 24)
	_bolas_jugador.position = Vector2(960 - 220 - 24, SUELO_Y - 150.0 - 20.0)
	_raiz.add_child(_bolas_rival); _raiz.add_child(_bolas_jugador)
	_p_rival.hide(); _p_jugador.hide(); _bolas_rival.hide(); _bolas_jugador.hide()

func _sprite_listo(t: TextureRect, pos: Vector2, esc: float, padre: Control) -> void:
	t.position = pos
	t.size = Vector2(80, 80) * esc
	t.stretch_mode = TextureRect.STRETCH_SCALE
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.pivot_offset = t.size * Vector2(0.5, 1.0)
	t.hide()
	padre.add_child(t)

## Apoya el sprite sobre su base. `pies` = fila (0-80) del último píxel opaco; los de espalda cortados
## (pies = 80) se hunden un poco para que el corte quede tapado por el recorte del suelo.
func _colocar(t: TextureRect, rival: bool, pies: int, cortado: bool = false) -> void:
	var esc := ESC_RIVAL if rival else ESC_JUGADOR
	if rival:
		var base_c := BASE_R_POS + Vector2(66, 34) * BASE_R_ESC      # centro de la elipse de la base
		t.position = Vector2(base_c.x - 40 * esc, base_c.y + 4 - pies * esc)
	else:
		var x := BASE_J_POS.x + BASE_J_ESC.x * 130 - 40 * esc
		var pie := SUELO_Y + 6.0 if cortado else SUELO_Y - 16.0
		t.position = Vector2(x, pie - pies * esc)

func _poner_sprite(t: TextureRect, especie: String, lado: String, rival: bool) -> void:
	var m: Dictionary = Datos.medidas_sprite(especie, lado)
	_colocar(t, rival, int(m.get("pies", 80)), bool(m.get("cortado", false)))

func _refrescar_panel(c: Criatura, jugador: bool) -> void:
	(_p_jugador if jugador else _p_rival).refrescar(c)

func _actualizar_bolas() -> void:
	if not es_entrenador: return
	var er: Array = []
	for q in rival_equipo: er.append(2 if q.debilitado() else 1)
	var ej: Array = []
	for q in Juego.equipo: ej.append(2 if q.debilitado() else 1)
	_bolas_rival.poner(er); _bolas_jugador.poner(ej)

## Anima la barra de PS desde el valor anterior hasta el actual.
func _animar_hp(c: Criatura, jugador: bool, antes: int) -> void:
	var dur := 0.05 if Accesibilidad.reducir_movimiento else 0.55
	var tw := create_tween()
	tw.tween_method(func(v: float):
		(_p_jugador if jugador else _p_rival).poner_hp(v, c), float(antes), float(c.hp), dur)
	await tw.finished

func _animar_exp(c: Criatura, desde_frac: float, hasta_frac: float) -> void:
	var dur := 0.05 if Accesibilidad.reducir_movimiento else 0.7
	var tw := create_tween()
	tw.tween_method(func(v: float): _p_jugador.poner_exp(v), desde_frac, hasta_frac, dur)
	await tw.finished

func _process(delta: float) -> void:
	_t_anim += delta
	var k := int(_t_anim * 2.0) % 2 if not Accesibilidad.reducir_movimiento else 0
	if _fr_rival.size() == 2: _spr_rival.texture = _fr_rival[k]
	if _fr_jugador.size() == 2: _spr_jugador.texture = _fr_jugador[k]

# ------------------------------------------------------------------ Mensajes
func _msg(t: String, pausa: float = 1.0) -> void:
	await Interfaz.decir_sin_esperar(t)
	var p := pausa * (0.5 if Accesibilidad.letras_por_segundo <= 0.0 else 1.0) * (1.0 + Accesibilidad.letras_por_segundo * 0.0)
	await get_tree().create_timer(p).timeout

func _msg_esperar(t: String) -> void:
	await Interfaz.decir(t)

func _sacudir(n: Control) -> void:
	if Accesibilidad.reducir_movimiento:
		return
	var x0 := n.position.x
	var tw := create_tween()
	for d in [10, -10, 7, -7, 0]:
		tw.tween_property(n, "position:x", x0 + d, 0.04)
	await tw.finished

func _parpadear(n: Control) -> void:
	if Accesibilidad.reducir_movimiento: return
	var tw := create_tween()
	for i in 3:
		tw.tween_property(n, "modulate:a", 0.2, 0.06)
		tw.tween_property(n, "modulate:a", 1.0, 0.06)
	await tw.finished

func _desaparecer(n: Control) -> void:
	var tw := create_tween()
	tw.tween_property(n, "position:y", n.position.y + 60, 0.35)
	tw.parallel().tween_property(n, "modulate:a", 0.0, 0.35)
	await tw.finished
	n.hide()
	n.position.y -= 60
	n.modulate.a = 1.0

func _aparecer(n: Control) -> void:
	n.modulate.a = 0.0
	n.scale = Vector2(0.3, 0.3)
	n.show()
	var tw := create_tween()
	tw.tween_property(n, "modulate:a", 1.0, 0.25)
	tw.parallel().tween_property(n, "scale", Vector2.ONE, 0.25)
	await tw.finished

# ------------------------------------------------------------------ Flujo principal
func iniciar(c: Dictionary) -> void:
	cfg = c
	_correr.call_deferred()

func _correr() -> void:
	Juego.combate_activo = true
	_hud_antes = Interfaz.hud_visible
	Interfaz.hud_visible = false
	Interfaz.modo_combate(true)
	Juego.bloquear()
	for q in Juego.equipo: q.reiniciar_etapas()
	if cfg.has("entrenador"):
		es_entrenador = true
		datos_entrenador = Datos.entrenadores.get(String(cfg["entrenador"]), {})
		for e in datos_entrenador.get("equipo", []):
			rival_equipo.append(Criatura.crear(String(e["especie"]), int(e["nivel"])))
	else:
		var s: Array = cfg["salvaje"]
		rival_equipo.append(Criatura.crear(String(s[0]), int(s[1])))
	Audio.musica("")
	# presentación
	_spr_jugador.hide()
	var ent_ruta := "res://assets/entrenadores/%s_espalda.png" % Juego.sprite_jugador
	var tex_j := AtlasTexture.new(); tex_j.atlas = load(ent_ruta); tex_j.region = Rect2(0, 0, 80, 80)
	_spr_ent_jugador.texture = tex_j
	_spr_ent_jugador.show()
	if es_entrenador:
		_spr_ent_rival.texture = Datos.textura("res://assets/entrenadores/%s.png" % datos_entrenador.get("sprite", "frente_005"))
		_spr_ent_rival.show()
		await _msg("¡%s te desafía a un combate!" % datos_entrenador.get("nombre", "El entrenador"), 1.4)
		await _msg("%s sacó a %s." % [datos_entrenador.get("nombre", "El entrenador"), rival_equipo[0].nombre()], 0.9)
		_spr_ent_rival.hide()
	else:
		await _msg("¡Un %s salvaje apareció!" % rival_equipo[0].nombre(), 1.2)
	_sacar_rival(rival_equipo[0])
	await _aparecer(_spr_rival)
	_p_rival.show(); _bolas_rival.visible = es_entrenador
	_cambiar_activo(Juego.equipo[Juego.primer_vivo()], false)
	await _msg("¡Adelante, %s!" % activo.nombre(), 0.8)
	_spr_ent_jugador.hide()
	await _aparecer(_spr_jugador)
	_p_jugador.show(); _bolas_jugador.visible = es_entrenador
	# bucle de turnos
	while not _terminado:
		await _turno()
	# cierre
	Juego.combate_activo = false
	Juego.desbloquear()
	Interfaz.cerrar_dialogo()
	await _evoluciones()
	Interfaz.hud_visible = _hud_antes
	Interfaz.modo_combate(false)
	terminado.emit(resultado)

func _sacar_rival(c: Criatura) -> void:
	rival = c
	_fr_rival = Datos.fotogramas_pokemon(c.especie, "frente")
	_spr_rival.texture = _fr_rival[0]
	_poner_sprite(_spr_rival, c.especie, "frente", true)
	_refrescar_panel(c, false)
	_actualizar_bolas()

func _cambiar_activo(c: Criatura, con_msg: bool = true) -> void:
	activo = c
	c.reiniciar_etapas()
	if not participantes.has(c): participantes.append(c)
	_fr_jugador = Datos.fotogramas_pokemon(c.especie, "espalda")
	_spr_jugador.texture = _fr_jugador[0]
	_poner_sprite(_spr_jugador, c.especie, "espalda", false)
	_refrescar_panel(c, true)
	_actualizar_bolas()

# ------------------------------------------------------------------ Turno
func _turno() -> void:
	Interfaz.cerrar_dialogo()
	var accion := await _elegir_accion()
	if _terminado: return
	# acciones que consumen turno sin mover primero
	var mov_jugador: Dictionary = {}
	if accion["tipo"] == "mov": mov_jugador = accion["mov"]
	elif accion["tipo"] == "cambiar":
		await _retirar_y_enviar(accion["indice"])
	elif accion["tipo"] == "objeto":
		await _usar_objeto(accion["id"])
		if _terminado: return
	elif accion["tipo"] == "huir":
		if await _intentar_huir(): return
	var mov_rival := _elegir_mov_rival()
	var orden: Array = []
	if accion["tipo"] == "mov":
		var pj := int(mov_jugador["datos"].get("prioridad", 0)); var pr := int(mov_rival["datos"].get("prioridad", 0))
		var vj := activo.stat_efectivo("vel"); var vr := rival.stat_efectivo("vel")
		var jugador_primero := pj > pr or (pj == pr and (vj > vr or (vj == vr and randf() < 0.5)))
		orden = ["j", "r"] if jugador_primero else ["r", "j"]
	else:
		orden = ["r"]
	for quien in orden:
		if _terminado: return
		if activo.debilitado() or rival.debilitado(): break
		if quien == "j": await _ejecutar_mov(activo, rival, mov_jugador, true)
		else: await _ejecutar_mov(rival, activo, mov_rival, false)
		if activo.debilitado() or rival.debilitado():
			await _comprobar_debilitados()
			break
	if _terminado: return
	await _comprobar_debilitados()

func _elegir_accion() -> Dictionary:
	while true:
		await Interfaz.decir_sin_esperar("¿Qué hará %s?" % activo.nombre())
		var i: int = await Interfaz.menu("", ["Luchar", "Mochila", "Pokémon", "Huir"], false, "combate", 0, 2)
		match i:
			0:
				var m := await _menu_movs()
				if m.size() > 0: return {"tipo": "mov", "mov": m}
			1:
				var id := await Interfaz.mochila("combate")
				if id != "": return {"tipo": "objeto", "id": id}
			2:
				var k := await _elegir_pokemon(false)
				if k >= 0: return {"tipo": "cambiar", "indice": k}
			3: return {"tipo": "huir"}
	return {}

func _menu_movs() -> Dictionary:
	var sin_pp := true
	var nombres: Array = []
	for m in activo.movs:
		if int(m["pp"]) > 0: sin_pp = false
		var d: Dictionary = Datos.movimiento(String(m["id"]))
		nombres.append(String(d.get("nombre", m["id"])))
	if sin_pp: return {"id": "", "datos": FORCEJEO, "indice": -1}
	var detalle := func(k: int) -> void:
		var dm: Dictionary = Datos.movimiento(String(activo.movs[k]["id"]))
		Interfaz.decir_sin_esperar("%s   PP %d/%d\n%s" % [Datos.nombre_tipo(String(dm.get("tipo", "normal"))), activo.movs[k]["pp"], activo.movs[k]["pp_max"], dm.get("descripcion", "")])
	var i: int = await Interfaz.menu("", nombres, true, "combate", 0, 2, detalle)
	if i < 0: return {}
	if int(activo.movs[i]["pp"]) <= 0:
		await _msg("¡No quedan PP para ese movimiento!", 0.9)
		return {}
	return {"id": String(activo.movs[i]["id"]), "datos": Datos.movimiento(String(activo.movs[i]["id"])), "indice": i}

func _elegir_mov_rival() -> Dictionary:
	var posibles: Array = []
	for m in rival.movs:
		if int(m["pp"]) > 0: posibles.append(m)
	if posibles.is_empty(): return {"id": "", "datos": FORCEJEO, "indice": -1}
	var m: Dictionary = posibles[randi() % posibles.size()]
	return {"id": String(m["id"]), "datos": Datos.movimiento(String(m["id"])), "indice": rival.movs.find(m)}

func _nombre_de(c: Criatura, es_jugador_: bool) -> String:
	return c.nombre() if es_jugador_ else ("%s enemigo" % c.nombre() if not es_entrenador else "%s rival" % c.nombre())

func _ejecutar_mov(a: Criatura, d: Criatura, mov: Dictionary, a_es_jugador: bool) -> void:
	var datos: Dictionary = mov["datos"]
	var idx := int(mov.get("indice", -1))
	if idx >= 0: a.movs[idx]["pp"] = int(a.movs[idx]["pp"]) - 1
	await _msg("¡%s usó %s!" % [_nombre_de(a, a_es_jugador), datos.get("nombre", "Forcejeo")], 0.7)
	if randi() % 100 >= int(datos.get("precision", 100)):
		await _msg("¡El ataque de %s falló!" % _nombre_de(a, a_es_jugador), 0.8)
		return
	var spr_def: Control = _spr_rival if a_es_jugador else _spr_jugador
	var spr_atq: Control = _spr_jugador if a_es_jugador else _spr_rival
	await Animador.reproducir(Animador.id_para(datos), spr_atq, spr_def, _raiz, 1 if a_es_jugador else -1)
	if int(datos.get("poder", 0)) > 0:
		var r := LogicaCombate.calcular_dano(a, d, datos)
		if float(r["efectividad"]) == 0.0:
			await _msg("No afecta a %s..." % _nombre_de(d, not a_es_jugador), 1.0)
			return
		var antes := d.hp
		d.recibir_dano(int(r["dano"]))
		Audio.sfx("golpe_fuerte" if r["efectividad"] > 1.0 else ("golpe_poco" if r["efectividad"] < 1.0 else "golpe"))
		await _sacudir(spr_def)
		await _parpadear(spr_def)
		await _animar_hp(d, not a_es_jugador, antes)
		if r["critico"]: await _msg("¡Un golpe crítico!", 0.8)
		if r["efectividad"] > 1.0: await _msg("¡Es muy eficaz!", 0.8)
		elif r["efectividad"] < 1.0: await _msg("No es muy eficaz...", 0.8)
		if datos.has("drena"):
			var cura := maxi(1, int(int(r["dano"]) * float(datos["drena"])))
			var antes_a := a.hp
			a.curar(cura)
			await _animar_hp(a, a_es_jugador, antes_a)
			await _msg("¡%s absorbió energía!" % _nombre_de(d, not a_es_jugador), 0.8)
	var ef: Dictionary = datos.get("efecto", {})
	if ef.has("estadistica"):
		var objetivo: Criatura = a if ef.get("objetivo", "rival") == "propio" else d
		var es_j := (objetivo == activo)
		var cambio := int(ef.get("cambio", 0))
		var antes_e := objetivo.etapa(String(ef["estadistica"]))
		var despues_e := objetivo.cambiar_etapa(String(ef["estadistica"]), cambio)
		var nom_stat: String = {"atq": "Ataque", "def": "Defensa", "atqe": "Ataque Esp.", "defe": "Def. Esp.", "vel": "Velocidad"}.get(String(ef["estadistica"]), "estadística")
		if despues_e == antes_e:
			await _msg("¡%s de %s no puede %s más!" % [nom_stat, _nombre_de(objetivo, es_j), "subir" if cambio > 0 else "bajar"], 0.9)
		else:
			await _msg("¡%s de %s %s!" % [nom_stat, _nombre_de(objetivo, es_j), "subió" if cambio > 0 else "bajó"], 0.9)
	elif datos.has("mensaje") and int(datos.get("poder", 0)) <= 0:
		await _msg(String(datos["mensaje"]), 0.8)

# ------------------------------------------------------------------ Debilitados, EXP, relevos
func _comprobar_debilitados() -> void:
	if rival.debilitado():
		await _rival_debilitado()
	elif activo.debilitado():
		await _jugador_debilitado()

func _rival_debilitado() -> void:
	Audio.sfx("derrota")
	await _desaparecer(_spr_rival)
	await _msg("¡%s fue derrotado!" % _nombre_de(rival, false), 1.0)
	var total := LogicaCombate.exp_ganada(rival, es_entrenador)
	var vivos: Array[Criatura] = []
	for q in participantes:
		if not q.debilitado(): vivos.append(q)
	var parte := maxi(1, total / maxi(vivos.size(), 1))
	for q in vivos:
		var antes_frac := _frac_exp(q)
		var nivel_antes := q.nivel
		await _msg("¡%s ganó %d puntos de experiencia!" % [q.nombre(), parte], 0.9)
		var subidas := q.ganar_exp(parte)
		if q == activo:
			if subidas.is_empty(): await _animar_exp(q, antes_frac, _frac_exp(q))
			else: await _animar_exp(q, antes_frac, 1.0)
		for s in subidas:
			Audio.sfx("subir_nivel")
			if q == activo:
				_refrescar_panel(q, true)
				_p_jugador.poner_exp(0.0)
			await _msg("¡%s subió al nivel %d!" % [q.nombre(), s["nivel"]], 1.2)
			for nuevo in s["nuevos"]:
				await _aprender(q, String(nuevo))
		if q == activo and not subidas.is_empty():
			_refrescar_panel(q, true)
	participantes.clear()
	if not activo.debilitado(): participantes.append(activo)
	# siguiente rival
	var siguiente: Criatura = null
	for c in rival_equipo:
		if not c.debilitado(): siguiente = c; break
	if siguiente == null:
		await _victoria()
		return
	await _msg("%s va a sacar a %s." % [datos_entrenador.get("nombre", "El rival"), siguiente.nombre()], 1.0)
	_sacar_rival(siguiente)
	await _aparecer(_spr_rival)
	if not participantes.has(activo): participantes.append(activo)

func _frac_exp(c: Criatura) -> float:
	var base := Criatura.exp_para_nivel(c.nivel)
	var sig := Criatura.exp_para_nivel(c.nivel + 1)
	return clampf(float(c.experiencia - base) / float(maxi(sig - base, 1)), 0.0, 1.0)

func _aprender(q: Criatura, id: String) -> void:
	var nombre_mov: String = Datos.movimiento(id).get("nombre", id)
	if q.aprender(id):
		await _msg("¡%s aprendió %s!" % [q.nombre(), nombre_mov], 1.2)
		return
	await _msg("%s quiere aprender %s, pero ya conoce cuatro movimientos." % [q.nombre(), nombre_mov], 1.4)
	var ops: Array = []
	for m in q.movs: ops.append(String(Datos.movimiento(String(m["id"])).get("nombre", m["id"])))
	ops.append("No aprender")
	var i: int = await Interfaz.menu("¿Qué movimiento olvida?", ops, false, "combate")
	Interfaz.cerrar_dialogo()
	if i >= 0 and i < 4:
		var olvidado: String = ops[i]
		q.olvidar_y_aprender(i, id)
		await _msg("%s olvidó %s y aprendió %s." % [q.nombre(), olvidado, nombre_mov], 1.4)
	else:
		await _msg("%s no aprendió %s." % [q.nombre(), nombre_mov], 1.0)

func _jugador_debilitado() -> void:
	Audio.sfx("derrota")
	await _desaparecer(_spr_jugador)
	await _msg("¡%s se debilitó!" % activo.nombre(), 1.0)
	if not Juego.hay_vivos():
		resultado = "derrota"
		_terminado = true
		return
	var k := await _elegir_pokemon(true)
	await _enviar(k)

# ------------------------------------------------------------------ Cambiar, objetos, huir
func _elegir_pokemon(obligatorio: bool) -> int:
	while true:
		var bloq: Array = []
		for i in Juego.equipo.size():
			if Juego.equipo[i] == activo and not activo.debilitado(): bloq.append(i)
			elif Juego.equipo[i].debilitado(): bloq.append(i)
		var k: int = await Interfaz.pantalla_equipo("elegir", "¿Qué Pokémon quieres sacar?" , bloq)
		if k >= 0 and not bloq.has(k): return k
		if k >= 0:
			await _msg("¡Ese Pokémon no puede combatir!" if Juego.equipo[k].debilitado() else "¡%s ya está en combate!" % Juego.equipo[k].nombre(), 0.9)
			continue
		if not obligatorio: return -1
		await _msg("¡Debes elegir un Pokémon para continuar!", 0.9)
	return -1

func _retirar_y_enviar(k: int) -> void:
	await _msg("¡Vuelve, %s!" % activo.nombre(), 0.7)
	await _desaparecer(_spr_jugador)
	await _enviar(k)

func _enviar(k: int) -> void:
	_cambiar_activo(Juego.equipo[k])
	await _msg("¡Adelante, %s!" % activo.nombre(), 0.8)
	await _aparecer(_spr_jugador)

func _usar_objeto(id: String) -> void:
	var d := Datos.objeto(id)
	if d.get("tipo", "") == "curacion":
		var k: int = await Interfaz.pantalla_equipo("elegir", "¿A quién se la das?")
		if k < 0:
			return
		var q: Criatura = Juego.equipo[k]
		if q.debilitado() or q.hp >= q.hp_max():
			await _msg("No tendría ningún efecto.", 0.9)
			return
		Juego.quitar_objeto(id)
		var antes := q.hp
		q.curar(int(d.get("cura", 20)))
		Audio.sfx("curar")
		if q == activo: await _animar_hp(q, true, antes)
		await _msg("%s recuperó %d PS." % [q.nombre(), q.hp - antes], 1.0)
	elif d.get("tipo", "") == "captura":
		if es_entrenador:
			await _msg("¡No puedes robar los Pokémon de otro entrenador!", 1.2)
			return
		await _capturar(id, float(d.get("ratio", 1.0)))

func _capturar(id: String, ratio: float) -> void:
	Juego.quitar_objeto(id)
	await _msg("¡%s lanzó una %s!" % [Juego.nombre_jugador, Datos.objeto(id).get("nombre", "Poké Ball")], 0.8)
	var s := LogicaCombate.intentar_captura(rival, ratio)
	var bola := TextureRect.new()
	bola.texture = load("res://assets/objetos/%s.png" % id)
	bola.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	bola.size = Vector2(48, 48)
	bola.pivot_offset = Vector2(24, 24)
	bola.position = Vector2(200, 300)
	_raiz.add_child(bola)
	var tw := create_tween()
	tw.tween_property(bola, "position", _spr_rival.position + Vector2(64, 60), 0.5)
	await tw.finished
	_spr_rival.hide()
	for i in mini(s, 3):
		await get_tree().create_timer(0.5).timeout
		Audio.sfx("mover")
		if not Accesibilidad.reducir_movimiento:
			var t2 := create_tween()
			t2.tween_property(bola, "rotation_degrees", 20, 0.1)
			t2.tween_property(bola, "rotation_degrees", -20, 0.2)
			t2.tween_property(bola, "rotation_degrees", 0, 0.1)
			await t2.finished
	await get_tree().create_timer(0.4).timeout
	if s >= 4:
		Audio.sfx("captura")
		await _msg("¡Ya está! ¡%s fue capturado!" % rival.nombre(), 1.4)
		Juego.capturados[rival.especie] = true
		rival.reiniciar_etapas()
		var al_equipo := Juego.dar_pokemon(rival)
		if not al_equipo: await _msg("%s fue enviado a la caja." % rival.nombre(), 1.0)
		bola.queue_free()
		resultado = "captura"
		_terminado = true
	else:
		bola.queue_free()
		await _aparecer(_spr_rival)
		await _msg(["¡Oh, no! ¡Se ha escapado!", "¡Ya casi!", "¡Por poco!", "¡Casi lo atrapas!"][clampi(s, 0, 3)], 1.0)

func _intentar_huir() -> bool:
	if es_entrenador:
		await _msg("¡No puedes huir de un combate contra un entrenador!", 1.2)
		return false
	intentos_huida += 1
	if LogicaCombate.puede_huir(int(activo.stat_efectivo("vel")), int(rival.stat_efectivo("vel")), intentos_huida):
		Audio.sfx("huir")
		await _msg("¡Escapaste sin problemas!", 1.0)
		resultado = "huida"
		_terminado = true
		return true
	await _msg("¡No puedes escapar!", 1.0)
	return false

func _victoria() -> void:
	resultado = "victoria"
	_terminado = true
	if es_entrenador:
		var premio := int(datos_entrenador.get("dinero", 0))
		Juego.dinero += premio
		if cfg.has("npc"): Juego.poner_bandera("derrotado_" + String(cfg["npc"]))
		await _msg("¡Ganaste! %s recibió $%d." % [Juego.nombre_jugador, premio], 1.4)

func _evoluciones() -> void:
	if resultado == "derrota": return
	for q in Juego.equipo:
		var a := q.puede_evolucionar()
		if a == "" or q.debilitado(): continue
		var antes := q.nombre()
		await Interfaz.decir("¡%s está evolucionando!" % antes)
		q.evolucionar(a)
		Audio.sfx("subir_nivel")
		await Interfaz.decir("¡%s evolucionó a %s!" % [antes, q.nombre()])
		Juego.capturados[a] = true
	Interfaz.cerrar_dialogo()

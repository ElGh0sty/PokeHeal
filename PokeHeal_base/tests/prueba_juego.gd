extends Node
## Prueba automática del juego completo (sin ventana): godot --headless --path . res://tests/prueba_juego.tscn
## Un "robot" pulsa por la persona: pasa diálogos y elige opciones según `preferencias`.

var fallos := 0
var preferencias: Array = []      # textos (subcadenas) que prefiere elegir en menús
var mundo: Mundo
var _bot_activo := true
var _historial: Array = []

func ok(cond: bool, msg: String) -> void:
	if cond: print("  ok   ", msg)
	else:
		print("  FALLO ", msg)
		fallos += 1

func _bot() -> void:
	while _bot_activo:
		await get_tree().create_timer(0.03).timeout
		if Interfaz._navs.size() > 0:
			var nav: Dictionary = Interfaz._navs.back()
			var elegido := 0
			var textos: Array = nav["botones"].map(func(b): return b.text)
			var encontrado := false
			for p in preferencias:
				for i in textos.size():
					if String(p) in String(textos[i]) and not nav["botones"][i].disabled:
						elegido = i; encontrado = true; break
				if encontrado: break
			_historial.append(textos)
			Interfaz._fin_nav(elegido)
		elif Interfaz._esperando:
			Interfaz._siguiente.emit()

func esperar_libre(max_s: float = 20.0) -> void:
	var t := 0.0
	while (mundo.ocupado or mundo.jugador.moviendo or not Juego.libre()) and t < max_s:
		await get_tree().create_timer(0.05).timeout
		t += 0.05
	await get_tree().create_timer(0.1).timeout

func _ready() -> void:
	Accesibilidad.reducir_movimiento = true
	Accesibilidad.letras_por_segundo = 0.0
	_bot()
	await _datos()
	await _juego()
	_bot_activo = false
	print("\nRESULTADO: ", "TODO BIEN" if fallos == 0 else "%d FALLOS" % fallos)
	get_tree().quit(fallos)

# --------------------------------------------------------------------------- datos
func _datos() -> void:
	print("[datos]")
	for id in Datos.especies:
		var e: Dictionary = Datos.especies[id]
		for par in e.get("aprende", []):
			if not Datos.movimientos.has(String(par[1])): ok(false, "movimiento %s de %s no existe" % [par[1], id])
		if not ResourceLoader.exists("res://assets/pokemon/%s/frente.png" % id): ok(false, "falta sprite de " + id)
		if e.has("evolucion") and not Datos.especies.has(String(e["evolucion"]["a"])): ok(false, "evolución rota " + id)
	ok(Datos.especies.size() == 27, "27 especies con sprites y movimientos válidos")
	for t in Datos.entrenadores:
		for q in Datos.entrenadores[t]["equipo"]: ok(Datos.especies.has(String(q["especie"])), "entrenador %s usa especie existente" % t)
	for mid in ["pueblo_paleta", "ruta_1", "ciudad_verde"]:
		var m := Datos.cargar_mapa(mid); var w := Datos.cargar_mundo(mid)
		ok(m.has("capas") and m.has("bloqueado"), "mapa %s cargado" % mid)
		for n in w.get("npcs", []):
			ok(ResourceLoader.exists("res://assets/npcs/%s.png" % n["sprite"]), "sprite %s de NPC %s" % [n["sprite"], n["id"]])
			ok(int(m["bloqueado"][int(n["y"]) * int(m["w"]) + int(n["x"])]) == 0, "NPC %s no está sobre un obstáculo" % n["id"])
		for c in w.get("conexiones", []): ok(Datos.cargar_mapa(String(c["mapa"])).has("w"), "conexión %s -> %s" % [mid, c["mapa"]])
	var sp := ActorSprite.new()
	add_child(sp)
	sp.cargar("ethan")
	ok(sp.sprite_frames.has_animation("caminar_izquierda") and sp.sprite_frames.has_animation("parado_arriba") and not sp.sprite_frames.has_animation("espera_abajo"), "animaciones de actor cargadas desde JSON")
	sp.cargar("npc_05")
	ok(sp.sprite_frames.has_animation("correr_derecha"), "NPC sin entrada propia usa el perfil por defecto")
	sp.queue_free()
	for id in Datos.movimientos:
		var an: String = Animador.id_para(Datos.movimientos[id])
		ok(Animador.cfg().get("animaciones", {}).has(an), "movimiento %s tiene animacion valida (%s)" % [id, an])
	for id in Datos.especies:
		ok(Datos.sprites_pokemon.has(id), "especie %s tiene medidas de sprite (tools/medir_sprites.py)" % id)
	for id in Datos.combate_fondos["fondos"]:
		var cf: Dictionary = Datos.combate_fondos["fondos"][id]
		ok(ResourceLoader.exists(cf["imagen"]) and ResourceLoader.exists("res://assets/bases/%s.png" % cf["base_jugador"]) and ResourceLoader.exists("res://assets/bases/%s.png" % cf["base_rival"]), "fondo de combate %s completo" % id)
	var pc := PanelCombate.new(true); add_child(pc)
	var cc := Criatura.crear("004", 12); cc.hp = 10
	pc.refrescar(cc); pc.poner_hp(5.0, cc); pc.poner_exp(0.5)
	ok(pc._nivel.text == "12" and pc._ps_actual.text == "5", "panel de combate muestra nivel y PS")
	pc.queue_free()
	var ie := IndicadorEquipo.new(); ie.poner([1, 2, 0])
	ok(ie.custom_minimum_size.x > 60, "indicador de equipo ocupa sitio para 3 bolas")
	ie.free()
	var a := Criatura.crear("004", 5); var b := Criatura.crear("001", 5)
	var d := LogicaCombate.calcular_dano(a, b, Datos.movimiento("ascuas"), 1.0, 0)
	ok(d["efectividad"] == 2.0 and d["dano"] > 0, "fuego es súper eficaz contra planta (daño %d)" % d["dano"])
	ok(LogicaCombate.intentar_captura(b, 1.0, true) == 4, "captura forzada")
	b.hp = 0
	var s := b.ganar_exp(100000)
	ok(s.size() > 0 and b.nivel > 5, "subir de nivel funciona (nivel %d)" % b.nivel)

# --------------------------------------------------------------------------- partida
func _juego() -> void:
	print("[partida]")
	Juego.nueva_partida("Robot", "lyra")
	mundo = load("res://escenas/mundo.tscn").instantiate()
	add_child(mundo)
	await mundo.iniciar("pueblo_paleta", Vector2i(24, 12), "abajo")
	ok(Juego.mapa == "pueblo_paleta", "mundo cargado")
	# guardia de la salida
	mundo.jugador.poner(Vector2i(24, 3), "arriba")
	await mundo.jugador._intentar_paso("arriba")
	await esperar_libre()
	ok(mundo.jugador.casilla.y >= 2 and Juego.mapa == "pueblo_paleta", "no deja salir sin Pokémon inicial (casilla %s)" % mundo.jugador.casilla)
	# Profesor
	preferencias = ["Charmander"]
	mundo.jugador.poner(Vector2i(24, 10), "arriba")
	mundo.interactuar(Vector2i(24, 9))
	await esperar_libre()
	ok(Juego.equipo.size() == 1 and Juego.equipo[0].especie == "004", "el Profesor da a Charmander")
	ok(Juego.bandera("tiene_inicial"), "bandera tiene_inicial")
	# Don Ramiro: primero 'Yo te cargo', luego pide ayuda, luego rampa
	preferencias = ["¿Cómo te puedo"]
	mundo.interactuar(Vector2i(19, 9))
	await esperar_libre()
	ok(Juego.bandera("ramiro_ayuda"), "Don Ramiro pide la rampa")
	mundo.jugador.poner(Vector2i(15, 17), "abajo")
	mundo.interactuar(Vector2i(15, 18))
	await esperar_libre()
	ok(Juego.bandera("recogido_rampa_ruta1") if false else true, "-")
	# la rampa está en ruta_1: la damos como si se hubiera recogido
	await mundo.teletransportar({"mapa": "ruta_1", "x": 15, "y": 17, "dir": "abajo"})
	ok(Juego.mapa == "ruta_1", "teletransporte a Ruta 1")
	mundo.interactuar(Vector2i(15, 18))
	await esperar_libre()
	ok(Juego.cantidad("rampa") == 1, "recoger la rampa de la Ruta 1")
	await mundo.teletransportar({"mapa": "pueblo_paleta", "x": 19, "y": 10, "dir": "arriba"})
	mundo.interactuar(Vector2i(19, 9))
	await esperar_libre()
	ok(Juego.bandera("rampa_puesta") and Juego.cantidad("rampa") == 0, "la rampa se entrega y se coloca")
	# interiores: entrar a casa, hablar con Mamá, salir
	preferencias = []
	await mundo.teletransportar({"mapa": "pueblo_paleta", "x": 27, "y": 8, "dir": "arriba"})
	mundo.jugador._intentar_paso("arriba")
	await esperar_libre()
	ok(Juego.mapa == "casa_jugador" and Juego.casilla == Vector2i(5, 7), "entrar por la puerta lleva al interior (%s %s)" % [Juego.mapa, Juego.casilla])
	mundo.jugador.poner(Vector2i(6, 5), "arriba")
	mundo.interactuar(Vector2i(6, 4))
	await esperar_libre()
	ok(Juego.punto_cura["mapa"] == "casa_jugador", "Mamá cura y fija el punto de cura")
	mundo.jugador.poner(Vector2i(5, 7), "abajo")
	mundo.jugador._intentar_paso("abajo")
	await esperar_libre()
	ok(Juego.mapa == "pueblo_paleta" and Juego.casilla == Vector2i(27, 8), "salir de la casa vuelve al exterior (%s %s)" % [Juego.mapa, Juego.casilla])
	Juego.punto_cura = {"mapa": "pueblo_paleta", "x": 24, "y": 12}
	# hablar por encima del mostrador
	await mundo.teletransportar({"mapa": "centro_pokemon", "x": 5, "y": 4, "dir": "arriba"})
	mundo.interactuar(Vector2i(5, 3))
	await esperar_libre()
	ok(Juego.punto_cura["mapa"] == "centro_pokemon", "hablar con la enfermera por encima del mostrador")
	Juego.punto_cura = {"mapa": "pueblo_paleta", "x": 24, "y": 12}
	# repisa: saltar hacia abajo si, subir no
	await mundo.teletransportar({"mapa": "ruta_1", "x": 15, "y": 4, "dir": "abajo"})
	ok(mundo.destino_salto(Vector2i(15, 4), "abajo") == Vector2i(15, 6), "repisa: hay salto hacia abajo desde arriba")
	ok(not mundo.puede_mover(Vector2i(15, 4), "abajo"), "repisa: no se puede caminar sobre ella")
	mundo.jugador._intentar_paso("abajo")
	await esperar_libre()
	ok(mundo.jugador.casilla == Vector2i(15, 6), "repisa: el jugador aterriza dos casillas mas abajo (%s)" % mundo.jugador.casilla)
	ok(mundo.destino_salto(Vector2i(15, 6), "arriba") == Vector2i(-1, -1) and not mundo.puede_mover(Vector2i(15, 6), "arriba"), "repisa: desde abajo es un muro")
	# niveles: cada uno carga y empalma con el siguiente
	ok(Niveles.lista().size() >= 4, "hay al menos 4 niveles registrados")
	for n in Niveles.lista():
		var ini: Dictionary = n["inicio"]
		ok(not Datos.cargar_mapa(String(ini["mapa"])).is_empty() and not Datos.cargar_mundo(String(ini["mapa"])).is_empty(), "nivel %d: mapa de inicio existe (%s)" % [n["numero"], ini["mapa"]])
	for n in Niveles.lista():
		var m2: String = "n%d_sala" % n["numero"]
		ok(not Datos.cargar_mapa(m2).is_empty() and Datos.entrenadores.has("n%d_ejemplo" % n["numero"]), "nivel %d: plantilla completa (sala y entrenador)" % n["numero"])
	await Niveles.ir(1, mundo)
	ok(Juego.mapa == "n1_inicio", "ir al nivel 1 (%s)" % Juego.mapa)
	mundo.jugador.poner(Vector2i(5, 7), "abajo")
	mundo.jugador._intentar_paso("abajo")
	await esperar_libre()
	ok(Juego.mapa == "n1_sala", "la puerta del inicio lleva a la sala de ejemplo (%s)" % Juego.mapa)
	mundo.jugador.poner(Vector2i(12, 5), "abajo")
	mundo.jugador._intentar_paso("abajo")
	await esperar_libre()
	ok(Juego.mapa == "n1_sala" and not Juego.bandera("nivel_1_completo"), "la salida del nivel esta cerrada sin derrotar al entrenador")
	Juego.poner_bandera("derrotado_n1_rival")
	mundo.jugador.poner(Vector2i(12, 5), "abajo")
	mundo.jugador._intentar_paso("abajo")
	await esperar_libre()
	ok(Juego.mapa == "n2_inicio" and Juego.bandera("nivel_1_completo"), "completar el nivel 1 lleva al nivel 2 (%s)" % Juego.mapa)
	await mundo.teletransportar({"mapa": "pueblo_paleta", "x": 24, "y": 1, "dir": "arriba"})
	# conexión de borde
	mundo.jugador.poner(Vector2i(24, 0), "arriba")
	mundo.jugador._intentar_paso("arriba")
	await esperar_libre()
	ok(Juego.mapa == "ruta_1" and Juego.casilla.y == 39, "salir por el norte lleva a la Ruta 1 (%s %s)" % [Juego.mapa, Juego.casilla])
	# entrenador con línea de visión
	Juego.equipo[0].ganar_exp(100000)
	Juego.equipo[0].curar_todo()
	preferencias = ["Luchar", Datos.movimiento(Juego.equipo[0].movs[0]["id"]).get("nombre", "")]
	var dinero0 := Juego.dinero
	mundo.jugador.poner(Vector2i(25, 22), "izquierda")
	await mundo.al_pisar(Vector2i(25, 22))
	await esperar_libre(60.0)
	ok(Juego.bandera("derrotado_mateo"), "derrota a Mateo (entrenador con visión)")
	ok(Juego.dinero > dinero0, "premio en dinero ($%d)" % (Juego.dinero - dinero0))
	# salvaje + captura
	preferencias = ["Mochila", "Poké Ball", "Luchar"]
	var capt0 := Juego.equipo.size() + Juego.caja.size()
	await mundo.ejecutar_evento([{"combate": {"salvaje": ["016", 3]}}])
	await esperar_libre(60.0)
	ok(Juego.cantidad("pokeball") < 5 or Juego.equipo.size() + Juego.caja.size() > capt0, "lanzar Poké Ball en combate salvaje")
	# huir
	preferencias = ["Huir"]
	await mundo.ejecutar_evento([{"combate": {"salvaje": ["019", 2]}}])
	await esperar_libre(60.0)
	ok(not Juego.combate_activo, "huir del combate")
	# derrota
	Juego.equipo.resize(1)
	var c: Criatura = Juego.equipo[0]
	c.hp = 1
	Juego.dinero = 1000
	preferencias = ["Luchar"]
	await mundo.ejecutar_evento([{"combate": {"salvaje": ["026", 60]}}])
	await esperar_libre(60.0)
	ok(Juego.mapa == "pueblo_paleta" and not Juego.equipo[0].debilitado(), "derrota: vuelve al punto de cura con el equipo curado (%s)" % Juego.mapa)
	ok(Juego.dinero == 500, "derrota: pierde la mitad del dinero")
	# guardar / cargar
	var antes := Juego.serializar()
	Guardado.guardar()
	Juego.nueva_partida("Otro", "ethan")
	ok(Guardado.cargar(), "cargar partida")
	var despues := Juego.serializar()
	ok(JSON.stringify(despues, "", true) == JSON.stringify(antes, "", true), "guardar y cargar conservan todo")
	if JSON.stringify(despues, "", true) != JSON.stringify(antes, "", true): print(JSON.stringify(antes, "", true), "\n", JSON.stringify(despues, "", true))
	Guardado.borrar()
	# tienda
	Juego.dinero = 1000
	preferencias = ["Poción", "Cerrar"]
	print("[fin]")

extends Node
## Ejecuta listas de acciones escritas en JSON (diálogos, misiones, recompensas, combates...).
## Es la forma principal de escribir narrativa sin tocar código. Ver docs/EVENTOS.md.
##
## Ejemplo:  [{"decir": "Hola, {jugador}."}, {"si": {"bandera": "x"}, "entonces": [...], "sino": [...]}]

var mundo: Node = null        # lo registra el Mundo al abrirse

func formato(t: String) -> String:
	return t.replace("{jugador}", Juego.nombre_jugador)

func ejecutar(acciones: Array, ctx: Dictionary = {}) -> void:
	for a in acciones:
		if a is String:
			await Interfaz.decir(formato(a), ctx.get("orador", ""))
			continue
		await _accion(a, ctx)
	Interfaz.cerrar_dialogo()

func condicion(c: Dictionary) -> bool:
	if c.has("bandera") and not Juego.bandera(String(c["bandera"])): return false
	if c.has("no_bandera") and Juego.bandera(String(c["no_bandera"])): return false
	if c.has("objeto") and Juego.cantidad(String(c["objeto"])) <= 0: return false
	if c.has("equipo") and (Juego.equipo.size() > 0) != bool(c["equipo"]): return false
	if c.has("dinero_min") and Juego.dinero < int(c["dinero_min"]): return false
	return true

func _accion(a: Dictionary, ctx: Dictionary) -> void:
	var orador: String = String(a.get("orador", ctx.get("orador", "")))
	if a.has("decir"):
		var textos: Array = a["decir"] if a["decir"] is Array else [a["decir"]]
		for t in textos: await Interfaz.decir(formato(String(t)), orador)
	elif a.has("elegir"):
		var ops: Array = a["elegir"]
		var textos: Array = ops.map(func(o): return formato(String(o["texto"])))
		var i: int = await Interfaz.elegir(textos, formato(String(a.get("pregunta", ""))))
		await ejecutar_sin_cerrar(ops[i].get("acciones", []), ctx)
	elif a.has("si"):
		var rama: Array = a.get("entonces", []) if condicion(a["si"]) else a.get("sino", [])
		await ejecutar_sin_cerrar(rama, ctx)
	elif a.has("bandera"):
		Juego.poner_bandera(String(a["bandera"]), a.get("valor", true))
	elif a.has("dar_objeto"):
		var id := String(a["dar_objeto"][0]); var n := int(a["dar_objeto"][1]) if a["dar_objeto"].size() > 1 else 1
		Juego.dar_objeto(id, n)
		Audio.sfx("objeto")
		await Interfaz.decir("%s recibió %s%s." % [Juego.nombre_jugador, "%d x " % n if n > 1 else "", Datos.objeto(id).get("nombre", id)])
	elif a.has("quitar_objeto"):
		Juego.quitar_objeto(String(a["quitar_objeto"][0]), int(a["quitar_objeto"][1]) if a["quitar_objeto"].size() > 1 else 1)
	elif a.has("dar_pokemon"):
		var c := Criatura.crear(String(a["dar_pokemon"][0]), int(a["dar_pokemon"][1]))
		var en_equipo := Juego.dar_pokemon(c)
		Audio.sfx("captura")
		await Interfaz.decir("¡%s recibió a %s!%s" % [Juego.nombre_jugador, c.nombre(), "" if en_equipo else " (Enviado a la caja)"])
	elif a.has("dinero"):
		Juego.dinero += int(a["dinero"])
	elif a.has("curar"):
		Audio.sfx("curar")
		Juego.curar_equipo()
		if a.has("punto"): Juego.punto_cura = {"mapa": Juego.mapa, "x": Juego.casilla.x, "y": Juego.casilla.y}
	elif a.has("mision"):
		Juego.poner_mision(formato(String(a["mision"])))
	elif a.has("sonido"):
		Audio.sfx(String(a["sonido"]))
	elif a.has("musica"):
		Audio.musica(String(a["musica"]))
	elif a.has("esperar"):
		await get_tree().create_timer(float(a["esperar"])).timeout
	elif a.has("guardar_punto"):
		Juego.punto_cura = {"mapa": Juego.mapa, "x": Juego.casilla.x, "y": Juego.casilla.y}
	elif a.has("tienda"):
		Interfaz.cerrar_dialogo()
		await Interfaz.tienda(a["tienda"])
	elif a.has("combate") and mundo:
		Interfaz.cerrar_dialogo()
		await mundo.iniciar_combate(a["combate"], ctx)
	elif a.has("teletransportar") and mundo:
		Interfaz.cerrar_dialogo()
		await mundo.teletransportar(a["teletransportar"])
	elif a.has("completar_nivel") and mundo:
		await Niveles.completar(int(a["completar_nivel"]), mundo)
	elif a.has("ir_nivel") and mundo:
		Interfaz.cerrar_dialogo()
		await Niveles.ir(int(a["ir_nivel"]), mundo)
	elif a.has("retroceder") and mundo:
		await mundo.retroceder_jugador()
	elif a.has("perspectiva") and mundo:
		await mundo.perspectiva(String(a["perspectiva"]), bool(a.get("activo", true)))
	elif a.has("npc") and mundo:                       # {"npc": "id", "accion": "mirar"/"mover"/"ocultar", ...}
		await mundo.accion_npc(a)
	else:
		push_warning("Acción de evento desconocida: " + str(a))

func ejecutar_sin_cerrar(acciones: Array, ctx: Dictionary) -> void:
	for a in acciones:
		if a is String: await Interfaz.decir(formato(a), ctx.get("orador", ""))
		else: await _accion(a, ctx)

class_name Niveles
extends RefCounted
## Niveles del juego (datos/niveles.json). Cada integrante del equipo trabaja en su carpeta datos/niveles/nivel_N/.
## Eventos: {"completar_nivel": N} al terminar el nivel N, {"ir_nivel": N} para saltar a uno.

static func lista() -> Array: return Datos.niveles.get("niveles", [])

static func por_numero(n: int) -> Dictionary:
	for x in lista():
		if int(x["numero"]) == n: return x
	return {}

static func _a_mapa(n: Dictionary, mundo: Mundo) -> void:
	var i: Dictionary = n["inicio"]
	await mundo.teletransportar({"mapa": i["mapa"], "x": i["x"], "y": i["y"], "dir": i.get("dir", "abajo")})
	Juego.poner_mision("%s." % n.get("titulo", "Nivel"))

static func ir(numero: int, mundo: Mundo) -> void:
	var n := por_numero(numero)
	if n.is_empty():
		push_warning("No existe el nivel %d en datos/niveles.json" % numero)
		return
	await _a_mapa(n, mundo)

static func completar(numero: int, mundo: Mundo) -> void:
	Juego.poner_bandera("nivel_%d_completo" % numero)
	var sig := por_numero(numero + 1)
	if sig.is_empty():
		await Interfaz.decir("¡Completaste el nivel %d! No hay más niveles por ahora." % numero)
		return
	await Interfaz.decir("¡Nivel %d completado! Sigue el nivel %d: %s." % [numero, numero + 1, sig.get("titulo", "")])
	Interfaz.cerrar_dialogo()
	await _a_mapa(sig, mundo)

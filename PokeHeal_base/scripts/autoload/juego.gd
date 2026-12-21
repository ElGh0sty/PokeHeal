extends Node
## Estado global de la partida: jugador, equipo, mochila, banderas e inicio de combates.
## Todo lo que se guarda en la partida vive aquí (ver serializar / cargar).

signal mision_cambiada(texto: String)
signal estado_cambiado

const MAX_EQUIPO := 6

var nombre_jugador := "Jugador"
var sprite_jugador := "ethan"            # "ethan" o "lyra"
var equipo: Array[Criatura] = []
var caja: Array[Criatura] = []           # Pokémon capturados con el equipo lleno
var mochila: Dictionary = {}             # id de objeto -> cantidad
var dinero := 0
var banderas: Dictionary = {}            # nombre -> bool/valor (progreso de la historia)
var mision := ""
var mapa := "pueblo_paleta"
var casilla := Vector2i(24, 12)
var direccion := "abajo"
var punto_cura := {"mapa": "pueblo_paleta", "x": 24, "y": 12}
var segundos_jugados := 0.0
var capturados: Dictionary = {}          # id de especie -> true

var _bloqueos := 0
var combate_activo := false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_registrar_acciones()

func _process(delta: float) -> void:
	if _bloqueos == 0: segundos_jugados += delta

# ---------------- Bloqueo de entrada del mundo (diálogos, menús, combates) ----------------
func bloquear() -> void: _bloqueos += 1
func desbloquear() -> void: _bloqueos = maxi(0, _bloqueos - 1)
func libre() -> bool: return _bloqueos == 0

# ---------------- Controles ----------------
func _registrar_acciones() -> void:
	var mapa_teclas := {
		"arriba": [KEY_UP, KEY_W], "abajo": [KEY_DOWN, KEY_S], "izquierda": [KEY_LEFT, KEY_A], "derecha": [KEY_RIGHT, KEY_D],
		"aceptar": [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER, KEY_Z, KEY_E], "cancelar": [KEY_X, KEY_BACKSPACE],
		"menu": [KEY_ESCAPE, KEY_TAB], "correr": [KEY_SHIFT], "depurar": [KEY_F3]}
	for accion in mapa_teclas:
		if not InputMap.has_action(accion): InputMap.add_action(accion)
		for k in mapa_teclas[accion]:
			var ev := InputEventKey.new()
			ev.physical_keycode = k
			InputMap.action_add_event(accion, ev)
	for par in [["arriba", JOY_BUTTON_DPAD_UP], ["abajo", JOY_BUTTON_DPAD_DOWN], ["izquierda", JOY_BUTTON_DPAD_LEFT],
			["derecha", JOY_BUTTON_DPAD_RIGHT], ["aceptar", JOY_BUTTON_A], ["cancelar", JOY_BUTTON_B], ["menu", JOY_BUTTON_START], ["correr", JOY_BUTTON_X]]:
		var j := InputEventJoypadButton.new()
		j.button_index = par[1]
		InputMap.action_add_event(par[0], j)

# ---------------- Partida ----------------
func nueva_partida(nombre: String, sprite: String) -> void:
	nombre_jugador = nombre if nombre.strip_edges() != "" else "Jugador"
	sprite_jugador = sprite
	equipo = []
	caja = []
	mochila = {"pocion": 3, "pokeball": 5}
	dinero = 1000
	banderas = {}
	mision = "Habla con el Profesor."
	mapa = "pueblo_paleta"
	casilla = Vector2i(24, 12)
	direccion = "abajo"
	punto_cura = {"mapa": "pueblo_paleta", "x": 24, "y": 12}
	segundos_jugados = 0.0
	capturados = {}
	estado_cambiado.emit()
	mision_cambiada.emit(mision)

func poner_mision(texto: String) -> void:
	mision = texto
	mision_cambiada.emit(texto)

func bandera(n: String) -> bool: return bool(banderas.get(n, false))
func poner_bandera(n: String, v: Variant = true) -> void:
	banderas[n] = v
	estado_cambiado.emit()

func dar_objeto(id: String, n: int = 1) -> void:
	mochila[id] = int(mochila.get(id, 0)) + n
	estado_cambiado.emit()

func quitar_objeto(id: String, n: int = 1) -> bool:
	if int(mochila.get(id, 0)) < n: return false
	mochila[id] = int(mochila[id]) - n
	if mochila[id] <= 0: mochila.erase(id)
	estado_cambiado.emit()
	return true

func cantidad(id: String) -> int: return int(mochila.get(id, 0))

func dar_pokemon(c: Criatura) -> bool:
	capturados[c.especie] = true
	if equipo.size() < MAX_EQUIPO:
		equipo.append(c)
		return true
	caja.append(c)
	return false

func primer_vivo() -> int:
	for i in equipo.size():
		if not equipo[i].debilitado(): return i
	return -1

func hay_vivos() -> bool: return primer_vivo() >= 0

func curar_equipo() -> void:
	for c in equipo: c.curar_todo()
	estado_cambiado.emit()

func cambiar_orden(a: int, b: int) -> void:
	var t: Criatura = equipo[a]; equipo[a] = equipo[b]; equipo[b] = t

func tiempo_texto() -> String:
	var s := int(segundos_jugados)
	return "%d:%02d" % [s / 3600, (s % 3600) / 60]

# ---------------- Guardado ----------------
func serializar() -> Dictionary:
	return {"version": 1, "nombre": nombre_jugador, "sprite": sprite_jugador, "dinero": dinero, "banderas": banderas.duplicate(true),
		"mision": mision, "mapa": mapa, "x": casilla.x, "y": casilla.y, "dir": direccion, "punto_cura": punto_cura.duplicate(),
		"mochila": mochila.duplicate(), "segundos": segundos_jugados, "capturados": capturados.keys(),
		"equipo": equipo.map(func(c: Criatura): return c.a_dict()), "caja": caja.map(func(c: Criatura): return c.a_dict())}

func cargar(d: Dictionary) -> void:
	nombre_jugador = String(d.get("nombre", "Jugador"))
	sprite_jugador = String(d.get("sprite", "ethan"))
	dinero = int(d.get("dinero", 0))
	banderas = d.get("banderas", {})
	mision = String(d.get("mision", ""))
	mapa = String(d.get("mapa", "pueblo_paleta"))
	casilla = Vector2i(int(d.get("x", 24)), int(d.get("y", 12)))
	direccion = String(d.get("dir", "abajo"))
	var pc: Dictionary = d.get("punto_cura", {"mapa": "pueblo_paleta", "x": 24, "y": 12})
	punto_cura = {"mapa": String(pc["mapa"]), "x": int(pc["x"]), "y": int(pc["y"])}
	mochila = {}
	for k in d.get("mochila", {}): mochila[k] = int(d["mochila"][k])
	segundos_jugados = float(d.get("segundos", 0.0))
	capturados = {}
	for k in d.get("capturados", []): capturados[String(k)] = true
	equipo = []
	for x in d.get("equipo", []): equipo.append(Criatura.desde_dict(x))
	caja = []
	for x in d.get("caja", []): caja.append(Criatura.desde_dict(x))
	estado_cambiado.emit()
	mision_cambiada.emit(mision)

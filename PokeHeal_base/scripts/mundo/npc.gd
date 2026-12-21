class_name Npc
extends Node2D
## Personaje no jugador: habla, vende, cura, reta a combate o simplemente está ahí.
## Se define en datos/mundo/<mapa>.json (ver docs/MUNDO.md).

const DIRS := Jugador.DIRS

var id := ""
var datos: Dictionary = {}
var casilla := Vector2i.ZERO
var dir := "abajo"
var sprite := ActorSprite.new()
var mundo: Mundo
var _vaga := 0.0
var moviendo := false

func iniciar(d: Dictionary, m: Mundo) -> void:
	datos = d
	mundo = m
	id = String(d.get("id", "npc"))
	casilla = Vector2i(int(d["x"]), int(d["y"]))
	dir = String(d.get("dir", "abajo"))
	add_child(sprite)
	sprite.cargar(String(d.get("sprite", "npc_00")))
	position = Jugador.centro(casilla)
	mostrar(0)
	refrescar()

func nombre() -> String: return String(datos.get("nombre", ""))

func mostrar(_k: int = 0) -> void: sprite.parado(dir)
func mirar(d: String) -> void:
	dir = d
	mostrar(0)

func mirar_hacia(c: Vector2i) -> void:
	var delta := c - casilla
	if abs(delta.x) > abs(delta.y): mirar("derecha" if delta.x > 0 else "izquierda")
	elif delta.y != 0: mirar("abajo" if delta.y > 0 else "arriba")

## Muestra u oculta al NPC según las banderas (campos "visible_si" y "oculto_si").
func refrescar() -> void:
	var v := true
	if datos.has("visible_si") and not Juego.bandera(String(datos["visible_si"])): v = false
	if datos.has("oculto_si") and Juego.bandera(String(datos["oculto_si"])): v = false
	visible = v

func es_entrenador() -> bool: return datos.has("entrenador")
func derrotado() -> bool: return Juego.bandera("derrotado_" + id)

func ve_al_jugador(c: Vector2i) -> bool:
	if not visible or not es_entrenador() or derrotado(): return false
	var d: Vector2i = DIRS[dir]
	for i in range(1, int(datos.get("vision", 4)) + 1):
		var p := casilla + d * i
		if p == c: return true
		if not mundo.dentro(p) or mundo.bloqueada_fija(p): return false
	return false

func caminar_a(destino: Vector2i, segundos_por_paso: float = 0.22) -> void:
	while casilla != destino:
		var delta := destino - casilla
		var d := Vector2i(signi(delta.x), 0) if abs(delta.x) >= abs(delta.y) and delta.x != 0 else Vector2i(0, signi(delta.y))
		for k in DIRS:
			if DIRS[k] == d: dir = k
		if not mundo.libre(casilla + d): break
		casilla += d
		sprite.reproducir("caminar", dir)
		var tw := create_tween()
		tw.tween_property(self, "position", Jugador.centro(casilla), segundos_por_paso)
		await tw.finished
	mostrar(0)

func _process(delta: float) -> void:
	if not datos.get("vaga", false) or not visible or moviendo: return
	if not Juego.libre() or mundo.ocupado: return
	_vaga -= delta
	if _vaga > 0.0: return
	_vaga = randf_range(1.5, 4.0)
	var k: String = DIRS.keys()[randi() % 4]
	var destino: Vector2i = casilla + (DIRS[k] as Vector2i)
	var radio := int(datos.get("radio", 2))
	var origen := Vector2i(int(datos["x"]), int(datos["y"]))
	dir = k
	if abs(destino.x - origen.x) > radio or abs(destino.y - origen.y) > radio or not mundo.libre(destino):
		mostrar(0)
		return
	moviendo = true
	await caminar_a(destino, 0.3)
	moviendo = false

func acciones_dialogo() -> Array:
	return datos.get("dialogo", ["..."])

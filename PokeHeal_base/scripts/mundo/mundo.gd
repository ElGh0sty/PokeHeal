class_name Mundo
extends Node2D
## El mapa explorable: carga mapas, colisiones, NPCs, carteles, objetos, zonas, conexiones, encuentros y combates.
## Los mapas se leen de datos/mapas/<id>.json (generado) y datos/mundo/<id>.json (eventos, editable).

const T := 32
const HIERBA := [6, 7, 14, 15, 22, 23]        # índices de tiles de hierba alta en el tileset
const DIRS := Jugador.DIRS

static var _tilesets: Dictionary = {}     # id de tileset -> TileSet

var ocupado := false
var id_mapa := ""
var tileset_id := "exterior"
var ancho := 0
var alto := 0
var datos: Dictionary = {}
var jugador: Jugador
var npcs: Array[Npc] = []
var carteles: Dictionary = {}
var objetos_suelo: Dictionary = {}

var _capas: Array[TileMapLayer] = []
var _capa_alta := TileMapLayer.new()
var _entidades := Node2D.new()
var _bloqueado := PackedByteArray()
var _mascara := PackedByteArray()      # direcciones prohibidas desde cada casilla (1 abajo, 2 izq, 4 der, 8 arriba)
var _repisa := PackedByteArray()       # 0 nada, 1 abajo, 2 izquierda, 3 derecha, 4 arriba
var _hierba := PackedByteArray()
var _efectos := Perspectiva.new()
var _depuracion := Node2D.new()
var _extras: Array[Node] = []
var _mostradores: Dictionary = {}     # casillas de mostrador: se puede hablar con quien esta detras

## Cada mapa declara su "tileset" ("exterior", "interior"...). Los interiores y otros tilesets se registran
## con su ficha en datos/tilesets/<id>.json (campo "archivo"). El exterior es el atlas generado por tools/convertir_mapas.py.
static func tileset(id: String = "exterior") -> TileSet:
	if _tilesets.has(id): return _tilesets[id]
	var ruta := "res://assets/mapas/tileset.png"
	if id != "exterior": ruta = String(Datos.leer_json("res://datos/tilesets/%s.json" % id).get("archivo", ruta))
	var ts := TileSet.new()
	ts.tile_size = Vector2i(T, T)
	var src := TileSetAtlasSource.new()
	src.texture = load(ruta)
	src.texture_region_size = Vector2i(T, T)
	var filas := int(src.texture.get_size().y) / T
	for y in filas:
		for x in 8: src.create_tile(Vector2i(x, y))
	ts.add_source(src, 0)
	_tilesets[id] = ts
	return ts

func _ready() -> void:
	for i in 3:
		var l := TileMapLayer.new()
		add_child(l)
		_capas.append(l)
	_entidades.y_sort_enabled = true
	add_child(_entidades)
	_capa_alta.z_index = 10
	add_child(_capa_alta)
	jugador = Jugador.new()
	jugador.mundo = self
	_entidades.add_child(jugador)
	jugador.paso_terminado.connect(func(c): al_pisar(c))
	add_child(_efectos)
	_depuracion.set_script(load("res://scripts/mundo/depuracion.gd"))
	_depuracion.set("mundo", self)
	_depuracion.z_index = 50
	_depuracion.visible = false
	add_child(_depuracion)
	Eventos.mundo = self

func _exit_tree() -> void:
	if Eventos.mundo == self: Eventos.mundo = null

func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("depurar"): _depuracion.visible = not _depuracion.visible
	if OS.is_debug_build() and e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_F4 and Juego.libre() and not ocupado:
		_saltar_a_nivel()

## Solo para desarrollo (F4 en el editor): salta al inicio de cualquier nivel.
func _saltar_a_nivel() -> void:
	var items: Array = []
	for n in Niveles.lista(): items.append("%d. %s (%s)" % [n["numero"], n["titulo"], n["responsable"]])
	items.append("Demo: Pueblo Paleta")
	var i: int = await Interfaz.menu("Saltar a...", items, true, "centro")
	if i < 0: return
	if i >= Niveles.lista().size():
		await teletransportar({"mapa": "pueblo_paleta", "x": 24, "y": 12, "dir": "abajo"})
	else:
		await Niveles.ir(int(Niveles.lista()[i]["numero"]), self)

# ---------------------------------------------------------------- Carga de mapas
func iniciar(mapa: String, casilla: Vector2i, dir: String) -> void:
	await _ir_a(mapa, casilla, dir, false)
	Interfaz.hud_visible = true
	await al_pisar_inicial()

func _cargar(id: String) -> void:
	id_mapa = id
	var m := Datos.cargar_mapa(id)
	datos = Datos.cargar_mundo(id)
	ancho = int(m["w"]); alto = int(m["h"])
	var ts := tileset(String(m.get("tileset", "exterior")))
	for l in _capas:
		l.tile_set = ts
		l.clear()
	_capa_alta.tile_set = ts
	_capa_alta.clear()
	var altas: Array = m.get("altas", [])
	for z in 3:
		var capa: Array = m["capas"][z]
		for k in capa.size():
			var i := int(capa[k])
			if i < 0: continue
			var destino: TileMapLayer = _capa_alta if (altas.size() > z and int(altas[z][k]) == 1) else _capas[z]
			destino.set_cell(Vector2i(k % ancho, k / ancho), 0, Vector2i(i % 8, i / 8))
	_bloqueado = PackedByteArray()
	_bloqueado.resize(ancho * alto)
	_hierba = PackedByteArray()
	_hierba.resize(ancho * alto)
	_mascara = PackedByteArray(); _mascara.resize(ancho * alto)
	_repisa = PackedByteArray(); _repisa.resize(ancho * alto)
	tileset_id = String(m.get("tileset", "exterior"))
	var es_exterior: bool = tileset_id == "exterior"
	for k in ancho * alto:
		_bloqueado[k] = int(m["bloqueado"][k])
		if m.has("bloqueo"): _mascara[k] = int(m["bloqueo"][k])
		if m.has("repisa"): _repisa[k] = int(m["repisa"][k])
		for z in 3:
			if es_exterior and int(m["capas"][z][k]) in HIERBA: _hierba[k] = 1
	_mostradores.clear()
	for mc in m.get("mostradores", []): _mostradores[Vector2i(int(mc[0]), int(mc[1]))] = true
	for n in _extras: n.queue_free()
	_extras.clear(); npcs.clear(); carteles.clear(); objetos_suelo.clear()
	for d in datos.get("npcs", []):
		var n := Npc.new()
		_entidades.add_child(n)
		n.iniciar(d, self)
		npcs.append(n); _extras.append(n)
	for d in datos.get("carteles", []):
		carteles[Vector2i(int(d["x"]), int(d["y"]))] = d
	for d in datos.get("objetos", []):
		var s := Sprite2D.new()
		s.texture = load("res://assets/objetos/pokeball.png")
		s.scale = Vector2(0.55, 0.55)
		s.position = Jugador.centro(Vector2i(int(d["x"]), int(d["y"])))
		s.visible = not Juego.bandera("recogido_" + String(d["id"]))
		_entidades.add_child(s)
		objetos_suelo[Vector2i(int(d["x"]), int(d["y"]))] = {"datos": d, "nodo": s}
		_extras.append(s)
	jugador.limites(ancho, alto)
	Audio.musica(String(datos.get("musica", "")))

## Cambia de mapa con fundido (sin tocar los bloqueos: sirve dentro de eventos).
func _ir_a(mapa: String, c: Vector2i, d: String, con_fundido: bool = true) -> void:
	if con_fundido: await Interfaz.fundido(1.0, 0.25)
	_cargar(mapa)
	jugador.poner(c, d)
	jugador.limites(ancho, alto)
	Juego.mapa = mapa; Juego.casilla = c; Juego.direccion = d
	await get_tree().process_frame
	if datos.has("nombre") and con_fundido: Interfaz.aviso(String(datos["nombre"]), 2.2)
	await Interfaz.fundido(0.0, 0.25)

func al_pisar_inicial() -> void:
	_zonas(Juego.casilla, true)

# ---------------------------------------------------------------- Consultas
func dentro(c: Vector2i) -> bool: return c.x >= 0 and c.y >= 0 and c.x < ancho and c.y < alto
func bloqueada_fija(c: Vector2i) -> bool: return not dentro(c) or _bloqueado[c.y * ancho + c.x] == 1
func es_hierba(c: Vector2i) -> bool: return dentro(c) and _hierba[c.y * ancho + c.x] == 1

func npc_en(c: Vector2i) -> Npc:
	for n in npcs:
		if n.visible and n.casilla == c: return n
	return null

func _objeto_visible(c: Vector2i) -> bool:
	return objetos_suelo.has(c) and (objetos_suelo[c]["nodo"] as Sprite2D).visible

const BIT := {"abajo": 1, "izquierda": 2, "derecha": 4, "arriba": 8}
const OPUESTA := {"abajo": "arriba", "arriba": "abajo", "izquierda": "derecha", "derecha": "izquierda"}
const DIR_REPISA := ["", "abajo", "izquierda", "derecha", "arriba"]

## Direccion en la que se puede saltar la repisa de esa casilla ("" si no es repisa).
func repisa_en(c: Vector2i) -> String:
	return DIR_REPISA[_repisa[c.y * ancho + c.x]] if dentro(c) else ""

## ¿Se puede pasar de `desde` a la casilla vecina en la direccion `d`? Tiene en cuenta paredes finas
## (bloqueo por direccion), entidades y repisas (que solo se cruzan saltando, ver `destino_salto`).
func puede_mover(desde: Vector2i, d: String) -> bool:
	var a: Vector2i = desde + (DIRS[d] as Vector2i)
	if not dentro(a) or not libre(a): return false
	if dentro(desde) and (_mascara[desde.y * ancho + desde.x] & BIT[d]) != 0: return false
	if (_mascara[a.y * ancho + a.x] & BIT[OPUESTA[d]]) != 0: return false
	return true

## Si desde `desde` mirando a `d` hay una repisa que se salta, devuelve la casilla de aterrizaje; si no, (-1, -1).
func destino_salto(desde: Vector2i, d: String) -> Vector2i:
	var rep: Vector2i = desde + (DIRS[d] as Vector2i)
	if repisa_en(rep) != d: return Vector2i(-1, -1)
	var fin: Vector2i = rep + (DIRS[d] as Vector2i)
	if dentro(fin) and not bloqueada_fija(fin) and npc_en(fin) == null and not carteles.has(fin): return fin
	return Vector2i(-1, -1)

func libre(c: Vector2i) -> bool:
	if bloqueada_fija(c): return false
	if repisa_en(c) != "": return false
	if npc_en(c) != null or carteles.has(c) or _objeto_visible(c): return false
	return true

func ruta(a: Vector2i, b: Vector2i) -> Array[Vector2i]:
	var g := AStarGrid2D.new()
	g.region = Rect2i(0, 0, ancho, alto)
	g.cell_size = Vector2(1, 1)
	g.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_NEVER
	g.update()
	for y in alto:
		for x in ancho:
			var c := Vector2i(x, y)
			if c != a and not libre(c): g.set_point_solid(c, true)
	var res: Array[Vector2i] = []
	if not dentro(b) or g.is_point_solid(b): return res
	for p in g.get_id_path(a, b):
		res.append(p)
	if res.size() > 0: res.pop_front()
	return res

# ---------------------------------------------------------------- Interacción
func clic_en(c: Vector2i) -> void:
	if not Juego.libre() or ocupado or not dentro(c): return
	if libre(c):
		jugador.caminar_hacia(c)
		return
	if npc_en(c) == null and not carteles.has(c) and not _objeto_visible(c): return
	var mejor: Array[Vector2i] = []
	var vecino := Vector2i(-1, -1)
	for d in DIRS.values():
		var v: Vector2i = c + (d as Vector2i)
		if not (libre(v) or v == jugador.casilla): continue
		var r := ruta(jugador.casilla, v)
		if v == jugador.casilla or (r.size() > 0 and (mejor.is_empty() or r.size() < mejor.size())):
			mejor = r; vecino = v
			if v == jugador.casilla: break
	if vecino.x >= 0:
		jugador.caminar_hacia(vecino, c)

func interactuar(c: Vector2i) -> void:
	if ocupado: return
	var n := npc_en(c)
	if n == null and _mostradores.has(c): n = npc_en(c + (DIRS[jugador.dir] as Vector2i))
	if n != null:
		Audio.sfx("aceptar")
		if not n.datos.get("no_girar", false): n.mirar_hacia(jugador.casilla)
		await dialogo_npc(n)
	elif carteles.has(c):
		Audio.sfx("aceptar")
		var d: Dictionary = carteles[c]
		await ejecutar_evento(d.get("acciones", [String(d.get("texto", "..."))]), {"orador": ""})
	elif _objeto_visible(c):
		var o: Dictionary = objetos_suelo[c]
		var d: Dictionary = o["datos"]
		Juego.poner_bandera("recogido_" + String(d["id"]))
		(o["nodo"] as Sprite2D).visible = false
		await ejecutar_evento([{"dar_objeto": [d["objeto"], int(d.get("cantidad", 1))]}] + d.get("acciones", []))

func ejecutar_evento(acciones: Array, ctx: Dictionary = {}) -> void:
	ocupado = true
	Juego.bloquear()
	await Eventos.ejecutar(acciones, ctx)
	Juego.desbloquear()
	ocupado = false
	refrescar_npcs()

func refrescar_npcs() -> void:
	for n in npcs: n.refrescar()

func dialogo_npc(n: Npc) -> void:
	var ctx := {"npc": n, "orador": n.nombre()}
	if n.es_entrenador():
		var t: Dictionary = Datos.entrenadores.get(String(n.datos["entrenador"]), {})
		if n.derrotado():
			await ejecutar_evento(t.get("ya_derrotado", ["..."]), ctx)
			return
		var antes: Array = t.get("antes", ["¡Combatamos!"]).duplicate()
		antes.append({"combate": {"entrenador": String(n.datos["entrenador"]), "npc": n.id}})
		await ejecutar_evento(antes, ctx)
		if n.derrotado():
			await ejecutar_evento(t.get("despues", []) + n.datos.get("tras_derrota", []), ctx)
		return
	await ejecutar_evento(n.acciones_dialogo(), ctx)

# ---------------------------------------------------------------- Movimiento y eventos por casilla
func al_pisar(c: Vector2i) -> void:
	if ocupado: return
	for p in datos.get("puertas", []):
		if int(p["x"]) == c.x and int(p["y"]) == c.y:
			await _usar_puerta(p)
			return
	if await _zonas(c, false): return
	for n in npcs:
		if n.ve_al_jugador(c):
			await _reto(n)
			return
	if es_hierba(c) and datos.has("encuentros") and not Juego.equipo.is_empty() and Juego.hay_vivos():
		var enc: Dictionary = datos["encuentros"].get("hierba", {})
		if randf() < float(enc.get("tasa", 0.12)):
			var lista: Array = enc.get("lista", [])
			var total := 0
			for e in lista: total += int(e.get("peso", 1))
			var tirada := randi() % maxi(total, 1)
			for e in lista:
				tirada -= int(e.get("peso", 1))
				if tirada < 0:
					var nivel := randi_range(int(e["min"]), int(e["max"]))
					await ejecutar_evento([{"combate": {"salvaje": [String(e["especie"]), nivel]}}])
					break

func _zonas(c: Vector2i, solo_efectos: bool) -> bool:
	var ejecuto := false
	var zonas: Array = datos.get("zonas", [])
	for k in zonas.size():
		var z: Dictionary = zonas[k]
		var dentro_z := c.x >= int(z["x"]) and c.x < int(z["x"]) + int(z["w"]) and c.y >= int(z["y"]) and c.y < int(z["y"]) + int(z["h"])
		if z.has("perspectiva"): _efectos.activar(String(z["perspectiva"]), dentro_z)
		if solo_efectos or not dentro_z or not z.has("acciones") or ejecuto: continue
		if z.has("si") and not Eventos.condicion(z["si"]): continue
		var clave := "zona_%s_%d" % [id_mapa, k]
		if z.get("una_vez", false):
			if Juego.bandera(clave): continue
			Juego.poner_bandera(clave)
		ejecuto = true
		await ejecutar_evento(z["acciones"])
	return ejecuto

func _usar_puerta(p: Dictionary) -> void:
	ocupado = true
	Juego.bloquear()
	Audio.sfx("salto")
	await _ir_a(String(p.get("mapa", id_mapa)), Vector2i(int(p["a"][0]), int(p["a"][1])), String(p.get("dir", "abajo")))
	Juego.desbloquear()
	ocupado = false

func _reto(n: Npc) -> void:
	ocupado = true
	Juego.bloquear()
	Audio.sfx("exclamacion")
	var signo := Label.new()
	signo.text = "!"
	signo.add_theme_font_size_override("font_size", 26)
	signo.add_theme_color_override("font_color", Color("f1c40f"))
	signo.add_theme_color_override("font_outline_color", Color.BLACK)
	signo.add_theme_constant_override("outline_size", 6)
	signo.position = Vector2(-5, -52)
	n.add_child(signo)
	await get_tree().create_timer(0.6).timeout
	signo.queue_free()
	var dir_v: Vector2i = DIRS[n.dir]
	await n.caminar_a(jugador.casilla - dir_v)
	n.mirar_hacia(jugador.casilla)
	Juego.desbloquear()
	ocupado = false
	await dialogo_npc(n)

func salir_por_borde(d: String, c: Vector2i) -> bool:
	var lado := {"arriba": "norte", "abajo": "sur", "izquierda": "oeste", "derecha": "este"}[d] as String
	for cn in datos.get("conexiones", []):
		if cn["lado"] != lado: continue
		var pos := c.x if d in ["arriba", "abajo"] else c.y
		if pos < int(cn.get("desde", 0)) or pos > int(cn.get("hasta", 9999)): continue
		var otro := Datos.cargar_mapa(String(cn["mapa"]))
		var off := int(cn.get("desplazamiento", 0))
		var nuevo := Vector2i.ZERO
		match d:
			"arriba": nuevo = Vector2i(c.x + off, int(otro["h"]) - 1)
			"abajo": nuevo = Vector2i(c.x + off, 0)
			"izquierda": nuevo = Vector2i(int(otro["w"]) - 1, c.y + off)
			"derecha": nuevo = Vector2i(0, c.y + off)
		if nuevo.x < 0 or nuevo.y < 0 or nuevo.x >= int(otro["w"]) or nuevo.y >= int(otro["h"]): return false
		if int(otro["bloqueado"][nuevo.y * int(otro["w"]) + nuevo.x]) == 1: return false
		_cruzar(String(cn["mapa"]), nuevo, d)
		return true
	return false

func _cruzar(mapa: String, c: Vector2i, d: String) -> void:
	ocupado = true
	Juego.bloquear()
	await _ir_a(mapa, c, d)
	Juego.desbloquear()
	ocupado = false

# ---------------------------------------------------------------- Acciones llamadas desde Eventos
func teletransportar(d: Dictionary) -> void:
	var mapa := String(d.get("mapa", id_mapa))
	var c := Vector2i(int(d["x"]), int(d["y"]))
	var dir := String(d.get("dir", jugador.dir))
	if mapa == id_mapa:
		await Interfaz.fundido(1.0, 0.2)
		jugador.poner(c, dir)
		Juego.casilla = c; Juego.direccion = dir
		await Interfaz.fundido(0.0, 0.2)
	else:
		await _ir_a(mapa, c, dir)

func retroceder_jugador() -> void:
	var c: Vector2i = jugador.casilla - (DIRS[jugador.dir] as Vector2i)
	if libre(c):
		var tw := create_tween()
		tw.tween_property(jugador, "position", Jugador.centro(c), 0.25)
		await tw.finished
		jugador.casilla = c
		Juego.casilla = c

func perspectiva(efecto: String, activo: bool) -> void:
	await _efectos.activar(efecto, activo)

func accion_npc(a: Dictionary) -> void:
	for n in npcs:
		if n.id != String(a["npc"]): continue
		match String(a.get("accion", "mirar")):
			"mirar": n.mirar(String(a.get("dir", "abajo")))
			"mover": await n.caminar_a(Vector2i(int(a["x"]), int(a["y"])))
			"mirar_jugador": n.mirar_hacia(jugador.casilla)

# ---------------------------------------------------------------- Combate
func iniciar_combate(cfg: Dictionary, _ctx: Dictionary = {}) -> void:
	Audio.musica("")
	Audio.sfx("exclamacion")
	await Interfaz.fundido(1.0, 0.3)
	if not cfg.has("fondo"):
		cfg["fondo"] = String(datos.get("fondo_combate", "pasto" if tileset_id == "exterior" else "interior"))
	var cb: Combate = load("res://escenas/combate.tscn").instantiate()
	get_parent().add_child(cb)
	cb.iniciar(cfg)
	await Interfaz.fundido(0.0, 0.3)
	var resultado: String = await cb.terminado
	await Interfaz.fundido(1.0, 0.3)
	cb.queue_free()
	Audio.musica(String(datos.get("musica", "")))
	if resultado == "derrota": await _derrota()
	await Interfaz.fundido(0.0, 0.3)

func _derrota() -> void:
	await Interfaz.decir("¡%s se quedó sin Pokémon en condiciones de combatir!" % Juego.nombre_jugador)
	Juego.dinero = Juego.dinero / 2
	Juego.curar_equipo()
	var p: Dictionary = Juego.punto_cura
	await Interfaz.decir("Corriste al último lugar seguro y descansaste. Tus Pokémon se recuperaron.")
	Interfaz.cerrar_dialogo()
	await _ir_a(String(p["mapa"]), Vector2i(int(p["x"]), int(p["y"])), "abajo", false)

class_name Animador
extends RefCounted
## Reproduce las animaciones de ataque definidas en datos/animaciones/combate.json.
## Cada movimiento puede llevar "animacion": "<id>" en movimientos.json; si no la tiene se usa la de su categoría
## (físico, especial o estado). Una animación tiene dos carriles que corren a la vez: "atacante" y "defensor",
## y cada carril es una lista de pasos que se ejecutan en orden.
##
## Pasos disponibles:  {"mover": [dx, dy], "t": 0.1}   {"esperar": 0.1}   {"sacudir": true}   {"parpadear": true}
##   {"escalar": 1.2, "t": 0.1}   {"girar": 360, "t": 0.3}   {"tinte": "ff8030", "t": 0.1}   {"sonido": "golpe"}
##   {"proyectil": {"color": "ff8030", "tam": 16, "t": 0.3, "forma": "circulo|rayo|hoja|gota"}}
##   {"fx": {"hoja": "res://assets/fx/x.png", "frames": 6, "fps": 14, "en": "defensor", "celda": 64}}
## Los desplazamientos de "mover" se invierten solos cuando ataca el lado derecho, así una sola animación sirve para ambos.

const ARCHIVO := "res://datos/animaciones/combate.json"
static var _cfg: Dictionary = {}

static func cfg() -> Dictionary:
	if _cfg.is_empty(): _cfg = Datos.leer_json(ARCHIVO)
	return _cfg

static func id_para(mov: Dictionary) -> String:
	if mov.has("animacion"): return String(mov["animacion"])
	var cat := LogicaCombate.categoria(mov)
	return String(cfg().get("por_categoria", {}).get(cat, "embestida"))

## `escena` es el nodo donde se dibujan los proyectiles. `lado_atacante`: 1 si ataca el jugador (hacia la derecha), -1 si ataca el rival.
static func reproducir(id: String, atacante: Control, defensor: Control, escena: Node, lado_atacante: int) -> void:
	var def: Dictionary = cfg().get("animaciones", {}).get(id, {})
	if def.is_empty(): return
	var pendientes := [2]
	_carril(def.get("atacante", []), atacante, defensor, escena, lado_atacante, pendientes)
	_carril(def.get("defensor", []), defensor, atacante, escena, -lado_atacante, pendientes)
	while pendientes[0] > 0: await atacante.get_tree().process_frame

static func _carril(pasos: Array, yo: Control, otro: Control, escena: Node, lado: int, pendientes: Array) -> void:
	var origen := yo.position
	for p in pasos:
		if Accesibilidad.reducir_movimiento and not (p.has("sonido") or p.has("esperar")): continue
		await _paso(p, yo, otro, escena, lado, origen)
	yo.position = origen
	yo.scale = Vector2.ONE
	yo.rotation = 0.0
	yo.modulate = Color.WHITE
	pendientes[0] -= 1

static func _paso(p: Dictionary, yo: Control, otro: Control, escena: Node, lado: int, origen: Vector2) -> void:
	var t := float(p.get("t", 0.1))
	var arbol := yo.get_tree()
	if p.has("mover"):
		var m: Array = p["mover"]
		var tw := yo.create_tween()
		tw.tween_property(yo, "position", origen + Vector2(float(m[0]) * lado, float(m[1])), t)
		await tw.finished
	elif p.has("esperar"):
		await arbol.create_timer(float(p["esperar"])).timeout
	elif p.has("sacudir"):
		var x0 := yo.position.x
		var tw := yo.create_tween()
		for dx in [8, -8, 6, -6, 0]: tw.tween_property(yo, "position:x", x0 + dx, 0.04)
		await tw.finished
	elif p.has("parpadear"):
		var tw := yo.create_tween()
		for i in 3:
			tw.tween_property(yo, "modulate:a", 0.2, 0.05)
			tw.tween_property(yo, "modulate:a", 1.0, 0.05)
		await tw.finished
	elif p.has("escalar"):
		var tw := yo.create_tween()
		tw.tween_property(yo, "scale", Vector2.ONE * float(p["escalar"]), t)
		await tw.finished
	elif p.has("girar"):
		var tw := yo.create_tween()
		tw.tween_property(yo, "rotation_degrees", float(p["girar"]) * lado, t)
		await tw.finished
		yo.rotation = 0.0
	elif p.has("tinte"):
		var tw := yo.create_tween()
		tw.tween_property(yo, "modulate", Color(String(p["tinte"])), t)
		tw.tween_property(yo, "modulate", Color.WHITE, t)
		await tw.finished
	elif p.has("sonido"):
		Audio.sfx(String(p["sonido"]))
	elif p.has("proyectil"):
		await _proyectil(p["proyectil"], yo, otro, escena)
	elif p.has("fx"):
		await _fx(p["fx"], yo, otro, escena)

static func _centro(c: Control) -> Vector2: return c.position + c.size * 0.5

static func _proyectil(d: Dictionary, yo: Control, otro: Control, escena: Node) -> void:
	var n := Control.new()
	var tam := float(d.get("tam", 16))
	var color := Color(String(d.get("color", "ffffff")))
	var forma := String(d.get("forma", "circulo"))
	n.size = Vector2(tam, tam) * (Vector2(2.2, 0.6) if forma == "rayo" else Vector2.ONE)
	n.position = _centro(yo) - n.size * 0.5
	n.draw.connect(_dibujar.bind(n, forma, tam, color))
	escena.add_child(n)
	var tw := n.create_tween()
	tw.tween_property(n, "position", _centro(otro) - n.size * 0.5, float(d.get("t", 0.3)))
	await tw.finished
	n.queue_free()

static func _dibujar(n: Control, forma: String, tam: float, color: Color) -> void:
	var c := Vector2(tam * 0.5, tam * 0.5)
	match forma:
		"rayo":
			n.draw_rect(Rect2(Vector2.ZERO, n.size), color)
		"hoja":
			n.draw_colored_polygon(PackedVector2Array([Vector2(0, c.y), Vector2(c.x, 0), Vector2(tam, c.y), Vector2(c.x, tam)]), color)
		"gota":
			n.draw_circle(c, tam * 0.4, color)
			n.draw_colored_polygon(PackedVector2Array([Vector2(tam * 0.1, c.y), Vector2(c.x, 0), Vector2(tam * 0.9, c.y)]), color)
		_:
			n.draw_circle(c, tam * 0.5, color)

static func _fx(d: Dictionary, yo: Control, otro: Control, escena: Node) -> void:
	var ruta := String(d.get("hoja", ""))
	if not ResourceLoader.exists(ruta): return
	var tex: Texture2D = load(ruta)
	var celda := int(d.get("celda", 64))
	var marcos := SpriteFrames.new()
	marcos.set_animation_speed("default", float(d.get("fps", 12)))
	marcos.set_animation_loop("default", false)
	for i in int(d.get("frames", 1)):
		var at := AtlasTexture.new(); at.atlas = tex; at.region = Rect2(i * celda, 0, celda, celda)
		marcos.add_frame("default", at)
	var s := AnimatedSprite2D.new()
	s.sprite_frames = marcos
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	s.scale = Vector2.ONE * float(d.get("escala", 2.0))
	s.position = _centro(otro if String(d.get("en", "defensor")) == "defensor" else yo)
	escena.add_child(s)
	s.play("default")
	await s.animation_finished
	s.queue_free()

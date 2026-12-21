class_name Jugador
extends Node2D
## El personaje del jugador en el mapa: movimiento por casillas, giro, correr, saltar repisas, clic para caminar e interacción.
## La animación se define en datos/animaciones/actores.json (ver ActorSprite): aquí solo se pide "parado", "caminar" o "correr".

signal paso_terminado(casilla: Vector2i)

const T := 32
const DIRS := {"abajo": Vector2i(0, 1), "izquierda": Vector2i(-1, 0), "arriba": Vector2i(0, -1), "derecha": Vector2i(1, 0)}

var mundo: Mundo
var casilla := Vector2i.ZERO
var dir := "abajo"
var moviendo := false
var sprite := ActorSprite.new()
var _pasto := HierbaPies.new()
var camara := Camera2D.new()
var _giro := 0.0
var _ruta: Array[Vector2i] = []
var _interactuar_con := Vector2i(-1, -1)
var _alto_salto := 0.0
var _ultimo_tope := 0.0

func _ready() -> void:
	add_child(sprite)
	add_child(_pasto)
	sprite.cargar(Juego.sprite_jugador)
	camara.position_smoothing_enabled = false
	add_child(camara)
	camara.make_current()

func cambiar_sprite(nombre: String) -> void:
	sprite.cargar(nombre)
	sprite.parado(dir)

static func centro(c: Vector2i) -> Vector2: return Vector2(c.x * T + T / 2.0, c.y * T + T / 2.0)

func poner(c: Vector2i, d: String) -> void:
	casilla = c
	dir = d
	position = centro(c)
	_pasto.activo = mundo != null and mundo.es_hierba(c)
	_ruta.clear()
	moviendo = false
	sprite.parado(d)

## Ajusta la camara al tamaño del mapa. En mapas pequeños (interiores) acerca el zoom para llenar la pantalla.
func limites(ancho: int, alto: int) -> void:
	camara.limit_left = 0; camara.limit_top = 0
	camara.limit_right = ancho * T; camara.limit_bottom = alto * T
	var z := maxf(1.5, maxf(960.0 / (ancho * T), 540.0 / (alto * T)))
	camara.zoom = Vector2(z, z)
	camara.reset_smoothing()

func mirar(d: String) -> void:
	dir = d
	sprite.parado(d)

func _tecla() -> String:
	for d in ["arriba", "abajo", "izquierda", "derecha"]:
		if Input.is_action_pressed(d): return d
	return ""

func _draw() -> void:
	draw_set_transform(Vector2(0, 12), 0.0, Vector2(1, 0.4))
	draw_circle(Vector2.ZERO, 10.0 - _alto_salto * 0.1, Color(0, 0, 0, 0.28))

func _process(delta: float) -> void:
	if moviendo: return
	if not Juego.libre() or mundo == null or mundo.ocupado:
		_ruta.clear()
		return
	var tecla := _tecla()
	if tecla != "":
		_ruta.clear()
		_interactuar_con = Vector2i(-1, -1)
		if tecla != dir:
			mirar(tecla)
			_giro = 0.09
			return
		if _giro > 0.0:
			_giro -= delta
			return
		_intentar_paso(tecla)
		return
	_giro = 0.0
	if _ruta.size() > 0:
		var siguiente: Vector2i = _ruta[0]
		var delta_c := siguiente - casilla
		for k in DIRS:
			if DIRS[k] == delta_c:
				_ruta.pop_front()
				_intentar_paso(k)
				if not moviendo: _ruta.clear()
				return
		_ruta.clear()
		return
	if sprite.accion != "parado": sprite.parado(dir)
	if _interactuar_con.x >= 0:
		var obj := _interactuar_con
		_interactuar_con = Vector2i(-1, -1)
		var delta_c := obj - casilla
		for k in DIRS:
			if DIRS[k] == delta_c:
				mirar(k)
				mundo.interactuar(obj)

func _intentar_paso(d: String) -> void:
	dir = d
	var destino := casilla + (DIRS[d] as Vector2i)
	if not mundo.dentro(destino):
		sprite.parado(d)
		if not mundo.salir_por_borde(d, casilla): _tope()
		return
	var salto := mundo.destino_salto(casilla, d)
	if salto.x >= 0:
		_saltar(salto)
		return
	if not mundo.puede_mover(casilla, d):
		sprite.parado(d)
		_tope()
		return
	moviendo = true
	casilla = destino
	_pasto.activo = mundo.es_hierba(destino)
	var corriendo := Input.is_action_pressed("correr")
	sprite.reproducir("correr" if corriendo else "caminar", d)
	var tw := create_tween()
	tw.tween_property(self, "position", centro(destino), 0.11 if corriendo else 0.2)
	await tw.finished
	moviendo = false
	Juego.casilla = casilla
	Juego.direccion = dir
	if _tecla() == "" and _ruta.is_empty(): sprite.parado(dir)
	if mundo.es_hierba(casilla): Efectos.hojas(get_parent(), position)
	paso_terminado.emit(casilla)

## Salta una repisa: sube en arco y cae dos casillas mas alla.
func _saltar(fin: Vector2i) -> void:
	moviendo = true
	casilla = fin
	Audio.sfx("salto")
	sprite.parado(dir)
	var ini := position
	var meta := centro(fin)
	var tw := create_tween()
	tw.tween_method(func(t: float):
		position = ini.lerp(meta, t)
		_alto_salto = sin(t * PI) * 22.0
		sprite.position.y = -_alto_salto
		queue_redraw(), 0.0, 1.0, 0.42)
	await tw.finished
	sprite.position.y = 0.0
	_alto_salto = 0.0
	queue_redraw()
	_pasto.activo = mundo.es_hierba(casilla)
	moviendo = false
	Juego.casilla = casilla
	Juego.direccion = dir
	paso_terminado.emit(casilla)

func _tope() -> void:
	if Time.get_ticks_msec() / 1000.0 - _ultimo_tope > 0.35:
		_ultimo_tope = Time.get_ticks_msec() / 1000.0
		Audio.sfx("mover")

func caminar_hacia(destino: Vector2i, objetivo: Vector2i = Vector2i(-1, -1)) -> void:
	_ruta = mundo.ruta(casilla, destino)
	_interactuar_con = objetivo

func _unhandled_input(e: InputEvent) -> void:
	if moviendo or mundo == null or mundo.ocupado or not Juego.libre(): return
	if e.is_action_pressed("aceptar") and not (e is InputEventKey and e.echo):
		mundo.interactuar(casilla + (DIRS[dir] as Vector2i))
	elif e.is_action_pressed("menu") and not (e is InputEventKey and e.echo):
		Interfaz.abrir_pausa()
	elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		var c := Vector2i(floori(get_global_mouse_position().x / T), floori(get_global_mouse_position().y / T))
		mundo.clic_en(c)

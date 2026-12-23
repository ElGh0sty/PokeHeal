class_name PanelCombate
extends Control
## Panel de estado de un Pokémon en combate. Usa el arte del pack (assets/ui/panel_*.png, vaciado con
## tools/ajustar_paneles.py) y coloca encima nombre, nivel, PS, y EXP según datos/combate_ui.json.
## Para cambiar el aspecto: otro PNG y otras cifras en ese JSON; no hay que tocar código.

var _es_jugador := false
var _cfg: Dictionary
var _esc := 3.0
var _arte := TextureRect.new()
var _nombre := Label.new()
var _nivel := Label.new()
var _ps_actual := Label.new()
var _ps_max := Label.new()
var _barra := ColorRect.new()
var _barra_luz := ColorRect.new()
var _exp := ColorRect.new()

func _init(jugador: bool = false) -> void:
	_es_jugador = jugador
	var todo: Dictionary = Datos.combate_ui
	_esc = float(todo.get("escala", 3))
	_cfg = todo["jugador" if jugador else "rival"]
	_arte.texture = load(String(_cfg["imagen"]))
	_arte.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_arte.stretch_mode = TextureRect.STRETCH_SCALE
	_arte.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_arte.size = _arte.texture.get_size() * _esc
	size = _arte.size
	custom_minimum_size = size
	add_child(_arte)
	_poner_caja(_barra, _cfg["barra"])      # la fila de arriba del arte es la luz; el resto, el color
	_barra.position.y += _esc; _barra.size.y = (float(_cfg["barra"][3]) - 1.0) * _esc
	_poner_caja(_barra_luz, _cfg["barra"]); _barra_luz.size.y = _esc
	if jugador:
		_poner_caja(_exp, _cfg["exp"])
		_exp.color = Color("3070e0")
	_texto(_nombre, _cfg["nombre"], 24, HORIZONTAL_ALIGNMENT_LEFT)
	_texto(_nivel, _cfg["nivel"], 22, HORIZONTAL_ALIGNMENT_LEFT)
	if jugador:
		_texto(_ps_actual, _cfg["ps_actual"], 17, HORIZONTAL_ALIGNMENT_RIGHT)
		_texto(_ps_max, _cfg["ps_max"], 17, HORIZONTAL_ALIGNMENT_LEFT)

func _poner_caja(c: ColorRect, r: Array) -> void:
	c.position = Vector2(r[0], r[1]) * _esc
	c.size = Vector2(r[2], r[3]) * _esc
	add_child(c)

func _texto(l: Label, r: Array, tam: int, alin: int) -> void:
	l.position = Vector2(r[0], r[1]) * _esc
	l.size = Vector2(r[2], r[3]) * _esc
	l.horizontal_alignment = alin as HorizontalAlignment
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.clip_text = true
	l.add_theme_font_size_override("font_size", tam)
	l.add_theme_color_override("font_color", Color("3a3a3a"))
	add_child(l)

## Posición para que el borde plano del panel toque el borde de la pantalla (el arte original está así pensado).
func pegar_a_pantalla(y: float, ancho_pantalla: float = 960.0) -> void:
	if _es_jugador: position = Vector2(ancho_pantalla - float(_cfg["borde_derecho"] + 1) * _esc, y)
	else: position = Vector2(-float(_cfg["borde_izquierdo"]) * _esc, y)

func refrescar(c: Criatura) -> void:
	_nombre.text = c.nombre()
	_nivel.text = str(c.nivel)
	poner_hp(float(c.hp), c)
	if _es_jugador:
		var base := Criatura.exp_para_nivel(c.nivel)
		var sig := Criatura.exp_para_nivel(c.nivel + 1)
		poner_exp(clampf(float(c.experiencia - base) / float(maxi(sig - base, 1)), 0.0, 1.0))

## v puede ser fraccionario (durante la animación).
func poner_hp(v: float, c: Criatura) -> void:
	var f := clampf(v / float(maxi(c.hp_max(), 1)), 0.0, 1.0)
	var ancho: float = float(_cfg["barra"][2]) * _esc
	_barra.size.x = ancho * f; _barra_luz.size.x = ancho * f
	var colores := [Color("18c320"), Color("fbb200"), Color("fb5928")]
	var luz := [Color("00ae00"), Color("b26908"), Color("aa3038")]
	var k := 0 if f > 0.5 else (1 if f > 0.2 else 2)
	_barra.color = colores[k]; _barra_luz.color = luz[k]
	if _es_jugador:
		_ps_actual.text = str(int(round(v)))
		_ps_max.text = str(c.hp_max())

func poner_exp(f: float) -> void:
	if _es_jugador: _exp.size.x = float(_cfg["exp"][2]) * _esc * clampf(f, 0.0, 1.0)

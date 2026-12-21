class_name PanelCombate
extends PanelContainer
## Panel de estado de un Pokémon en combate: nombre, nivel, barra de PS (y PS numéricos + EXP si es del jugador).
## Se maquetea con contenedores, así que nada se descuadra al cambiar textos o la fuente.
## Para cambiar su aspecto: colores en Accesibilidad, o sustituye _estilo() por un StyleBoxTexture.

var _es_jugador := false
var _nombre := Label.new()
var _nivel := Label.new()
var _ps_num := Label.new()
var _barra := ColorRect.new()
var _barra_fondo := Control.new()
var _exp := ColorRect.new()
var _exp_fondo := Control.new()
const ANCHO_BARRA := 210.0

func _init(jugador: bool = false) -> void:
	_es_jugador = jugador
	custom_minimum_size = Vector2(300, 0)
	add_theme_stylebox_override("panel", _estilo())
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	add_child(v)
	var fila1 := HBoxContainer.new()
	_nombre.add_theme_font_size_override("font_size", 24)
	_nombre.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_nombre.clip_text = true
	_nivel.add_theme_font_size_override("font_size", 20)
	fila1.add_child(_nombre); fila1.add_child(_nivel)
	v.add_child(fila1)
	var fila2 := HBoxContainer.new()
	fila2.add_theme_constant_override("separation", 8)
	var ps := Label.new(); ps.text = "PS"
	ps.add_theme_font_size_override("font_size", 16)
	ps.add_theme_color_override("font_color", Color("d08a10"))
	fila2.add_child(ps)
	_barra_fondo.custom_minimum_size = Vector2(ANCHO_BARRA, 14)
	_barra_fondo.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var fondo := ColorRect.new(); fondo.color = Color("3b4a6b")
	_barra_fondo.add_child(fondo); fondo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_barra.position = Vector2(2, 2); _barra.size = Vector2(ANCHO_BARRA - 4, 10)
	_barra_fondo.add_child(_barra)
	fila2.add_child(_barra_fondo)
	v.add_child(fila2)
	if jugador:
		_ps_num.add_theme_font_size_override("font_size", 18)
		_ps_num.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		v.add_child(_ps_num)
		var fila3 := HBoxContainer.new()
		fila3.add_theme_constant_override("separation", 8)
		var ex := Label.new(); ex.text = "EXP"
		ex.add_theme_font_size_override("font_size", 14)
		ex.add_theme_color_override("font_color", Color("3f7fe0"))
		fila3.add_child(ex)
		_exp_fondo.custom_minimum_size = Vector2(ANCHO_BARRA + 4, 8)
		_exp_fondo.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var f2 := ColorRect.new(); f2.color = Color("3b4a6b")
		_exp_fondo.add_child(f2); f2.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_exp.color = Color("3f7fe0"); _exp.position = Vector2(1, 1); _exp.size = Vector2(0, 6)
		_exp_fondo.add_child(_exp)
		fila3.add_child(_exp_fondo)
		v.add_child(fila3)
	_aplicar_color_texto()

func _estilo() -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = Accesibilidad.color_fondo()
	s.border_color = Accesibilidad.color_borde()
	s.set_border_width_all(3)
	s.set_corner_radius_all(10)
	s.set_content_margin_all(10)
	s.shadow_color = Color(0, 0, 0, 0.3); s.shadow_size = 3; s.shadow_offset = Vector2(2, 3)
	return s

func _aplicar_color_texto() -> void:
	for l in [_nombre, _nivel, _ps_num]:
		(l as Label).add_theme_color_override("font_color", Accesibilidad.color_texto())

func refrescar(c: Criatura) -> void:
	_nombre.text = c.nombre()
	_nivel.text = "Nv %d" % c.nivel
	poner_hp(float(c.hp), c)
	if _es_jugador:
		var base := Criatura.exp_para_nivel(c.nivel)
		var sig := Criatura.exp_para_nivel(c.nivel + 1)
		poner_exp(clampf(float(c.experiencia - base) / float(maxi(sig - base, 1)), 0.0, 1.0))

## v puede ser fraccionario (durante la animación).
func poner_hp(v: float, c: Criatura) -> void:
	var f := clampf(v / float(maxi(c.hp_max(), 1)), 0.0, 1.0)
	_barra.size.x = (ANCHO_BARRA - 4) * f
	_barra.color = Color("30b848") if f > 0.5 else (Color("e8b820") if f > 0.2 else Color("d03020"))
	_ps_num.text = "%d / %d" % [int(round(v)), c.hp_max()]

func poner_exp(f: float) -> void:
	_exp.size.x = (_exp_fondo.custom_minimum_size.x - 2) * clampf(f, 0.0, 1.0)

extends Node
## Opciones de accesibilidad compartidas por todo el juego (RF-06).
## Quien muestre texto escucha la señal "cambio". Se guardan en user://opciones.cfg.

signal cambio

const ARCHIVO := "user://opciones.cfg"

var escala := 1.0                # tamaño de letra: 1.0, 1.25 o 1.5
var alto_contraste := false
var letras_por_segundo := 40.0   # 0 = texto instantáneo
var reducir_movimiento := false  # sin temblores ni destellos
var volumen_musica := 0.7
var volumen_efectos := 0.8

func _ready() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(ARCHIVO) == OK:
		for clave in ["escala", "alto_contraste", "letras_por_segundo", "reducir_movimiento", "volumen_musica", "volumen_efectos"]:
			set(clave, cfg.get_value("accesibilidad", clave, get(clave)))

func ajustar(nombre: String, valor: Variant) -> void:
	set(nombre, valor)
	var cfg := ConfigFile.new()
	cfg.load(ARCHIVO)
	for clave in ["escala", "alto_contraste", "letras_por_segundo", "reducir_movimiento", "volumen_musica", "volumen_efectos"]:
		cfg.set_value("accesibilidad", clave, get(clave))
	cfg.save(ARCHIVO)
	cambio.emit()

func tam(base: int) -> int:
	return int(round(base * escala))

## Paleta de la interfaz. Para cambiar el aspecto de TODO el juego basta con tocar estas funciones y crear_tema().
func color_texto() -> Color: return Color.WHITE if alto_contraste else Color("2b2b33")
func color_fondo() -> Color: return Color.BLACK if alto_contraste else Color("fbf6e6")
func color_borde() -> Color: return Color("f1c40f") if alto_contraste else Color("3b4a6b")
func color_titulo() -> Color: return Color("f1c40f") if alto_contraste else Color("b5472a")
func color_seleccion() -> Color: return Color("1d3b7a") if alto_contraste else Color("ffe08a")
func color_seleccion_borde() -> Color: return Color.WHITE if alto_contraste else Color("e0663a")
func color_texto_seleccion() -> Color: return Color.WHITE if alto_contraste else Color("2b2b33")

func crear_tema() -> Theme:
	var fondo := color_fondo(); var texto := color_texto(); var borde := color_borde()
	var t := Theme.new()
	t.default_font_size = tam(20)
	for tipo in ["Label", "Button", "RichTextLabel", "LineEdit", "CheckButton"]:
		t.set_color("font_color", tipo, texto)
	for estado in ["font_hover_color", "font_focus_color", "font_pressed_color"]:
		t.set_color(estado, "Button", color_texto_seleccion())
	t.set_color("default_color", "RichTextLabel", texto)
	t.set_font_size("normal_font_size", "RichTextLabel", tam(20))
	t.set_color("font_disabled_color", "Button", Color(texto, 0.4))
	t.set_stylebox("panel", "PanelContainer", _panel_estilo(fondo, borde))
	t.set_stylebox("panel", "Panel", _panel_estilo(fondo, borde))
	var plano := _caja(Color.TRANSPARENT, Color.TRANSPARENT, 0, 6)
	var marcado := _caja(color_seleccion(), color_seleccion_borde(), 3, 6)
	t.set_stylebox("normal", "Button", plano)
	t.set_stylebox("disabled", "Button", plano)
	t.set_stylebox("hover", "Button", marcado)
	t.set_stylebox("pressed", "Button", marcado)
	t.set_stylebox("focus", "Button", marcado)
	# botones sueltos (por ejemplo "Menu" o "Aceptar"): llevan su propio recuadro
	t.add_type("BotonCaja")
	t.set_type_variation("BotonCaja", "Button")
	t.set_stylebox("normal", "BotonCaja", _panel_estilo(fondo, borde))
	t.set_stylebox("disabled", "BotonCaja", _panel_estilo(fondo, borde))
	t.set_stylebox("hover", "BotonCaja", marcado)
	t.set_stylebox("pressed", "BotonCaja", marcado)
	t.set_stylebox("focus", "BotonCaja", marcado)
	t.set_stylebox("normal", "LineEdit", _caja(Color.WHITE if not alto_contraste else Color.BLACK, borde, 2, 6))
	t.set_stylebox("focus", "LineEdit", _caja(Color.WHITE if not alto_contraste else Color.BLACK, color_seleccion_borde(), 3, 6))
	t.set_color("font_color", "LineEdit", texto)
	t.set_color("caret_color", "LineEdit", texto)
	return t

func _caja(fondo: Color, borde: Color, grosor: int, radio: int = 8) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fondo
	s.border_color = borde
	s.set_border_width_all(grosor)
	s.set_corner_radius_all(radio)
	s.set_content_margin_all(10)
	return s

## Recuadro de panel: doble borde (oscuro por fuera, claro por dentro) y sombra suave.
func _panel_estilo(fondo: Color, borde: Color) -> StyleBoxFlat:
	var s := _caja(fondo, borde, 4, 10)
	s.set_content_margin_all(14)
	s.shadow_color = Color(0, 0, 0, 0.28)
	s.shadow_size = 6
	s.shadow_offset = Vector2(0, 3)
	s.expand_margin_left = 0
	return s

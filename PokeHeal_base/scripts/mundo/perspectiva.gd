class_name Perspectiva
extends CanvasLayer
## Efectos de "perspectiva": hacen que quien juega viva por un momento una barrera sensorial.
## Para añadir uno nuevo: agrega un caso en `activar` y llama a esa función desde un evento JSON.

var _rect := ColorRect.new()
var _mat := ShaderMaterial.new()
var activo := ""

const SHADER := """
shader_type canvas_item;
uniform float radio = 0.28;
uniform float suavidad = 0.22;
uniform float fuerza = 0.0;
void fragment() {
	vec2 uv = UV - vec2(0.5);
	uv.x *= 16.0 / 9.0;
	float d = length(uv);
	float a = smoothstep(radio, radio + suavidad, d) * fuerza;
	COLOR = vec4(0.02, 0.03, 0.05, a);
}
"""

func _ready() -> void:
	layer = 8
	var sh := Shader.new()
	sh.code = SHADER
	_mat.shader = sh
	_mat.set_shader_parameter("fuerza", 0.0)
	_rect.material = _mat
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_rect)
	_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_rect.hide()

## Efectos disponibles: "vision_reducida" (visión de túnel).
func activar(efecto: String, encendido: bool) -> void:
	if efecto == "vision_reducida":
		if encendido and activo == efecto: return
		activo = efecto if encendido else ""
		if encendido: _rect.show()
		var tw := create_tween()
		var dur := 0.05 if Accesibilidad.reducir_movimiento else 0.8
		tw.tween_property(_mat, "shader_parameter/fuerza", 0.96 if encendido else 0.0, dur)
		await tw.finished
		if not encendido: _rect.hide()

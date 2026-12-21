class_name ActorSprite
extends AnimatedSprite2D
## Sprite animado de un personaje (jugador o NPC). Se construye desde datos/animaciones/actores.json.
##
## Uso:   var s := ActorSprite.new(); add_child(s); s.cargar("ethan")
##        s.reproducir("caminar", "izquierda")   s.parado("arriba")
## Animación de "espera": si el actor define una animación llamada `espera` con `tras` (segundos),
## se reproduce sola cuando el personaje lleva ese tiempo parado.

static var _config: Dictionary = {}
const DIRECCIONES_POR_DEFECTO := ["abajo", "izquierda", "arriba", "derecha"]

var dir := "abajo"
var accion := "parado"
var _tras := {}            # nombre de animación -> segundos de inactividad (solo las de espera)
var _quieto := 0.0

static func config() -> Dictionary:
	if _config.is_empty(): _config = Datos.leer_json("res://datos/animaciones/actores.json")
	return _config

## Construye todas las animaciones "<accion>_<direccion>" del actor.
func cargar(id_actor: String) -> void:
	var c := config()
	var def: Dictionary = c.get("actores", {}).get(id_actor, {})
	if def.is_empty():
		def = (c.get("por_defecto", {}) as Dictionary).duplicate()
		def["hoja"] = String(def.get("hoja", "")).replace("{id}", id_actor)
	var perfil: Dictionary = c.get("perfiles", {}).get(String(def.get("perfil", "estandar_3x4")), {})
	var celda: Array = perfil.get("celda", [32, 32])
	var direcciones: Array = perfil.get("direcciones", DIRECCIONES_POR_DEFECTO)
	var anims: Dictionary = (perfil.get("animaciones", {}) as Dictionary).duplicate(true)
	anims.merge(def.get("animaciones", {}), true)
	var marcos := SpriteFrames.new()
	marcos.remove_animation("default")
	for nombre in anims:
		var a: Dictionary = anims[nombre]
		if String(nombre).begins_with("_"): continue
		var ruta := String(a.get("hoja", def.get("hoja", "")))
		if not ResourceLoader.exists(ruta): continue
		var tex: Texture2D = load(ruta)
		var cw := int((a.get("celda", celda) as Array)[0]); var ch := int((a.get("celda", celda) as Array)[1])
		for fila in direcciones.size():
			var clave := "%s_%s" % [nombre, direcciones[fila]]
			marcos.add_animation(clave)
			marcos.set_animation_speed(clave, float(a.get("fps", 8)))
			marcos.set_animation_loop(clave, bool(a.get("bucle", true)))
			for f in a.get("frames", [0]):
				var at := AtlasTexture.new()
				at.atlas = tex
				at.region = Rect2(int(f) * cw, fila * ch, cw, ch)
				marcos.add_frame(clave, at)
		if a.has("tras"): _tras[nombre] = float(a["tras"])
	sprite_frames = marcos
	parado(dir)

func reproducir(nueva: String, direccion: String = "") -> void:
	if direccion != "": dir = direccion
	accion = nueva
	_quieto = 0.0
	var clave := "%s_%s" % [nueva, dir]
	if not sprite_frames or not sprite_frames.has_animation(clave):
		clave = "parado_%s" % dir
	if animation != clave or not is_playing(): play(clave)

func parado(direccion: String = "") -> void: reproducir("parado", direccion)

func _process(delta: float) -> void:
	if accion != "parado" or _tras.is_empty(): return
	_quieto += delta
	for nombre in _tras:
		if _quieto >= float(_tras[nombre]) and sprite_frames.has_animation("%s_%s" % [nombre, dir]):
			var clave := "%s_%s" % [nombre, dir]
			if animation != clave: play(clave)

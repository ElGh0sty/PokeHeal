extends Node
## Carga los datos del juego desde res://datos/*.json y ofrece utilidades de lectura.
## Para añadir Pokémon, movimientos u objetos basta con editar los JSON.

var especies: Dictionary = {}
var movimientos: Dictionary = {}
var objetos: Dictionary = {}
var entrenadores: Dictionary = {}
var combate_fondos: Dictionary = {}
var combate_ui: Dictionary = {}
var sprites_pokemon: Dictionary = {}
var tipos: Dictionary = {}
var niveles: Dictionary = {}
var _ruta_mapa: Dictionary = {}     # id de mapa -> carpeta del nivel que lo contiene
var _cache_tex: Dictionary = {}

func _ready() -> void:
	especies = leer_json("res://datos/especies.json")
	movimientos = leer_json("res://datos/movimientos.json")
	objetos = leer_json("res://datos/objetos.json")
	entrenadores = leer_json("res://datos/entrenadores.json")
	niveles = leer_json("res://datos/niveles.json")
	for carpeta in DirAccess.get_directories_at("res://datos/niveles"):
		var base := "res://datos/niveles/" + carpeta
		for f in DirAccess.get_files_at(base + "/mundo"):
			if f.ends_with(".json"): _ruta_mapa[f.get_basename()] = base
		var ent := leer_json(base + "/entrenadores.json")
		for k in ent:
			if entrenadores.has(k): push_warning("Entrenador repetido: " + String(k))
			entrenadores[k] = ent[k]
	combate_fondos = leer_json("res://datos/combate_fondos.json")
	combate_ui = leer_json("res://datos/combate_ui.json")
	sprites_pokemon = leer_json("res://datos/sprites_pokemon.json")
	tipos = leer_json("res://datos/tipos.json")

func leer_json(ruta: String) -> Dictionary:
	if not FileAccess.file_exists(ruta):
		push_error("No existe el archivo de datos: " + ruta)
		return {}
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(ruta))
	if d == null:
		push_error("JSON inválido: " + ruta)
		return {}
	return d

func especie(id: String) -> Dictionary: return especies.get(id, {})
func movimiento(id: String) -> Dictionary: return movimientos.get(id, {})
func objeto(id: String) -> Dictionary: return objetos.get(id, {})
func nombre_tipo(t: String) -> String: return tipos.get("nombres", {}).get(t, t)

func cargar_mapa(id: String) -> Dictionary: return leer_json("%s/mapas/%s.json" % [_ruta_mapa.get(id, "res://datos"), id])
func cargar_mundo(id: String) -> Dictionary: return leer_json("%s/mundo/%s.json" % [_ruta_mapa.get(id, "res://datos"), id])

## Textura de una tira de 2 fotogramas (frente/espalda) para un Pokémon.
## Medidas del sprite (generadas por tools/medir_sprites.py): {"pies": fila del último píxel, "cortado": bool}.
func medidas_sprite(especie_id: String, lado: String) -> Dictionary:
	return sprites_pokemon.get(especie_id, {}).get(lado, {"pies": 80, "cortado": true})

func fotogramas_pokemon(especie_id: String, lado: String) -> Array:
	var clave := especie_id + lado
	if _cache_tex.has(clave): return _cache_tex[clave]
	var ruta := "res://assets/pokemon/%s/%s.png" % [especie_id, lado]
	var res: Array = []
	if ResourceLoader.exists(ruta):
		var tex: Texture2D = load(ruta)
		for i in 2:
			var a := AtlasTexture.new()
			a.atlas = tex
			a.region = Rect2(80 * i, 0, 80, 80)
			res.append(a)
	_cache_tex[clave] = res
	return res

func textura(ruta: String) -> Texture2D:
	if _cache_tex.has(ruta): return _cache_tex[ruta]
	var t: Texture2D = load(ruta) if ResourceLoader.exists(ruta) else null
	_cache_tex[ruta] = t
	return t

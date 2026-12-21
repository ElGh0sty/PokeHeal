extends Node
## Guardar y cargar la partida en user://partida.json.

const RUTA := "user://partida.json"

func existe() -> bool: return FileAccess.file_exists(RUTA)

func guardar() -> bool:
	var f := FileAccess.open(RUTA, FileAccess.WRITE)
	if f == null: return false
	f.store_string(JSON.stringify(Juego.serializar(), "\t"))
	return true

func cargar() -> bool:
	if not existe(): return false
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(RUTA))
	if not (d is Dictionary): return false
	Juego.cargar(d)
	return true

func borrar() -> void:
	if existe(): DirAccess.remove_absolute(ProjectSettings.globalize_path(RUTA))

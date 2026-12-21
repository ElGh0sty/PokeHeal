extends Node
## Música por mapa y efectos de sonido. Si falta un archivo no pasa nada (se ignora).

var _musica := AudioStreamPlayer.new()
var _efectos: Array[AudioStreamPlayer] = []
var _actual := ""

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_musica)
	for i in 6:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_efectos.append(p)
	Accesibilidad.cambio.connect(_aplicar_volumen)
	_aplicar_volumen()

func _aplicar_volumen() -> void:
	_musica.volume_db = linear_to_db(maxf(Accesibilidad.volumen_musica, 0.0001))

func musica(nombre: String) -> void:
	if nombre == _actual: return
	_actual = nombre
	var ruta := "res://assets/audio/musica/%s.ogg" % nombre
	if nombre == "" or not ResourceLoader.exists(ruta):
		_musica.stop()
		return
	var s: AudioStreamOggVorbis = load(ruta)
	s.loop = true
	_musica.stream = s
	_musica.play()

func sfx(nombre: String) -> void:
	var ruta := "res://assets/audio/efectos/%s.wav" % nombre
	if not ResourceLoader.exists(ruta): return
	for p in _efectos:
		if not p.playing:
			p.stream = load(ruta)
			p.volume_db = linear_to_db(maxf(Accesibilidad.volumen_efectos, 0.0001))
			p.play()
			return

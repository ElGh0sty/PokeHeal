class_name Criatura
extends RefCounted
## Un Pokémon concreto (de un jugador o rival): especie, nivel, PS, movimientos y experiencia.

const IV := 15
var especie: String = "001"
var apodo: String = ""
var nivel: int = 5
var experiencia: int = 0
var hp: int = 1
var stats: Dictionary = {}                 # hp, atq, def, atqe, defe, vel
var movs: Array = []                       # [{id, pp, pp_max}]
var etapas: Dictionary = {}                # modificadores de combate (-6..+6), se reinician al salir

static func crear(especie_id: String, nivel_: int) -> Criatura:
	var c := Criatura.new()
	c.especie = especie_id
	c.nivel = nivel_
	c.experiencia = exp_para_nivel(nivel_)
	c.calcular_stats()
	c.hp = c.stats["hp"]
	c.movs = []
	for par in Datos.especie(especie_id).get("aprende", []):
		if int(par[0]) <= nivel_:
			c.aprender(String(par[1]), false)
	return c

static func exp_para_nivel(n: int) -> int:
	return n * n * n

func nombre() -> String:
	return apodo if apodo != "" else Datos.especie(especie).get("nombre", "???")

func tipos() -> Array: return Datos.especie(especie).get("tipos", ["normal"])

func calcular_stats() -> void:
	var b: Dictionary = Datos.especie(especie).get("base", {})
	var anterior: int = int(stats.get("hp", 0))
	var nuevo := {}
	nuevo["hp"] = int(floor((2.0 * int(b.get("hp", 40)) + IV) * nivel / 100.0)) + nivel + 10
	for k in ["atq", "def", "atqe", "defe", "vel"]:
		nuevo[k] = int(floor((2.0 * int(b.get(k, 40)) + IV) * nivel / 100.0)) + 5
	stats = nuevo
	if anterior > 0:
		hp = clampi(hp + (nuevo["hp"] - anterior), 1 if hp > 0 else 0, nuevo["hp"])

func hp_max() -> int: return int(stats["hp"])
func debilitado() -> bool: return hp <= 0
func fraccion_hp() -> float: return float(hp) / float(maxi(hp_max(), 1))

func recibir_dano(d: int) -> int:
	var real := mini(d, hp)
	hp -= real
	return real

func curar(cantidad: int) -> int:
	var antes := hp
	hp = mini(hp + cantidad, hp_max())
	return hp - antes

func curar_todo() -> void:
	hp = hp_max()
	for m in movs: m["pp"] = m["pp_max"]
	etapas = {}

func reiniciar_etapas() -> void:
	etapas = {"atq": 0, "def": 0, "atqe": 0, "defe": 0, "vel": 0}

func etapa(k: String) -> int: return int(etapas.get(k, 0))

func cambiar_etapa(k: String, delta: int) -> int:
	var antes := etapa(k)
	etapas[k] = clampi(antes + delta, -6, 6)
	return int(etapas[k]) - antes

func stat_efectivo(k: String) -> float:
	var e := etapa(k)
	var mult: float = (2.0 + e) / 2.0 if e >= 0 else 2.0 / (2.0 - e)
	return float(stats[k]) * mult

func tiene_movimiento(id: String) -> bool:
	for m in movs:
		if m["id"] == id: return true
	return false

## Añade un movimiento si hay hueco. Devuelve true si se aprendió.
func aprender(id: String, forzar: bool = false) -> bool:
	if tiene_movimiento(id): return false
	if movs.size() >= 4: return false
	var pp: int = int(Datos.movimiento(id).get("pp", 10))
	movs.append({"id": id, "pp": pp, "pp_max": pp})
	return true

func olvidar_y_aprender(indice: int, id: String) -> void:
	var pp: int = int(Datos.movimiento(id).get("pp", 10))
	movs[indice] = {"id": id, "pp": pp, "pp_max": pp}

func exp_siguiente() -> int: return exp_para_nivel(nivel + 1)

## Suma experiencia. Devuelve una lista de subidas: [{nivel, nuevos: [ids de movimientos por aprender]}]
func ganar_exp(cantidad: int) -> Array:
	var subidas: Array = []
	experiencia += cantidad
	while nivel < 100 and experiencia >= exp_para_nivel(nivel + 1):
		nivel += 1
		calcular_stats()
		var nuevos: Array = []
		for par in Datos.especie(especie).get("aprende", []):
			if int(par[0]) == nivel and not tiene_movimiento(String(par[1])):
				nuevos.append(String(par[1]))
		subidas.append({"nivel": nivel, "nuevos": nuevos})
	return subidas

func puede_evolucionar() -> String:
	var ev: Dictionary = Datos.especie(especie).get("evolucion", {})
	if ev.is_empty(): return ""
	return String(ev["a"]) if nivel >= int(ev["nivel"]) else ""

func evolucionar(a: String) -> void:
	var era_apodo: bool = apodo != "" and apodo != Datos.especie(especie).get("nombre", "")
	especie = a
	if not era_apodo: apodo = ""
	calcular_stats()

func a_dict() -> Dictionary:
	return {"especie": especie, "apodo": apodo, "nivel": nivel, "exp": experiencia, "hp": hp, "movs": movs.duplicate(true)}

static func desde_dict(d: Dictionary) -> Criatura:
	var c := Criatura.new()
	c.especie = String(d.get("especie", "001"))
	c.apodo = String(d.get("apodo", ""))
	c.nivel = int(d.get("nivel", 5))
	c.experiencia = int(d.get("exp", exp_para_nivel(c.nivel)))
	c.calcular_stats()
	c.hp = clampi(int(d.get("hp", c.stats["hp"])), 0, c.hp_max())
	c.movs = []
	for m in d.get("movs", []):
		c.movs.append({"id": String(m["id"]), "pp": int(m["pp"]), "pp_max": int(m["pp_max"])})
	return c

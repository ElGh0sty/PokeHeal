class_name LogicaCombate
extends RefCounted
## Fórmulas puras del combate (sin interfaz): se pueden probar sin abrir ninguna escena.

static func efectividad(tipo_mov: String, tipos_def: Array) -> float:
	var tabla: Dictionary = Datos.tipos.get("tabla", {})
	var m := 1.0
	for t in tipos_def:
		m *= float(tabla.get(tipo_mov, {}).get(t, 1.0))
	return m

static func categoria(mov: Dictionary) -> String:
	if int(mov.get("poder", 0)) <= 0: return "estado"
	return "especial" if mov.get("tipo", "normal") in Datos.tipos.get("especiales", []) else "fisico"

## Devuelve {dano, efectividad, critico}. `azar` permite fijar el número aleatorio en las pruebas (0.85 a 1.0).
static func calcular_dano(atacante: Criatura, defensor: Criatura, mov: Dictionary, azar: float = -1.0, critico: int = -1) -> Dictionary:
	var poder: int = int(mov.get("poder", 0))
	var ef := efectividad(String(mov.get("tipo", "normal")), defensor.tipos())
	if poder <= 0: return {"dano": 0, "efectividad": 1.0, "critico": false}
	if ef == 0.0: return {"dano": 0, "efectividad": 0.0, "critico": false}
	var esp := categoria(mov) == "especial"
	var a := atacante.stat_efectivo("atqe" if esp else "atq")
	var d := defensor.stat_efectivo("defe" if esp else "def")
	var base := ((2.0 * atacante.nivel / 5.0 + 2.0) * poder * a / d) / 50.0 + 2.0
	var es_crit := (critico == 1) if critico >= 0 else (randi() % 16 == 0)
	if es_crit: base *= 2.0
	if String(mov.get("tipo", "")) in atacante.tipos(): base *= 1.5
	base *= ef
	base *= azar if azar > 0.0 else randf_range(0.85, 1.0)
	return {"dano": maxi(1, int(base)), "efectividad": ef, "critico": es_crit}

## Probabilidad de captura (fórmula simplificada de 3.ª generación). Devuelve sacudidas: 0..3, o 4 = capturado.
static func intentar_captura(objetivo: Criatura, ratio_bola: float, forzar: bool = false) -> int:
	var tasa: float = float(Datos.especie(objetivo.especie).get("captura", 45))
	var mx := float(objetivo.hp_max())
	var a := ((3.0 * mx - 2.0 * objetivo.hp) * tasa * ratio_bola) / (3.0 * mx)
	if forzar or a >= 255.0: return 4
	var b := 1048560.0 / sqrt(sqrt(16711680.0 / maxf(a, 1.0)))
	var sacudidas := 0
	for i in 4:
		if randf() * 65535.0 < b: sacudidas += 1
		else: break
	return sacudidas

static func puede_huir(vel_jugador: int, vel_rival: int, intentos: int) -> bool:
	if vel_jugador >= vel_rival: return true
	var f := int(floor(vel_jugador * 128.0 / maxf(vel_rival, 1.0))) + 30 * intentos
	return (randi() % 256) < (f % 256)

static func exp_ganada(derrotado: Criatura, es_entrenador: bool) -> int:
	var base: int = int(Datos.especie(derrotado.especie).get("exp_base", 50))
	return int(float(base) * derrotado.nivel / 7.0 * (1.5 if es_entrenador else 1.0))

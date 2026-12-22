extends RefCounted
## hero_mana.gd — A BARRA DE MANA (2026-09-26): um recurso só pro que o herói
## faz. Enche 1 pip a cada `seconds_per_pip` de combate; INTERROMPER custa 4,
## skill 1 custa 1, skill 2 custa 2. Preload, não class_name.
## ver docs/notas/match__hero_mana.md#cabecalho
const DEFAULT_TUNING = preload("res://tuning/hero_mana_tuning.tres")
const HomeBase = preload("res://scripts/heroes/base/hero_base.gd")

var game: Node2D
var tuning
## time -> mana em pips (float: a parte quebrada é o pip enchendo).
var _mana := {"blue": 0.0, "red": 0.0}
## Mana pública antes do DEFENDER; acompanha a regeneração, até o bloqueio/cancelamento.
var _concealed_mana := {"blue": -1.0, "red": -1.0}


func _init(match_node: Node2D, custom_tuning: Resource = null) -> void:
	game = match_node
	tuning = custom_tuning if custom_tuning != null else DEFAULT_TUNING
	for team in ["blue", "red"]:
		_mana[team] = float(mini(int(tuning.start_pips), int(tuning.max_pips)))


static func enabled() -> bool:
	return bool(DEFAULT_TUNING.get("enabled"))


func max_pips() -> int:
	return int(tuning.max_pips)


## Mana em pips, com a fração do que está enchendo.
func value(team: String) -> float:
	return float(_mana.get(team, 0.0))


## Saldo visível ao rival, inclusive quando a IA observa o dono local no solo.
func public_value(team: String) -> float:
	var concealed := float(_concealed_mana.get(team, -1.0))
	return concealed if concealed >= 0.0 else value(team)


## Só apresentação: o dono vê o saldo real; o rival não vê o pagamento secreto da defesa.
func shown_value(team: String) -> float:
	if team == game._local_build_team():
		return value(team)
	var health = game.tower_health
	var guard = health.guard if health != null else null
	if guard != null and (guard.armed(team) or guard.guarding(team)) and float(_concealed_mana[team]) >= 0.0:
		return float(_concealed_mana[team])
	return value(team)


func shown_full(team: String) -> bool:
	return shown_value(team) >= float(max_pips()) - 0.0001


func spend_concealed(team: String, cost: int) -> void:
	_concealed_mana[team] = value(team)
	_mana[team] = maxf(0.0, value(team) - float(cost))


func reveal(team: String) -> void:
	_concealed_mana[team] = -1.0


## Pips CHEIOS (o que dá pra gastar).
func pips(team: String) -> int:
	return int(floor(value(team) + 0.0001))


func has(team: String, cost: int) -> bool:
	return pips(team) >= cost


func full(team: String) -> bool:
	return value(team) >= float(max_pips()) - 0.0001


func spend(team: String, cost: int) -> void:
	_mana[team] = maxf(0.0, value(team) - float(cost))
	if float(_concealed_mana[team]) >= 0.0:
		_concealed_mana[team] = maxf(0.0, float(_concealed_mana[team]) - float(cost))


func set_pips(team: String, amount: float) -> void:
	_mana[team] = clampf(amount, 0.0, float(max_pips()))


## HOST, todo quadro de simulação, só com o combate rodando (MatchLoop).
func tick(delta: float) -> void:
	if not tuning.enabled or delta <= 0.0 or game.game_over:
		return
	if game.combat_phase == null or not game.combat_phase.running():
		return
	var gain: float = delta / maxf(float(tuning.seconds_per_pip), 0.05)
	for team in ["blue", "red"]:
		if bool(tuning.get("home_only")) and not resting(team):
			continue
		# +MANA medita (dobrado) / +OURO minera (parada), ver hero_home_task.gd.
		var mult: float = game.hero_home_task.regen_mult(team) if game.hero_home_task != null else 1.0
		_mana[team] = minf(value(team) + gain * mult, float(max_pips()))
		if float(_concealed_mana[team]) >= 0.0:
			_concealed_mana[team] = minf(float(_concealed_mana[team]) + gain * mult, float(max_pips()))


## O herói de `team` está descansando em casa? (na célula da casa, sem ordem andando)
## É a única hora que a mana enche com `home_only`. Vale no cliente pelo retrato.
func resting(team: String) -> bool:
	if game._hero_cell(team) != HomeBase.home_cell(game, team):
		return false
	var active: Dictionary = game.blue_active if team == "blue" else game.red_active
	var path: Array = game.blue_path if team == "blue" else game.red_path
	return active.is_empty() and path.is_empty()


func net_state() -> Dictionary:
	return {"mana_b": snappedf(value("blue"), 0.01), "mana_r": snappedf(value("red"), 0.01),
		"mana_hidden_b": snappedf(float(_concealed_mana["blue"]), 0.01),
		"mana_hidden_r": snappedf(float(_concealed_mana["red"]), 0.01)}


func load_net_state(snap: Dictionary) -> void:
	_mana["blue"] = float(snap.get("mana_b", value("blue")))
	_mana["red"] = float(snap.get("mana_r", value("red")))
	_concealed_mana["blue"] = float(snap.get("mana_hidden_b", -1.0))
	_concealed_mana["red"] = float(snap.get("mana_hidden_r", -1.0))

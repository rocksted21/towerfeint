extends RefCounted
## hero_field.gd — O HERÓI EM CAMPO (2026-09-26). Todo combate o herói desce
## pra lane como tropa forte (a mesma unidade do ULTIMATE, ver HeroLaneUnit);
## morreu, fica `down_beats` viradas fora. Com a chave ligada, INTERROMPER e
## MENTIR dormem e a obra sobe sem o herói do lado.
## Preload (sem class_name) de propósito: quem pergunta usa game.hero_field_on().
## ver docs/notas/match__hero_field.md#cabecalho
const DEFAULT_TUNING = preload("res://tuning/hero_field_tuning.tres")

var game: Node2D
var tuning
## time -> virada em que ele morreu em campo (-99 = nunca).
var _down_beat := {"blue": -99, "red": -99}
## time -> virada em que ele já desceu (uma descida por combate).
var _deployed_beat := {"blue": -99, "red": -99}


func _init(match_node: Node2D, custom_tuning: Resource = null) -> void:
	game = match_node
	tuning = custom_tuning if custom_tuning != null else DEFAULT_TUNING


## A chave do modo. Estática porque a HUD pergunta antes da partida montar.
static func enabled() -> bool:
	return bool(DEFAULT_TUNING.get("enabled"))


## Está fora por ter morrido? Vale da virada da morte até `down_beats` depois.
func down(team: String) -> bool:
	if not tuning.enabled:
		return false
	var since: int = int(game.beat) - int(_down_beat.get(team, -99))
	return since >= 0 and since <= int(tuning.down_beats)


## HOST, todo quadro de simulação (MatchLoop, logo depois do CombatPhase.tick).
## ver docs/notas/match__hero_field.md#descida
func tick() -> void:
	if not tuning.enabled or game.game_over or game.hero_lane_unit == null:
		return
	var combat = game.combat_phase
	if combat == null or not combat.running() or combat.settling():
		return
	if combat.elapsed() < float(tuning.deploy_delay_seconds):
		return
	if game.turn_zero_system != null and game.turn_zero_system.holding_time():
		return
	for team in ["blue", "red"]:
		if int(_deployed_beat[team]) == int(game.beat) or down(team):
			continue
		_deployed_beat[team] = int(game.beat)
		# Já em campo (ou o ULTIMATE vai pô-lo lá no fim do show): conta como a
		# descida desta virada, senão ele voltaria sozinho depois de pontuar.
		if game.hero_lane_unit.deployed(team):
			continue
		if game.hero_ultimate_system != null and game.hero_ultimate_system.is_showing(team):
			continue
		game.hero_lane_unit.deploy(team, HeroUltimateBand.threat_band(game, team))


## HeroLaneUnit._finish: saiu de campo. Só a MORTE deixa ele de fora.
func on_unit_finished(team: String, reason: String) -> void:
	if tuning.enabled and reason == "death":
		_down_beat[team] = int(game.beat)


func net_state() -> Dictionary:
	return {"hf_down": _down_beat.duplicate()}


func load_net_state(snap: Dictionary) -> void:
	var raw: Variant = snap.get("hf_down")
	if raw is Dictionary:
		for team in ["blue", "red"]:
			_down_beat[team] = int((raw as Dictionary).get(team, _down_beat[team]))

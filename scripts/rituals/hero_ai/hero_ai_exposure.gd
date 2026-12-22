extends RefCounted
## Estimativa do caminho e do tempo de ataque, usada pela IA e pelo indicador de torre.
## ver docs/notas/rituals__hero_ai__hero_ai_exposure.md
const ASSAULT = preload("res://tuning/tower_assault_tuning.tres")
const HOME = preload("res://tuning/hero_home_task_tuning.tres")
const Charge = preload("res://scripts/towers/assault_charge.gd")
const SwingClock = preload("res://scripts/heroes/hero_swing_clock.gd")
const NONE := Vector2i(-1, -1)

var game: Node2D


func _init(match_node: Node2D) -> void:
	game = match_node


## Mantém a camada de aviso compatível; o teste desativado não expõe heróis.
func window_seconds(team: String = "blue") -> float:
	if not bool(HOME.enabled):
		return 0.0
	var home = game.hero_home_task
	if home == null or not home.locked(team, true):
		return 0.0
	var left: float = maxf(home.seconds_left(team), 0.0)
	var mana = game.hero_mana
	if not HOME.meditate_ends_when_full or mana == null or not mana.tuning.enabled:
		return left
	var missing: float = maxf(float(mana.max_pips()) - float(mana.public_value(team)), 0.0)
	var rate: float = maxf(float(mana.tuning.seconds_per_pip), 0.05)
	var mult: float = maxf(float(home.regen_mult(team)), 0.0)
	return minf(left, missing * rate / mult) if mult > 0.0 else left


## Consulta hipotética, sem mover/pagar: {} quando o ataque não tem destino legal.
func estimate(cell: Vector2i, attacker: String = "red") -> Dictionary:
	var ta = game.tower_assault
	if ta == null or not ta.can_target(attacker, cell) or game.ritual_system == null:
		return {}
	var order: Dictionary = ta.order_for(cell)
	var stand: Vector2i = ta._vertical_stand(attacker, order)
	if stand == NONE and not bool(ASSAULT.assault_vertical_only):
		stand = game.ritual_system._find_free_adjacent_cell(attacker, order)
	if stand == NONE:
		return {}
	var here: Vector2i = game._hero_cell(attacker)
	var path: Array[Vector2i] = game._manhattan_path(here, stand)
	var travel: float = float(path.size()) * maxf(float(game.HERO_STEP_TIME), 0.0)
	var charge: float
	if Charge.on():
		var facing: String = game._facing_from_vector(Vector2(cell - stand))
		var timeline: Dictionary = Charge.timeline(game, game._hero_id_for_team(attacker), facing)
		charge = float(timeline.impact_at)
	else:
		charge = SwingClock.impact_delay(game, game._hero_id_for_team(attacker), float(game.SPRITE_FPS))
	var impact: float = maxf(float(ASSAULT.warn_seconds), 0.0) + travel + charge
	var cutoff: float = maxf(float(ASSAULT.guard_click_cutoff), 0.0) \
		if ASSAULT.guard_enabled and Charge.on() else 0.0
	return {"stand": stand, "path_seconds": travel, "impact_seconds": impact,
		"defense_deadline_seconds": maxf(impact - cutoff, 0.0)}

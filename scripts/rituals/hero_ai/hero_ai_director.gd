extends RefCounted
## Arbitragem da IA por herói, com postura e memória de pressão. ver docs/notas/rituals__hero_ai.md
const TUNING = preload("res://tuning/hero_ai_tuning.tres")
const ASSAULT = preload("res://tuning/tower_assault_tuning.tres")
const Board = preload("res://scripts/rituals/hero_ai/hero_ai_board.gd")
const Memory = preload("res://scripts/rituals/hero_ai/hero_ai_memory.gd")
const Build = preload("res://scripts/rituals/hero_ai/hero_ai_build.gd")
const Skill = preload("res://scripts/rituals/ai_hero_skill.gd")
const Economy = preload("res://scripts/rituals/hero_ai/hero_ai_economy.gd")
const Exposure = preload("res://scripts/rituals/hero_ai/hero_ai_exposure.gd")
const ActionLocks = preload("res://scripts/match/action_locks.gd")
const Sabotage = preload("res://scripts/towers/tower_sabotage.gd")
const POLICIES := {
	"vampire": preload("res://scripts/rituals/hero_ai/velara_ai.gd"),
	"infernal": preload("res://scripts/rituals/hero_ai/zarak_ai.gd"),
	"orc": preload("res://scripts/rituals/hero_ai/gorlas_ai.gd"),
	"slime": preload("res://scripts/rituals/hero_ai/lumali_ai.gd"),
	"religiosos": preload("res://scripts/rituals/hero_ai/vossan_ai.gd"),
}
var game: Node2D
var board
var memory
var builder
var skill
var economy
var exposure
var policy
var style := 0
var stance := "develop"
var risk := 0.5
var last_decision := ""
var _next_scan := -1.0
var _next_stance := -1.0
var _defense_key := Vector2i(-1, -1)
var _defense_roll := 0.0
var _reaction_delay := 0.8


func _init(match_node: Node2D) -> void:
	game = match_node


func active() -> bool:
	return bool(TUNING.enabled) and MatchConfig.mode == MatchConfig.Mode.AI \
		and not MatchConfig.first_match_coached and not MatchConfig.teaching_match \
		and not MatchDebug.ai_attack_defense_only and not MatchDebug.elite_vs_porrada_test \
		and POLICIES.has(game._hero_id_for_team("red"))


func observe() -> void:
	if not active():
		return
	if policy == null:
		style = randi_range(0, 2)
		risk = randf_range(0.2, 0.8)
		policy = POLICIES[game._hero_id_for_team("red")].new(style)
		board = Board.new(game)
		memory = Memory.new()
		builder = Build.new(game)
		skill = Skill.new(game)
		economy = Economy.new(game)
		exposure = Exposure.new(game)
	var now := float(game.animation_clock)
	if now < _next_scan:
		return
	_next_scan = now + maxf(float(TUNING.observation_seconds), 0.5)
	board.observe()
	memory.observe(game, now, float(TUNING.memory_seconds))
	_update_stance(now)
	if memory.attacked != _defense_key:
		_defense_key = memory.attacked
		_defense_roll = randf()
		_reaction_delay = randf_range(float(TUNING.reaction_min_seconds), float(TUNING.reaction_max_seconds))


## Chamado após uma ação aceita, para espaçar investimentos em minas de torre.
func order_started(order: Dictionary) -> void:
	if economy != null:
		economy.note(order)


func _update_stance(now: float) -> void:
	var emergency: bool = board.danger >= float(TUNING.emergency_danger) or board.own_core < float(TUNING.defensive_core_ratio)
	if emergency and not (board.enemy_core < 0.15 and board.push > 0.75):
		stance = "defend"
		_next_stance = now + float(TUNING.stance_seconds)
		return
	if board.enemy_core < 0.2 and board.push > 0.72 and board.own_core > 0.15 and board.danger < 0.7:
		stance = "race"
		_next_stance = now + float(TUNING.stance_seconds)
		return
	if memory.heat >= 1.6 and stance != "race" and not (risk > 0.65 and board.push > 0.5 and board.own_core > 0.5):
		stance = "defend"
		_next_stance = now + float(TUNING.stance_seconds)
		return
	if now < _next_stance:
		return
	_next_stance = now + float(TUNING.stance_seconds) * randf_range(0.8, 1.2)
	var pressure: float = clampf(memory.heat / 3.0, 0.0, 1.0)
	if board.enemy_core < 0.3 and board.push > 0.5 and board.danger < 0.65:
		stance = "race"
	elif pressure > 0.3 and randf() < 0.7 - risk * 0.35:
		stance = "defend"
	elif board.danger < 0.45 and (risk > 0.6 or board.push > 0.45):
		stance = "pressure"
	else:
		stance = "develop"


func defense_due() -> bool:
	observe()
	if policy == null or memory.attacked == Vector2i(-1, -1) or not ASSAULT.ai_shields:
		return false
	var cell: Vector2i = memory.attacked
	var life: float = game.tower_health.life(cell)
	var lethal: bool = life <= game.tower_assault._damage("blue") / game.tower_health.level_life(cell)
	var chance := 0.4 + 0.24 * clampf(memory.heat / 3.0, 0.0, 1.0) + 0.15 * (1.0 - risk)
	chance += 0.2 if stance == "defend" else (-0.3 if stance == "race" else 0.0)
	# Sabotagem (1 de mana) não derruba: defender com 2 vale menos.
	if game.tower_assault.sabotaging("blue"):
		chance -= float(ASSAULT.ai_sabotage_shield_drop)
		lethal = false
	if lethal or board.own_towers.size() <= 2:
		chance = maxf(chance, 0.94 if MatchConfig.ai_is_hard() else 0.8)
	if board.own_core < 0.25:
		chance = maxf(chance, 0.9)
	if _defense_roll > clampf(chance, 0.1, 0.98):
		return false
	return float(game.animation_clock) >= memory.attack_started + _reaction_delay


func _reserve_mana() -> int:
	if stance == "pressure" and risk > 0.65 and board.danger < 0.45 and board.own_core > 0.5:
		return 0
	if memory.attacked != Vector2i(-1, -1) and stance != "race":
		return int(ASSAULT.shield_cost)
	if memory.heat > 1.2 and stance == "defend":
		return int(ASSAULT.shield_cost)
	return 0


func _emergency() -> bool:
	return board.danger >= float(TUNING.emergency_danger) \
		or (board.own_core < float(TUNING.defensive_core_ratio) and board.danger > 0.45)


func choose_order() -> Dictionary:
	observe()
	if policy == null or game.game_over or not game.red_project.is_empty() or ActionLocks.orders_wait(game, "red") or ActionLocks.guard_up(game, "red"):
		return {}
	var candidates: Array = builder.options(board, memory, policy.build_plan(board), stance)
	if _emergency():
		for candidate in candidates:
			candidate.score *= 0.65
	candidates.append_array(economy.options(board, memory, policy.build_plan(board), stance, risk, builder))
	var reserve := _reserve_mana()
	if skill.ready() and (board.mana >= game.hero_skills.mana_cost() + reserve or _emergency()):
		for candidate in policy.skill_options(board):
			if _emergency():
				candidate.score += 24.0
			if not MatchConfig.ai_is_hard():
				candidate.score *= float(TUNING.easy_skill_scale)
			candidates.append(candidate)
	_add_ultimate(candidates, reserve)
	_add_attacks(candidates, reserve)
	_add_sabotages(candidates, reserve)
	_add_capture(candidates)
	_add_other_orders(candidates)
	var choice := _choose(candidates)
	if choice.is_empty():
		return {}
	var order: Dictionary = choice.order
	last_decision = str(order.get("type", ""))
	if last_decision == "hero_skill":
		if skill.use_at(float(order.get("band", -1.0))):
			order_started(order)
			return {}
		candidates = candidates.filter(func(candidate): return str(candidate.order.get("type", "")) != "hero_skill")
		choice = _choose(candidates)
		if choice.is_empty():
			return {}
		order = choice.order
		last_decision = str(order.get("type", ""))
	builder.note(order)
	memory.note(order, float(game.animation_clock))
	_note_brain(order)
	return order


func _add_ultimate(out: Array, reserve: int) -> void:
	var ult = game.hero_ultimate_system
	if ult == null or not ult.is_available("red"):
		return
	if not ult.free_now("red") and board.mana < ult.mana_cost() + reserve and not _emergency():
		return
	for lane in board.lanes:
		if lane.enemies.is_empty():
			continue
		var urgent: bool = float(lane.danger) >= float(TUNING.emergency_danger) \
			or (board.own_core < float(TUNING.defensive_core_ratio) and float(lane.danger) > 0.45)
		var deficit: float = maxf(float(lane.enemy_power) - float(lane.friend_power), 0.0)
		if not urgent and deficit < 2.0 and not (stance == "race" and lane.allies.size() >= 2) and not ult.free_now("red"):
			continue
		var score := 48.0 + 44.0 * float(lane.danger) + 4.0 * minf(deficit, 8.0)
		if ult.free_now("red"):
			score += 28.0
		if urgent:
			score += 55.0
		if stance == "race":
			score += 22.0
		out.append({"score": score, "cost": 0, "order": {"type": "hero_ultimate", "band": float(lane.band), "cost": 0}})


func _add_attacks(out: Array, reserve: int) -> void:
	var ta = game.tower_assault
	if ta == null or not ASSAULT.enabled or not ASSAULT.ai_attacks or not ta.can_afford("red"):
		return
	if board.danger > 0.65 and stance != "race":
		return
	for cell in board.enemy_towers:
		if not ta.can_target("red", cell) or game.tower_health.shielded(cell):
			continue
		if exposure.estimate(cell).is_empty():
			continue
		if board.mana < ta.cost() + reserve:
			continue
		var life: float = game.tower_health.life(cell)
		var lethal: bool = life <= ta._damage("red") / game.tower_health.level_life(cell)
		var score := 42.0 + 24.0 * (1.0 - life) + 8.0 * risk
		score += 40.0 if lethal else 0.0
		score += 17.0 if stance in ["pressure", "race"] else 0.0
		score -= 18.0 if stance == "defend" else 0.0
		score -= float(game._hero_cell("red").distance_to(cell)) * 0.7
		if game.gold_mine != null and game.tower_system._tower_slot(cell) == "mina":
			score += 10.0 + 0.35 * float(game.gold_mine.income(game.tower_system._tower_level(cell)))
		out.append({"score": score, "cost": 0, "order": ta.order_for(cell)})


## SABOTAR (10-03): apagar torre forte/mina quando o ATAQUE não cabe na mana.
## ver docs/notas/towers__tower_sabotage.md#ia
func _add_sabotages(out: Array, reserve: int) -> void:
	var ta = game.tower_assault
	if ta == null or not Sabotage.on() or not ASSAULT.ai_attacks or not ta.can_afford("red", true):
		return
	if board.danger > 0.65 and stance != "race":
		return
	for cell in board.enemy_towers:
		if not Sabotage.can_target(game, "red", cell) or game.tower_health.shielded(cell):
			continue
		if exposure.estimate(cell).is_empty():
			continue
		if board.mana < Sabotage.cost() + reserve:
			continue
		var score: float = float(ASSAULT.ai_sabotage_score) + 6.0 * float(game.tower_system._tower_level(cell)) + 6.0 * risk
		# Sem mana pro ATAQUE, a barata é o que dá pra fazer agora.
		score += 12.0 if board.mana < ta.cost() else 0.0
		score += 10.0 if stance in ["pressure", "race"] else 0.0
		score -= 18.0 if stance == "defend" else 0.0
		score -= float(game._hero_cell("red").distance_to(cell)) * 0.7
		if game.gold_mine != null and game.tower_system._tower_slot(cell) == "mina":
			score += 8.0 + 0.35 * float(game.gold_mine.income(game.tower_system._tower_level(cell)))
		out.append({"score": score, "cost": 0, "order": ta.order_for(cell, true)})


func _add_capture(out: Array) -> void:
	if board.danger > 0.6:
		return
	for cell in game.towers:
		if game.tower_system._is_capturable_tower(cell, "red"):
			out.append({"score": 62.0, "cost": int(game.CAPTURE_COST), "order": {"type": "capture", "target": cell, "cost": int(game.CAPTURE_COST)}})


## Mantém a leitura de eventos e blefes no módulo que já os conhece.
func _add_other_orders(out: Array) -> void:
	if game.ai_brain == null:
		return
	var public_board := {"gold": board.gold, "beat": board.beat, "danger": board.danger,
		"push": board.push, "my_towers": board.own_towers, "enemy_core": board.enemy_core}
	var extras: Array[Dictionary] = []
	game.ai_brain._add_event_options(extras, public_board)
	out.append_array(extras)
	if not MatchConfig.ai_is_hard() or stance == "defend" or memory.attacked != Vector2i(-1, -1):
		return
	var physical: Array[Dictionary] = []
	for candidate in out:
		if str(candidate.order.get("slot", "")) == "mina" or board.own_mines.has(candidate.order.get("target", Vector2i(-1, -1))):
			continue
		if str(candidate.order.get("type", "")) in ["tower", "upgrade", "capture", "sell"]:
			physical.append(candidate)
	var real_count := physical.size()
	game.ai_brain._add_feint_options(physical, public_board)
	for index in range(real_count, physical.size()):
		out.append(physical[index])


func _note_brain(order: Dictionary) -> void:
	if game.ai_brain == null:
		return
	game.ai_brain.last_action_type = str(order.get("type", ""))
	if str(order.get("type", "")).begins_with("feint"):
		game.ai_brain.last_feint_beat = int(game.beat)
		game.ai_brain.last_feint_target = order.get("target", Vector2i(-1, -1))


func _choose(candidates: Array) -> Dictionary:
	var available := []
	var future := {}
	for candidate in candidates:
		var raw := float(candidate.score)
		if raw < 20.0:
			continue
		candidate["value"] = raw * randf_range(1.0 - float(TUNING.decision_noise), 1.0 + float(TUNING.decision_noise))
		if int(candidate.cost) > board.gold:
			if future.is_empty() or raw > float(future.score):
				future = candidate
			continue
		var order: Dictionary = candidate.order
		if game.ritual_system._order_requires_adjacent_cell(order) and game.ritual_system._find_free_adjacent_cell("red", order) == Vector2i(-1, -1):
			continue
		available.append(candidate)
	if available.is_empty():
		return {}
	available.sort_custom(func(a, b): return float(a.value) > float(b.value))
	var best: Dictionary = available[0]
	if not future.is_empty() and board.danger < 0.5 and memory.attacked == Vector2i(-1, -1):
		var missing: int = int(future.cost) - board.gold
		if missing <= maxi(int(game.TURN_INCOME), 1) and float(future.score) * 0.78 > float(best.score):
			return {}
	var close := []
	var margin := 0.0 if _emergency() else float(TUNING.close_choice_margin)
	for candidate in available:
		if float(candidate.value) >= float(best.value) - margin:
			close.append(candidate)
	return close.pick_random()

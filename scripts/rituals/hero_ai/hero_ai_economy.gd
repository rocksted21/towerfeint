extends RefCounted
## Economia disputa a mesma decisão das skills e da defesa. ver docs/notas/rituals__hero_ai__hero_ai_economy.md
const TUNING = preload("res://tuning/hero_ai_tuning.tres")
const COMBAT = preload("res://tuning/combat_phase_tuning.tres")
const Marked = preload("res://scripts/towers/marked_tower_lock.gd")
const NONE := Vector2i(-1, -1)

var game: Node2D
var _appetite := 0.5
var _spacing := 1.0
var _next_investment := -1.0


func _init(match_node: Node2D) -> void:
	game = match_node
	_appetite = randf_range(0.15, 0.85)
	_spacing = randf_range(0.85, 1.25)


func options(board, memory, plan: Dictionary, stance: String, risk: float, builder) -> Array:
	var out := []
	_add_mines(out, board, memory, plan, stance, risk, builder)
	return out


func _add_mines(out: Array, board, memory, plan: Dictionary, stance: String, risk: float, builder) -> void:
	var mine = game.gold_mine
	if mine == null or not mine.enabled(game) or stance in ["defend", "race"]:
		return
	if float(game.animation_clock) < _next_investment or memory.attacked != NONE:
		return
	if float(board.danger) > _num("mine_max_danger", 0.3) or float(memory.heat) > 1.1 + risk * 0.25:
		return
	var ready := 0
	for cell in board.own_towers:
		if not game.tower_system._is_tower_disabled(cell) and not TowerSell.being_sold(game, cell):
			ready += 1
	var tuning = game.economy.tuning
	if ready < int(tuning.mine_ai_min_towers):
		return
	var remaining := _remaining_income_turns(board)
	if remaining <= 0:
		return
	var cap := maxi(1, floori(float(ready) / float(maxi(int(tuning.mine_ai_towers_per_mine), 1))))
	var price: int = game.tower_system._tower_cost_for_slot("mina")
	if board.own_mines.size() < cap and int(board.gold) >= price + int(tuning.mine_ai_reserve) and _pays_back(price, mine.income(1), remaining):
		var rows: Array = game.tower_rows if game.wide_central_lane else [2, 5]
		if not game.wide_central_lane:
			if game.footer_lane_active:
				rows.append(int(game.FOOTER_FEEDER_ROW))
			if game.top_lane_active:
				rows.append(int(game.TOP_FEEDER_ROW))
		for row in rows:
			var cell: Vector2i = builder._anchor("mina", int(row), memory)
			if cell == NONE:
				continue
			var lane: Dictionary = board.lane_for(MarchBand.band_for_row(game, int(row)))
			if int(lane.towers) == 0 and not lane.enemies.is_empty():
				continue
			var score := 64.0 + _appetite * 13.0 + _profit_score(price, mine.income(1), remaining)
			score += 5.0 if stance == "develop" else -5.0
			score -= 12.0 if ready < int(plan.goal) else 0.0
			score -= float(board.own_mines.size()) * 12.0 + float(board.danger) * 35.0 + memory.pressure(cell) * 25.0
			out.append(_option(score, {"type": "tower", "target": cell, "slot": "mina", "feeder_row": int(row), "cost": price}))
	for cell in board.own_mines:
		var level: int = game.tower_system._tower_level(cell)
		if level >= 3 or game.tower_system._is_tower_disabled(cell) or TowerSell.being_sold(game, cell):
			continue
		if Marked.locked(game, cell) or (game.tower_health != null and game.tower_health.life(cell) < 0.6) or memory.pressure(cell) > 0.3:
			continue
		var cost: int = game.tower_system._tower_upgrade_cost(cell)
		var gain: int = mine.income(level + 1) - mine.income(level)
		if int(board.gold) < cost + int(tuning.mine_ai_reserve) or not _pays_back(cost, gain, remaining):
			continue
		var score := 57.0 + _appetite * 12.0 + _profit_score(cost, gain, remaining)
		score -= 15.0 if ready < int(plan.goal) else 0.0
		score -= float(board.danger) * 40.0 + float(level - 1) * 5.0
		out.append(_option(score, {"type": "upgrade", "target": cell, "slot": "mina", "cost": cost}))


func _remaining_income_turns(board) -> int:
	var limit: int = int(COMBAT.match_turn_limit) if bool(COMBAT.enabled) else 0
	return maxi(limit - int(board.beat), 0) if limit > 0 else 8


func _pays_back(cost: int, gain: int, remaining: int) -> bool:
	return gain > 0 and remaining - int(_num("mine_profit_margin_turns", 1.0)) >= ceili(float(cost) / float(gain))


func _profit_score(cost: int, gain: int, remaining: int) -> float:
	return clampf(float(gain * remaining - cost) / maxf(float(cost), 1.0) * 5.0, 0.0, 13.0)


func note(order: Dictionary) -> void:
	var now := float(game.animation_clock)
	if str(order.get("slot", "")) == "mina" and str(order.get("type", "")) in ["tower", "upgrade"]:
		_next_investment = now + _num("mine_invest_spacing_seconds", 12.0) * _spacing


func _option(score: float, order: Dictionary, candidate_cost: int = -1) -> Dictionary:
	return {"score": score, "cost": int(order.get("cost", 0)) if candidate_cost < 0 else candidate_cost, "order": order}


func _num(key: String, fallback: float) -> float:
	var value: Variant = TUNING.get(key)
	return fallback if value == null else float(value)

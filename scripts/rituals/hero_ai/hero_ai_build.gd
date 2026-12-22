extends RefCounted
## Construir/evoluir/vender com o mesmo ouro, espaço e trava do jogador.
## ver docs/notas/rituals__hero_ai.md
const TUNING = preload("res://tuning/hero_ai_tuning.tres")
const Marked = preload("res://scripts/towers/marked_tower_lock.gd")
const NONE := Vector2i(-1, -1)
var game: Node2D
var placement_bias := {}
var _last_sale := -100.0


func _init(match_node: Node2D) -> void:
	game = match_node
	for x in int(game.COLS):
		placement_bias[x] = randf_range(-0.6, 0.6)


func options(board, memory, plan: Dictionary, stance: String) -> Array:
	var out := []
	var weights: Dictionary = plan.weights
	var owned := 0
	for cell in board.own_towers:
		if cell != game.neutral_tower_cell and not game.captured_towers.has(cell):
			owned += 1
	var rows: Array = game.tower_rows.duplicate() if game.wide_central_lane else [2, 5]
	if not game.wide_central_lane:
		if game.footer_lane_active:
			rows.append(int(game.FOOTER_FEEDER_ROW))
		if game.top_lane_active:
			rows.append(int(game.TOP_FEEDER_ROW))
	for slot in weights:
		if slot == "mina":
			continue
		if slot == "especial" and (board.hero_level < 3 or owned < 2 or int(board.slots.get(slot, 0)) > 0):
			continue
		var cost: int = game.tower_system._tower_cost_for_slot(slot)
		for row in rows:
			var cell := _anchor(slot, int(row), memory)
			if cell == NONE:
				continue
			var lane: Dictionary = board.lane_for(MarchBand.band_for_row(game, int(row)))
			var score := 53.0 + float(weights[slot]) - 0.28 * float(maxi(cost - 30, 0))
			score += 25.0 if owned < 2 else (12.0 if owned < int(plan.goal) else -22.0 * float(owned - int(plan.goal) + 1))
			score += 8.0 if int(board.slots.get(slot, 0)) == 0 else -14.0 * float(board.slots[slot])
			score += 22.0 * float(lane.danger) + 12.0 / float(1 + int(lane.towers))
			if stance == "defend":
				score += 10.0 if slot in ["melee_base", "alcance"] else -4.0
			if memory.heat > 1.0:
				score += 8.0 if slot == "alcance" else 0.0
			out.append(_option(score, {"type": "tower", "target": cell, "slot": slot,
				"feeder_row": int(row), "variant": _variant(plan, slot, stance), "cost": cost}))
	for cell in board.own_towers:
		if cell == game.neutral_tower_cell or game.captured_towers.has(cell) or Marked.locked(game, cell):
			continue
		var slot: String = game.tower_system._tower_slot(cell)
		if slot == "mina":
			continue
		var lv: int = game.tower_system._tower_level(cell)
		var desired := int(plan.levels.get(slot, 3))
		if lv >= desired or lv >= 3 or TowerSell.being_sold(game, cell) or game.tower_system.state._is_tower_disabled(cell):
			continue
		var lane: Dictionary = board.tower_lane(cell)
		var cost: int = game.tower_system._tower_upgrade_cost(cell)
		var score := 57.0 + float(weights.get(slot, 0.0)) + 6.0 * float(desired - lv)
		score -= 0.24 * float(maxi(cost - 35, 0))
		score += 17.0 * float(lane.danger)
		if owned < 2:
			score -= 30.0
		if game.tower_health != null:
			var life: float = game.tower_health.life(cell)
			score += 22.0 * (1.0 - life) if stance == "defend" else -12.0 * memory.pressure(cell) * (1.0 - life)
		out.append(_option(score, {"type": "upgrade", "target": cell, "variant": _variant(plan, slot, stance), "cost": cost}))
	_add_sales(out, board, memory, stance, owned)
	return out


func _anchor(slot: String, row: int, memory) -> Vector2i:
	var size: Vector2i = game.tower_system._tower_footprint_size(slot)
	var best := NONE
	var best_score := INF
	var home: Vector2i = game._hero_cell("red")
	for x in range(int(game.red_zone_min_x()), int(game.COLS) - size.x + 1):
		var cell := Vector2i(x, game.tower_system._tower_anchor_row(slot, row))
		if not game.tower_system._is_tower_footprint_free(cell, slot):
			continue
		var risk: float = memory.pressure(cell)
		var score := float(x) * 0.25 + float(home.distance_to(cell)) * 0.15 + float(placement_bias.get(x, 0.0))
		if memory.heat > 1.0 or slot == "mina":
			score -= float(x) * 0.45
		score += risk * 8.0
		if score < best_score:
			best = cell
			best_score = score
	return best


func _variant(plan: Dictionary, slot: String, stance: String) -> String:
	var selected := str(plan.variants.get(slot, ""))
	if stance == "defend":
		selected = {"melee_base": "muralha", "alcance": "cobertura", "especial": "fortaleza"}.get(slot, selected)
	var available: Dictionary = game.TOWER_VARIANTS.get(slot, {})
	return selected if available.has(selected) else ""


func _add_sales(out: Array, board, memory, stance: String, owned: int) -> void:
	if owned <= int(TUNING.minimum_towers_after_sale) or float(game.animation_clock) - _last_sale < float(TUNING.sale_spacing_seconds):
		return
	if board.danger > 0.65 and stance != "race":
		return
	for cell in board.own_towers:
		if not TowerSell.can_sell(game, cell, "red") or game.tower_health == null:
			continue
		var life: float = game.tower_health.life(cell)
		var pressure: float = memory.pressure(cell)
		if life > float(TUNING.sell_life_ratio) or pressure < 0.3:
			continue
		var lane: Dictionary = board.tower_lane(cell)
		if float(lane.danger) > 0.5 and int(lane.towers) <= 1:
			continue
		if game._hero_id_for_team("red") == "infernal" and int(lane.call_level) == game.tower_system._tower_level(cell) and int(lane.towers) <= 1:
			continue
		var refund: int = TowerSell.refund_for(game, cell)
		if board.gold + refund < game.tower_system._tower_cost_for_slot("melee_base"):
			continue
		var score := 68.0 + 25.0 * pressure + 22.0 * (1.0 - life)
		score -= 4.0 * float(game.tower_system._tower_level(cell))
		out.append(_option(score, {"type": "sell", "target": cell, "cost": 0}))


func note(order: Dictionary) -> void:
	if str(order.get("type", "")) == "sell":
		_last_sale = float(game.animation_clock)


func _option(score: float, order: Dictionary) -> Dictionary:
	return {"score": score, "cost": int(order.get("cost", 0)), "order": order}

extends RefCounted
## Pressão pública nas torres; expira em tempo de jogo. ver docs/notas/rituals__hero_ai.md
const NONE := Vector2i(-1, -1)
var heat := 0.0
var cell_heat := {}
var attacked := NONE
var attack_started := -1.0
var _previous_hp := {}
var _last_scan := -1.0
var _sales := {}


func observe(game: Node2D, now: float, span: float) -> void:
	var dt := maxf(now - _last_scan, 0.0) if _last_scan >= 0.0 else 0.0
	_last_scan = now
	var decay := exp(-dt / maxf(span, 1.0))
	heat *= decay
	for cell in cell_heat.keys():
		cell_heat[cell] = float(cell_heat[cell]) * decay
		if float(cell_heat[cell]) < 0.03:
			cell_heat.erase(cell)
	var current := NONE
	var ta = game.tower_assault
	if ta != null:
		var active: Dictionary = game.blue_active
		var candidate: Vector2i = ta.target("blue")
		if candidate == NONE and str(active.get("type", "")) == "assault":
			candidate = active.get("target", NONE)
		if str(game.towers.get(candidate, "")) == "red" and ta.engaged("blue", candidate) and not ta.struck("blue"):
			current = candidate
	if current != attacked:
		attacked = current
		attack_started = now
		if current != NONE:
			_add(current, 1.0)
	var hp := {}
	for cell in game.towers:
		if str(game.towers[cell]) != "red" or game.tower_health == null or not game.tower_health.can_be_hit(cell):
			continue
		var life: float = game.tower_health.life(cell)
		hp[cell] = life
		var lost := maxf(float(_previous_hp.get(cell, life)) - life, 0.0)
		if lost > 0.001:
			_add(cell, lost * 2.0)
	for cell in _previous_hp:
		if hp.has(cell) or str(game.towers.get(cell, "")) == "red":
			continue
		var sold: bool = float(_sales.get(cell, -1.0)) >= now
		for order in [game.red_active, game.red_project]:
			if str(order.get("type", "")) == "sell" and order.get("target", NONE) == cell:
				sold = true
		if not sold:
			_add(cell, 0.8)
	_previous_hp = hp
	for cell in _sales.keys():
		if float(_sales[cell]) < now:
			_sales.erase(cell)


func _add(cell: Vector2i, amount: float) -> void:
	heat = minf(heat + amount, 6.0)
	cell_heat[cell] = minf(float(cell_heat.get(cell, 0.0)) + amount, 5.0)


func pressure(cell: Vector2i) -> float:
	return clampf(float(cell_heat.get(cell, 0.0)) / 3.0, 0.0, 1.0)


func note(order: Dictionary, now: float) -> void:
	if str(order.get("type", "")) == "sell":
		_sales[order.get("target", NONE)] = now + 40.0

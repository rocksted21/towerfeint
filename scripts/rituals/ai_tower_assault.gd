extends RefCounted
## ai_tower_assault.gd — a IA ATACA TORRE (2026-09-26): a cada "pensada" dela,
## com mana sobrando além da reserva do INTERROMPER, tenta a sorte e manda o
## herói bater na torre azul mais ferida. Números em tower_assault_tuning.tres
## (grupo IA). Preload, não class_name. ver docs/notas/towers__tower_assault.md#ia
const TUNING = preload("res://tuning/tower_assault_tuning.tres")
const Exposure = preload("res://scripts/rituals/hero_ai/hero_ai_exposure.gd")
const Sabotage = preload("res://scripts/towers/tower_sabotage.gd")


## A ordem de ataque da IA agora, ou {} se não vale. Sem mana pro ATAQUE, tenta a SABOTAGEM (10-03).
static func pick(game: Node2D) -> Dictionary:
	var ta = game.tower_assault
	if ta == null or not TUNING.enabled or not TUNING.ai_attacks:
		return {}
	if not ta.can_afford("red"):
		return _pick_sabotage(game)
	var mana = game.hero_mana
	var exposure := Exposure.new(game)
	var normal_allowed: bool = randf() <= float(TUNING.ai_attack_chance)
	if mana != null and mana.tuning.enabled and mana.pips("red") < ta.cost() + int(TUNING.ai_keep_mana):
		normal_allowed = false
	var best := Vector2i(-1, -1)
	var best_score := 1.0e20
	var hero: Vector2i = game._hero_cell("red")
	for cell in game.towers.keys():
		if not ta.can_target("red", cell) or game.tower_health.shielded(cell):
			continue
		if exposure.estimate(cell).is_empty():
			continue
		if not normal_allowed:
			continue
		# Menos vida DE VERDADE primeiro (nível conta); empate, a mais perto do herói. Com escudo espera.
		var real_life: float = game.tower_health.life(cell) * game.tower_health.level_life(cell)
		var score: float = real_life * 1000.0 + float(hero.distance_squared_to(cell))
		if score < best_score:
			best_score = score
			best = cell
	if best.x < 0:
		return {}
	var order: Dictionary = ta.order_for(best)
	return order


## IA simples (herói sem política): a sabotagem com o que sobrou de mana — pune quem medita
## ou, às vezes, apaga a torre de nível mais alto. ver docs/notas/towers__tower_sabotage.md#ia
static func _pick_sabotage(game: Node2D) -> Dictionary:
	var ta = game.tower_assault
	if not Sabotage.on() or not ta.can_afford("red", true):
		return {}
	var normal_allowed: bool = randf() <= float(TUNING.ai_sabotage_chance)
	var exposure := Exposure.new(game)
	var best := Vector2i(-1, -1)
	var best_score := -1.0e20
	for cell in game.towers.keys():
		if not Sabotage.can_target(game, "red", cell) or game.tower_health.shielded(cell):
			continue
		if exposure.estimate(cell).is_empty():
			continue
		if not normal_allowed:
			continue
		var score: float = float(game.tower_system._tower_level(cell)) * 10.0
		score -= float(game._hero_cell("red").distance_squared_to(cell)) * 0.01
		if score > best_score:
			best_score = score
			best = cell
	return {} if best.x < 0 else ta.order_for(best, true)

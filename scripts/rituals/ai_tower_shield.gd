extends RefCounted
## ai_tower_shield.gd — a IA DEFENDE com ESCUDO (2026-09-26): quando o herói azul
## começa a bater numa torre dela, decide UMA vez por ataque se vai defender
## (`ai_shield_chance`) e, se sim, ergue o escudo depois de `ai_shield_delay`
## segundos de pancada (reação de gente, não de robô). Preload, não class_name.
## ver docs/notas/towers__tower_assault.md#ia
const TUNING = preload("res://tuning/tower_assault_tuning.tres")

var game: Node2D
## O ataque azul que já foi julgado: [alvo, pé] — muda o alvo, julga de novo.
var _judged: Array = []
var _will_shield := false
var _hit_for := 0.0


func _init(match_node: Node2D) -> void:
	game = match_node


## HOST, a cada varredura do LiveOrders (0,25 s de jogo), só com a IA jogando.
func tick(step: float) -> void:
	var ta = game.tower_assault
	if ta == null or game.tower_health == null or not TUNING.enabled or not TUNING.ai_shields:
		return
	if game.ritual_ai != null and game.ritual_ai.uses_hero_strategy():
		var director = game.ritual_ai.hero_ai
		director.observe()
		if director.defense_due():
			game.tower_health.try_shield("red", director.memory.attacked)
		return
	if not ta.hitting("blue"):
		_judged = []
		_hit_for = 0.0
		return
	var cell: Vector2i = ta.target("blue")
	if str(game.towers.get(cell, "")) != "red":
		return
	var key: Array = [cell, game._hero_cell("blue")]
	if key != _judged:
		_judged = key
		_hit_for = 0.0
		_will_shield = randf() <= float(TUNING.ai_shield_chance)
	_hit_for += step
	if not _will_shield or _hit_for < float(TUNING.ai_shield_delay):
		return
	if game.tower_health.try_shield("red", cell):
		_will_shield = false

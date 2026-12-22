extends RefCounted
## action_locks.gd — TRAVAS ENTRE AÇÕES (2026-09-30): o herói faz UMA coisa por vez e nenhum toque
## joga mana fora sem avisar. Uma pergunta por trava; carta, IA e host online perguntam aqui.
## Chaves no tower_assault_tuning (grupo "Travas entre ações"). Preload, não class_name.
## ver docs/notas/match__action_locks.md#cabecalho

const TUNING = preload("res://tuning/tower_assault_tuning.tres")
## = HeroSkills.KEY (string direta: hero_skills puxa meio jogo no preload).
const SKILL_KEY := "hero_skill"


## Chave ligada? (`.get`: editor aberto com o recurso velho em cache lê null = ligada)
static func _on(key: String) -> bool:
	return TUNING.get(key) != false


## Herói de `team` atacando torre (indo, avisando ou carregando)?
static func attacking(game: Node2D, team: String) -> bool:
	if game.tower_assault == null:
		return false
	if game.tower_assault.busy(team):
		return true
	var active: Dictionary = game.blue_active if team == "blue" else game.red_active
	return str(active.get("type", "")) == "assault"


## Herói de `team` na lane pelo ULTIMATE (a skill também desce, mas não conta).
static func ult_on_lane(game: Node2D, team: String) -> bool:
	var lane = game.hero_lane_unit
	if lane == null or not lane.deployed(team):
		return false
	return not lane.unit(team).has(SKILL_KEY)


## DEFESA armada ou de guarda?
static func guard_up(game: Node2D, team: String) -> bool:
	var guard = game.tower_health.guard if game.tower_health != null else null
	return guard != null and (guard.armed(team) or guard.guarding(team))


## DEFESA apagada: o herói está no ULT (defender tiraria ele da lane e os 5 de mana sumiam).
## ver docs/notas/match__action_locks.md#ult-x-defesa
static func defense_blocked(game: Node2D, team: String) -> bool:
	return meditating(game, team, true) or (_on("ult_blocks_defense") and ult_on_lane(game, team))


## ULTIMATE apagado: atacando torre, ou com a DEFESA armada/de guarda.
## ver docs/notas/match__action_locks.md#ult-apagado
static func ult_blocked(game: Node2D, team: String) -> bool:
	if meditating(game, team):
		return true
	if _on("attack_holds_orders") and attacking(game, team):
		return true
	return _on("ult_blocks_defense") and guard_up(game, team)


## Carta ATAQUE apagada: herói na lane (skill ou ULT) — antes ela acendia e virava fila escondida.
static func attack_blocked(game: Node2D, team: String) -> bool:
	if meditating(game, team):
		return true
	return _on("attack_needs_free_hero") and game.hero_lane_unit != null and game.hero_lane_unit.deployed(team)


## +MANA PRESO NO CAST (10-01): meditando, nada sai até acabar (ver hero_home_task.gd#preso).
static func meditating(game: Node2D, team: String, for_defense: bool = false) -> bool:
	return game.hero_home_task != null and game.hero_home_task.locked(team, for_defense)


## Ordem nova (obra, venda, enviar) ESPERA: herói batendo na torre ou na lane.
## ver docs/notas/match__action_locks.md#ordem-espera
static func orders_wait(game: Node2D, team: String) -> bool:
	if meditating(game, team):
		return true
	if _on("attack_holds_orders") and game.tower_assault != null and game.tower_assault.busy(team):
		return true
	return game.hero_lane_unit != null and game.hero_lane_unit.deployed(team)


## ULT durante a obra: ela vai pra pausa CONGELADA (sem perder progresso) em vez de rebobinar.
static func ult_keeps_obra() -> bool:
	return _on("ult_keeps_obra")

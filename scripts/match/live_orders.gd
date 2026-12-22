extends RefCounted
## live_orders.gd — SÓ COMBATE (2026-09-26). Sem janela de decisão: a ordem
## selada começa na hora, e a IA / o cliente online / o boneco da aula também
## jogam no meio da luta. A onda nova só vem com o campo limpo (CombatPhase).
## Chave: turn_phase_tuning.tres -> combat_only. Preload, não class_name.
## ver docs/notas/match__live_orders.md#cabecalho
const TUNING: TurnPhaseTuning = preload("res://tuning/turn_phase_tuning.tres")
const AiTowerAssault = preload("res://scripts/rituals/ai_tower_assault.gd")
const AiTowerShield = preload("res://scripts/rituals/ai_tower_shield.gd")
const AiHeroSkill = preload("res://scripts/rituals/ai_hero_skill.gd")
const ActionLocks = preload("res://scripts/match/action_locks.gd")

var game: Node2D
var _scan_left := 0.0
var _ai_left := 0.0


## A IA erguendo ESCUDO quando você bate numa torre dela (ver ai_tower_shield.gd).
var _ai_shield = null
## A IA usando a SKILL do herói (ver ai_hero_skill.gd).
var _ai_skill = null


func _init(match_node: Node2D) -> void:
	game = match_node
	_ai_shield = AiTowerShield.new(match_node)
	_ai_skill = AiHeroSkill.new(match_node)


## HOST, todo quadro de simulação com o mundo andando (MatchLoop). Varre a
## cada `live_scan_seconds` de JOGO — mundo congelado não conta tempo.
func tick(delta: float) -> void:
	if not TUNING.combat_only:
		return
	_ai_left -= delta
	_scan_left -= delta
	if _scan_left > 0.0:
		return
	_scan_left = TUNING.live_scan_seconds
	if not _open():
		return
	# AZUL (este aparelho): o que o jogador selou entra agora — ou fica
	# guardado, se o herói estiver ocupado / faltar ouro, e tenta de novo.
	# DEFESA EM PESSOA travada (tower_guard.gd): a ordem espera o último segundo passar.
	if game.order_sealed and not game.queued_order.is_empty() and not _guard_locked("blue"):
		game.beat_cycle.consume_blue_queued_order()
	# ESCUDO da IA: instantâneo, vale até com o herói dela ocupado.
	if not TeachingPuppet.active(game) and (game.net_match == null or not game.net_match.is_host()):
		_ai_shield.tick(TUNING.live_scan_seconds)
	_try_red()


## Defesa em pessoa travada (último segundo antes da pancada, ou de guarda): nenhuma ordem nova.
func _guard_locked(team: String) -> bool:
	return game.tower_health != null and game.tower_health.guard != null and game.tower_health.guard.locked(team)


## Dá pra pôr ordem em execução agora? As mesmas pausas que a janela respeitava.
func _open() -> bool:
	if game.game_over or game.beat_resolve_pending or game.freeze_until_ms > 0:
		return false
	if not game.capture_contest.is_empty() or not game.dual_confirm_kind.is_empty():
		return false
	if game.turn_zero_system != null and game.turn_zero_system.holding_time():
		return false
	if game.event_stage != null and game.event_stage.holding_time():
		return false
	if game.combat_intro_active():
		return false
	return game.combat_phase != null and game.combat_phase.running()


## VERMELHO: boneco da aula, cliente online ou IA — a mesma escolha do commit.
## ver docs/notas/match__live_orders.md#vermelho
func _try_red() -> void:
	if not game.red_active.is_empty() or _guard_locked("red"):
		return
	if TeachingPuppet.active(game):
		game.beat_cycle.start_red_order(TeachingPuppet.enemy_order(game))
		return
	if game.net_match != null and game.net_match.is_host():
		game.beat_cycle.start_red_order(game.net_match.host_enemy_order())
		return
	# IA: uma jogada por vez — com obra de pé ela espera, não larga o ritual.
	if not game.ritual_system._project("red").is_empty():
		return
	# Batendo numa torre azul ou na lane: espera largar (ver action_locks.gd).
	if ActionLocks.orders_wait(game, "red"):
		return
	if game.hero_stun != null and game.hero_stun.locked("red"):
		return
	var hero_strategy: bool = game.ritual_ai.uses_hero_strategy()
	if _ai_left > 0.0:
		return
	_ai_left = TUNING.ai_think_seconds
	# Nos cinco heróis, economia, defesa e punição disputam a mesma decisão.
	if hero_strategy:
		var order: Dictionary = game.ritual_system._choose_enemy_order()
		if game.beat_cycle.start_red_order(order) == "started":
			game.ritual_ai.hero_ai.order_started(order)
		return
	# MINA DE OURO (10-02): às vezes ela investe numa mina (ver gold_mine.gd#ia).
	if game.gold_mine != null:
		var mine_order: Dictionary = game.gold_mine.ai_order("red")
		if not mine_order.is_empty() and game.beat_cycle.start_red_order(mine_order) == "started":
			return
	# SKILL do herói: recarregada e com o herói livre, às vezes ela solta (ver ai_hero_skill.gd).
	if _ai_skill.try_use():
		return
	# HERÓI ATACA TORRE: com mana sobrando ela às vezes vai bater (ver ai_tower_assault.gd).
	var assault: Dictionary = AiTowerAssault.pick(game)
	if not assault.is_empty():
		game.beat_cycle.start_red_order(assault)
		return
	var started: String = game.beat_cycle.start_red_order(game.ritual_system._choose_enemy_order())

extends RefCounted
class_name RitualAI
## ritual_ai.gd — pedaço de ritual_system.gd (quebra de 2026-09-08): a IA
## FÁCIL do herói vermelho (abertura fixa + prioridade construir/evoluir/
## capturar). A IA DIFÍCIL vive à parte em scripts/rituals/ai_brain.gd.
var game: Node2D
## Estratégia por herói, compartilhada pela decisão e pela reação de defesa.
## ver docs/notas/rituals__hero_ai.md
var hero_ai

## O modo DEBUG de ataque/defesa permite uma única torre vermelha construída
## durante a partida. A trava fica mesmo se ela for destruída, para a IA não
## reconstruir sem parar enquanto o jogador testa o ataque.
var _debug_attack_defense_tower_built := false

func _init(match_node: Node2D) -> void:
	game = match_node
	hero_ai = preload("res://scripts/rituals/hero_ai/hero_ai_director.gd").new(game)


func uses_hero_strategy() -> bool:
	return hero_ai != null and hero_ai.active()

## Quantas torres a IA quer ter no chão antes de gastar ouro evoluindo o que
## já tem — dá pra alimentar as duas zonas de construção com folga.
const CoachAiMirror = preload("res://scripts/ui/first_match/coach_ai_mirror.gd")

const AI_MIN_TOWERS := 5

## Quantas torres a IA precisa ter antes do primeiro upgrade entrar na prioridade — é…
## ver docs/notas/rituals__ritual_ai.md#ai-min-towers-to-upgrade
const AI_MIN_TOWERS_TO_UPGRADE := 3

func _elite_porrada_test_active() -> bool:
	return MatchConfig.mode == MatchConfig.Mode.AI and MatchDebug.elite_vs_porrada_test


func _ai_tower_slot_allowed(slot: String) -> bool:
	if _elite_porrada_test_active():
		return slot == "melee_base"
	# A IA fica sem a torre especial por enquanto: o arquétipo ainda está em
	# balanceamento e não deve entrar nem na IA fácil nem no cérebro difícil.
	return slot != "especial"

func _ai_tower_build_allowed_this_turn() -> bool:
	if not _debug_single_tower_build_allowed():
		return false
	if _elite_porrada_test_active():
		return not _debug_porrada_tower_exists()
	return true


func _debug_single_tower_build_allowed() -> bool:
	if not MatchDebug.ai_attack_defense_only:
		return true
	if _debug_attack_defense_tower_built:
		return false
	# Se a chave for ligada no meio de uma partida, respeita qualquer torre
	# vermelha que já exista (a forja neutra capturada não conta como torre construída).
	for cell in game.towers:
		if cell != game.neutral_tower_cell and str(game.towers[cell]) == "red":
			_debug_attack_defense_tower_built = true
			return false
	return true


func note_tower_built(team: String) -> void:
	if team == "red" and MatchDebug.ai_attack_defense_only:
		_debug_attack_defense_tower_built = true


func _debug_porrada_tower_exists() -> bool:
	for cell in game.towers:
		if cell == game.neutral_tower_cell or str(game.towers.get(cell, "")) != "red":
			continue
		if game.tower_system._tower_slot(cell) == "melee_base":
			return true
	return false

func _ai_tower_build_forced_rows() -> Array[int]:
	# Vazio significa que _find_ai_tower_anchor pode avaliar todas as fileiras
	# válidas e escolher a melhor para a pressão atual. Na partida guiada ela
	# constrói na mesma metade do jogador (ver coach_ai_mirror.gd).
	return CoachAiMirror.forced_rows(game)

## 1ª TORRE SORTEADA (2026-09-24, pedido do usuário): a torre inicial do
## jogador já solta tropa ANTES de a IA decidir, e a IA escolhia a fileira pela
## pressão de tropas — ou seja, construía sempre na mesma metade que ele. Na
## primeira torre a fileira é sorteada; da segunda em diante volta a pressão.
## ver docs/notas/rituals__ritual_ai.md#primeira-torre-sorteada
var _opening_row := -1

## A fileira sorteada da 1ª torre, uma vez por partida, entre `rows`.
func opening_row(rows: Array[int]) -> int:
	if rows.is_empty():
		return -1
	if not rows.has(_opening_row):
		_opening_row = rows.pick_random()
	return _opening_row

## Fileiras da 1ª torre da IA fácil: a sorteada na frente, o resto como fallback.
func _opening_build_rows() -> Array[int]:
	var forced: Array[int] = _ai_tower_build_forced_rows()
	if not forced.is_empty():
		return forced
	var rows: Array[int] = game.tower_system._ai_tower_foot_rows()
	var pick := opening_row(rows)
	if pick >= 0:
		rows.erase(pick)
		rows.push_front(pick)
	return rows

func choose_enemy_order() -> Dictionary:
	var rs: RitualSystem = game.ritual_system
	# JUNTAR (2026-09-14, ver scripts/match/wave_hold.gd): fica ANTES de todas
	# as guardas abaixo porque não é uma ordem — não usa o herói, não gasta a
	# virada e vale até com o herói atordoado.
	_ai_consider_wave_hold()
	# Herói vermelho ainda executando a ordem passada, ou leilão aberto:
	# ninguém decide nada agora.
	if not game.red_active.is_empty() or not game.capture_contest.is_empty():
		return {}
	# ATORDOADA não joga — antes até do botão de pânico do ultimate: a
	# punição por morder blefe vale pros dois lados da mesa.
	if game.hero_stun != null and game.hero_stun.stunned("red"):
		return {}
	if uses_hero_strategy():
		return hero_ai.choose_order()
	# ─── ULTIMATE DE HERÓI (vermelho) ────────────────────────────────────── Solta o…
	# ver docs/notas/rituals__ritual_ai.md#bloco-2
	# DEBUG "IA SÓ ATAQUE E DEFESA" (ver match_debug.gd): sem ultimate.
	if game.hero_ultimate_system != null and not MatchDebug.ai_attack_defense_only \
			and game.hero_ultimate_system.ai_wants_ultimate("red"):
		return {"type": "hero_ultimate", "cost": 0}
	# ─── DIFICULDADE DIFÍCIL ────────────────────────────────────────────────
	if MatchConfig.ai_is_hard() and game.ai_brain != null and not _elite_porrada_test_active():
		return game.ai_brain.choose_order()
	# ─── DIFICULDADE FÁCIL, daqui pra baixo ────────────────────────────────
	# A IA fácil nunca larga um ritual pela metade: enquanto a barra estiver
	# de pé, a virada é dela.
	if not game.red_project.is_empty():
		return {}
	# Abertura fixa: 3 lances garantidos, na mesma ordem em toda dificuldade,
	# antes de a prioridade normal assumir (captura da torre neutra 5, melee
	# base, elite na zona sul).
	# Sem Forja (forge_tuning), o 1º lance fixo da abertura (capturá-la) some.
	if game.red_opening_stage == 0 and not game.towers.has(game.neutral_tower_cell):
		game.red_opening_stage = 1
	if game.red_opening_stage == 0:
		# O 1º lance também PAGA: com o portão de caixa no commit, uma
		# captura impagável seria descartada lá e o estágio, já avançado,
		# teria queimado o lance de graça.
		if _ai_spendable_gold() < int(game.CAPTURE_COST):
			return {}
		game.red_opening_stage = 1
		return {"type": "capture", "target": game.neutral_tower_cell, "cost": game.CAPTURE_COST}
	if game.red_opening_stage == 1:
		if not _ai_tower_build_allowed_this_turn():
			if MatchDebug.ai_attack_defense_only or _elite_porrada_test_active():
				game.red_opening_stage = 3
			else:
				return {}
		else:
			var open_gold: int = _ai_spendable_gold()
			var melee_cost: int = game.tower_system._tower_cost_for_slot("melee_base")
			if open_gold < melee_cost:
				return {}
			var melee_anchor: Vector2i = game.tower_system._find_ai_tower_anchor("melee_base", _opening_build_rows())
			if melee_anchor.x < 0:
				# Zona cheia por algum motivo — não trava a abertura pra sempre.
				game.red_opening_stage = 2
				return {}
			game.red_opening_stage = 2
			game.red_built_bonus_tower = true
			return {"type": "tower", "target": melee_anchor, "cost": melee_cost, "slot": "melee_base", "feeder_row": game.ai_tower_feeder_row}
	if game.red_opening_stage == 2:
		if MatchDebug.ai_attack_defense_only:
			# A abertura de teste precisa de uma torre para o ataque/defesa; a
			# segunda torre e os upgrades ficam desativados neste modo.
			game.red_opening_stage = 3
		elif _elite_porrada_test_active() and not _ai_tower_build_allowed_this_turn():
			# A PORRADA já subiu. Fecha a abertura sem tentar a torre ELITE.
			game.red_opening_stage = 3
		else:
			if not _ai_tower_build_allowed_this_turn():
				return {}
			var elite_gold: int = _ai_spendable_gold()
			var elite_slot := "melee_especial"
			var elite_cost: int = game.tower_system._tower_cost_for_slot(elite_slot)
			if elite_gold < elite_cost:
				return {}
			var elite_anchor: Vector2i = game.tower_system._find_ai_tower_anchor(elite_slot, _ai_tower_build_forced_rows())
			if elite_anchor.x < 0:
				game.red_opening_stage = 3
				return {}
			game.red_opening_stage = 3
			game.red_built_bonus_tower = true
			return {"type": "tower", "target": elite_anchor, "cost": elite_cost, "slot": elite_slot, "feeder_row": game.ai_tower_feeder_row}
	# A partir daqui: construir, evoluir, capturar, alternando. TODA
	# comparação de preço usa _ai_spendable_gold(), nunca game.red_gold cru —
	# ouro prometido a um INTERROMPER pendente não pode ser oferecido de novo.
	var gold: int = _ai_spendable_gold()
	# Upgrade vem ANTES de interromper/capturar na prioridade (ver _ai_upgrade_order)…
	# ver docs/notas/rituals__ritual_ai.md#upgrade-order
	var upgrade_order: Dictionary = _ai_upgrade_order(gold)
	if not upgrade_order.is_empty() and game.red_last_tower_action != "upgrade":
		game.red_last_tower_action = "upgrade"
		return upgrade_order
	# INTERROMPER e PROFANAR removidos do repertório da IA: ela não cancela
	# nem profana mais nada do jogador. Continuam existindo como ação do
	# JOGADOR HUMANO contra a IA — só a decisão da IA parou de escolhê-los.
	if game.tower_system._is_capturable_tower(game.neutral_tower_cell, "red") and not bool(game.blue_project.get("contest_winner", false)) and gold >= game.CAPTURE_COST:
		return {"type": "capture", "target": game.neutral_tower_cell, "cost": game.CAPTURE_COST}
	# Torre ANTES de upgrade enquanto o tabuleiro dela estiver vazio (menos
	# de AI_MIN_TOWERS no chão) — senão o ouro morre evoluindo a torre fixa e
	# ela nunca constrói mais nada.
	if game.tower_system._ai_tower_count() < AI_MIN_TOWERS:
		var early_order: Dictionary = _ai_tower_order(gold)
		if not early_order.is_empty():
			return early_order
	# O latch de "uma torre bônus por partida" foi removido: os três níveis
	# constroem sempre que houver ouro e espaço — quem limita é o tabuleiro
	# (_find_ai_tower_anchor devolve -1 quando o lado vermelho lota).
	var late_order: Dictionary = _ai_tower_order(gold)
	if not late_order.is_empty():
		return late_order
	# Construir não deu: o upgrade que tinha perdido a vez assume aqui, em
	# vez de a IA queimar a batida sem fazer nada.
	if not upgrade_order.is_empty():
		game.red_last_tower_action = "upgrade"
		return upgrade_order
	# WAVE continua fora do repertório da IA (só o jogador compra). Nenhuma
	# ação possível nesta virada: passa a vez.
	return {}

## Uma torre azul que o vermelho pode profanar agora — (-1,-1) quando não há
## nenhuma. Sem chamador hoje (PROFANAR saiu do repertório da IA); mantida
## como código morto inofensivo, não uma ação viva.
func _pick_profanable_blue_tower() -> Vector2i:
	for cell in game.towers:
		if game.tower_system._is_profanable_tower(cell, "red"):
			return cell
	return Vector2i(-1, -1)

## Ouro que a IA pode REALMENTE comprometer numa ordem nova.
## ver docs/notas/rituals__ritual_ai.md#ai-spendable-gold
func _ai_spendable_gold() -> int:
	var reserved := 0
	var pending: Dictionary = game.ritual_system._pending_interrupt("red")
	if not pending.is_empty():
		reserved = int(pending.get("cost", game.INTERRUPT_COST))
	return game.red_gold - reserved

## Ordem de construção da IA, ou {} se faltou ouro ou não coube nenhuma
## torre. Consultada em dois pontos: antes dos upgrades (enquanto tem menos
## de AI_MIN_TOWERS) e de novo no fim, com a sobra.
func _ai_tower_order(gold: int) -> Dictionary:
	if not _ai_tower_build_allowed_this_turn():
		return {}
	var ai_slot: String = game.tower_system._pick_ai_tower_slot()
	if not _ai_tower_slot_allowed(ai_slot):
		return {}
	var ai_cost: int = game.tower_system._tower_cost_for_slot(ai_slot)
	if gold < ai_cost:
		return {}
	var ai_anchor: Vector2i = game.tower_system._find_ai_tower_anchor(ai_slot, _ai_tower_build_forced_rows())
	if ai_anchor.x < 0:
		return {}
	game.red_built_bonus_tower = true
	game.red_last_tower_action = "build"
	return {"type": "tower", "target": ai_anchor, "cost": ai_cost, "slot": ai_slot, "feeder_row": game.ai_tower_feeder_row}

## A ordem de EVOLUIR da IA, ou {} quando não há torre elegível (todas no
## nível 3) ou falta ouro. Espelha _ai_tower_order acima.
func _ai_upgrade_order(gold: int) -> Dictionary:
	if MatchDebug.ai_attack_defense_only:
		return {}
	if _elite_porrada_test_active() and _debug_porrada_tower_exists():
		return {}
	if game.tower_system._ai_tower_count() < AI_MIN_TOWERS_TO_UPGRADE:
		return {}
	var cell: Vector2i = game.tower_system._pick_ai_upgradable_tower()
	if cell.x < 0:
		return {}
	var cost: int = game.tower_system._tower_upgrade_cost(cell)
	if gold < cost:
		return {}
	return {"type": "upgrade", "target": cell, "cost": cost}

## A IA guarda a leva quando a frente DELA já está saturada: com a lane
## entupida mais um pelotão morre no mesmo ponto, e só um pico atravessa. É a
## mesma leitura que o jogador faz no olho.
## ver docs/notas/match__wave_hold.md#ia
func _ai_consider_wave_hold() -> void:
	if game.wave_hold == null or not game.wave_hold.ai_should_decide("red"):
		return
	if not game.wave_hold.available("red") or game.wave_hold.armed("red"):
		return
	var bodies := 0
	for troop in game.troops:
		if str(troop.get("team", "")) == "red":
			bodies += game.troop_system._group_count(troop)
	if bodies < game.wave_hold.tuning.ai_min_bodies:
		return
	game.wave_hold.set_armed("red", true)

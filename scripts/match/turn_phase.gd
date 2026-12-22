extends RefCounted
class_name TurnPhase
## turn_phase.gd — quem responde "o jogador pode agir AGORA?" (2026-09-06).
## ver docs/notas/match__turn_phase.md#cabecalho

const TUNING: TurnPhaseTuning = preload("res://tuning/turn_phase_tuning.tres")
const TutorialUltimateGate = preload("res://scripts/ui/first_match/tutorial_ultimate_gate.gd")

var game: Node2D

## Última virada em que uma fase de decisão esteve aberta de verdade.
## ver docs/notas/match__turn_phase.md#last-decision-beat
var _last_decision_beat := -1

## A fase de decisão estava aberta no quadro anterior? Só serve pra detectar a
## BORDA decisão -> combate em tick(). Ver _on_decision_closed.
var _was_deciding := false

## Trava de reentrância de _on_decision_closed — ver tick().
var _closing := false

## ESTA MÁQUINA já entregou a jogada desta virada?
## ver docs/notas/match__turn_phase.md#local-commit-beat
var _local_commit_beat := -1

## O dock estava LIBERADO no quadro anterior (janela aberta E leitura vencida)?
## Detecta a borda combate -> planejamento, que é quando a AÇÃO GUARDADA é
## aplicada. Ver _on_planning_opened.
var _was_planning := false


func _init(match_node: Node2D) -> void:
	game = match_node


## FASE DE DECISÃO aberta? É a janela de revelação — os dois viraram a mesma
## coisa em 2026-09-06.
func deciding() -> bool:
	return game.reveal_until_ms > 0


## SÓ COMBATE ligado? Sem janela: joga-se no meio da luta (ver live_orders.gd).
func combat_only() -> bool:
	return TUNING.combat_only


## A JANELA DESTA VIRADA FOI PULADA DE PROPÓSITO — conta como se ela tivesse…
## ver docs/notas/match__turn_phase.md#note-window-skipped
func note_window_skipped() -> void:
	_last_decision_beat = game.beat


## Chamada UMA vez por quadro, do topo de MatchUI._update_ui().
## ver docs/notas/match__turn_phase.md#tick
func tick() -> void:
	_enforce_window_deadline()
	# BANCO DE TEMPO (ver scripts/match/decision_bank.gd): prazo PESSOAL vencido
	# entrega a jogada sozinho — antes de a janela inteira vencer.
	if game.decision_bank != null:
		game.decision_bank.enforce()
	var open := deciding()
	if open:
		_last_decision_beat = game.beat
	# BORDA COMBATE -> PLANEJAMENTO: é aqui que o clique que o jogador deu no meio da…
	# ver docs/notas/match__turn_phase.md#bloco-6
	if open and not _was_deciding and game.selected_action == "interrupt":
		game.order_planning._cancel_targeting()
	var planning := planning_open()
	if planning and not _was_planning:
		_on_planning_opened()
	_was_planning = planning
	if _was_deciding and not open and not _closing:
		# REENTRÂNCIA: _on_decision_closed chama _cancel_targeting, que chama _update_ui, que…
		# ver docs/notas/match__turn_phase.md#bloco-7
		_closing = true
		_on_decision_closed()
		_closing = false
	_was_deciding = open
	_auto_advance_scheduled()


## AUTO-AVANÇO QUANDO NÃO HÁ O QUE DECIDIR (2026-09-06, pedido do usuário: "quando…
## ver docs/notas/match__turn_phase.md#auto-advance-scheduled
func _auto_advance_scheduled() -> void:
	if not TUNING.enabled or not deciding():
		return
	# GUIA DA PRIMEIRA PARTIDA: nas etapas obrigatórias o mundo está parado pela
	# lição e a janela é sustentada de propósito (ver _coach_holding /
	# _enforce_window_deadline). Não pode auto-commitar por baixo e fechar a
	# janela no meio da aula do MENTIR.
	if _coach_holding():
		return
	if TUNING.auto_advance_scheduled_seconds < 0.0:
		return
	# CLIENTE online ENTRA AQUI desde 2026-09-06 (2ª passada): antes ele saía na primeira…
	# ver docs/notas/match__turn_phase.md#bloco-9
	if local_committed_this_beat():
		return
	# O jogador está no meio de uma escolha? Então a janela é dele.
	if not game.selected_action.is_empty():
		return
	if not game.buffered_action.is_empty():
		return
	if not _local_commitment_in_flight() and not _nothing_to_spend():
		return
	if elapsed() < TUNING.auto_advance_scheduled_seconds:
		return
	commit_now()


## SEM OURO PRA NADA (2026-09-06, pedido do usuário: "quando ele tiver zero de gold…
## ver docs/notas/match__turn_phase.md#nothing-to-spend
func _nothing_to_spend() -> bool:
	# ATORDOADO não tem o que mandar o herói fazer nem que o ouro sobre — e a relíquia no…
	# ver docs/notas/match__turn_phase.md#bloco-11
	if _stunned_here():
		return true
	if not game.map_event.is_empty():
		return false
	var team: String = game._local_build_team()
	var gold: int = game.blue_gold if team == "blue" else game.red_gold
	return gold < _cheapest_action_cost()


## A ação mais barata do dock nesta partida. Lido do mesmo lugar que os botões
## leem (nada de número solto aqui): mexer no economy_tuning.tres muda esta
## conta junto.
func _cheapest_action_cost() -> int:
	var cheapest: int = mini(int(game.FEINT_COST), int(game.WAVE_COST))
	cheapest = mini(cheapest, int(game.CAPTURE_COST))
	if game.PROFANE_ACTION_ENABLED:
		cheapest = mini(cheapest, int(game.PROFANAR_COST))
	cheapest = mini(cheapest, int(game.ANTHEM_COST))
	for slot in game.TOWER_COST_BY_SLOT:
		cheapest = mini(cheapest, int(game.TOWER_COST_BY_SLOT[slot]))
	return maxi(1, cheapest)


## O herói do time local já tem para onde ir — ordem selada esperando a vez,
## ordem em execução, ou ritual em andamento (vivo ou pausado). É a condição de
## "esta janela não muda nada pra mim".
func _local_commitment_in_flight() -> bool:
	var team: String = game._local_build_team()
	if game.order_sealed and not game.queued_order.is_empty() \
			and str(game.queued_order.get("type", "")) != "interrupt":
		return true
	var active: Dictionary = game.blue_active if team == "blue" else game.red_active
	if not active.is_empty():
		return true
	if not game.ritual_system._project(team).is_empty():
		return true
	var paused: Dictionary = game.blue_paused_project if team == "blue" else game.red_paused_project
	return not paused.is_empty()


## JANELA ÓRFÃ: `reveal_until_ms` marcado com NENHUM congelamento por trás.
## ver docs/notas/match__turn_phase.md#enforce-window-deadline
func _enforce_window_deadline() -> void:
	if game.reveal_until_ms <= 0:
		return
	# CLIENTE online: quem manda na janela dele é o retrato do host (ver
	# net_match._apply_reveal_window), que reancora reveal_until_ms SEM
	# congelamento local nenhum. Mexer aqui apagaria a janela legítima dele.
	if game.net_match != null and game.net_match.is_client():
		return
	if Time.get_ticks_msec() < game.reveal_until_ms:
		# JANELA ÓRFÃ: prazo ainda de pé, mas o congelamento que a sustentava
		# já não existe. Sem isto ela ficaria valendo com o mundo rodando por
		# baixo — `deciding()` mentindo pro dock inteiro. EXCEÇÃO: a guia da
		# primeira partida segura o mundo pelo match_loop (não por freeze_until_ms)
		# nas etapas obrigatórias, e empurra reveal_until_ms junto — a janela
		# continua legítima, só sem freeze. Ver FirstMatchCoach.holding_time.
		if game.freeze_until_ms == 0 and not _coach_holding():
			game.reveal_until_ms = 0
			game.reveal_entries.clear()
		return
	# ─────────────── PRAZO VENCIDO: FECHA, E FECHA DE VERDADE ─────────────── Até aqui o…
	# ver docs/notas/match__turn_phase.md#bloco-13
	if game.decision_bank != null:
		game.decision_bank.on_window_closed()
	game.reveal_until_ms = 0
	game.reveal_entries.clear()
	# A mira por toque pode estar viva até o último frame da janela. Limpa tudo
	# antes de a fase de combate ser desenhada.
	game.order_planning.close_all_planning_ui_for_phase_change()
	if game.freeze_until_ms > 0 and game.freeze_kind == "reveal":
		game.ritual_system._thaw()


## ───────────────── AÇÃO GUARDADA (clique no meio do combate) ───────────────── O…
## ver docs/notas/match__turn_phase.md#buffer
func buffer(kind: String, value: String) -> void:
	game.buffered_action = {"kind": kind, "value": value}


func buffered_matches(kind: String, value: String) -> bool:
	if game.buffered_action.is_empty():
		return false
	return game.buffered_action.get("kind", "") == kind and game.buffered_action.get("value", "") == value


func clear_buffer() -> void:
	game.buffered_action = {}


## Chamada UMA vez, no quadro em que o dock acende.
## ver docs/notas/match__turn_phase.md#on-planning-opened
func _on_planning_opened() -> void:
	if game.buffered_action.is_empty():
		return
	var kind := str(game.buffered_action.get("kind", ""))
	var value := str(game.buffered_action.get("value", ""))
	clear_buffer()
	match kind:
		"action":
			game.order_planning._select_action(value)
		"tower":
			# MatchConfig.player_variant, a MESMA fonte do clique normal (ver…
			# ver docs/notas/match__turn_phase.md#bloco-16
			game.tower_system._start_tower_build(value, MatchConfig.player_variant(value))
		"ultimate":
			game.hero_ultimate_system._try_ultimate()


## A janela fechou. Uma AÇÃO ESCOLHIDA MAS NÃO MIRADA (o jogador clicou em CAPTURAR e…
## ver docs/notas/match__turn_phase.md#on-decision-closed
func _on_decision_closed() -> void:
	game.order_planning.close_all_planning_ui_for_phase_change()
	if not TUNING.enabled or not TUNING.lock_actions_in_combat:
		return
	if game.selected_action.is_empty():
		return
	# order_planning direto, e não game._cancel_targeting(): o repasse de 1 linha que o…
	# ver docs/notas/match__turn_phase.md#bloco-18
	game.order_planning._cancel_targeting()
	game.status = "Tempo de escolha encerrado — a ação não foi mirada a tempo."


## Passou da sub-fase de LEITURA: o dock acende e o clique no tabuleiro vale.
## Fora da janela devolve false — quem quer saber "posso agir?" no geral usa
## `can_act()`, que já junta as duas coisas com as exceções.
func planning_open() -> bool:
	if not deciding():
		return false
	if TUNING.read_seconds <= 0.0:
		return true
	return elapsed() >= TUNING.read_seconds


## Segundos desde o começo da janela atual (relógio de PAREDE — durante a
## pausa Engine.time_scale é 0 e não existe delta pra acumular).
func elapsed() -> float:
	if game.reveal_started_ms <= 0:
		return 0.0
	return float(Time.get_ticks_msec() - game.reveal_started_ms) / 1000.0


func decision_left() -> float:
	if not deciding():
		return 0.0
	return maxf(0.0, float(game.reveal_until_ms - Time.get_ticks_msec()) / 1000.0)


func decision_total() -> float:
	if game.reveal_until_ms <= 0 or game.reveal_started_ms <= 0:
		return 0.0
	return maxf(0.001, float(game.reveal_until_ms - game.reveal_started_ms) / 1000.0)


## Fração da janela de decisão que AINDA resta (1 -> 0).
## ver docs/notas/match__turn_phase.md#decision-fraction-left
func decision_fraction_left() -> float:
	var total := decision_total()
	if total <= 0.0:
		return 0.0
	return clampf(decision_left() / total, 0.0, 1.0)


## ─────────────────────────── A TRAVA ─────────────────────────── `can_act()` é a…
## ver docs/notas/match__turn_phase.md#can-act
func can_act() -> bool:
	if game.combat_intro_active():
		return false
	# ATORDOADO NÃO JOGA (2026-09-07, ver scripts/match/hero_stun.gd).
	# ver docs/notas/match__turn_phase.md#bloco-21
	if _stunned_here():
		return false
	# CHEGADA DE EVENTO (2026-09-08, pedido do usuário: "quando um evento for anunciado…
	# ver docs/notas/match__turn_phase.md#bloco-22
	if game.event_stage != null and game.event_stage.holding_time():
		return false
	if not TUNING.enabled or not TUNING.lock_actions_in_combat:
		return true
	# GUIA DA PRIMEIRA PARTIDA: as etapas obrigatórias (MENTIR sobretudo — é o
	# único verbo que passa por aqui, INTERROMPER/EVOLUIR têm caminho próprio)
	# param o mundo pela lição. O dock TEM que aceitar o clique do botão liberado
	# (ver FirstMatchCoach.holding_time / CoachGate), senão _select_action joga o
	# clique no buffer e "não acontece nada".
	if game.first_match_coach != null and game.first_match_coach.holding_time():
		return true
	# TURNO ZERO: a abertura tem regra própria e o tabuleiro fica clicável pra
	# primeira torre (ver TurnZeroScreen) — não é combate, não trava.
	if game.turn_zero_system != null and game.turn_zero_system.holding_time():
		return true
	# LEILÃO aberto e MODAL de confirmação dupla: pausas com input próprio, já
	# gateadas em outro lugar. Travar de novo aqui só criaria conflito.
	if not game.capture_contest.is_empty():
		return true
	if not game.dual_confirm_kind.is_empty():
		return true
	# VÁLVULA DE SEGURANÇA: só trava quem JÁ TEVE a janela desta virada.
	# ver docs/notas/match__turn_phase.md#bloco-24
	if _last_decision_beat != game.beat:
		return true
	return planning_open()


## Durante o COMBATE o jogador pode abrir uma torre inimiga só para leitura.
## Não libera planejamento: os botões são apagados pelo menu depois de montado.
func can_inspect_towers() -> bool:
	if game.combat_intro_active():
		return false
	if game.game_over or deciding():
		return false
	if _stunned_here():
		return false
	if game.event_stage != null and game.event_stage.holding_time():
		return false
	if game.first_match_coach != null and game.first_match_coach.holding_time():
		return false
	if game.turn_zero_system != null and game.turn_zero_system.holding_time():
		return false
	if not game.capture_contest.is_empty() or not game.dual_confirm_kind.is_empty():
		return false
	return TUNING.enabled and TUNING.lock_actions_in_combat and _last_decision_beat == game.beat and not can_act()


## ─────────────── INTERROMPER: O VERBO DA BATALHA ─────────────── O único que roda AO…
## ver docs/notas/match__turn_phase.md#can-interrupt
func can_interrupt() -> bool:
	# HERÓI EM CAMPO: o INTERROMPER dorme (ver hero_field.gd).
	if game.hero_field_on():
		return false
	if game.combat_intro_active():
		return false
	# O emote do HINO ocupa o palco até o começo da próxima virada. Durante a
	# dança, ninguém usa INTERROMPER.
	if game.hero_anthem_system != null and game.hero_anthem_system.dance_band_active():
		return false
	# HERÓI EM CAMPO (2026-09-19, pedido do usuário: "trave o interromper pra ele
	# não usar enquanto estiver em forma de tropa"): com o ultimate o colocando
	# na faixa, ele não está em casa pra cancelar ritual nenhum. Mesma leitura
	# de time de `_stunned_here` — quem joga aqui.
	if _hero_in_lane_here():
		return false
	# Na aula da primeira partida, o ritual precisa ficar visível até 60% antes
	# de liberar qualquer caminho de INTERROMPER (dock ou menu de contexto).
	if game.first_match_coach != null and not game.first_match_coach.interrupt_tutorial_ready():
		return false
	# É AQUI que o atordoamento paga a conta que o usuário pediu — "não quero player…
	# ver docs/notas/match__turn_phase.md#bloco-26
	if _stunned_here():
		return false
	# CHEGADA DE EVENTO (2026-09-08): ver can_act() — mesmo verbo de leitura,
	# travado enquanto a chegada do evento segura o mundo.
	if game.event_stage != null and game.event_stage.holding_time():
		return false
	if not TUNING.enabled or not TUNING.lock_actions_in_combat:
		return true
	# Turno zero e leilão têm gate próprio e não são "combate".
	if not game.capture_contest.is_empty() or not game.dual_confirm_kind.is_empty():
		return false
	if game.turn_zero_system != null and game.turn_zero_system.holding_time():
		return false
	# Durante o Ultimate o jogador pode apertar INTERROMPER, mas a ordem não
	# começa em paralelo: OrderPlanning coloca-a na fila e o próprio callback
	# de término do Ultimate a promove para uma investida.
	var ultimate_showing: bool = game.hero_ultimate_system != null \
		and game.hero_ultimate_system.is_showing(game._local_build_team())
	if ultimate_showing:
		return true
	if deciding():
		return false
	# ÚLTIMA BORDA DA VIRADA: fecha o input alguns décimos antes do relógio
	# zerar. No online isso dá tempo para a intenção já aceita chegar ao host;
	# sem a margem, o host podia anunciar N+1 antes de aplicar o interromper de N.
	return game.beat_left > TUNING.interrupt_input_guard_seconds


## O ULTIMATE é um uso instantâneo do combate: nunca fica armado para a
## próxima virada. A mesma trava alimenta o estado visual e o clique do botão.
## ver docs/notas/match__turn_phase.md#can-use-ultimate
func can_use_ultimate(team: String = "") -> bool:
	if game.game_over or deciding() or game.combat_intro_active() or game.freeze_until_ms > 0:
		return false
	if not game.capture_contest.is_empty() or not game.dual_confirm_kind.is_empty():
		return false
	if game.turn_zero_system != null and game.turn_zero_system.holding_time():
		return false
	if game.event_stage != null and game.event_stage.holding_time():
		return false
	var acting_team: String = game._local_build_team() if team.is_empty() else team
	if game.hero_ultimate_system != null \
			and game.hero_ultimate_system.tower_blocks_ultimate(acting_team):
		return false
	if game.hero_stun != null and game.hero_stun.locked(acting_team):
		return false
	# HERÓI EM CAMPO: morto em campo, fica fora — sem ultimate (ver hero_field.gd).
	if game.hero_field != null and game.hero_field.down(acting_team):
		return false
	# TUTORIAL: apagado até o combate da virada 8 (ver tutorial_ultimate_gate.gd).
	if TutorialUltimateGate.locked(game, acting_team):
		return false
	# OU BLEFA, OU ULTIMATE (ver FeintLock.blocks_ultimate).
	if FeintLock.blocks_ultimate(game, acting_team):
		return false
	# Ultimate remoto é aplicado pelo host no mesmo combate; a margem evita que
	# um pacote atrasado seja aceito depois que a virada seguinte começou.
	return game.beat_left > TUNING.interrupt_input_guard_seconds


## O herói DESTA máquina está atordoado?
## ver docs/notas/match__turn_phase.md#stunned-here
## O herói DESTE jogador está em campo como tropa (ver HeroLaneUnit)? Enquanto
## estiver, o INTERROMPER fica trancado.
func _hero_in_lane_here() -> bool:
	return game.hero_lane_unit != null and game.hero_lane_unit.blocks_interrupt(game._local_build_team())


func _stunned_here() -> bool:
	# Uma única fonte para pose e input: herói atordoado não age nem guarda
	# clique para depois.
	return game.hero_stun != null and game.hero_stun.locked(game._local_build_team())


## A guia da primeira partida está segurando o mundo (etapa obrigatória / aula
## do ouro)? Enquanto isso a janela de decisão não é órfã mesmo sem freeze.
func _coach_holding() -> bool:
	return game.first_match_coach != null and game.first_match_coach.holding_time()


## Está travado POR CAUSA DA FASE (e não por game_over/leilão/etc.)?
## ver docs/notas/match__turn_phase.md#locked-by-phase
func locked_by_phase() -> bool:
	if _stunned_here():
		return true
	# CHEGADA DE EVENTO (2026-09-08): o dock mostra o véu "esperando a vez"
	# durante a chegada mesmo com lock_actions_in_combat desligado — o mesmo
	# tratamento que o stun já tem logo acima.
	if game.event_stage != null and game.event_stage.holding_time():
		return true
	return TUNING.enabled and TUNING.lock_actions_in_combat and not can_act()


## ESPAÇO/ENTER podem cortar a janela agora? O piso existe pra que um aperto
## reflexivo no primeiro frame não apague a revelação antes de ela aparecer.
func can_end_early() -> bool:
	if not TUNING.enabled:
		return true
	if not TUNING.allow_early_end:
		return false
	return elapsed() >= TUNING.early_end_min_seconds


## DECIDIU, ACABOU (2026-09-06, pedido do usuário: "não acho que precisemos apertar…
## ver docs/notas/match__turn_phase.md#commit-now
func commit_now() -> void:
	if not TUNING.enabled or not deciding():
		return
	# Uma entrega por virada. Segura o auto-avanço (que chama isto todo quadro)
	# e, no cliente, um segundo "PASSEI" pelo fio.
	if local_committed_this_beat():
		return
	# BANCO DE TEMPO: a sobra dos segundos normais volta, o excesso é cobrado.
	# ANTES de carimbar — a conta lê o elapsed() da janela ainda aberta.
	if game.decision_bank != null:
		game.decision_bank.note_commit(game._local_build_team())
	_local_commit_beat = game.beat
	# CLIENTE ONLINE: ele não fecha a janela — ela é do host —, mas AVISA.
	# ver docs/notas/match__turn_phase.md#bloco-31
	if game.net_match != null and game.net_match.is_client():
		game.net_match.client_send_pass()
		game.status = "DECIDIDO — aguardando o oponente."
		game.match_ui._update_ui()
		return
	# HOST ONLINE espera o outro lado (2026-09-06, junto com os 20s de decision_seconds).
	# ver docs/notas/match__turn_phase.md#bloco-32
	if game.net_match != null and game.net_match.is_host() \
			and not game.net_match.client_committed_this_beat() \
			and not TeachingPuppet.host_may_close_alone(game):
		game.status = "DECIDIDO — aguardando o oponente."
		return
	_close_window()


## ESTA máquina já decidiu nesta virada? Ver _local_commit_beat.
func local_committed_this_beat() -> bool:
	return _local_commit_beat == game.beat


## O CLIENTE mandou uma ordem de verdade (NetMatch.client_send_click): isso JÁ
## é a entrega desta virada, e o host carimba o vermelho ao recebê-la. Sem
## este carimbo local o auto-avanço mandaria um "PASSEI" logo atrás da ordem.
func note_local_commit() -> void:
	_local_commit_beat = game.beat


## HOST: o outro lado acabou de entregar a jogada (ordem ou "PASSEI" — ver…
## ver docs/notas/match__turn_phase.md#peer-committed
func peer_committed() -> void:
	# O vermelho entregou (ordem ou PASSEI): o banco DELE fecha a conta agora,
	# no host — é o retrato que leva o número pro celular dele.
	if game.decision_bank != null:
		game.decision_bank.note_commit("red")
	if not TUNING.enabled or not deciding():
		return
	if game.net_match == null or not game.net_match.is_host():
		return
	if not local_committed_this_beat():
		return
	_close_window()


## ESPAÇO/ENTER (ver reveal_phase._end_reveal_early).
## ver docs/notas/match__turn_phase.md#end-window-now
func end_window_now() -> void:
	if not TUNING.enabled:
		_close_window()
		return
	commit_now()


## Fecha a janela de decisão. Vencer o prazo do congelamento e deixar
## ritual_system._update_freeze devolver o Engine.time_scale no quadro
## seguinte — mexer no time_scale à mão aqui brigaria com a rampa.
func _close_window() -> void:
	# Quem ainda não tinha entregue paga a janela inteira (ver DecisionBank).
	if game.decision_bank != null:
		game.decision_bank.on_window_closed()
	game.reveal_until_ms = 0
	game.reveal_entries.clear()
	if game.freeze_until_ms > 0 and game.freeze_kind == "reveal":
		game.freeze_until_ms = Time.get_ticks_msec()


## ───────────────────── DURAÇÃO DA JANELA ─────────────────────
## UM número, sempre. Ver TurnPhaseTuning.decision_seconds pro porquê de as
## três durações que existiram por algumas horas terem virado uma só.
func decision_seconds() -> float:
	var seconds: float
	if not TUNING.enabled:
		# Comportamento de antes de 2026-09-06, pra comparar builds sem
		# recompilar: janela só demonstrativa.
		seconds = game.REVEAL_SECONDS
		return maxf(0.1, seconds)
	seconds = TUNING.decision_seconds
	# BANCO DE TEMPO ligado: base + o maior banco entre quem precisa entregar
	# (ver DecisionBank.window_seconds). Cada lado enxerga só o próprio prazo.
	if game.decision_bank != null and game.decision_bank.enabled():
		seconds = game.decision_bank.window_seconds()
	# A janela NUNCA acelera: o SPEED2X só vale no combate (ver MatchUIHud.
	# _update_ui) e o atalho de debug 1x/3x saiu em 2026-09-22. Era só pra ele
	# que existiam window_scale()/TurnPhaseTuning.fast_scale.
	return maxf(0.1, seconds)


## A janela deve abrir mesmo SEM nenhuma entrada pra revelar? Com o combate
## travado, uma virada silenciosa sem janela seria 7s em que o jogador não
## pode fazer absolutamente nada — o oposto do que a mudança quer.
func should_open_empty() -> bool:
	return TUNING.enabled and TUNING.always_open and TUNING.lock_actions_in_combat


## ─────────── O TEXTO DA FASE MORREU AQUI (2026-09-06, 2ª passada) ───────────…
## ver docs/notas/match__turn_phase.md#bloco-35

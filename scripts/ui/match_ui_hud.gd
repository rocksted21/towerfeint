extends RefCounted
class_name MatchUIHud
## match_ui_hud.gd — a HUD POR FRAME (quebra de MatchUI.gd, 2026-09-09). O
## `_update_ui` que roda todo quadro (ouro, cargas, barras, estado dos botões),
## a vinheta vermelha quando o núcleo apanha e os textos curtos que resumem o
## que cada lado está fazendo.
## ver docs/notas/ui__match_ui_hud.md#cabecalho
var game: Node2D
var core: MatchUI
## preload (e não class_name): arquivo novo só entra no cache de classes do
## editor depois da varredura.
const DockCombatBareScript = preload("res://scripts/ui/dock_combat_bare.gd")

func _init(match_node: Node2D, match_ui: MatchUI) -> void:
	game = match_node
	core = match_ui

## Portão de cadência do REVESTIMENTO do dock (ver ui_refresh.gd) e a chave
## de estado que força um passe imediato quando algo que trava/arma botão muda.
## ver docs/notas/ui__ui_refresh.md#dock
var _refresh := UiRefresh.new()
var _dock_key: Array = []

func _update_ui() -> void:
	if game.hud == null:
		return
	# FASE DO TURNO (2026-09-06, ver scripts/match/turn_phase.gd).
	# ver docs/notas/ui__match_ui_hud.md#bloco-2
	if game.turn_phase != null:
		game.turn_phase.tick()
	# Logo depois da fase: o 5º slot da dock esquerda troca de dono aqui (ver
	# scripts/ui/phase_slot_swap.gd), e quem lê embaixo tem que ler a fase
	# DESTE quadro.
	if game.phase_slot_swap != null:
		game.phase_slot_swap.tick()
	# GUIA DA PRIMEIRA PARTIDA (ver scripts/ui/first_match/first_match_coach.gd):
	# aqui, junto do turn_phase.tick, porque este é o único ponto por onde HOST
	# e CLIENTE passam todo quadro. A placa se anima sozinha; isto só avança o
	# estado dos beats.
	if game.first_match_coach != null:
		game.first_match_coach.tick()
	# O LADO DO OPONENTE (só no aparelho do veterano): a etapa da aula já chegou
	# pelo retrato; isto só faz o SINAL VERDE do fim expirar na hora.
	if game.opponent_coach != null:
		game.opponent_coach.tick()
	# CHEGADA DE EVENTO (ver scripts/events/event_stage.gd): avança cartaz -> janela ->…
	# ver docs/notas/ui__match_ui_hud.md#bloco-3
	if game.event_stage != null:
		game.event_stage.tick()
		core.modals._sync_event_intro_visibility()
	core.modals._update_dual_confirm_timer()
	# NENHUM dos dois docks mostra mais OURO ou VIDA (2026-09-06).
	# ver docs/notas/ui__match_ui_hud.md#bloco-4
	_update_core_hit_vignette()
	var contest_panel := game.hud.get_node("ContestPanel") as Panel
	contest_panel.visible = not game.capture_contest.is_empty()
	if not game.capture_contest.is_empty():
		var bid_label := contest_panel.get_node("BidLabel") as Label
		# Cliente online lança do lado VERMELHO — mostra o próprio lance.
		var my_bid: int = game.red_contest_bid if (game.net_match != null and game.net_match.is_client()) else game.blue_contest_bid
		bid_label.text = "%d" % my_bid
		var pulse_scale: float = 1.0 + 0.18 * (game.contest_bid_pulse_left / game.CONTEST_BID_PULSE_DURATION)
		bid_label.scale = Vector2.ONE * pulse_scale
		# Temporizador do leilão: é o mesmo relógio da virada (beat_left) — o leilão sempre…
		# ver docs/notas/ui__match_ui_hud.md#reveal-hint
		var reveal_hint := contest_panel.get_node("RevealHint") as Label
		reveal_hint.text = "REVELA EM %.1fs" % maxf(game.beat_left, 0.0)
		var timer_fill := contest_panel.get_node("TimerBarFill") as ColorRect
		timer_fill.size.x = game.CONTEST_TIMER_BAR_WIDTH * clampf(game.beat_left / game.BEAT_LENGTH, 0.0, 1.0)
	# FASE DE COMBATE (2026-09-06, ver scripts/match/turn_phase.gd): os botões ficam…
	# ver docs/notas/ui__match_ui_hud.md#phase-locked
	var phase_locked: bool = game.turn_phase != null and game.turn_phase.locked_by_phase()
	# REVESTIMENTO DO DOCK EM CADÊNCIA (2026-09-17, ver UiRefresh): os dois
	# laços abaixo reescrevem texto/modulate/disabled de todo botão e custavam
	# 5,8 ms/quadro no LG. Passam a rodar `hz` vezes por segundo — e NA HORA
	# quando muda algo que trava ou arma botão (a chave), ou enquanto a onda de
	# religamento anima o modulate.
	var can_interrupt_key: bool = game.turn_phase == null or game.turn_phase.can_interrupt()
	var dock_key: Array = [game.game_over, game.capture_contest.is_empty(), game.selected_action, game.pending_tower_slot, phase_locked, can_interrupt_key, str(game.buffered_action), game.turn_phase != null and game.turn_phase.deciding()]
	var relight_running: bool = core._dock_relight != null and core._dock_relight._running()
	if dock_key != _dock_key or relight_running or _refresh.due():
		_dock_key = dock_key
		_refresh_dock(phase_locked)
	# SEM DOCK, NA NOITE (2026-09-25): o INTERROMPER sai do canto — ele só vale no
	# combate, e o PASSAR mora embaixo dele. Todo quadro (fora da cadência do
	# dock) e por `reveal_active`, a mesma pergunta que acende o PASSAR: assim
	# os dois nunca se sobrepõem, no host nem no cliente online.
	if game.buttons.has("interrupt"):
		var dockless: bool = game.board_ring != null and game.board_ring.active()
		var interrupt_btn: Button = game.buttons["interrupt"]
		var interrupt_shown: bool = not (dockless and game.reveal_active()) and not (game.board_ring != null and game.board_ring.interrupt_moved()) \
			and not InterruptCharges.dormant()
		interrupt_btn.visible = interrupt_shown
		# O SELO DE CARGA é IRMÃO do botão, não filho (ver
		# InterruptChargeDockPips.apply) — esconder só o botão deixava a
		# barrinha e o "2/2" acesos por cima do PASSAR no lado vermelho.
		# ver docs/notas/ui__match_ui_hud.md#interrupt-pips-overlay
		var pips_parent: Node = interrupt_btn.get_parent()
		if pips_parent != null:
			var pips := pips_parent.get_node_or_null("InterruptChargePipsOverlay") as CanvasItem
			if pips != null:
				pips.visible = interrupt_shown
	# POR ÚLTIMO, sempre: os laços de _refresh_dock reescrevem .disabled/.modulate
	# de todo botão; a trava da guia precisa vir depois deles ou some no mesmo frame.
	# GUIA DA PRIMEIRA PARTIDA: a trava das
	# etapas obrigatórias (evoluir/interromper/mentir) e a lista curta de torres
	# do turno zero entram por último (ver scripts/ui/first_match/coach_gate.gd).
	if game.first_match_coach != null:
		CoachGate.apply(game.first_match_coach)
	# LADO DO VETERANO: a MESMA trava, com a lista de liberados vazia — o dock
	# dele fica apagado a aula inteira enquanto o boneco joga (ANTI-TROLL, ver
	# scripts/ui/first_match/opponent_coach.gd).
	if game.opponent_coach != null:
		CoachGate.apply(game.opponent_coach)
	# Botão CANCELAR da ordem AGENDADA: mostra/esconde e reancora embaixo da
	# célula-alvo (ver scripts/ui/scheduled_order_cancel.gd).
	if core._scheduled_order_cancel != null:
		core._scheduled_order_cancel.tick()
	# Par ✓/✗ da mira por toque: reancora embaixo do footprint mirado e larga a
	# mira sozinho quando ela deixa de valer (ver TouchPlaceAim.tick).
	if game.touch_place_aim != null:
		game.touch_place_aim.tick()
	# A irmã pros verbos em torre de pé e, por último, a barra que as duas usam
	# (ver scripts/ui/target_verb_aim.gd e scripts/ui/verb_bar.gd).
	if game.target_verb_aim != null:
		game.target_verb_aim.tick()
	if game.verb_bar != null:
		game.verb_bar.tick()
	# Por que o INTERROMPER apagou com carga na mão (blefe seu de pé).
	if core.interrupt_lock_notice != null:
		core.interrupt_lock_notice.tick()
	if core.ultimate_lock_notice != null:
		core.ultimate_lock_notice.tick()
	if core.speed_hint_notice != null:
		core.speed_hint_notice.tick()
	if core.neutral_tower_notice != null:
		core.neutral_tower_notice.tick()
	if core.ultimate_unlock_notice != null:
		core.ultimate_unlock_notice.tick()
	if core.foe_charge_notice != null:
		core.foe_charge_notice.tick()
	if core.interrupt_now_notice != null:
		core.interrupt_now_notice.tick()
	# O anel no tabuleiro: fecha sozinho quando deixa de valer e apaga a marca
	# da escolha guardada quando ela entra (ver board_ring.gd).
	if game.board_ring != null:
		game.board_ring.tick()
	# O que o herói está preparando na base, na caixinha ao lado dele.
	if game.hero_prepare != null:
		game.hero_prepare.tick_notice()


## O revestimento do dock (texto, cor, disabled de cada botão) — separado de
## _update_ui pra rodar em cadência (ver acima).
func _refresh_dock(phase_locked: bool) -> void:
	core.dock._update_hero_buff_row()
	# O cinza de "não é a sua vez" mora em DockRelightLayer.locked(): é o mesmo
	# tom de onde cada botão SAI quando a onda de religamento passa por ele
	# (ver o comentário lá), e duas cópias divergiriam no primeiro ajuste.
	var phase_dim: Color = DockRelightLayer.locked() if phase_locked else Color.WHITE
	# Ação GUARDADA: âmbar apagado — nem aceso como armado de verdade, nem
	# morto como o resto do dock. É o "seu dedo já está aqui".
	var buffered_tint := Color(0.78, 0.66, 0.42)
	# INTERROMPER lê ao CONTRÁRIO do resto do dock (ver TurnPhase.can_interrupt): aceso…
	# ver docs/notas/ui__match_ui_hud.md#can-interrupt-now
	var can_interrupt_now: bool = game.turn_phase == null or game.turn_phase.can_interrupt()
	# ...e agora também precisa ter CARGA (2026-09-06).
	# ver docs/notas/ui__match_ui_hud.md#bloco-9
	if game.interrupt_charges != null and not game.interrupt_charges.can_spend(game._local_build_team()):
		can_interrupt_now = false
	for action in game.buttons:
		game.buttons[action].disabled = game.game_over or not game.capture_contest.is_empty() \
				or (action == "interrupt" and not can_interrupt_now)
		# Feint continua "aceso" durante o sub-passo de escolher o arquétipo (selected_action…
		# ver docs/notas/ui__match_ui_hud.md#action-armed
		var action_armed: bool = game.selected_action == action or (action == "feint" and game.selected_action == "feint_tower")
		var action_dim: Color = phase_dim
		if action == "interrupt":
			action_dim = Color.WHITE if can_interrupt_now else DockRelightLayer.locked()
		if game.turn_phase != null and game.turn_phase.buffered_matches("action", action):
			game.buttons[action].modulate = core.dock._relit(game.buttons[action], buffered_tint)
		else:
			game.buttons[action].modulate = core.dock._relit(game.buttons[action], Color("ffd36b") if action_armed else action_dim)
		# O número do chip de custo era FIXO na cena (MatchHUD.tscn escrevia…
		# ver docs/notas/ui__match_ui_hud.md#action-cost-label
		var action_cost_label := game.buttons[action].get_node_or_null("ActionCost/CostNumber") as Label
		if action_cost_label != null:
			action_cost_label.text = core.dock._action_cost_text(action)
		if action == "interrupt":
			core.dock._dress_interrupt_button(game.buttons[action], action_cost_label)
	# VERBO SEM TORRE-ALVO (2026-09-23): na janela, EVOLUIR/ENVIAR/CAPTURAR sem
	# nenhuma torre servindo ficam apagados. No combate não: lá o clique é
	# GUARDADO, e a torre pode existir quando a janela abrir.
	if game.target_verb_aim != null and not phase_locked:
		for verb in ["upgrade", "send", "capture"]:
			if game.buttons.has(verb) and game.selected_action != verb and not game.target_verb_aim.has_target(verb):
				game.buttons[verb].disabled = true
				game.buttons[verb].modulate = DockRelightLayer.locked()
	# NO COMBATE, SEM PREÇO (2026-09-23, ver dock_combat_bare.gd): quem está apagado
	# perde o número. INTERROMPER (o botão do combate) e o clique GUARDADO (o
	# "seu dedo já está aqui") continuam inteiros.
	var bare_phase: bool = phase_locked and game.turn_phase != null
	for action in game.buttons:
		DockCombatBareScript.apply(game.buttons[action], bare_phase and action != "interrupt" and not game.turn_phase.buffered_matches("action", action))
	for slot in game.tower_slot_buttons:
		DockCombatBareScript.apply(game.tower_slot_buttons[slot], bare_phase and not game.turn_phase.buffered_matches("tower", slot))
	# GUIA DA PRIMEIRA PARTIDA: o ENVIAR some junto com o VENDER até a aula
	# liberar a partida — no menu da torre ele já obedecia a mesma trava.
	if game.buttons.has("send") and game.sell_coached_out():
		game.buttons["send"].disabled = true
		game.buttons["send"].modulate.a = 0.0
	# MENTIR APAGADO ENQUANTO NINGUÉM PODE MORDER: inimigo atordoado
	# (2026-09-10) ou abertura do Turno Zero, onde a 1ª torre sobe na hora
	# (2026-09-22). Nos dois casos blefar é jogar a virada fora num clique
	# errado. A pergunta é a mesma dos menus de torre (ver FeintAffordability).
	if game.buttons.has("feint") and not FeintAffordability.foe_can_bite(game, game._local_build_team()):
		game.buttons["feint"].disabled = true
		game.buttons["feint"].modulate = DockRelightLayer.locked()
	# GUIA DA PRIMEIRA PARTIDA: enquanto o jogo não ensinou INTERROMPER, o MENTIR
	# some de vez pro novato — invisível mas guardando o espaço, pra ele só
	# pensar em construir (ver FirstMatchCoach.feint_suppressed).
	if game.buttons.has("feint") and game.feint_coached_out():
		game.buttons["feint"].disabled = true
		game.buttons["feint"].modulate.a = 0.0
	for slot in game.tower_slot_buttons:
		var slot_button: Button = game.tower_slot_buttons[slot]
		var has_build_space: bool = game.tower_system._has_free_tower_footprint(slot, game._local_build_team())
		slot_button.disabled = game.game_over or not game.capture_contest.is_empty() or not has_build_space
		slot_button.tooltip_text = "" if has_build_space else "Sem espaço para essa torre na sua zona de construção."
		var slot_armed: bool = (game.selected_action == "tower" or game.selected_action == "feint_tower") and game.pending_tower_slot == slot
		if not has_build_space:
			slot_button.modulate = core.dock._relit(slot_button, DockRelightLayer.locked())
		elif game.turn_phase != null and game.turn_phase.buffered_matches("tower", slot):
			slot_button.modulate = core.dock._relit(slot_button, buffered_tint)
		else:
			slot_button.modulate = core.dock._relit(slot_button, Color("ffd36b") if slot_armed else phase_dim)
		var slot_cost_label := slot_button.get_node("CostLabel/CostNumber") as Label
		slot_cost_label.text = "%d" % game.tower_system._tower_cost_for_slot(slot)
	# JUNTAR (ver scripts/match/wave_hold.gd): o RÓTULO é o aviso, porque o
	# estado não se lê em lugar nenhum senão aqui — JUNTAR / PRESO / SOLTA.
	# Ele NÃO obedece phase_dim: é o único botão do dock que continua vivo
	# durante o combate (ver MatchUIDock._on_wave_hold_pressed).
	if game.wave_hold_button != null and game.wave_hold != null:
		var hold_team: String = game._local_build_team()
		var hold_on: bool = game.wave_hold.armed(hold_team)
		var hold_loaded: bool = game.wave_hold.held(hold_team) > 0
		game.wave_hold_button.visible = game.wave_hold.tuning.enabled
		# Só apaga de verdade quando a leva está a caminho: aí não há decisão
		# nenhuma pra tomar, e clique sem decisão é bug (ver o feedback do
		# projeto sobre clique extra).
		game.wave_hold_button.disabled = game.game_over or not game.capture_contest.is_empty() or hold_loaded
		var hold_label := game.wave_hold_button.get_node_or_null("ActionName") as Label
		if hold_label != null:
			var want_verb: String = game.wave_hold.verb(hold_team)
			if hold_label.text != want_verb:
				hold_label.text = want_verb
		if hold_loaded:
			# Verde cheio: a onda dobrada sai NESTA virada. É o aviso de que a
			# ameaça já está no ar, do lado de cá e do lado de lá.
			game.wave_hold_button.modulate = core.dock._relit(game.wave_hold_button, ActionButtonAccent.color_for("hold"))
		elif hold_on:
			game.wave_hold_button.modulate = core.dock._relit(game.wave_hold_button, Color("ffd36b"))
		else:
			game.wave_hold_button.modulate = core.dock._relit(game.wave_hold_button, Color.WHITE)
	# VENDER: apagado quando não há torre sua de pé, quente quando armado (a
	# varredura de torres lá dentro é a cada 0,5s, não por quadro).
	if game.sell_mode_button != null:
		game.sell_mode_button.tick()
	# SPEED2X (2026-09-18, ver scripts/match/speed2x_vote.gd): o clique só
	# acende o voto local; a velocidade de verdade sai daqui, todo quadro, nos
	# dois lados. Só mexe em speed_multiplier quando é ELE quem está no
	# controle (ligado, ou acabou de ser desligado).
	if game.speed_button != null and game.speed2x_vote != null:
		var speed_team: String = game._local_build_team()
		var remote_speed_team: String = "red" if speed_team == "blue" else "blue"
		var i_want_speed: bool = game.speed2x_vote.want(speed_team)
		var remote_want_speed: bool = game.speed2x_vote.want(remote_speed_team)
		var both_want_speed: bool = game.speed2x_vote.active()
		# O efeito só vale no COMBATE: a intenção permanece entre viradas e o
		# botão segue disponível para cancelar na janela, que fica em 1x.
		# SÓ COMBATE (2026-09-27): sem janela, locked_by_phase() nunca é true e o 2x vivia
		# apagado; vale enquanto o combate corre (combat_phase.running).
		var in_combat: bool = game.turn_phase != null and (game.turn_phase.locked_by_phase() \
				or (game.turn_phase.combat_only() and game.combat_phase != null and game.combat_phase.running()))
		# CLIENTE: não arma o CombatPhase (running() sempre false) — segue o 2x do host.
		# ver docs/notas/match__speed2x_vote.md#cliente-segue-o-host
		if game.net_match != null and game.net_match.is_client():
			in_combat = game.speed2x_vote.host_live()
		var speed_can_toggle: bool = not game.game_over and game.capture_contest.is_empty()
		var speed_can_use: bool = in_combat and speed_can_toggle
		var speed_active: bool = both_want_speed and speed_can_use
		if speed_active:
			game.speed_multiplier = game.GAME_SPEED_2X
			if game.freeze_until_ms == 0:
				Engine.time_scale = game.speed_multiplier
		elif game.speed_multiplier == game.GAME_SPEED_2X:
			game.speed_multiplier = 1.0
			if game.freeze_until_ms == 0:
				Engine.time_scale = game.speed_multiplier
		if game.speed2x_fx != null:
			game.speed2x_fx.tick(i_want_speed, remote_want_speed, both_want_speed, speed_can_use, speed_can_toggle)
	core.dock._update_hero_skill_button()
	game.emote_system._update_slot_visual()

# A faixa de buff/debuff de TROPA (por time, no rodapé ao lado de cada dock) foi…
# ver docs/notas/ui__match_ui_hud.md#bloco-12

## Sangria vermelha nas bordas quando o núcleo do time LOCAL leva dano.
## ver docs/notas/ui__match_ui_hud.md#update-core-hit-vignette
func _update_core_hit_vignette() -> void:
	var vignette := game.hud.get_node_or_null("CoreHitVignette") as CanvasItem
	if vignette == null:
		return
	var local_blue: bool = game._local_build_team() == "blue"
	var pulse_left: float = game.blue_core_pulse_left if local_blue else game.red_core_pulse_left
	var pulse_heat: float = game.blue_core_pulse_heat if local_blue else game.red_core_pulse_heat
	var alpha := 0.0
	if pulse_left > 0.0:
		var t: float = pulse_left / game.CORE_PULSE_DURATION
		var magnitude: float = lerpf(0.5, 1.0, clampf(pulse_heat / game.CORE_PULSE_HEAT_MAX, 0.0, 1.0))
		alpha = game.CORE_HIT_VIGNETTE_ALPHA * magnitude * t
	vignette.modulate.a = alpha

## 2026-08-26: sem chamador em nenhum lugar do projeto no momento da extração
## (nem HUD, nem renderer) — movida como estava, sem tocar em comportamento.
func _team_action_text(team: String) -> String:
	var army_count := 0
	for troop in game.troops:
		if troop.team == team:
			army_count += game.troop_system._group_count(troop)
	var army_suffix := "  •  %d tropa%s em marcha" % [army_count, "" if army_count == 1 else "s"]
	var project: Dictionary = game.ritual_system._project(team)
	if not project.is_empty():
		if project.type == "interrupt":
			return "CANALIZANDO INTERRUPÇÃO em %s%s" % [game._cell_name(project.target), army_suffix]
		return "CANALIZANDO %s em %s  •  %d/%d%s" % [game.ritual_system._public_project_name(project).to_upper(), game._cell_name(project.target), int(project.progress), game.PROJECT_TICKS, army_suffix]
	var active: Dictionary = game.blue_active if team == "blue" else game.red_active
	if not active.is_empty():
		if active.type == "wave":
			return "ENVIANDO WAVE pela rota %s%s" % [game._lane_name(int(active.lane)), army_suffix]
		return "EXECUTANDO %s%s" % [game.ritual_system._order_label(active, team), army_suffix]
	var revealed: Dictionary = game.blue_revealed if team == "blue" else game.red_revealed
	if not revealed.is_empty():
		if revealed.type == "wave":
			return "WAVE ENVIADA pela rota %s%s" % [game._lane_name(int(revealed.lane)), army_suffix]
		return "%s concluído; aguardando o próximo turno%s" % [game.ritual_system._order_label(revealed, team), army_suffix]
	return "SEM ORDEM REVELADA%s" % army_suffix

func _planning_text() -> String:
	if game.game_over:
		return "PARTIDA ENCERRADA"
	if game.queued_order.is_empty():
		return "Escolha uma ação abaixo e marque o alvo no tabuleiro."
	var cost: int = int(game.queued_order.cost)
	# ORDEM PRÉ-MARCADA (pedido do usuário 2026-08-31): esta linha recalcula todo frame…
	# ver docs/notas/ui__match_ui_hud.md#local-team
	var local_team: String = game._local_build_team()
	var local_gold: int = game.red_gold if local_team == "red" else game.blue_gold
	if local_gold < cost:
		return "%s  •  PRÉ-MARCADA, aguardando ouro (%d/%d)" % [game.ritual_system._order_label(game.queued_order, local_team), local_gold, cost]
	return "%s  •  %d ouro  •  pronta para a virada" % [game.ritual_system._order_label(game.queued_order, local_team), cost]

## 2026-08-26: mesma observação de _team_action_text — sem chamador no
## momento da extração, movida como estava.
func _short_team_state(team: String) -> String:
	var project: Dictionary = game.ritual_system._project(team)
	if not project.is_empty():
		return "INTERRUPÇÃO" if project.type == "interrupt" else "RITUAL %d/%d" % [int(project.progress), game.PROJECT_TICKS]
	var active: Dictionary = game.blue_active if team == "blue" else game.red_active
	if not active.is_empty():
		return "WAVE" if active.type == "wave" else "MOVENDO"
	var count := 0
	for troop in game.troops:
		if troop.team == team:
			count += game.troop_system._group_count(troop)
	return "%d TROPAS" % count

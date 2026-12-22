class_name MatchLoop
extends RefCounted

## O _process DA PARTIDA — extraído de arcane_feint_match.gd em 2026-09-06 (ver
## REFACTOR_NOTES.md). Só mudou de arquivo: os portões de cliente/turno zero/
## menu online/congelamento, a ordem fixa dos ticks de simulação e o disparo da
## virada. `arcane_feint_match._process` virou um repasse de 1 linha.
## ver docs/notas/match__match_loop.md#cabecalho

var game: Node2D
## Cronômetro por passo (dormente; ver match_loop_profiler.gd).
var prof := MatchLoopProfiler.new()

func _init(match_node: Node2D) -> void:
	game = match_node

## EMPURRA OS PRAZOS DO TURNO enquanto o ultimate segura o relógio.
## ver docs/notas/match__match_loop.md#hold-turn-deadlines
func _hold_turn_deadlines(delta: float) -> void:
	var hold_ms := int(delta * 1000.0)
	if hold_ms <= 0:
		return
	if game.reveal_started_ms > 0:
		game.reveal_started_ms += hold_ms
	if game.reveal_until_ms > 0:
		game.reveal_until_ms += hold_ms


func process(delta: float) -> void:
	prof.begin()
	# ANTES de qualquer return: o relógio da partida acompanha o botão de
	# velocidade (ver MatchSpeedClock). O cliente online não acumula nada — o
	# relógio dele chega pronto no retrato do host.
	game.speed_clock.tick(
		not game.game_over
		and game.match_ended_ms == 0
		and not (game.net_match != null and game.net_match.is_client())
	)
	game._update_debug_hud()
	prof.lap("debug_hud")
	# CONGELAMENTO DO DESENHO — ver scripts/fx/world_animation_gate.gd.
	# ver docs/notas/match__match_loop.md#bloco-3
	if game.world_animation_gate != null:
		game.world_animation_gate.set_frozen(
			game.freeze_until_ms > 0 and game.freeze_kind == "combat_intro"
		)
	# CLIENTE online: não simula nada. Só aplica o último retrato do host,
	# refaz os visuais e desenha (ver net_match.client_process). Sai antes de
	# toda a lógica de simulação/congelamento abaixo.
	if game.net_match != null and game.net_match.is_client():
		game.net_match.client_process(delta)
		# TURNO ZERO no cliente: a fase/tempo/sorteio já chegaram no retrato
		# (apply_net, chamada de dentro de client_process); aqui é só desenhar.
		# O cliente NUNCA avança fase sozinho — ver turn_zero_system.gd.
		if game.turn_zero_system != null:
			game.turn_zero_system.client_tick()
		return
	## ver arcane_feint_match_notes.md → nota-117-turno-zero-no-host-segura-a-part
	if game.turn_zero_system != null and game.turn_zero_system.holding_time():
		game.turn_zero_system.tick(delta)
		game.match_ui._update_ui()
		## ver arcane_feint_match_notes.md → nota-118-ilumina-o-pelo-mesmo-motivo-e-co
		game.tower_system._update_disabled_tower_fx()
		## ver arcane_feint_match_notes.md → nota-119-o-tabuleiro-fica-clic-vel-pra-a
		# A prévia da torre também precisa acompanhar o cursor durante a preparação;
		# este return acontece antes do tick normal do fantasma.
		game.tower_system._update_tower_ghost()
		# A chegada do ULTIMATE também segura os prazos do turno (ver
		# _hold_turn_deadlines): a cena de entrada dura segundos, e sem isto a
		# janela de decisão vence com o mundo congelado.
		if game.freeze_kind == "ultimate":
			_hold_turn_deadlines(delta)
		game._redraw_world()
		if game.net_match != null and game.net_match.is_host():
			game.net_match.host_stream(delta)
		return
	# GUIA DA PRIMEIRA PARTIDA — a 1ª aula do combate (etapa "spawn": de onde a
	# tropa nasce e pra onde ela vai) segura o mundo por alguns segundos, do
	# MESMO jeito que o turno zero logo acima: sai da simulação e continua
	# desenhando. Nada de Engine.time_scale cru — ver
	# scripts/ui/first_match/first_match_coach.gd#holding_time.
	if game.first_match_coach != null and game.first_match_coach.holding_time():
		_hold_turn_deadlines(delta)
		# A aula do OURO e a do EVOLUIR acontecem DENTRO da janela de decisão,
		# que é sustentada por um congelamento ("reveal"). Este ramo sai antes
		# de _update_freeze, então o prazo do congelamento tem que andar junto
		# com o da janela — senão ele vence aqui dentro e TurnPhase mata a
		# janela como órfã no quadro seguinte.
		var hold_ms := int(delta * 1000.0)
		if game.freeze_until_ms > 0 and hold_ms > 0:
			game.freeze_until_ms += hold_ms
			game.freeze_started_ms += hold_ms
		game.pause_clock.set_paused(true)
		# _update_ui é quem chama coach.tick(): é ele que faz a etapa vencer.
		game.match_ui._update_ui()
		game.tower_system._update_disabled_tower_fx()
		game._redraw_world()
		if game.net_match != null and game.net_match.is_host():
			game.net_match.host_stream(delta)
		return

	## ver arcane_feint_match_notes.md → _online_menu_gate
	var _online_menu_gate: bool = (
		(game.online_paused_by_peer or game.online_local_menu_open
			or (game.net_match != null and game.net_match.active() and not game.dual_confirm_kind.is_empty()))
		and game.freeze_until_ms == 0
	)
	## O ULTIMATE SEGURA O RELÓGIO (2026-09-07, pedido do usuário: "quando está ultando…
	## ver docs/notas/match__match_loop.md#ultimate-scene
	var _ultimate_scene: bool = not game.hero_ultimate_active.is_empty()
	var _clock_hold: bool = _online_menu_gate or _ultimate_scene
	if _ultimate_scene:
		_hold_turn_deadlines(delta)
	## ver arcane_feint_match_notes.md → nota-121-congela-o-rel-gio-de-parede-da-p
	game.pause_clock.set_paused(_clock_hold)
	if not _clock_hold:
		# Relógio de PAREDE, então roda aqui e não junto do avanço de batida — a
		# lane de virada tem que poder abrir mesmo numa batida parada demorada.
		game.comeback_lane_system.tick(delta)
		# Mesmo lugar e mesmo motivo do tick acima: relógio de PAREDE, tem que correr mesmo…
		# ver docs/notas/match__match_loop.md#bloco-5
		game.match_time_limit.tick()
		# SONDA DE DANO (ver scripts/ui/debug/damage_probe.gd): mesmo relógio do
		# teto de tempo — é ele que sabe quando faltam 3 minutos.
		DamageProbe.tick(game)
	# Antes do "if game_over": mesmo se a partida terminar NO MEIO do congelamento da…
	# ver docs/notas/match__match_loop.md#bloco-6
	game.match_ui._update_event_dim_and_zoom()
	## ver arcane_feint_match_notes.md → nota-122-ultimate-de-her-i-a-encena-o-del
	game.hero_ultimate_system.stage_process()
	if game.game_over:
		game.ritual_system._thaw()
		## ver arcane_feint_match_notes.md → nota-123-host-online-achado-2026-09-03-te
		if game.net_match != null and game.net_match.is_host():
			game.net_match.host_stream(delta)
		return
	## ver arcane_feint_match_notes.md → _online_dual_confirm
	var _online_dual_confirm: bool = (
		game.net_match != null and game.net_match.active() and not game.dual_confirm_kind.is_empty()
	)
	# CHEGADA DE EVENTO (ver scripts/events/event_stage.gd): o cartaz "EVENTO" segura o…
	# ver docs/notas/match__match_loop.md#online-event-stage
	var _online_event_stage: bool = (
		game.net_match != null and game.net_match.active()
		and game.event_stage != null and game.event_stage.holding_time()
	)
	if (game.online_paused_by_peer or game.online_local_menu_open or _online_dual_confirm or _online_event_stage) and game.freeze_until_ms == 0:
		game.match_ui._update_ui()
		game._redraw_world()
		if game.net_match != null and game.net_match.is_host():
			game.net_match.host_stream(delta)
		return
	if game.freeze_until_ms > 0:
		game.ritual_system._update_freeze()
		# `pulsing()`: PULSO DE REDE (2026-09-06, ver scripts/net/ net_freeze_pulse.gd).
		# ver docs/notas/match__match_loop.md#bloco-8
		if Engine.time_scale <= 0.0 or game.net_freeze_pulse.pulsing():
			# Parado de vez: nada avança (nem barra de cast, nem tropa, nem a virada) — só o…
			# ver docs/notas/match__match_loop.md#bloco-9
			game.ritual_system._update_cancel_marks()
			# Deixas de som da FASE DE REVELAÇÃO — mesma regra dos cacos acima:
			# contam tempo real e são o único "movimento" permitido na pausa.
			game.reveal_phase._update_reveal_cues()
			# A HUD continua respondendo: a pausa é longa o bastante pro jogador clicar numa…
			# ver docs/notas/match__match_loop.md#bloco-10
			game.hero_homecoming.tick(delta)
			game.match_ui._update_ui()
			## ver arcane_feint_match_notes.md → nota-126-esmaecimento-das-torres-do-apag
			game._redraw_world()
			## ver arcane_feint_match_notes.md → nota-127-host-online-sem-isto-o-host-para
			if game.net_match != null and game.net_match.is_host():
				game.net_match.host_stream(delta)
			return
		## ver arcane_feint_match_notes.md → nota-128-ainda-descendo-a-rampa-da-c-mera…
		## ver docs/notas/match__match_loop.md#bloco-11
	# O palco do LEVEL UP da Forja acabou: agora sim a virada conclui.
	if game.freeze_until_ms == 0 and game.beat_cycle.level_up_holding():
		game.beat_cycle.resume_after_level_up()
	if game.beat_resolve_pending and game.freeze_until_ms == 0 and game.dual_confirm_kind.is_empty() and not game.comeback_lane_system.holding_time() and not (game.event_stage != null and game.event_stage.holding_time()):
		if game.reveal_pending_pause:
			game.reveal_pending_pause = false
			# Refaz a tentativa agora que o aviso do evento já descongelou —
			# desta vez freeze_until_ms == 0, então a revelação consegue
			# começar do zero, com os REVEAL_SECONDS inteiros.
			if game.reveal_phase._begin_order_reveal():
				return
		game.reveal_until_ms = 0
		var empty_reveal_entries: Array[Dictionary] = []
		game.reveal_entries = empty_reveal_entries
		## ver arcane_feint_match_notes.md → nota-129-a-janela-de-decis-o-fechou-aqui
		game.beat_cycle.commit_orders()
		if game.combat_intro_active():
			game.match_ui._update_ui()
			game._redraw_world()
			if game.net_match != null and game.net_match.is_host():
				game.net_match.host_stream(delta)
			return
	game.ritual_system._update_cancel_marks()
	prof.lap("portoes+commit")
	game.animation_clock += delta
	# "Estouro" branco do marcador do BLACKOUT no instante em que ele dispara
	# (ver TowerSystem._tick_arcane_events) — decai sozinho.
	game.blackout_flash = maxf(0.0, game.blackout_flash - delta * 2.0)
	game._update_animation_state(delta)
	prof.lap("animation_state")
	# A barra do turno também para durante o golpe (ver _clock_hold acima): sem
	# isto o cronômetro congelava mas a virada acontecia mesmo assim, que é
	# exatamente a queixa ("o ult está ficando entre um turno e outro").
	# JANELA DE DECISÃO ABERTA (mundo rodando desde 2026-09-17): a virada não
	# desconta e nenhuma tropa sai da fila — o spawn é só do combate.
	var _deciding: bool = game.turn_phase != null and game.turn_phase.deciding()
	if _deciding:
		game.reveal_phase._update_reveal_cues()
	if not _clock_hold and not _deciding:
		# Quem desconta beat_left é o COMBATE SEM RELÓGIO (ver CombatPhase.tick):
		# até a última tropa cair, e só então o respiro final conta pra zero.
		# Com ele desligado é o `beat_left -= delta` de sempre.
		game.combat_phase.tick(delta)
		# HERÓI EM CAMPO: a descida pra lane (ver hero_field.gd).
		if game.hero_field != null:
			game.hero_field.tick()
		# SÓ COMBATE: ordens começam no meio da luta (ver live_orders.gd).
		if game.live_orders != null:
			game.live_orders.tick(delta)
		# OBRA COM TEMPO: a barra de cast enche e fecha o ritual (ver ritual_cast_timer.gd).
		if game.cast_timer != null:
			game.cast_timer.tick(delta)
		# BARRA DE MANA: enche com o combate andando (ver hero_mana.gd).
		if game.hero_mana != null:
			game.hero_mana.tick(delta)
		# +MANA/+OURO: prazo da meditação/mineração e o ouro no fim (ver hero_home_task.gd).
		if game.hero_home_task != null:
			game.hero_home_task.tick(delta)
		# HERÓI ATACA TORRE: pancada, escudo contando e limpeza a 0,5 s (ver tower_assault.gd).
		if game.tower_assault != null:
			game.tower_assault.tick(delta)
			game.tower_health.tick(delta)
		# CALDEIRÃO +OURO: a barra corre e paga sozinha (ver hero_prepare.gd).
		if game.hero_prepare != null:
			game.hero_prepare.tick(delta)
	game.hero_step_clock += delta
	if not _deciding:
		game.troop_system._process_troop_spawn_queue(delta)
	game.troop_system._move_troops(delta)
	prof.lap("troops:move")
	game.troop_system._sync_troop_visuals()
	# Corpo da torre marchando em cima da sombra (ver TowerMarch.tick).
	game.tower_march.tick(delta)
	# Corpo do herói em cima da tropa dele (ver HeroLaneUnit.tick).
	game.hero_lane_unit.tick(delta)
	# SKILL de cada herói: tambor/encanto/portal (ver hero_skills.gd).
	if game.hero_skills != null:
		game.hero_skills.tick(delta)
	prof.lap("troops:sync_visuals")
	# Recuo pro cantinho na janela: só manda o caminho, quem dá o passo é _move_heroes.
	game.hero_homecoming.tick(delta)
	game.ritual_system._move_heroes()
	prof.lap("heroes:move")
	## ver arcane_feint_match_notes.md → nota-130-comemora-o-de-conquista-de-event
	game.map_event_system.tick(delta)
	if game.ult_chest != null:
		game.ult_chest.tick(delta)
	prof.lap("map_event")
	## ver arcane_feint_match_notes.md → nota-131-o-interromper-da-ia-ver-scripts
	game.ai_interrupt_watch.tick(delta)
	prof.lap("ai_interrupt")
	game.tower_system._update_tower_attacks(delta)
	prof.lap("towers:attacks")
	game.tower_system._update_tower_ghost()
	prof.lap("towers:ghost")
	game.tower_system._update_disabled_tower_fx()
	game.ritual_system._sync_cast_rings()
	prof.lap("disabled_fx+cast_rings")
	game.ritual_system._sync_tower_grow_previews()
	prof.lap("ritual:grow_previews")
	game.ritual_system._sync_route_markers()
	prof.lap("ritual:route_markers")
	game.ritual_system._sync_cast_loop_audio()
	prof.lap("ritual:cast_audio")
	game.emote_system._process_cooldown(delta)
	# Dupla de tocando.tscn seguindo/liberando o nó (o host escreve o estado em
	# claim/on_beat_start; isto só mantém o nó coerente com ele).
	game.hero_anthem_system.sync_band()
	prof.lap("emote+anthem")
	game.hero_ultimate_system._process_ticks(delta)
	prof.lap("ultimate")
	for alert in game.floating_alerts:
		alert.age -= delta
	var kept_alerts: Array[Dictionary] = []
	kept_alerts.assign(game.floating_alerts.filter(func(alert): return alert.age > 0.0))
	game.floating_alerts = kept_alerts
	for cell in game.capture_flag_flashes.keys():
		game.capture_flag_flashes[cell] -= delta
	for cell in game.capture_flag_flashes.keys().filter(func(c): return game.capture_flag_flashes[c] <= 0.0):
		game.capture_flag_flashes.erase(cell)
	for taunt in game.hero_taunts:
		taunt.age -= delta
	var kept_hero_taunts: Array[Dictionary] = []
	kept_hero_taunts.assign(game.hero_taunts.filter(func(taunt): return taunt.age > 0.0))
	game.hero_taunts = kept_hero_taunts
	for taunt in game.world_taunts:
		taunt.age -= delta
	var kept_world_taunts: Array[Dictionary] = []
	kept_world_taunts.assign(game.world_taunts.filter(func(taunt): return taunt.age > 0.0))
	game.world_taunts = kept_world_taunts
	game.contest_bid_pulse_left = maxf(game.contest_bid_pulse_left - delta, 0.0)
	game.blue_core_pulse_left = maxf(game.blue_core_pulse_left - delta, 0.0)
	game.red_core_pulse_left = maxf(game.red_core_pulse_left - delta, 0.0)
	game.blue_core_pulse_via_lane = maxf(game.blue_core_pulse_via_lane - delta, 0.0)
	game.red_core_pulse_via_lane = maxf(game.red_core_pulse_via_lane - delta, 0.0)
	game.blue_core_pulse_heat = maxf(game.blue_core_pulse_heat - game.CORE_PULSE_HEAT_DECAY * delta, 0.0)
	game.red_core_pulse_heat = maxf(game.red_core_pulse_heat - game.CORE_PULSE_HEAT_DECAY * delta, 0.0)
	prof.lap("alerts+pulses")
	# NÃO comece a virada N+1 com o commit_orders() da N ainda pendente
	# (ver docs/notas/match__match_loop.md#beat-left-vs-resolve-pending): o
	# relógio da virada (beat_left) descontava mesmo com a revelação/freeze/
	# leilão ainda segurando commit_orders(), e start_beat() zera
	# beat_resolve_pending em conclude_beat() antes que a virada anterior
	# tivesse de fato fechado — o apagão pendente (_deploy_blackout_if_due)
	# e o atordoamento (game.beat na hora da mordida) acabavam presos a um
	# game.beat já adiantado. Bug relatado pelo usuário 2026-09-10.
	if game.beat_left <= 0.0 and not game.beat_resolve_pending:
		# FIM POR VIRADA (2026-09-16, ver MatchTimeLimit.turn_limit_reached): o
		# combate da última virada fechou — quem tem mais núcleo vence. Decidido
		# AQUI, na borda, pra nunca começar a virada 21.
		if game.match_time_limit.turn_limit_reached():
			game.match_time_limit.finish_by_turns()
		elif game.net_match != null and game.net_match.turn_gate_holding():
			# TRAVA DA VIRADA (online): o cliente ainda não viu o fim do
			# combate; segura a borda sem descontar tempo da virada nova.
			# ver docs/notas/net__net_turn_gate.md#cabecalho
			game.beat_left = 0.0
		else:
			game.beat_left += game.BEAT_LENGTH
			game.beat_cycle.start_beat()
	prof.lap("beat_start")
	game.match_ui._update_ui()
	prof.lap("match_ui")
	game._redraw_world()
	prof.lap("redraw_world(queue)")
	# HOST online: manda o retrato do tabuleiro pro cliente (~15/s, ver
	# net_match.host_stream).
	if game.net_match != null and game.net_match.is_host():
		game.net_match.host_stream(delta)

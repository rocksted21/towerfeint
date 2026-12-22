extends RefCounted
class_name OrderPlanning
## order_planning.gd — bloco de INPUT DO JOGADOR / PLANEJAMENTO DE ORDEM tirado
## do arcane_feint_match.gd (2026-08-31, refactor de lógica — bloco 3/4 do
## plano em REFACTOR_NOTES.md: efeitos [pendente], reveal [pendente],
## input/planejamento [este], layout de mapa [pendente]).
## ver docs/notas/rituals__order_planning.md#cabecalho
var game: Node2D
## PREPARAR na base (preload: arquivo novo, ver scripts/heroes/base/hero_prepare.gd).
const HeroPrepareScript = preload("res://scripts/heroes/base/hero_prepare.gd")
const MarkedTowerLock = preload("res://scripts/towers/marked_tower_lock.gd")
const TowerSabotage = preload("res://scripts/towers/tower_sabotage.gd")
## SEM OURO (2026-10-01): a ordem recusada treme o painel de ouro (ver gold_flow_fx.gd).
const SideHud = preload("res://scripts/ui/side_resources_hud.gd")

func _init(match_node: Node2D) -> void:
	game = match_node


## Fecha a UI de planejamento quando a janela vira combate.
## A construção por toque pode deixar o fantasma e o botão CONSTRUIR vivos até
## o último segundo; a fase de combate precisa começar com o campo limpo.
func close_all_planning_ui_for_phase_change() -> void:
	var had_targeting: bool = not game.selected_action.is_empty() \
		or not game.pending_tower_slot.is_empty() \
		or (game.touch_place_aim != null and game.touch_place_aim.armed())
	if game.touch_place_aim != null:
		game.touch_place_aim.stop()
	if game.target_verb_aim != null:
		game.target_verb_aim.stop()
	if game.board_ring != null:
		game.board_ring.close()
	game.tower_system._clear_tower_ghost()
	game.tower_system._close_tower_menu()
	if game.emote_system != null:
		game.emote_system._close_flyout()
	if had_targeting:
		game.selected_action = ""
		game.pending_tower_slot = ""
		game.pending_tower_variant = ""
		game.pending_tower_aim = ""
		game.status = "Tempo de escolha encerrado — fase de combate."


## Captura o toque antes dos Controls da HUD. Toque fora do grid ou do botão
## CONSTRUIR fecha a mira mesmo sem existir um botão naquele ponto.
func _input(event: InputEvent) -> void:
	var screen_pos := Vector2(-1.0, -1.0)
	var is_press := false
	var is_screen_touch := false
	if event is InputEventScreenTouch:
		is_press = event.pressed
		is_screen_touch = true
		screen_pos = event.position
	elif event is InputEventMouseButton:
		is_press = event.pressed and event.button_index == MOUSE_BUTTON_LEFT
		screen_pos = event.position
	if not is_press:
		return
	# Venda em cast: a área tracejada pertence ao cancelar, antes de qualquer
	# menu/mira poder capturar o toque na torre.
	if game.match_ui != null and game.match_ui._scheduled_order_cancel != null \
			and game.match_ui._scheduled_order_cancel.handle_sell_press(screen_pos):
		game.get_viewport().set_input_as_handled()
		return
	if _close_open_menus_if_pointer_outside(screen_pos, is_screen_touch):
		game.get_viewport().set_input_as_handled()


## O cliente pode jogar em touchscreen, e nesses aparelhos o clique primário
## chega como InputEventScreenTouch — não como o MouseButton sintético. O
## mesmo ponto de conversão também evita que a câmera/CanvasLayer faça o
## cliente resolver uma célula diferente daquela em que o dedo tocou.
func _is_primary_board_press(event: InputEvent) -> bool:
	if event is InputEventScreenTouch:
		return event.pressed
	return event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed


func _pointer_screen_position(event: InputEvent) -> Vector2:
	if event is InputEventScreenTouch or event is InputEventMouseButton:
		return event.position
	return game.get_viewport().get_mouse_position()


func _pointer_cell_from_event(event: InputEvent) -> Vector2i:
	var screen_pos := _pointer_screen_position(event)
	var world_pos: Vector2 = game.get_global_transform_with_canvas().affine_inverse() * screen_pos
	var raw_cell: Vector2i = game._world_to_cell(world_pos)
	var resolved: Vector2i = game._resolve_cell(raw_cell)
	return resolved if resolved == game.neutral_tower_cell else raw_cell


func _close_open_menus_if_pointer_outside(screen_pos: Vector2, is_screen_touch: bool = false) -> bool:
	var touch_aim: TouchPlaceAim = game.touch_place_aim
	var touch_armed: bool = touch_aim != null and touch_aim.armed()
	var verb_aim = game.target_verb_aim
	var verb_armed: bool = verb_aim != null and verb_aim.armed()
	var tower_menu_open: bool = game.tower_menu != null and game.tower_menu.visible
	var emote_open: bool = game.emote_system != null and game.emote_system._flyout != null
	if not touch_armed and not verb_armed and not tower_menu_open and not emote_open:
		return false
	# Clique/toque em um botão do próprio menu continua podendo executar a ação.
	if tower_menu_open and game.tower_menu.get_global_rect().has_point(screen_pos):
		return false
	# O leque de emotes também é um menu. Sem esta guarda, o _input global
	# fecha o leque e consome o clique ANTES do Button receber o texto clicado.
	if emote_open and game.emote_system._flyout.get_global_rect().has_point(screen_pos):
		return false
	# Eco do MESMO toque que acabou de abrir o leque (toque no herói): engole
	# sem fechar.
	if emote_open and Time.get_ticks_msec() - int(game.emote_system.opened_ms) < 250:
		return true
	# A BARRA DO MEIO (VERDADE/MENTIRA) é a única confirmação das duas miras.
	if (touch_armed or verb_armed) and game.verb_bar != null and game.verb_bar.contains(screen_pos):
		return false
	# Mesmo motivo do X na Forja: com o menu de torre aberto, o toque no X caía
	# aqui, fechava o menu e consumia o evento — a ordem nunca era cancelada.
	if _scheduled_cancel_contains(screen_pos):
		return false
	# TOQUE NA DOCK com mira no ar (2026-09-23): larga a mira e DEIXA o toque
	# chegar no botão — trocar de verbo ou de torre é um toque só, não dois.
	if (touch_armed or verb_armed) and DockFrames.contains_point(game.hud, screen_pos):
		_cancel_targeting(false)
		return false
	var world_pos: Vector2 = game.get_global_transform_with_canvas().affine_inverse() * screen_pos
	var raw_cell: Vector2i = game._world_to_cell(world_pos)
	# Verbo em torre de pé (EVOLUIR/ENVIAR/CAPTURAR/VENDER, ver TargetVerbAim):
	# torre acesa troca a marcada, qualquer outro ponto larga a mira. Nunca sela.
	if verb_armed:
		if not verb_aim.on_board_press(raw_cell):
			_cancel_targeting()
		return true
	# No toque real, a célula válida reposiciona o fantasma diretamente porque
	# esse evento pode não gerar o MouseButton sintético usado pelo PC.
	if is_screen_touch and touch_armed:
		if _is_local_build_cell(raw_cell):
			touch_aim.on_board_press(raw_cell)
			return true
		_cancel_targeting()
		return true
	# Célula de construção válida mantém a mira aberta para reposicionar o ghost.
	if _is_local_build_cell(raw_cell):
		return false
	_cancel_targeting()
	return true


## O X de CANCELAR ordem agendada está visível e sob este ponto? Único lugar
## que sabe é a própria ScheduledOrderCancel (ver contains_point lá).
func _scheduled_cancel_contains(screen_pos: Vector2) -> bool:
	if game.match_ui == null or game.match_ui._scheduled_order_cancel == null:
		return false
	return game.match_ui._scheduled_order_cancel.contains_point(screen_pos)


## A torre que sustenta um upgrade selado também funciona como alvo do cancelar.
func _cancel_queued_upgrade_on_target_tap(event: InputEvent) -> bool:
	if not _is_primary_board_press(event) or not game.order_sealed \
			or str(game.queued_order.get("type", "")) != "upgrade" \
			or not game.queued_order.has("target"):
		return false
	if game.freeze_until_ms > 0 and game.freeze_kind in ["event", "tower_level_up", "cancel", "ultimate", "dash", "auction", "combat_intro", "chest"]:
		return false
	if game.match_ui == null:
		return false
	if not (event is InputEventScreenTouch) and game.match_ui._mouse_is_over_ui():
		return false
	var target: Vector2i = game.queued_order.target
	var tapped: Vector2i = _pointer_cell_from_event(event)
	if game._resolve_cell(tapped) != target:
		return false
	if game.match_ui._scheduled_order_cancel == null:
		return false
	game.match_ui._scheduled_order_cancel.cancel_order()
	game.get_viewport().set_input_as_handled()
	return true


func _is_local_build_cell(cell: Vector2i) -> bool:
	if not game._valid_cell(cell) or not game.tower_system._is_tower_cell(cell):
		return false
	return game.in_build_zone_x(cell.x, game._local_build_team())


func _select_action(action: String) -> void:
	if TowerSell.refuse_order_during_attack(game, {"type": action}, game._local_build_team()):
		game.match_ui._update_ui()
		return
	if action == "profane" and not game.PROFANE_ACTION_ENABLED:
		return
	# AULA: o professor não age (mesma trava do tabuleiro, ver
	# game.teaching_board_locked). Fecha também os caminhos que não passam por
	# clique — ação embuchada de antes da trava, atalho, repasse da HUD.
	if game.teaching_board_locked():
		return
	# ATORDOADO não pode deixar uma ação pendurada para a próxima virada.
	# Sem esta guarda, o clique era aceito pelo buffer mesmo com o dock apagado
	# e disparava sozinho quando o stun acabava.
	if game.hero_stun != null and game.hero_stun.stunned(game._local_build_team()):
		AudioManager.play_ui("Erro")
		game.status = "HERÓI ATORDOADO — ações bloqueadas até o fim desta virada."
		game.match_ui._update_ui()
		return
	# FASE DE COMBATE (2026-09-06, ver scripts/match/turn_phase.gd): fora da janela de…
	# ver docs/notas/rituals__order_planning.md#bloco-2
	if action == "interrupt":
		# INTERROMPER anda ao contrário de tudo (ver TurnPhase.can_interrupt):
		# só vale DURANTE a batalha. Nunca é guardado — guardar um cancelamento
		# pra depois é o oposto do que ele é.
		if not game.turn_phase.can_interrupt():
			AudioManager.play_ui("Erro")
			game.status = "INTERROMPER só durante a BATALHA — é lá que o ritual dele está subindo."
			game.match_ui._update_ui()
			return
		_interrupt_now()
		return
	elif not game.turn_phase.can_act():
		_buffer_out_of_phase("action", action, _action_label(action))
		return
	AudioManager.play_ui("Clique")
	# A ordem na tela é sempre a PRÓXIMA. O herói pode estar executando a
	# ordem revelada desta batida enquanto o jogador prepara a seguinte.
	if game.game_over or not game.capture_contest.is_empty():
		return
	game.tower_system._close_tower_menu()
	game.pending_tower_slot = ""
	game.selected_action = action
	game.queued_order = {}
	game.order_sealed = false
	# MENTIR continua sendo uma ação de mira: primeiro reacende a zona azul,
	# depois o clique numa célula abre o menu de arquétipos em modo MENTIR.
	# Assim a carteira decide quais apostas ficam disponíveis, em vez de a aula
	# escolher silenciosamente uma torre base.
	# Wave não precisa de alvo específico para existir. Um toque já prepara a
	# rota central; clicar em outra lane antes da virada apenas troca o destino.
	# Assim P1 nunca perde a wave por não adivinhar que havia um segundo clique.
	if action == "wave":
		# lane 4 = central inferior (ver CENTRAL_LANES) — literal porque o wave
		# rápido (um toque só) sempre teve destino padrão fixo, não segue
		# troop_lanes.
		game.queued_order = {"type": "wave", "lane": game.FIELD_LANE if game.wide_central_lane else 4, "cost": game.WAVE_COST}
		game.order_sealed = true
		# TRAVA DE FRONTEIRA DE VIRADA (pedido do usuário 2026-09-04, ver o mesmo
		# carimbo em _plan_at/interrupt): fecha a janela de clicar rápido demais
		# e a wave "pegar" ainda na mesma virada em que foi selada.
		game.queued_order["sealed_beat"] = game.beat
		if game.blue_gold < game.WAVE_COST:
			if not MatchConfig.SCHEDULED_ORDERS_ENABLED and not MatchConfig.can_schedule_without_gold(str(game.queued_order.get("type", ""))):
				game.queued_order = {}
				game.order_sealed = false
				game.selected_action = ""
				game.status = "Ouro insuficiente para enviar uma wave."
				SideHud.refuse_gold(game, game._local_build_team(), game.WAVE_COST - game.blue_gold)
				game.match_ui._update_ui()
				return
			# Sem ouro agora: a wave fica PRÉ-MARCADA (ver comentário grande em
			# _plan_at) em vez de recusada — dispara sozinha assim que o ouro
			# completar, sem o jogador precisar ficar de olho no relógio.
			game.status = "WAVE PRÉ-MARCADA: dispara sozinha assim que tiver %d ouro." % game.WAVE_COST
			game.match_ui._update_ui()
			return
		# A WAVE sela com UM toque e sem alvo, então ela também encerra a janela (ver…
		# ver docs/notas/rituals__order_planning.md#bloco-3
		game.turn_phase.commit_now()
		game.status = "P1 preparou uma WAVE pela rota central. Clique em outra lane para trocar."
		if game.footer_lane_active or game.top_lane_active:
			game.status = "P1 preparou uma WAVE pela rota central. Clique num flanco aberto ou na outra central para trocar."
		# Campo único com a FAIXA DE VIRADA aberta (ver comeback_lane_system.gd):
		# o toque rápido continua caindo no campo, e a faixa é o destino que o
		# jogador pode trocar — pelo menu do núcleo ou clicando nela.
		elif game.comeback_lane_system != null and game.comeback_lane_system.active:
			game.status = "P1 preparou uma WAVE pelo campo. Clique na FAIXA DE VIRADA (ou no seu núcleo) para mandar por ela."
		game.match_ui._update_ui()
		return
	# HINO (2026-09-02, pedido do usuário): só existe UM alvo possível — a Relíquia (ver…
	# ver docs/notas/rituals__order_planning.md#bloco-4
	if action == "hero_anthem":
		# CLIENTE online: o HINO só era planejado LOCAL e nunca chegava no host
		# (achado 2026-09-24). Vai como intenção, igual às outras ordens.
		if game.net_match != null and game.net_match.is_client():
			game.net_match.client_send_click("hero_anthem", game.hero_anthem_system.target_cell())
			game.match_ui._update_ui()
			return
		_plan_at(game.hero_anthem_system.target_cell())
		return
	# PREPARAR na base (ver HeroPrepare): um toque só, o alvo é a própria casa.
	# O cliente online manda a intenção; o host sela aqui mesmo.
	if HeroPrepareScript.is_prepare_action(action):
		var home: Vector2i = HeroMotion.home_cell(game, game._local_build_team())
		if game.net_match != null and game.net_match.is_client():
			game.net_match.client_send_click(action, home)
			game.match_ui._update_ui()
			return
		_plan_at(home)
		return
	game.status = {
		"wave": "WAVE: escolha a rota %s." % _wave_lane_options_text(),
		"feint": "%s: toque numa célula livre do seu lado, ou numa torre." % FeintVocabulary.VERB,
		"capture": "CAPTURAR: escolha uma torre neutra ou uma neutra já conquistada pelo rival.",
		# VENDER virou MODO em 2026-09-18 (ver scripts/ui/sell_mode_button.gd):
		# o botão real saiu do menu da torre e mora na HUD, então ele chega
		# aqui como ação ARMADA, igual a CAPTURAR — o alvo é o toque seguinte.
		"sell": "VENDER: toque na torre.",
		# EVOLUIR e ENVIAR vieram do menu da torre pra dock (2026-09-23): a torre
		# já nasce marcada (ver TargetVerbAim) e a barra do meio sela.
		"upgrade": "EVOLUIR: toque na torre.",
		"send": "ENVIAR: toque na torre.",
		"profane": "PROFANAR: escolha uma torre inimiga para calá-la (sem tiro nem reforço) por %d turnos." % game.PROFANAR_BEATS,
		# "interrupt" saiu desta tabela em 2026-09-06: ele nunca mais chega aqui (é atendido…
		# ver docs/notas/rituals__order_planning.md#bloco-5
	}[action]
	game.match_ui._update_ui()


## Lista as rotas disponíveis pra WAVE nesta partida, na ordem física de cima
## pra baixo do tabuleiro (topo -> superior -> inferior -> rodapé) — só entra
## a rota que o mapa escolhido realmente abriu (ver _apply_map_layout).
func _wave_lane_options_text() -> String:
	var names: Array[String] = []
	# Campo único (cena2): não existem rotas pra listar — é um campo só, mais a
	# faixa de virada quando ela abre (ver comeback_lane_system.gd).
	if game.wide_central_lane:
		names.append("central")
		if game.comeback_lane_system != null and game.comeback_lane_system.active:
			names.append(game._lane_name(game.comeback_lane_system.lane_row))
	else:
		if game.top_lane_active:
			names.append("do topo")
		names.append("superior")
		names.append("inferior")
		if game.footer_lane_active:
			names.append("do rodapé")
	if names.size() <= 1:
		return names[0]
	return ", ".join(names.slice(0, -1)) + " ou " + names[-1]


## GUARDA um clique de dock que chegou fora da janela de decisão, com o aviso do que…
## ver docs/notas/rituals__order_planning.md#buffer-out-of-phase
func _buffer_out_of_phase(kind: String, value: String, label: String) -> void:
	game.turn_phase.buffer(kind, value)
	AudioManager.play_ui("Hover")
	game.status = "%s GUARDADO — entra sozinho quando a virada parar o tempo." % label.to_upper()
	game.match_ui._update_ui()


## Nome legível da ação pro aviso de "guardado". Cai no próprio identificador
## se a ação for nova e ninguém tiver batizado ela aqui — feio, mas nunca
## silencioso.
func _action_label(action: String) -> String:
	return {
		"wave": "wave", "feint": "feint", "capture": "capturar",
		"profane": "profanar", "interrupt": "interromper", "hero_anthem": "hino",
		"sell": "vender", "feint_sell": "mentir venda",
		"send": "enviar", "feint_send": "mentir envio",
		"prepare_sharpen": "afiar", "prepare_recruit": "recrutar", "prepare_save": "guardar",
	}.get(action, action)


## INTERROMPER DE UM CLIQUE (2026-09-06, pedido do usuário).
## ver docs/notas/rituals__order_planning.md#interrupt-now
func _interrupt_now() -> void:
	if InterruptCharges.dormant():  # ROMPER adormecido: nenhum toque/atalho chega aqui com efeito.
		return
	var team: String = game._local_build_team()
	# OU BLEFA, OU INTERROMPE (ver FeintLock): sair do próprio blefe pra
	# cancelar transformava a mentira em camuflagem grátis. Agora o botão está
	# apagado e o clique é recusado aqui, com a frase do dilema.
	if FeintLock.blocks_interrupt(game, team):
		AudioManager.play_ui("Erro")
		game.status = FeintLock.STATUS
		game.match_ui._update_ui()
		return
	var cell: Vector2i = game.ritual_system.interrupt_default_target(team)
	if cell == Vector2i(-1, -1):
		AudioManager.play_ui("Erro")
		game.status = "NADA PRA CANCELAR — o inimigo não tem nenhum ritual em andamento."
		game.match_ui._update_ui()
		return
	# Durante o Ultimate, INTERROMPER vira uma fila. O show termina primeiro;
	# só então o pedido vira a investida normal.
	if game.hero_ultimate_system != null and game.hero_ultimate_system.is_showing(team):
		if game.net_match != null and game.net_match.is_client():
			AudioManager.play_ui("Clique")
			game.net_match.client_send_click("interrupt", cell)
			game.status = "INTERROMPER em fila — será executado quando o Ultimate terminar."
		else:
			if not game.ritual_system._queue_interrupt_after_ultimate(team, cell):
				AudioManager.play_ui("Erro")
				game.status = "INTERROMPER indisponível: sem carga ou ouro suficiente."
				game.match_ui._update_ui()
				return
			AudioManager.play_ui("Clique")
			game.status = "INTERROMPER em fila — será executado quando o Ultimate terminar."
		game.match_ui._update_ui()
		return
	# HERÓI OCUPADO (2026-09-23): com outra ordem andando, o clique virava ordem
	# da PRÓXIMA virada — e a janela seguinte se fechava sozinha (auto-avanço) com
	# o herói correndo pra um alvo velho. INTERROMPER só vale nesta batalha.
	var busy_order: Dictionary = game.blue_active if team == "blue" else game.red_active
	if not busy_order.is_empty():
		AudioManager.play_ui("Erro")
		game.status = "HERÓI OCUPADO — interrompa quando ele chegar."
		game.match_ui._update_ui()
		return
	# CLIENTE online não resolve nada localmente: manda a intenção pro host, igual o…
	# ver docs/notas/rituals__order_planning.md#bloco-8
	if game.net_match != null and game.net_match.is_client():
		AudioManager.play_ui("Clique")
		game.net_match.client_send_click("interrupt", cell)
		game.tower_system._close_tower_menu()
		game.status = "INTERROMPER enviado."
		game.match_ui._update_ui()
		return
	AudioManager.play_ui("Clique")
	game.tower_system._close_tower_menu()
	game.pending_tower_slot = ""
	game.queued_order = {}
	game.order_sealed = false
	# _plan_at lê `selected_action` pra saber qual ramo rodar — é o "clique" que
	# estamos fingindo.
	game.selected_action = "interrupt"
	_plan_at(cell)


## Recusa SILENCIOSA de um clique no TABULEIRO fora da janela.
## ver docs/notas/rituals__order_planning.md#reject-out-of-phase
func _reject_out_of_phase() -> void:
	if game.turn_phase.deciding():
		# Sub-fase de LEITURA: a janela JÁ abriu, o mundo já está parado, mas as
		# placas ainda estão subindo (ver TurnPhaseTuning.read_seconds). Dizer
		# "só assista" aqui seria mentira — falta um instante, não um turno.
		game.status = "Deixe as ordens aparecerem — o dock acende em seguida."
	else:
		game.status = "AGORA É SÓ ASSISTIR — escolha a ação no dock e ela entra na próxima parada."
	game.match_ui._update_ui()


func _unhandled_input(event: InputEvent) -> void:
	# HUD de diagnóstico. F3 no PC — mas no MAC o F3 é do sistema (Mission Control): sem…
	# ver docs/notas/rituals__order_planning.md#bloco-10
	if event is InputEventKey and event.pressed and not event.echo:
		var wants_hud: bool = (
			event.keycode == KEY_F3
			or (event.keycode == KEY_D and (event.meta_pressed or event.ctrl_pressed))
		)
		if wants_hud:
			game._toggle_debug_hud()
			return
	# P PULA A ABERTURA (Turno Zero) e cai direto na preparação — ver
	# TurnZeroSystem.skip_intro. Fica ANTES do corte de game_over abaixo porque
	# a abertura acontece antes de a partida existir de fato.
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_P:
		if game.turn_zero_system != null and game.turn_zero_system.skip_intro():
			game.get_viewport().set_input_as_handled()
			return
	# Na preparação do turno zero é válido começar sem torre. Espaço usa o
	# mesmo método do botão PASSAR, antes das regras da janela de revelação.
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_SPACE:
		if game.tutorial_input_locked():
			game.get_viewport().set_input_as_handled()
			return
		if game.turn_zero_system != null and game.turn_zero_system.pass_preparation():
			game.get_viewport().set_input_as_handled()
			return
	if game.game_over or not game.capture_contest.is_empty():
		return
	# Cancelar um upgrade já selado é permitido mesmo quando a aula bloqueia
	# novas ações no tabuleiro; a checagem precisa vir antes da trava de ensino.
	if _cancel_queued_upgrade_on_target_tap(event):
		return
	# A Forja continua clicável durante a aula para permitir sua captura.
	if game.teaching_board_locked():
		var teaching_cell := _pointer_cell_from_event(event) if _is_primary_board_press(event) else Vector2i(-1, -1)
		if teaching_cell != game.neutral_tower_cell:
			return
	# ESPAÇO/ENTER cortam a FASE DE REVELAÇÃO (ver REVEAL_SECONDS) pra quem já leu e quer…
	# ver docs/notas/rituals__order_planning.md#bloco-11
	if event is InputEventKey and event.pressed and event.keycode in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER] and game.reveal_active():
		# O CALDEIRÃO É O PASSAR (2026-09-25): com a base do herói, a tecla abre/fecha
		# o anel do PREPARAR em vez de passar a vez — igual ao botão PASSAR.
		# ver docs/notas/rituals__order_planning.md#espaco-caldeirao
		if event.echo:
			return
		if game.board_ring != null and game.board_ring.toggle_base():
			return
		game._end_reveal_early()
		return
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		_cancel_targeting()
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
		# LEQUE DE EMOTE (2026-09-02, relato do usuário: "clicar fora com o esquerdo ou…
		# ver docs/notas/rituals__order_planning.md#bloco-12
		if game.emote_system._flyout != null:
			game.emote_system._close_flyout()
			return
		_cancel_targeting()
		return
	# ARRASTE COM O DEDO APOIADO (2026-09-08, ver scripts/ui/touch_place_aim.gd): é o…
	# ver docs/notas/rituals__order_planning.md#bloco-13
	if event is InputEventMouseMotion and (event.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
		if game.touch_place_aim != null and game.touch_place_aim.aiming() and not game.match_ui._mouse_is_over_ui():
			game.touch_place_aim.on_board_drag()
		return
	if not _is_primary_board_press(event):
		return
	# LEQUE DE EMOTE: um clique esquerdo que sobrevive até aqui com o leque aberto é, por…
	# ver docs/notas/rituals__order_planning.md#bloco-14
	if game.emote_system._flyout != null:
		game.emote_system._close_flyout()
		return
	# Um toque que chegou ao tabuleiro já não está sobre um Control que o Godot
	# tenha consumido. A checagem baseada no mouse pode estar apontando para a
	# posição anterior do cursor no cliente touch, então ela vale só para mouse.
	if not (event is InputEventScreenTouch) and game.match_ui._mouse_is_over_ui():
		return
	# TRAVA DE SEGURANÇA durante o zoom dramático de EVENTO ou CANCELAMENTO (freeze_kind…
	# ver docs/notas/rituals__order_planning.md#bloco-15
	if game.freeze_until_ms > 0 and game.freeze_kind in ["event", "tower_level_up", "cancel", "ultimate", "dash", "auction", "combat_intro", "chest"]:
		return
	# BAÚ DA ULTIMATE: tocar nele no combate manda o herói buscar (ver UltChest).
	if game.ult_chest != null and game.ult_chest.on_board_press(_pointer_cell_from_event(event)):
		return
	# O ANEL NO TABULEIRO (sem dock, ver scripts/ui/board_ring/board_ring.gd):
	# chão seu, torre sua, Forja e o seu herói abrem as opções em volta do toque,
	# em qualquer fase (no combate a escolha fica GUARDADA, como na dock).
	if game.board_ring != null and game.board_ring.on_board_press(event):
		return
	# INSPEÇÃO DURANTE O COMBATE: a torre inimiga abre apenas como ficha de
	# leitura. O menu desabilita os botões depois, então nenhum ritual pode ser
	# iniciado fora da fase de decisão.
	var pointer_screen_pos := _pointer_screen_position(event)
	var inspect_raw_cell: Vector2i = _pointer_cell_from_event(event)
	var inspect_cell: Vector2i = game._resolve_cell(inspect_raw_cell)
	var inspect_neutral: bool = inspect_cell == game.neutral_tower_cell and game.towers.has(inspect_cell)
	if not game.turn_phase.can_act() and game.turn_phase.can_inspect_towers() \
			and not inspect_neutral and _enemy_tower_at(inspect_raw_cell):
		game.tower_system._open_tower_menu(inspect_cell, game._local_build_team(), pointer_screen_pos)
		return
	# FASE DE COMBATE (2026-09-06, ver scripts/match/turn_phase.gd): o clique no…
	# ver docs/notas/rituals__order_planning.md#bloco-16
	if not game.turn_phase.can_act():
		if inspect_neutral:
			return
		_reject_out_of_phase()
		return
	var raw_cell: Vector2i = inspect_raw_cell
	# Verbo em torre de pé armado (ver TargetVerbAim): o toque só troca a torre
	# marcada ou larga a mira — quem sela é a barra do meio. (O _input já
	# atende isto antes; aqui é a rede de segurança.)
	if game.target_verb_aim != null and game.target_verb_aim.armed():
		if not game.target_verb_aim.on_board_press(raw_cell):
			_cancel_targeting()
		return
	if not game._valid_cell(raw_cell):
		# 2026-09-01: por algumas horas clicar no NÚCLEO abria um menu de contexto com a wave…
		# ver docs/notas/rituals__order_planning.md#bloco-17
		if (game.selected_action == "tower" or game.selected_action == "feint_tower") \
				and not (game.touch_place_aim != null and game.touch_place_aim.armed()):
			_cancel_targeting()
		else:
			game.tower_system._close_tower_menu()
		if game.touch_place_aim != null and game.touch_place_aim.armed():
			game.touch_place_aim.on_board_press(raw_cell)
		return
	# Clicar em qualquer célula do "corpo" de uma torre grande (ranged/especial) precisa…
	# ver docs/notas/rituals__order_planning.md#cell
	var cell: Vector2i = raw_cell if (game.selected_action == "tower" or game.selected_action == "feint_tower") else game._resolve_cell(raw_cell)
	if game.selected_action in ["sell", "feint_sell"] and TowerSell.blocked_by_attack(game, cell, game._local_build_team()):
		var sale_type: String = game.selected_action
		_cancel_targeting(false)
		TowerSell.refuse_order_during_attack(game, {"type": sale_type, "target": cell}, game._local_build_team())
		game.match_ui._update_ui()
		return
	# Clique esquerdo fora da zona de construção (por exemplo, no meio da lane)
	# cancela o modo de colocação. Sem este ramo o clique era tratado como um
	# alvo inválido, mas o fantasma continuava preso ao mouse.
	if (game.selected_action == "tower" or game.selected_action == "feint_tower") \
		and not game.tower_system._is_tower_cell(cell) \
		and not (game.touch_place_aim != null and game.touch_place_aim.armed()):
		_cancel_targeting()
		return
	# MIRA DE DUAS ETAPAS DO CELULAR (2026-09-08, ver scripts/ui/touch_place_aim.
	# ver docs/notas/rituals__order_planning.md#bloco-19
	if game.touch_place_aim != null and game.touch_place_aim.armed():
		if game.touch_place_aim.on_board_press(cell):
			return
		cell = game.touch_place_aim.aim_cell
	# CLIENTE online: não planeja localmente.
	# ver docs/notas/rituals__order_planning.md#bloco-20
	if game.net_match != null and game.net_match.is_client():
		var my_team: String = game._local_build_team()
		var any_project_here: bool = game.ritual_system._has_blue_project_at(cell) or game.ritual_system._has_enemy_project_at(cell, "blue")
		# CÉLULA VAZIA construível DO CLIENTE (x >= 6, espelho do `cell.x <= 4`
		# do host) — mesma conta que my_buildable_click faz mais abaixo, subida
		# pra cá porque o ramo do FEINT logo em seguida precisa dela.
		var my_buildable_click: bool = not game.towers.has(cell) and game.in_build_zone_x(cell.x, "red") and game.tower_system._is_tower_cell(cell) and not game.tower_footprint_owner.has(cell)
		if not game.selected_action.is_empty():
			# A Forja não abre menu com clique comum. MENTIR armado, porém,
			# oferece o blefe de CAPTURA explicitamente, como o menu da célula vazia.
			if game.selected_action == "feint" and cell == game.neutral_tower_cell and game.towers.has(cell):
				_cancel_targeting()
				game.tower_system._open_tower_menu(cell, my_team, pointer_screen_pos, true)
				return
			# FEINT armado + célula vazia = ABRIR O MENU DE ARQUÉTIPO, não mandar ordem…
			# ver docs/notas/rituals__order_planning.md#bloco-21
			if game.selected_action == "feint" and my_buildable_click and not any_project_here:
				_cancel_targeting()
				game.tower_system._open_tower_menu(cell, my_team, pointer_screen_pos, true)
				return
			if game.selected_action != "tower" and game.selected_action != "feint_tower" and cell != game.neutral_tower_cell and (game.towers.has(cell) or any_project_here) and not _is_valid_target_for_selected_action(cell):
				_cancel_targeting()
				game.tower_system._open_tower_menu(cell, my_team, pointer_screen_pos)
				return
			# Feedback local imediato pra construção/blefe: prende o fantasma na célula escolhida…
			# ver docs/notas/rituals__order_planning.md#bloco-22
			if game.selected_action == "tower" or game.selected_action == "feint_tower":
				# Construção real e blefe de ARQUÉTIPO: _resolve_tower_anchor (my_team = vermelho) já…
				# ver docs/notas/rituals__order_planning.md#ghost-anchor
				var ghost_anchor: Vector2i = game.tower_system._resolve_tower_anchor(game.pending_tower_slot, cell, my_team)
				if ghost_anchor.x < 0 or not game.tower_system._is_tower_footprint_free(ghost_anchor, game.pending_tower_slot):
					AudioManager.play_ui("Erro")
					game.status = "SEM ESPAÇO para essa torre aqui — tente outra célula do seu lado."
					game.match_ui._update_ui()
					return
				if game.tower_ghost_node != null:
					game.tower_system._confirm_tower_ghost(ghost_anchor)
			game.net_match.client_send_click(game.selected_action, cell)
			game.tower_system._close_tower_menu()
			return
		if not game.map_event.is_empty() and cell == game.map_event.cell:
			game.tower_system._close_tower_menu()
			game.net_match.client_send_click("", cell)
			return
		if cell == game.neutral_tower_cell:
			game.tower_system._close_tower_menu()
			return
		# Torre SUA que pode evoluir: o toque arma o EVOLUIR nela (ver o ramo
		# do host, logo abaixo).
		if game.target_verb_aim != null and game.target_verb_aim.try_shortcut(raw_cell):
			game.tower_system._close_tower_menu()
			return
		# Clicar no HERÓI INIMIGO abre o menu dele (ver o comentário no ramo do
		# host, logo abaixo) — vale igual pro cliente online.
		var foe_hero_click_c: bool = game.ritual_system.interrupt_target_for_cell(cell, my_team) != Vector2i(-1, -1)
		if (game.towers.has(cell) and cell != game.neutral_tower_cell) or (any_project_here and cell != game.neutral_tower_cell) or foe_hero_click_c:
			game.tower_system._open_tower_menu(cell, my_team, pointer_screen_pos)
		else:
			game.tower_system._close_tower_menu()
		return
	if game.selected_action.is_empty():
		# RELÍQUIA (2026-08-26): clicar nela sem nenhuma ação escolhida manda o herói só…
		# ver docs/notas/rituals__order_planning.md#bloco-24
		if not game.map_event.is_empty() and cell == game.map_event.cell:
			game.tower_system._close_tower_menu()
			# Janela de reação já fechada pra este time (pedido do usuário 2026-08-31): clicar…
			# ver docs/notas/rituals__order_planning.md#bloco-25
			if not game.map_event_system._is_target_window_open("blue"):
				if BlackoutShield.is_shield(game.map_event.get("prize", {})):
					game.status = "Tarde demais: o herói tinha que ter saído pro gerador na virada do aviso."
				else:
					game.status = "Tarde demais: a janela pra buscar esta relíquia já fechou."
				game.match_ui._update_ui()
				return
			_plan_at(cell)
			return
		if cell == game.neutral_tower_cell:
			game.tower_system._close_tower_menu()
			return
		# CÉLULA VAZIA NÃO ABRE MENU (2026-09-22): torre nova sai do dock, e o
		# único menu que a célula vazia ainda abre é o do MENTIR (ramo do feint
		# em _plan_at). Um menu de CONSTRUIR aqui era o mesmo botão em dois
		# lugares, e o jogador confundia com o blefe.
		# TORRE SUA QUE PODE EVOLUIR (2026-09-23): o toque arma o EVOLUIR nela
		# e a barra do meio aparece (ver TargetVerbAim.try_shortcut) — os
		# verbos saíram do menu da torre. As outras torres abrem só a ficha.
		if game.target_verb_aim != null and game.target_verb_aim.try_shortcut(raw_cell):
			game.tower_system._close_tower_menu()
			return
		# CLIQUE NO HERÓI INIMIGO (2026-09-05, pedido do usuário: "se eu clicar no Herói…
		# ver docs/notas/rituals__order_planning.md#foe-hero-click
		var foe_hero_click: bool = game.ritual_system.interrupt_target_for_cell(cell, "blue") != Vector2i(-1, -1)
		if (game.towers.has(cell) and cell != game.neutral_tower_cell) \
				or ((game.ritual_system._has_blue_project_at(cell) or game.ritual_system._has_enemy_project_at(cell, "blue")) and cell != game.neutral_tower_cell) \
				or foe_hero_click:
			game.tower_system._open_tower_menu(cell, "blue", pointer_screen_pos)
		else:
			game.tower_system._close_tower_menu()
		return
	if game.selected_action == "feint" and cell == game.neutral_tower_cell and game.towers.has(cell):
		_cancel_targeting()
		game.tower_system._open_tower_menu(cell, "blue", pointer_screen_pos, true)
		return
	if game.selected_action != "tower" and game.selected_action != "feint_tower" and cell != game.neutral_tower_cell and (game.towers.has(cell) or game.ritual_system._has_blue_project_at(cell) or game.ritual_system._has_enemy_project_at(cell, "blue")) and not _is_valid_target_for_selected_action(cell):
		_cancel_targeting()
		game.tower_system._open_tower_menu(cell, "blue", pointer_screen_pos)
		return
	game.tower_system._close_tower_menu()
	_plan_at(cell, event.position)


## Só torres do adversário entram no modo de inspeção durante o combate.
func _enemy_tower_at(raw_cell: Vector2i) -> bool:
	if not game._valid_cell(raw_cell):
		return false
	var cell: Vector2i = game._resolve_cell(raw_cell)
	if not game.towers.has(cell):
		return false
	var owner := str(game.towers.get(cell, ""))
	return not owner.is_empty() and owner != game._local_build_team()


## SELA A TORRE/BLEFE NA CÉLULA QUE O MENU JÁ CONHECE (2026-09-06, bug relatado: "a…
## ver docs/notas/rituals__order_planning.md#place-pending-tower-at
func place_pending_tower_at(cell: Vector2i) -> void:
	if game.pending_tower_slot.is_empty():
		return
	if game.net_match == null or not game.net_match.is_client():
		_plan_at(cell)
		return
	# CLIENTE ONLINE: mesmo par de checagens do clique no tabuleiro (ver o ramo…
	# ver docs/notas/rituals__order_planning.md#my-team
	var my_team: String = game._local_build_team()
	var ghost_anchor: Vector2i = game.tower_system._resolve_tower_anchor(game.pending_tower_slot, cell, my_team)
	if ghost_anchor.x < 0 or not game.tower_system._is_tower_footprint_free(ghost_anchor, game.pending_tower_slot):
		AudioManager.play_ui("Erro")
		game.status = "SEM ESPAÇO para essa torre aqui — tente outra célula do seu lado."
		game.match_ui._update_ui()
		return
	if game.tower_ghost_node != null:
		game.tower_system._confirm_tower_ghost(ghost_anchor)
	game.net_match.client_send_click(game.selected_action, cell)
	game.tower_system._close_tower_menu()


## CHEGADA DE EVENTO (2026-09-08, pedido do usuário: "menus instanciados e abertos…
## ver docs/notas/rituals__order_planning.md#abort-planning-ui-for-event
func abort_planning_ui_for_event() -> void:
	game.tower_system._close_tower_menu()
	game.emote_system._close_flyout()
	if game.order_sealed:
		var cancelled_type := str(game.queued_order.get("type", ""))
		if game.net_match != null and game.net_match.is_client():
			NetManager.send_order({"action": "cancel_queued"})
		game.queued_order = {}
		game.order_sealed = false
		if cancelled_type == "hero_ultimate":
			game.blue_hero_ultimate_armed = false
		game.selected_action = ""
		game.pending_tower_slot = ""
		game.tower_system._clear_tower_ghost()
		return
	if game.touch_place_aim != null:
		game.touch_place_aim.stop()
	if game.target_verb_aim != null:
		game.target_verb_aim.stop()
	game.tower_system._clear_tower_ghost()
	game.selected_action = ""
	game.pending_tower_slot = ""
	game.queued_order = {}


## `play_error` false = troca de verbo pela dock (o botão novo já toca o
## clique dele; o bipe de erro no meio lia como "deu errado").
func _cancel_targeting(play_error: bool = true) -> void:
	# A mira por toque morre junto com a ação armada: ESC, botão direito e o ✗
	# do próprio par de botões caem todos aqui.
	if game.touch_place_aim != null:
		game.touch_place_aim.stop()
	if game.target_verb_aim != null:
		game.target_verb_aim.stop()
	if game.board_ring != null:
		game.board_ring.close()
	game.tower_system._clear_tower_ghost()
	game.emote_system._close_flyout()
	if game.selected_action.is_empty():
		game.tower_system._close_tower_menu()
		return
	game.selected_action = ""
	game.pending_tower_slot = ""
	if play_error:
		AudioManager.play_ui("Erro")
	game.tower_system._close_tower_menu()
	game.status = "Escolha uma ação ou clique numa torre para ver suas opções."
	game.match_ui._update_ui()


func _plan_at(cell: Vector2i, pointer_screen_position: Vector2 = Vector2(-1.0, -1.0)) -> void:
	if game.selected_action in ["sell", "feint_sell"] and TowerSell.blocked_by_attack(game, cell, game._local_build_team()):
		var sale_type: String = game.selected_action
		_cancel_targeting(false)
		TowerSell.refuse_order_during_attack(game, {"type": sale_type, "target": cell}, game._local_build_team())
		game.match_ui._update_ui()
		return
	if game.selected_action == "tower":
		if game.pending_tower_slot.is_empty():
			# Não deve acontecer (cada botão de arquétipo já seta os dois juntos
			# em _start_tower_build), mas por segurança não deixa montar uma
			# ordem de torre sem tipo definido.
			_cancel_targeting()
			return
		var anchor: Vector2i = game.tower_system._resolve_tower_anchor(game.pending_tower_slot, cell)
		if anchor.x < 0 or not game.tower_system._is_tower_footprint_free(anchor, game.pending_tower_slot):
			# Clique inválido durante a colocação não cancela a torre — só avisa com som de erro…
			# ver docs/notas/rituals__order_planning.md#bloco-31
			AudioManager.play_ui("Erro")
			game.status = "SEM ESPAÇO para essa torre aqui — tente outra célula do seu lado."
			game.match_ui._update_ui()
			return
		# feeder_row = a linha que o CLIQUE mirou, não a âncora resolvida (ver
		# tower_feeder_row) — pra alcance/especial as duas podem diferir.
		# "aim" = a ordem de mira da build (aba TORRES do loadout); a torre nasce com ela
		# (ver TowerAim / ritual_progress). Vazio = PERTO.
		game.queued_order = {"type": "tower", "target": anchor, "cost": game.tower_system._tower_cost_for_slot(game.pending_tower_slot), "slot": game.pending_tower_slot, "variant": game.pending_tower_variant, "aim": game.pending_tower_aim, "feeder_row": cell.y}
		game.pending_tower_aim = ""
	elif game.selected_action == "wave":
		# A FAIXA DE VIRADA não aceita wave do dock: só a torre da zona adjacente
		# pode alimentá-la, mantendo a origem de cada reforço explícita.
		# ver docs/notas/rituals__order_planning.md#bloco-32
		if game.comeback_lane_system.owns_row(cell.y):
			_cancel_targeting()
			game.status = "A FAIXA DE VIRADA só recebe reforços de torres construídas na zona correspondente."
			return
		if not game._is_lane_row(cell.y):
			_cancel_targeting()
			game.status = "Waves só podem ser enviadas pela rota %s." % _wave_lane_options_text()
			return
		# "feeder_row" = a FILEIRA clicada, igual à torre (ver MarchBand): no campo
		# único a lane é sempre a mesma, então é a altura do clique que escolhe a
		# grid por onde a wave marcha.
		game.queued_order = {"type": "wave", "lane": game._nearest_lane(cell.y), "cost": game.WAVE_COST, "feeder_row": cell.y}
	elif game.selected_action == "feint":
		if not game.PROFANE_ACTION_ENABLED and game.tower_system._is_profanable_tower(cell, "blue"):
			_cancel_targeting()
			return
		# TORRE PRÓPRIA AINDA EM CONSTRUÇÃO (pedido do usuário 2026-09-01, ver…
		# ver docs/notas/rituals__order_planning.md#own-build-here
		var own_build_here: Dictionary = game.ritual_system._project("blue")
		if not own_build_here.is_empty() and str(own_build_here.get("type", "")) == "tower" and own_build_here.get("target", Vector2i(-1, -1)) == cell:
			game.queued_order = {"type": "feint_upgrade", "target": cell, "cost": FeintStake.of(game, "feint_upgrade", cell)}
		elif game.towers.get(cell, "") == "neutral" or game.captured_towers.has(cell):
			game.queued_order = {"type": "feint_capture", "target": cell, "cost": FeintStake.of(game, "feint_capture", cell)}
		elif game.towers.has(cell) and game.towers[cell] == "blue":
			game.queued_order = {"type": "feint_upgrade", "target": cell, "cost": FeintStake.of(game, "feint_upgrade", cell)}
		elif game.towers.has(cell) and game.towers[cell] != "blue":
			game.queued_order = {"type": "feint_profane", "target": cell, "cost": FeintStake.of(game, "feint_profane", cell)}
		elif game.in_build_zone_x(cell.x, "blue") and game.tower_system._is_tower_cell(cell) and not game.towers.has(cell) and not game.tower_footprint_owner.has(cell):
			# Blefe de CONSTRUÇÃO precisa de arquétipo antes de mirar célula — em vez de só um…
			# ver docs/notas/rituals__order_planning.md#bloco-35
			_cancel_targeting()
			# feint_only: o menu abre já como MENTIR (ver TowerBuildIconRow.
			# build_row) — o fantasma de cada arquétipo, apagado se não cabe
			# ou se o ouro não sustenta a aposta.
			game.tower_system._open_tower_menu(cell, "blue", pointer_screen_position, true)
			return
		else:
			_cancel_targeting()
			game.status = "Feint só pode blefar construção, upgrade, captura ou profanação."
			return
	elif game.selected_action == "feint_tower":
		if game.pending_tower_slot.is_empty():
			_cancel_targeting()
			return
		var feint_anchor: Vector2i = game.tower_system._resolve_tower_anchor(game.pending_tower_slot, cell)
		if feint_anchor.x < 0 or not game.tower_system._is_tower_footprint_free(feint_anchor, game.pending_tower_slot):
			# Mesma regra da construção real (ver ramo "tower" acima): clique
			# inválido não cancela o blefe, só avisa e deixa o fantasma preso
			# no mouse pra tentar outra célula.
			AudioManager.play_ui("Erro")
			game.status = "SEM ESPAÇO para essa torre aqui — tente outra célula do seu lado."
			game.match_ui._update_ui()
			return
		game.queued_order = {"type": "feint", "target": feint_anchor, "cost": FeintStake.of(game, "feint", feint_anchor, game.pending_tower_slot), "slot": game.pending_tower_slot, "feeder_row": cell.y}
	elif game.selected_action == "capture":
		if not game.tower_system._is_capturable_tower(cell, "blue"):
			_cancel_targeting()
			game.status = "Capturar só funciona em torres neutras — inclusive as neutras já conquistadas pelo rival."
			return
		game.queued_order = {"type": "capture", "target": cell, "cost": game.CAPTURE_COST}
	elif game.selected_action == "profane":
		if not game.PROFANE_ACTION_ENABLED:
			_cancel_targeting()
			return
		if not game.tower_system._is_profanable_tower(cell, "blue"):
			_cancel_targeting()
			game.status = "Profanar só funciona em torres inimigas construídas; torres capturadas devem ser recapturadas."
			return
		game.queued_order = {"type": "profane", "target": cell, "cost": game.PROFANAR_COST}
	elif game.selected_action == "interrupt":
		# Clicar no HERÓI inimigo vale tanto quanto clicar na obra dele (ver
		# ritual_system.interrupt_target_for_cell) — daqui pra baixo `cell` é
		# sempre a célula do RITUAL, que é o que se cancela.
		var interrupt_cell: Vector2i = game.ritual_system.interrupt_target_for_cell(cell, "blue")
		if interrupt_cell == Vector2i(-1, -1):
			_cancel_targeting()
			game.status = "Só é possível interromper um ritual inimigo que já esteja visível."
			return
		cell = interrupt_cell
		# O custo em OURO do interromper vem do sistema de CARGAS (ver…
		# ver docs/notas/rituals__order_planning.md#interrupt-order
		var interrupt_order := {"type": "interrupt", "target": cell, "cost": game.interrupt_charges.gold_cost("blue")}
		# Mesma folga de _begin_order: o INTERROMPER resolve de até 2 células "ao lado"…
		# ver docs/notas/rituals__order_planning.md#bloco-37
		if game.ritual_system._find_interrupt_stand_cell("blue", interrupt_order) == Vector2i(-1, -1):
			game.selected_action = ""
			game.ritual_system._report_no_space("blue", cell)
			game.match_ui._update_ui()
			return
		# OU BLEFA, OU INTERROMPE (ver FeintLock): a mira pode ter sido armada
		# antes do blefe nascer, então a trava é repetida no commit.
		if FeintLock.blocks_interrupt(game, "blue"):
			game.selected_action = ""
			game.status = FeintLock.STATUS
			game.match_ui._update_ui()
			return
		# CARGA primeiro, ouro depois: sem carga não existe cancelamento (a válvula de ouro…
		# ver docs/notas/rituals__order_planning.md#bloco-38
		if not game.interrupt_charges.can_spend("blue"):
			game.selected_action = ""
			game.status = "Sem carga de INTERROMPER — a próxima volta em %d virada(s)." % game.interrupt_charges.cooldown_left("blue")
			game.match_ui._update_ui()
			return
		if game.blue_gold < int(interrupt_order.cost):
			game.selected_action = ""
			game.status = "Ouro insuficiente para essa ordem."
			game.match_ui._update_ui()
			return
		game.selected_action = ""
		# Balanceamento 2026-08-21: Interromper corta a fila de "planeja e espera a virada"…
		# ver docs/notas/rituals__order_planning.md#bloco-39
		if game.blue_active.is_empty():
			game.blue_active = interrupt_order
			game.ritual_system._begin_order(game.blue_active, "blue")
			game.status = "%s corre para interromper o ritual em %s." % [game._team_name("blue"), game._cell_name(cell)]
		else:
			# Herói ocupado: NÃO vira ordem da próxima virada (ver _interrupt_now).
			AudioManager.play_ui("Erro")
			game.status = "HERÓI OCUPADO — interrompa quando ele chegar."
		game.match_ui._update_ui()
		return
	elif game.selected_action == "upgrade":
		# TORRE MARCADA (09-30): sob ataque, o aviso certo em vez do "não pode" genérico.
		if MarkedTowerLock.locked(game, cell) and game.towers.get(cell, "") == game._local_build_team():
			_cancel_targeting()
			MarkedTowerLock.alert(game, cell)
			return
		# Nível EFETIVO (pedido do usuário 2026-09-01, ver tower_system.
		# ver docs/notas/rituals__order_planning.md#base-level
		var base_level: int = game.tower_system._tower_upgrade_effective_level(cell)
		# TORRE AINDA EM CONSTRUÇÃO (pedido do usuário 2026-09-01): ela ainda não está em…
		# ver docs/notas/rituals__order_planning.md#own-build-project
		var own_build_project: Dictionary = game.ritual_system._project("blue")
		var building_here: bool = not own_build_project.is_empty() and str(own_build_project.get("type", "")) == "tower" and own_build_project.get("target", Vector2i(-1, -1)) == cell
		if (game.towers.get(cell, "") != "blue" and not building_here) or base_level >= 3 or game.tower_march.away(cell):
			_cancel_targeting()
			game.status = "Só torres aliadas entre os níveis 1 e 2 podem evoluir."
			return
		game.queued_order = {"type": "upgrade", "target": cell, "cost": game.tower_system._tower_upgrade_cost(cell, base_level), "variant": game.pending_tower_variant}
	elif game.selected_action == "assault" or game.selected_action == "sabotage":
		# HERÓI ATACA TORRE (ver tower_assault.gd): a mana só sai quando ele parte.
		# SABOTAR (10-03) é o mesmo ataque com a pancada que apaga (ver tower_sabotage.gd).
		var assault_team: String = game._local_build_team()
		var sabotage: bool = game.selected_action == "sabotage"
		var legal: bool = game.tower_assault != null and (TowerSabotage.can_target(game, assault_team, cell) if sabotage \
			else game.tower_assault.can_target(assault_team, cell))
		if not legal:
			_cancel_targeting()
			game.status = "Só dá pra atacar torre do rival que esteja de pé."
			return
		if not game.tower_assault.can_afford(assault_team, sabotage):
			_cancel_targeting()
			game.status = "Falta MANA pra atacar (%d)." % game.tower_assault.cost_of(game.tower_assault.order_for(cell, sabotage))
			return
		game.queued_order = game.tower_assault.order_for(cell, sabotage)
	elif game.selected_action == "sell":
		# VENDER (2026-09-14, ver TowerSell): custo ZERO na ida — o ouro só
		# aparece quando o ritual FECHA, e é por isso que a venda pode ser
		# interrompida a tempo pelo adversário.
		if not TowerSell.can_sell(game, cell, game._local_build_team()):
			_cancel_targeting()
			game.status = "Só dá pra vender uma torre SUA já construída."
			return
		game.queued_order = {"type": "sell", "target": cell, "cost": 0}
	elif game.selected_action == "feint_sell":
		# A MENTIRA DA VENDA: o botão do menu já veio com a torre no alvo, e
		# ela é sempre a própria (o inimigo não vende a torre de ninguém).
		if game.towers.get(cell, "") != game._local_build_team():
			_cancel_targeting()
			return
		game.queued_order = {"type": "feint_sell", "target": cell, "cost": FeintStake.of(game, "feint_sell", cell)}
	elif game.selected_action == "send" or game.selected_action == "feint_send":
		# TORRE MARCADA (09-30): sob ataque, o aviso certo em vez do "não pode" genérico.
		if MarkedTowerLock.locked(game, cell) and game.towers.get(cell, "") == game._local_build_team():
			_cancel_targeting()
			MarkedTowerLock.alert(game, cell)
			return
		# ENVIAR: o preço acompanha o nível da torre; o blefe aposta esse preço.
		if not game.tower_march.can_send(cell, game._local_build_team()):
			_cancel_targeting()
			return
		var send_cost: int = game.tower_march.send_cost(cell) if game.selected_action == "send" else FeintStake.of(game, "feint_send", cell)
		game.queued_order = {"type": game.selected_action, "target": cell, "cost": send_cost}
	elif game.selected_action == "resume":
		if not game.ritual_system._has_blue_project_at(cell):
			_cancel_targeting()
			game.status = "Esse ritual não está mais disponível."
			return
		game.queued_order = {"type": "resume", "target": cell, "cost": 0}
	elif game.selected_action == "hero_anthem":
		game.queued_order = {"type": "hero_anthem", "target": cell, "cost": game.ANTHEM_COST}
	elif HeroPrepareScript.is_prepare_action(game.selected_action) and game.hero_prepare != null:
		game.queued_order = game.hero_prepare.order_for("blue", HeroPrepareScript.recipe_of(game.selected_action))
	else:
		game.queued_order = {"type": "move", "target": cell, "cost": 0}
	if game.ritual_system._order_requires_adjacent_cell(game.queued_order) and game.ritual_system._find_free_adjacent_cell("blue", game.queued_order) == Vector2i(-1, -1):
		game.queued_order = {}
		game.selected_action = ""
		game.pending_tower_slot = ""
		game.ritual_system._report_no_space("blue", cell)
	else:
		# Escolher o alvo já confirma a intenção.
		# ver docs/notas/rituals__order_planning.md#bloco-43
		game.order_sealed = true
		# TRAVA DE FRONTEIRA DE VIRADA (pedido do usuário 2026-09-04, ver o mesmo carimbo no…
		# ver docs/notas/rituals__order_planning.md#bloco-44
		game.queued_order["sealed_beat"] = game.beat
		var cost: int = int(game.queued_order.cost)
		if game.blue_gold < cost:
			if not MatchConfig.SCHEDULED_ORDERS_ENABLED and not MatchConfig.can_schedule_without_gold(str(game.queued_order.get("type", ""))):
				game.queued_order = {}
				game.order_sealed = false
				game.selected_action = ""
				game.pending_tower_slot = ""
				game.tower_system._clear_tower_ghost()
				game.status = "Ouro insuficiente para essa ação."
				SideHud.refuse_gold(game, game._local_build_team(), cost - game.blue_gold)
				game.match_ui._update_ui()
				return
			game.status = "ORDEM PRÉ-MARCADA (aguardando ouro %d/%d): %s" % [game.blue_gold, cost, game.ritual_system._order_label(game.queued_order)]
		else:
			game.status = "ORDEM PREPARADA: %s" % game.ritual_system._order_label(game.queued_order)
		game.selected_action = ""
		game.pending_tower_slot = ""
		# Blefe de construção (ver ramo "feint_tower" acima) usa o MESMO
		# fantasma congelado da torre real — de propósito, pro P2 não
		# conseguir diferenciar blefe de construção de verdade só olhando.
		if game.queued_order.get("type", "") == "tower" or (game.queued_order.get("type", "") == "feint" and game.queued_order.has("slot")):
			game.tower_system._confirm_tower_ghost(game.queued_order.target)
		# DECIDIU, ACABOU (2026-09-06): selar a ordem fecha a janela de decisão na hora.
		# ver docs/notas/rituals__order_planning.md#bloco-45
		game.turn_phase.commit_now()
	game.match_ui._update_ui()


## Toda célula-alvo VÁLIDA da ação armada agora — o renderer acende um retículo em…
## ver docs/notas/rituals__order_planning.md#valid-action-target-cells
func _valid_action_target_cells() -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var action: String = game.selected_action
	if action not in ["tower", "feint_tower", "capture", "profane", "interrupt", "feint", "upgrade", "sell", "send"]:
		return out
	var candidates: Array = [] if action in ["tower", "feint_tower"] else game.towers.keys()
	if action == "tower" or action == "feint_tower":
		# Durante a construção, ilumina só as casas livres do lado local. A mira
		# desenha nelas o mesmo azul do grid para orientar o toque antes de selar.
		var team: String = game._local_build_team()
		var x_min: int = 0 if team == "blue" else game.red_zone_min_x()
		var x_max: int = game.blue_zone_max_x() if team == "blue" else game.COLS - 1
		for y in game.tower_rows:
			for x in range(x_min, x_max + 1):
				candidates.append(Vector2i(x, int(y)))
	elif action == "interrupt":
		# Quem é o INIMIGO daqui (no cliente online o jogador local é o
		# vermelho, ver _is_valid_target_for_selected_action logo abaixo pro
		# porquê de não usar "red" fixo).
		var foe := "red" if game._local_build_team() == "blue" else "blue"
		# Rituais inimigos moram quase sempre numa célula de torre, mas um
		# ritual de CONSTRUÇÃO em andamento pode estar numa célula ainda vazia.
		for p in [game.ritual_system._project(foe), game.ritual_system._paused_project(foe)]:
			if not p.is_empty() and str(p.get("type", "")) != "interrupt":
				candidates.append(p.target)
		# A célula do HERÓI inimigo também acende o retículo (2026-09-05): se
		# clicar nele funciona, ele tem que APARECER como alvo — atalho que só
		# quem leu o changelog descobre não é atalho.
		candidates.append(game._hero_cell(foe))
	elif action == "feint":
		# FEINT também blefa CONSTRUÇÃO: as células vazias construíveis do
		# PRÓPRIO lado entram na varredura — azul x <= 4, vermelho x >= 6 (no
		# cliente online o jogador local é o vermelho, ver _local_build_team).
		var feint_xs: Array = range(0, game.blue_zone_max_x() + 1) if game._local_build_team() == "blue" else range(game.red_zone_min_x(), game.COLS)
		for y in range(game.min_active_row, game.inactive_row):
			for x in feint_xs:
				candidates.append(Vector2i(x, y))
	var seen := {}
	for cell in candidates:
		if seen.has(cell):
			continue
		seen[cell] = true
		if _is_valid_target_for_selected_action(cell):
			out.append(cell)
	return out


func _is_valid_target_for_selected_action(cell: Vector2i) -> bool:
	return is_valid_target(game.selected_action, cell)


## `cell` é alvo válido de `action` pro jogador LOCAL? Sem ler a ação armada:
## a dock e a TargetVerbAim perguntam por verbos que ainda nem estão armados.
## EVOLUIR/CAPTURAR usam _local_build_team (2026-09-23): no cliente online quem
## joga é o vermelho, e o "blue" fixo daqui só nunca mordeu porque o cliente
## evoluía pelo menu da torre, que não passava por esta conta.
func is_valid_target(action: String, cell: Vector2i) -> bool:
	match action:
		"tower", "feint_tower":
			var team: String = game._local_build_team()
			var anchor: Vector2i = game.tower_system._resolve_tower_anchor(game.pending_tower_slot, cell, team)
			return anchor.x >= 0 and game.tower_system._is_tower_footprint_free(anchor, game.pending_tower_slot)
		"upgrade":
			return game.towers.get(cell, "") == game._local_build_team() and game.tower_system._tower_level(cell) < 3 and not game.tower_march.away(cell) \
				and not MarkedTowerLock.locked(game, cell)
		"sell", "feint_sell":
			return TowerSell.can_sell(game, cell, game._local_build_team())
		"assault":
			return game.tower_assault != null and game.tower_assault.can_target(game._local_build_team(), cell)
		"sabotage":
			return game.tower_assault != null and TowerSabotage.can_target(game, game._local_build_team(), cell)
		"send", "feint_send":
			return game.tower_march.can_send(cell, game._local_build_team())
		"feint":
			# _local_build_team() e não "blue" fixo, mesmo motivo do ramo
			# "interrupt" abaixo: no CLIENTE online quem joga é o vermelho, e
			# esta função decide entre "mandar ordem" e "abrir menu da torre".
			return game.ritual_system._is_feint_target(cell, game._local_build_team())
		"wave":
			# _is_lane_row, não `in troop_lanes`: numa lane LARGA (campo único) só a fileira de…
			# ver docs/notas/rituals__order_planning.md#bloco-47
			return game._is_lane_row(cell.y) and not game.comeback_lane_system.owns_row(cell.y)
		"capture":
			return game.tower_system._is_capturable_tower(cell, game._local_build_team())
		"profane":
			if not game.PROFANE_ACTION_ENABLED:
				return false
			return game.tower_system._is_profanable_tower(cell, "blue")
		"interrupt":
			# Inclui a célula do herói inimigo — ver ritual_system.interrupt_target_for_cell.
			# ver docs/notas/rituals__order_planning.md#bloco-48
			return game.ritual_system.interrupt_target_for_cell(cell, game._local_build_team()) != Vector2i(-1, -1)
		"hero_anthem":
			# O hino tem UM alvo só, a célula da Relíquia (ver HeroAnthemSystem.target_cell).
			# ver docs/notas/rituals__order_planning.md#bloco-49
			return cell == game.hero_anthem_system.target_cell()
		"move":
			return true
	return false

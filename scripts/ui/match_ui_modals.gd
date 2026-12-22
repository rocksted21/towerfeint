extends RefCounted
class_name MatchUIModals
## match_ui_modals.gd — as JANELAS (quebra de MatchUI.gd, 2026-09-09). Toda
## caixa que para o jogo e pede um OK: intro da disputa, da célula de atributo,
## do APAGÃO, da faixa de virada e do evento da vez — mais a CONFIRMAÇÃO DUPLA
## (os dois lados apertando OK, o relógio dela e o espelho do cliente no
## online).
## ver docs/notas/ui__match_ui_modals.md#cabecalho
var game: Node2D
var core: MatchUI

func _init(match_node: Node2D, match_ui: MatchUI) -> void:
	game = match_node
	core = match_ui

## Alterna 1x/3x (pedido do usuário 2026-08-22).
## ver docs/notas/ui__match_ui_modals.md#show-contest-intro
func _show_contest_intro() -> void:
	game.contest_intro_shown = true
	_begin_dual_confirm("contest", game.contest_intro_modal)

func _on_contest_intro_ok_pressed() -> void:
	_confirm_dual_ok("contest", game.contest_intro_modal)

## Explicação da célula de atributo (GAME_DESIGN.md §9.2.1, 2026-08-28) — mesmo…
## ver docs/notas/ui__match_ui_modals.md#show-attribute-cell-intro
func _show_attribute_cell_intro() -> void:
	game.attribute_cell_intro_shown = true
	_begin_dual_confirm("attribute_cell", game.attribute_cell_intro_modal)

func _on_attribute_cell_intro_ok_pressed() -> void:
	_confirm_dual_ok("attribute_cell", game.attribute_cell_intro_modal)

## Aviso do APAGÃO (ver BlackoutIntroModal em MatchHUD.tscn, 2026-09-04) — mesmo…
## ver docs/notas/ui__match_ui_modals.md#show-blackout-intro
func _show_blackout_intro() -> void:
	game.blackout_intro_shown = true
	_begin_dual_confirm("blackout", game.blackout_intro_modal)

func _on_blackout_intro_ok_pressed() -> void:
	_confirm_dual_ok("blackout", game.blackout_intro_modal)

## PASSAR TURNO: o pedido entra pelo menu de opcoes e fica aberto ate os dois
## lados confirmarem. Contra a IA o lado vermelho ja nasce confirmado.
func _show_force_turn_prompt() -> void:
	if game.force_turn_modal == null or not game.can_request_force_turn():
		return
	_fill_force_turn_modal()
	# 0 = sem prazo: diferente dos avisos informativos, este pedido nao pode
	# ser aceito automaticamente por timeout.
	_begin_dual_confirm("force_turn", game.force_turn_modal, 0.0)

func _fill_force_turn_modal() -> void:
	if game.force_turn_modal == null:
		return
	var online := MatchConfig.online_active
	var line1 := game.force_turn_modal.get_node_or_null("Line1") as Label
	if line1 != null:
		line1.text = "A VIRADA ATUAL SERA ENCERRADA AGORA."
	var line2 := game.force_turn_modal.get_node_or_null("Line2") as Label
	if line2 != null:
		line2.text = (
			"O OUTRO JOGADOR PRECISA DAR OK. SO PASSA COM OS DOIS OK."
			if online else "A IA ACEITA AUTOMATICAMENTE ESTE PEDIDO."
		)

func _on_force_turn_ok_pressed() -> void:
	_confirm_dual_ok("force_turn", game.force_turn_modal)

func _on_force_turn_cancel_pressed() -> void:
	_cancel_dual_confirm("force_turn", game.force_turn_modal)

## Aviso do evento FAIXA DE VIRADA (ver ComebackLaneSystem._begin_announce) — mesmo…
## ver docs/notas/ui__match_ui_modals.md#show-comeback-lane-intro
func _show_comeback_lane_intro() -> void:
	_fill_comeback_lane_modal()
	_begin_dual_confirm("comeback_lane", game.comeback_lane_intro_modal)

## NORTE/SUL em azul e maior (ver ComebackLaneModal.write_side). Também é
## chamada no CLIENTE online, que recebe o lado pelo retrato (chave "comeback").
func _fill_comeback_lane_modal() -> void:
	if game.comeback_lane_intro_modal == null:
		return
	# Clareado como o número de dano do P1: azul puro some no contorno preto.
	ComebackLaneModal.write_side(game.comeback_lane_intro_modal, game.comeback_lane_system.open_north, game.BLUE.lightened(0.35))

func _on_comeback_lane_intro_ok_pressed() -> void:
	_confirm_dual_ok("comeback_lane", game.comeback_lane_intro_modal)

## CHEGADA DE EVENTO (2026-09-07, ver scripts/events/event_stage.gd): a janela única…
## ver docs/notas/ui__match_ui_modals.md#show-event-intro
func _show_event_intro() -> void:
	_fill_event_modal()
	_begin_dual_confirm("map_event", game.event_intro_modal, game.event_stage.modal_seconds())

## Escreve título e linha do evento da vez.
## ver docs/notas/ui__match_ui_modals.md#fill-event-modal
func _fill_event_modal() -> void:
	if game.event_intro_modal == null or game.event_stage == null:
		return
	var title := game.event_intro_modal.get_node_or_null("TitleLabel") as Label
	if title != null:
		title.text = game.event_stage.title()
	var line := game.event_intro_modal.get_node_or_null("Line1") as Label
	if line != null:
		line.text = game.event_stage.line()

func _on_event_intro_ok_pressed() -> void:
	_confirm_dual_ok("map_event", game.event_intro_modal)

## FECHO REDUNDANTE do aviso de evento (2026-09-08, relato do usuário: "aviso modal de…
## ver docs/notas/ui__match_ui_modals.md#sync-event-intro-visibility
func _sync_event_intro_visibility() -> void:
	if game.event_intro_modal == null:
		return
	var should_show: bool = game.event_stage.phase == "modal"
	if game.event_intro_modal.visible == should_show:
		return
	if should_show:
		# Preenche o texto também por este caminho — não só pelo de _sync_client_dual_confirm…
		# ver docs/notas/ui__match_ui_modals.md#bloco-9
		_fill_event_modal()
	game.event_intro_modal.visible = should_show

## Abre um modal de aviso em modo confirmação dupla — ver a var game.
## ver docs/notas/ui__match_ui_modals.md#begin-dual-confirm
func _begin_dual_confirm(kind: String, modal: Panel, timeout_seconds: float = -1.0) -> void:
	if modal == null:
		return
	var seconds: float = game.DUAL_CONFIRM_SECONDS if timeout_seconds < 0.0 else timeout_seconds
	game.dual_confirm_kind = kind
	game.dual_confirm_blue_ok = false
	# PARTIDA DE ENSINO: o boneco do veterano não tem dedo pra apertar OK — ele
	# já concordou (ver scripts/ui/first_match/teaching_puppet.gd).
	game.dual_confirm_red_ok = not (game.net_match != null and game.net_match.is_host()) \
		or TeachingPuppet.peer_is_ready(game)
	game.dual_confirm_total_seconds = seconds
	game.dual_confirm_deadline_ms = 0 if seconds <= 0.0 else Time.get_ticks_msec() + int(seconds * 1000.0)
	if core.NetMatchTuning_DEBUG.debug_log_dual_confirm:
		print("[dual] HOST abriu kind=%s prazo=%.1fs t=%d" % [kind, seconds, Time.get_ticks_msec()])
	# Manda o anúncio ANTES de parar o tempo — ver…
	# ver docs/notas/ui__match_ui_modals.md#bloco-11
	if game.net_match != null and game.net_match.active():
		game.begin_net_freeze_grace()
	else:
		Engine.time_scale = 0.0
	modal.visible = true

## O clique do jogador local só marca o OK dele — não fecha nada sozinho, quem decide…
## ver docs/notas/ui__match_ui_modals.md#confirm-dual-ok
func _confirm_dual_ok(kind: String, modal: Panel) -> void:
	AudioManager.play_ui("Clique")
	if game.net_match != null and game.net_match.is_client():
		NetManager.send_order({"action": "dual_confirm_ok", "kind": kind})
		return
	# O azul decide localmente (é quem roda a simulação de verdade).
	game.dual_confirm_blue_ok = true
	_finish_dual_confirm_if_ready(kind, modal)

func _cancel_dual_confirm(kind: String, modal: Panel) -> void:
	if kind != game.dual_confirm_kind:
		return
	AudioManager.play_ui("Clique")
	if game.net_match != null and game.net_match.is_client():
		NetManager.send_order({"action": "dual_confirm_cancel", "kind": kind})
		return
	game.dual_confirm_kind = ""
	game.dual_confirm_blue_ok = false
	game.dual_confirm_red_ok = false
	game.dual_confirm_deadline_ms = 0
	if modal != null:
		modal.visible = false
	Engine.time_scale = game.speed_multiplier
	game.status = "Pedido para forcar a virada cancelado."

func _finish_dual_confirm_if_ready(kind: String, modal: Panel) -> void:
	if game.dual_confirm_kind != kind:
		return
	var ready: bool = bool(game.dual_confirm_blue_ok) and bool(game.dual_confirm_red_ok)
	# deadline_ms == 0 = aviso SEM prazo (ver _begin_dual_confirm): só o OK
	# fecha. Sem esta guarda um prazo zerado seria "já venceu" e o modal
	# fecharia no primeiro frame.
	var timed_out: bool = int(game.dual_confirm_deadline_ms) > 0 and Time.get_ticks_msec() >= int(game.dual_confirm_deadline_ms)
	if not ready and not timed_out:
		return
	if core.NetMatchTuning_DEBUG.debug_log_dual_confirm:
		print("[dual] HOST fechou kind=%s (ready=%s timeout=%s) t=%d" % [kind, str(ready), str(timed_out), Time.get_ticks_msec()])
	game.dual_confirm_kind = ""
	if modal != null:
		modal.visible = false
	if kind == "force_turn":
		var recovered_empty_field: bool = game.combat_phase.force_end()
		game.status = (
			"Campo travado recuperado; virada passada pelos dois jogadores."
			if recovered_empty_field else "Virada passada pelos dois jogadores."
		)
		Engine.time_scale = game.speed_multiplier
		return
	# FAIXA DE VIRADA: o jogo continua PARADO depois do OK.
	# ver docs/notas/ui__match_ui_modals.md#bloco-13
	if kind == "comeback_lane":
		game.comeback_lane_system.on_intro_confirmed()
		return
	# CHEGADA DE EVENTO: o holofote P&B não morre junto com a janela — ele se dissolve na…
	# ver docs/notas/ui__match_ui_modals.md#bloco-14
	if kind == "map_event":
		game.event_stage.on_modal_closed()
	# LEILÃO DO BAÚ: os dois lances fecharam (ver UltChest.on_auction_confirmed).
	if kind == "ult_chest" and game.ult_chest != null:
		game.ult_chest.on_auction_confirmed()
	Engine.time_scale = game.speed_multiplier

## Chamada todo frame por _update_ui (que já roda mesmo com o jogo pausado — ver…
## ver docs/notas/ui__match_ui_modals.md#update-dual-confirm-timer
func _update_dual_confirm_timer() -> void:
	if game.dual_confirm_kind.is_empty():
		return
	var modal: Panel = _dual_confirm_modal(game.dual_confirm_kind)
	if modal == null:
		return

	# Aviso sem prazo (ver _begin_dual_confirm) não tem barra pra andar — e nem
	# painel com a barra: o da faixa de virada não desenha nenhuma.
	if int(game.dual_confirm_deadline_ms) > 0:
		var remaining_ms: int = game.dual_confirm_deadline_ms - Time.get_ticks_msec()
		# O denominador é o prazo REAL deste aviso (game.dual_confirm_total_ seconds, escrito…
		# ver docs/notas/ui__match_ui_modals.md#total-ms
		var total_ms: float = maxf(float(game.dual_confirm_total_seconds) * 1000.0, 1.0)
		var ratio: float = clampf(float(remaining_ms) / total_ms, 0.0, 1.0)
		var timer_fill := modal.get_node_or_null("TimerBarFill") as ColorRect
		if timer_fill != null:
			# A largura CHEIA é a do fundo da própria janela, não a constante da
			# disputa: as janelas cresceram (2026-09-09) e a barra ficava curta.
			var bg := modal.get_node_or_null("TimerBarBg") as ColorRect
			var full: float = bg.size.x if bg != null else game.CONTEST_TIMER_BAR_WIDTH
			timer_fill.size.x = full * ratio
	# CLIENTE online NÃO decide o fechamento — dual_confirm_* é autoridade do HOST e o…
	# ver docs/notas/ui__match_ui_modals.md#bloco-17
	_update_dual_confirm_ok_button(modal)
	if game.net_match != null and game.net_match.is_client():
		return
	_finish_dual_confirm_if_ready(game.dual_confirm_kind, modal)

## Botão OK dos 3 avisos de confirmação dupla, DEPOIS que o lado LOCAL já confirmou…
## ver docs/notas/ui__match_ui_modals.md#update-dual-confirm-ok-button
func _update_dual_confirm_ok_button(modal: Panel) -> void:
	var btn := modal.get_node_or_null("OkButton") as Button
	if btn == null:
		return
	var local_ok: bool = game.dual_confirm_blue_ok if game._local_build_team() == "blue" else game.dual_confirm_red_ok
	btn.disabled = local_ok
	# JOGO DE CELULAR (REGRA ZERO): o botão de OK tem ~120px.
	# ver docs/notas/ui__match_ui_modals.md#bloco-19
	btn.clip_text = true
	btn.text = "AGUARDANDO..." if local_ok else "OK"
	var cancel := modal.get_node_or_null("CancelButton") as Button
	if cancel != null:
		cancel.visible = game.dual_confirm_kind == "force_turn"

## O painel de cada tipo de aviso de confirmação dupla. Virou tabela quando
## entrou o terceiro (faixa de virada) — o `if/else` de dois casos já estava
## mentindo por omissão.
func _dual_confirm_modal(kind: String) -> Panel:
	match kind:
		"contest":
			return game.contest_intro_modal
		"attribute_cell":
			return game.attribute_cell_intro_modal
		"blackout":
			return game.blackout_intro_modal
		"comeback_lane":
			return game.comeback_lane_intro_modal
		"map_event":
			return game.event_intro_modal
		"force_turn":
			return game.force_turn_modal
		"ult_chest":
			return game.ult_chest.auction_panel() if game.ult_chest != null else null
	return null

## CLIENTE: dual_confirm_kind chega pelo retrato (net_match._apply_snapshot, já que…
## ver docs/notas/ui__match_ui_modals.md#client-dual-confirm-shown
var _client_dual_confirm_shown := ""

func _sync_client_dual_confirm() -> void:
	var kind := str(game.dual_confirm_kind)
	if kind != _client_dual_confirm_shown and not _client_dual_confirm_shown.is_empty():
		var old_modal := _dual_confirm_modal(_client_dual_confirm_shown)
		if old_modal != null:
			old_modal.visible = false
	_client_dual_confirm_shown = kind
	if kind.is_empty():
		return
	# REAFIRMA a visibilidade todo frame em vez de só no frame em que o tipo muda.
	# ver docs/notas/ui__match_ui_modals.md#modal
	var modal := _dual_confirm_modal(kind)
	# O texto da janela de evento é escrito no CLIENTE também: ele nasce vazio
	# (ver EventIntroModal.build) e quem sabe qual evento é são os campos que
	# chegaram no retrato (ver NetMatch, chave "event_stage").
	if kind == "map_event":
		_fill_event_modal()
	if kind == "comeback_lane":
		_fill_comeback_lane_modal()
	if kind == "force_turn":
		_fill_force_turn_modal()
	if modal != null and not modal.visible:
		modal.visible = true

extends RefCounted
class_name MatchUI
## Fim de partida ONLINE — ver scripts/net/net_endgame.gd. preload (e não
## class_name) porque arquivo novo só entra no cache de classes globais do
## editor depois de uma varredura, e até lá quem chama acusa "not declared".
const NetEndgame = preload("res://scripts/net/net_endgame.gd")
## Frase de "fulano desistiu" no subtítulo da tela de fim — ver
## scripts/net/net_surrender.gd.
const NetSurrender = preload("res://scripts/net/net_surrender.gd")
## Cor da moldura dos dois docks laterais — mesmo motivo do preload acima.
const DockTeamTintScript = preload("res://scripts/ui/dock_team_tint.gd")
## Hino do herói vencedor na tela de fim — mesmo motivo do preload acima.
const VictoryAnthemScript = preload("res://scripts/ui/victory_anthem.gd")
## O herói vencedor comemorando no painel de fim — mesmo motivo do preload
## acima (arquivo novo não está no cache de classes globais ainda).
const VictoryHeroStage = preload("res://scripts/ui/victory_hero_stage.gd")
const ForceTurnModal = preload("res://scripts/ui/force_turn_modal.gd")
## A barra VERDADE/MENTIRA do meio da lane — mesmo motivo dos preloads acima.
const VerbBarScript = preload("res://scripts/ui/verb_bar.gd")
## A caixa "você está blefando" ao lado do INTERROMPER — mesmo motivo.
const InterruptLockNoticeScript = preload("res://scripts/ui/interrupt_lock_notice.gd")
const SpeedHintNoticeScript = preload("res://scripts/ui/first_match/speed_hint_notice.gd")
const NeutralTowerNoticeScript = preload("res://scripts/ui/first_match/neutral_tower_notice.gd")
const UltimateUnlockNoticeScript = preload("res://scripts/ui/first_match/ultimate_unlock_notice.gd")
const FoeChargeNoticeScript = preload("res://scripts/ui/first_match/foe_charge_notice.gd")
const InterruptNowNoticeScript = preload("res://scripts/ui/first_match/interrupt_now_notice.gd")
## O caminho do ATAQUE do herói: setas até a torre + cantos nela (09-29).
const AssaultTrailScript = preload("res://scripts/ui/assault_trail.gd")
## Só pros prints de diagnóstico do aviso de confirmação dupla — ver
## NetMatchTuning.debug_log_dual_confirm.
const NetMatchTuning_DEBUG: NetMatchTuning = preload("res://tuning/net_match_tuning.tres")
## MatchUI.gd — bloco de UI tirado de arcane_feint_match.gd (2026-08-26, mesmo padrão…
## ver docs/notas/ui__MatchUI.md#bloco-1
var game: Node2D

## Botão CANCELAR embaixo do carimbo da ordem AGENDADA (ver
## scripts/ui/scheduled_order_cancel.gd). Nasce em _make_ui, atualizado todo
## quadro no fim de _update_ui.
var _scheduled_order_cancel = null
## Camada do religamento em cascata dos botões (ver dock_relight_layer.gd).
## Guardada porque _update_ui pergunta a cor de cada botão pra ela todo quadro.
var _dock_relight: DockRelightLayer = null
## Aviso ao lado do INTERROMPER travado pelo blefe (ver interrupt_lock_notice.gd).
var interrupt_lock_notice = null
## A mesma caixa ao lado do ULTIMATE ("ou blefa, ou ultimate").
var ultimate_lock_notice = null
## TUTORIAL: "tá devagar? acelere aqui" ao lado do 2x (ver speed_hint_notice.gd).
var speed_hint_notice = null
## TUTORIAL: virada depois da aula, a torre neutra (ver neutral_tower_notice.gd).
var neutral_tower_notice = null
## TUTORIAL: ultimate destravado na virada 8 (ver ultimate_unlock_notice.gd).
var ultimate_unlock_notice = null
## TUTORIAL depois da aula: carga dele à noite / INTERROMPA de dia (2026-09-25).
var foe_charge_notice = null
var interrupt_now_notice = null
var veil: MatchUIEventVeil
var dock: MatchUIDock
var modals: MatchUIModals
var game_over: MatchUIGameOver
var hud: MatchUIHud

func _init(match_node: Node2D) -> void:
	game = match_node
	veil = MatchUIEventVeil.new(match_node, self)
	dock = MatchUIDock.new(match_node, self)
	modals = MatchUIModals.new(match_node, self)
	game_over = MatchUIGameOver.new(match_node, self)
	hud = MatchUIHud.new(match_node, self)

func _make_event_dim_overlay() -> void:
	veil._make_event_dim_overlay()

func _fit_veil_to_camera() -> void:
	veil._fit_veil_to_camera()


func _update_event_dim_and_zoom() -> void:
	veil._update_event_dim_and_zoom()

func _apply_event_stage_spotlight() -> void:
	veil._apply_event_stage_spotlight()

## A HUD inteira agora vem de scenes/ui/MatchHUD.tscn (cena Control de
## verdade) — este método só instancia e liga sinais/estado; a estrutura
## visual (painéis, cores, textos fixos) mora na cena.
func _make_ui() -> void:
	var ui := game.HUD_SCENE.instantiate() as CanvasLayer
	game.add_child(ui)
	game.hud = ui
	game.tower_menu = ui.get_node("TowerMenu") as Panel
	game.contest_intro_modal = ui.get_node("ContestIntroModal") as Panel
	var contest_intro_ok := ui.get_node("ContestIntroModal/OkButton") as Button
	contest_intro_ok.pressed.connect(modals._on_contest_intro_ok_pressed)
	_add_ui_hover_sound(contest_intro_ok)
	# Célula de atributo (GAME_DESIGN.md §9.2.1, 2026-08-28): mesmo padrão do
	# ContestIntroModal acima — modal próprio, mostrado uma vez, na primeira
	# célula que aparecer na partida (ver map_event_system._announce_prize).
	game.attribute_cell_intro_modal = ui.get_node("AttributeCellIntroModal") as Panel
	var attribute_cell_intro_ok := ui.get_node("AttributeCellIntroModal/OkButton") as Button
	attribute_cell_intro_ok.pressed.connect(modals._on_attribute_cell_intro_ok_pressed)
	_add_ui_hover_sound(attribute_cell_intro_ok)
	game.blackout_intro_modal = ui.get_node("BlackoutIntroModal") as Panel
	var blackout_intro_ok := ui.get_node("BlackoutIntroModal/OkButton") as Button
	blackout_intro_ok.pressed.connect(modals._on_blackout_intro_ok_pressed)
	_add_ui_hover_sound(blackout_intro_ok)
	# PASSAR TURNO: janela sem prazo; o combate só fecha quando os dois lados
	# confirmam (ou a IA aceita automaticamente). O painel é dinamico para
	# manter o mesmo tamanho de texto nos dois modos de jogo.
	game.force_turn_modal = ForceTurnModal.build(game, ui, game.contest_intro_modal)
	var force_turn_ok := game.force_turn_modal.get_node("OkButton") as Button
	force_turn_ok.pressed.connect(modals._on_force_turn_ok_pressed)
	_add_ui_hover_sound(force_turn_ok)
	var force_turn_cancel := game.force_turn_modal.get_node("CancelButton") as Button
	force_turn_cancel.pressed.connect(modals._on_force_turn_cancel_pressed)
	_add_ui_hover_sound(force_turn_cancel)
	# FAIXA DE VIRADA (ver scripts/match/comeback_lane_system.gd): terceiro aviso de…
	# ver docs/notas/ui__MatchUI.md#bloco-2
	game.comeback_lane_intro_modal = ComebackLaneModal.build(game, ui, game.contest_intro_modal)
	var comeback_lane_intro_ok := game.comeback_lane_intro_modal.get_node("OkButton") as Button
	comeback_lane_intro_ok.pressed.connect(modals._on_comeback_lane_intro_ok_pressed)
	_add_ui_hover_sound(comeback_lane_intro_ok)
	# CHEGADA DE EVENTO (2026-09-07, ver scripts/events/event_stage.gd): a janela ÚNICA…
	# ver docs/notas/ui__MatchUI.md#bloco-3
	game.event_intro_modal = EventIntroModal.build(game, ui, game.contest_intro_modal)
	var event_intro_ok := game.event_intro_modal.get_node("OkButton") as Button
	event_intro_ok.pressed.connect(modals._on_event_intro_ok_pressed)
	_add_ui_hover_sound(event_intro_ok)
	# SPEED2X (2026-09-18, ver scripts/match/speed2x_vote.gd): o botão de
	# verdade, tamanho de dock, ao lado da RightDock. Contra IA liga sozinho;
	# ONLINE é voto (ver MatchUIHud._update_ui, que recalcula o multiplicador
	# e o texto do botão todo quadro nos dois lados).
	# ver docs/notas/ui__MatchUI.md#bloco-4
	var speed2x_button := ui.get_node("Speed2x") as Button
	game.speed_button = speed2x_button
	# VESTUÁRIO DOS BOTÕES QUE FLUTUAM FORA DO DOCK (2026-09-18): sem caixa,
	# sem texto, ícone em ESCALA 1.0 — ver scripts/ui/floating_icon_button.gd.
	# (Antes ele usava o molde do dock, que esticava a arte de 64 pra 56 e
	# borrava o pixel; relato do usuário: "tá sem definição".)
	FloatingIconButton.dress(speed2x_button, str(game.ACTION_ICONS.get("speed2x", "")))
	game.speed2x_fx = Speed2xButtonFx.new(game, speed2x_button)
	# VENDER (2026-09-18): a moeda espelhada do outro lado do tabuleiro. O
	# botão real de vender saiu do menu da torre (ficou só a mentira) porque
	# ele vivia sendo clicado no lugar do ENVIAR — aqui ele vira MODO.
	# QUEM MANDA NO 5º SLOT (2026-09-22): tem que existir ANTES do botão de
	# vender e do ultimate, porque os dois perguntam a ele já no primeiro quadro.
	game.phase_slot_swap = PhaseSlotSwap.new(game)
	game.sell_mode_button = SellModeButton.build(game, ui, self)
	speed2x_button.pressed.connect(_toggle_game_speed_2x)
	_add_ui_hover_sound(speed2x_button)
	var bid_controls := [["Bid_Plus5", 5], ["Bid_Plus10", 10], ["Bid_Minus5", -5], ["Bid_Minus10", -10]]
	for control in bid_controls:
		var bid_button := ui.get_node("ContestPanel/%s" % String(control[0])) as Button
		bid_button.pressed.connect(game.ritual_system._adjust_contest_bid.bind(int(control[1])))
		_add_ui_hover_sound(bid_button)
	# Ações básicas (sem torre) moram no dock direito.
	# ver docs/notas/ui__MatchUI.md#action-nodes
	# MENTIR SAIU DAQUI (2026-09-23): virou o outro final da barra do meio
	# (VerbBar) e o nó Action_Feint dorme escondido na cena. EVOLUIR e ENVIAR
	# entraram nas vagas do MENTIR e do JUNTAR.
	var action_nodes := {"capture": "Action_Capture", "interrupt": "Action_Interrupt", "upgrade": "Action_Upgrade", "send": "Action_Send"}
	for action in action_nodes:
		# get_node_or_null: uma MatchHUD.tscn salva antes de 2026-09-23 não tem
		# EVOLUIR/ENVIAR — o botão só não aparece, a partida não cai.
		var button := ui.get_node_or_null("RightDock/%s" % String(action_nodes[action])) as Button
		if button == null:
			continue
		button.pressed.connect(game._select_action.bind(action))
		button.pressed.connect(dock._flash_button_click.bind(button))
		_add_ui_hover_sound(button)
		dock._apply_action_icon(button, action)
		game.buttons[action] = button
	# Os 4 arquétipos de torre moram no dock esquerdo — clicar já escolhe o tipo e entra…
	# ver docs/notas/ui__MatchUI.md#slot-nodes
	var slot_nodes := {"melee_base": "Slot_MeleeBase", "melee_especial": "Slot_MeleeEspecial", "alcance": "Slot_Alcance", "especial": "Slot_Especial"}
	for slot in slot_nodes:
		var slot_button := ui.get_node("LeftDock/%s" % String(slot_nodes[slot])) as Button
		slot_button.pressed.connect(dock._on_tower_slot_pressed.bind(slot))
		slot_button.pressed.connect(dock._flash_button_click.bind(slot_button))
		_add_ui_hover_sound(slot_button)
		dock._apply_archetype_icon(slot_button, slot)
		game.tower_slot_buttons[slot] = slot_button
	# JUNTAR: NÃO entra em game.buttons de propósito — não é ação selecionável
	# (não tem alvo no campo e não gasta a ação do turno), é um toggle. Fiado à
	# parte pelo mesmo motivo que o ultimate, que também mora fora daquele laço.
	# ver docs/notas/match__wave_hold.md#botao
	game.wave_hold_button = ui.get_node("RightDock/Action_Hold") as Button
	game.wave_hold_button.pressed.connect(dock._on_wave_hold_pressed)
	game.wave_hold_button.pressed.connect(dock._flash_button_click.bind(game.wave_hold_button))
	_add_ui_hover_sound(game.wave_hold_button)
	# Sem chip de custo (show_cost false): segurar a leva não cobra ouro.
	dock._style_dock_button(game.wave_hold_button, str(game.ACTION_ICONS.get("hold", "")), "ActionName", "ActionCost", false, false, true, true)
	ActionButtonAccent.apply(game.wave_hold_button, "hold")
	# ULTIMATE de herói: 5º slot do dock esquerdo (ver MatchHUD.tscn LeftDock/…
	# ver docs/notas/ui__MatchUI.md#local-ult-team
	var local_ult_team: String = game._local_build_team()
	game.hero_skill_button = ui.get_node("LeftDock/Slot_HeroSkill") as Button
	game.hero_skill_button.pressed.connect(game.hero_ultimate_system._try_ultimate)
	game.hero_skill_button.pressed.connect(dock._flash_button_click.bind(game.hero_skill_button))
	_add_ui_hover_sound(game.hero_skill_button)
	# wrap_name FALSE desde 2026-09-06 (pedido do usuário: "arruma o tamanho da fonte…
	# ver docs/notas/ui__MatchUI.md#bloco-8
	dock._style_dock_button(game.hero_skill_button, game.hero_ultimate_system.button_icon(local_ult_team), "NameLabel", "CostLabel", false, false)
	# O nome do ultimate escolhido fica na tarja do botão.
	# ver docs/notas/ui__MatchUI.md#bloco-9
	(game.hero_skill_button.get_node("NameLabel") as Label).text = game.hero_ultimate_system.button_label(local_ult_team)
	# Botão de EMOTE: 5º slot do dock direito, simétrico ao RECUAR (ver
	# scripts/ui/emote_system.gd — dono de todo o visual/comportamento dele,
	# MatchUI só entrega o nó de uma vez na hora de montar a HUD).
	game.emote_system._setup_slot_button(ui.get_node("RightDock/Slot_Emote") as Button)
	# Moldura dos DOIS docks na cor do time LOCAL (ver dock_team_tint.gd): eles
	# são ambos do jogador que está olhando a tela, e o vermelho fixo do dock
	# direito estava lendo como "dock do adversário" pra quem via de fora.
	DockTeamTintScript.apply(ui, local_ult_team)
	# CRONÔMETRO + VIRADA no topo do dock direito (2026-09-05, pedido do usuário: "essa…
	# ver docs/notas/ui__MatchUI.md#bloco-10
	game.clock_dock = MatchClockDock.build(game, ui)
	if game.clock_dock != null:
		game.beat_flight = MatchBeatFlight.build(game, ui, game.clock_dock)
	# CAMINHO DO ATAQUE (09-29): no lugar do tracejado, setas + cantos na torre alvo.
	AssaultTrailScript.build(game)
	# FASE DO TURNO NA MOLDURA DOS DOCKS (2026-09-06, 2ª passada, ver…
	# ver docs/notas/ui__MatchUI.md#bloco-11
	_dock_relight = DockRelightLayer.build(game, ui)
	game.turn_phase_dock = TurnPhaseDock.build(game, ui)
	# Botão CANCELAR da ordem AGENDADA (2026-09-06, pedido do usuário). Vive na
	# CanvasLayer da HUD, ancorado no mundo, escondido até haver ordem selada.
	# A construção e o upgrade podem ficar aguardando ouro mesmo com o restante
	# da fila global desligado; a rotina de cancelar precisa existir nesses casos.
	_scheduled_order_cancel = ScheduledOrderCancel.new(game)
	_scheduled_order_cancel.build()
	# Par ✓/✗ da MIRA POR TOQUE (2026-09-08, ver scripts/ui/touch_place_aim.gd).
	# Mesma CanvasLayer, mesmo jeito: nascem escondidos e só aparecem com o
	# fantasma parado numa célula no celular.
	if game.touch_place_aim != null:
		game.touch_place_aim.build()
	# A BARRA DO MEIO (2026-09-23, ver scripts/ui/verb_bar.gd): VERDADE ou
	# MENTIRA, o último toque de toda jogada — construir, evoluir, enviar,
	# capturar, vender.
	game.verb_bar = VerbBarScript.new(game)
	game.verb_bar.build()
	interrupt_lock_notice = InterruptLockNoticeScript.build(game)
	ultimate_lock_notice = InterruptLockNoticeScript.build(game, "ultimate")
	speed_hint_notice = SpeedHintNoticeScript.build(game)
	neutral_tower_notice = NeutralTowerNoticeScript.build(game)
	ultimate_unlock_notice = UltimateUnlockNoticeScript.build(game)
	foe_charge_notice = FoeChargeNoticeScript.build(game)
	interrupt_now_notice = InterruptNowNoticeScript.build(game)
	# O ANEL NO TABULEIRO (2026-09-24): por último, com a dock inteira montada —
	# é ele quem esconde o que sai e reposiciona o INTERROMPER.
	if game.board_ring != null:
		game.board_ring.build()
	# PAINEL FIXO (2026-09-26): ouro + mana abaixo da engrenagem/relógio e a vida
	# em cima de cada núcleo — no lugar da plaquinha do pé do herói.
	var side_hud = preload("res://scripts/ui/side_resources_hud.gd")
	if side_hud.on():
		side_hud.build(game)
	# DICAS DE AÇÃO (2026-09-28): DEFENDA/ATAQUE/CAPTURE/EVOLUA no lugar do tutorial.
	preload("res://scripts/ui/action_hints/action_hints.gd").build(game)
	# DESTRUA + seta no núcleo inimigo (2026-09-29), até a 1ª vida dele cair.
	preload("res://scripts/ui/action_hints/core_destroy_hint.gd").build(game)
	hud._update_ui()

func _add_ui_hover_sound(button: Button) -> void:
	button.mouse_entered.connect(func(): AudioManager.play_ui("Hover"))

## Estilo COMUM dos botões dos dois docks: ícone pixel-art preenchendo o botão (3px de…
## ver docs/notas/ui__MatchUI.md#name-band-h
const NAME_BAND_H := 25.0
const NAME_BAND_H_WRAP := 40.0
## ─── O PREÇO (2026-09-07) ─── 15 -> 20, e o chip cresceu junto pra caber o número…
## ver docs/notas/ui__MatchUI.md#price-font-size
const PRICE_FONT_SIZE := 20
## 36 -> 46 em 2026-09-20: "30" em corpo 20 na fonte pixel mede 40px e vinha
## saindo cortado ("3C") na beirada do chip. A moedinha que morava colada nele
## saiu no mesmo dia (ver MatchUIDock._style_dock_button), então a largura
## estava sobrando.
const PRICE_CHIP_W := 46.0
const PRICE_CHIP_H := 28.0

func _style_dock_button(btn: Button, icon_path: String, name_node: String, cost_node: String, show_cost: bool, wrap_name: bool = false, whole_icon: bool = false, show_name: bool = true) -> void:
	dock._style_dock_button(btn, icon_path, name_node, cost_node, show_cost, wrap_name, whole_icon, show_name)

func _flash_button_click(btn: Button) -> void:
	dock._flash_button_click(btn)

func _apply_archetype_icon(btn: Button, slot: String) -> void:
	dock._apply_archetype_icon(btn, slot)

func _action_cost_text(action: String) -> String:
	return dock._action_cost_text(action)


func _action_cost(action: String) -> int:
	return dock._action_cost(action)


func _fitted_name_font_size(btn: Button, label: Label, wrap_name: bool) -> int:
	return dock._fitted_name_font_size(btn, label, wrap_name)


func _apply_action_icon(btn: Button, action: String) -> void:
	dock._apply_action_icon(btn, action)

func _on_tower_slot_pressed(slot: String) -> void:
	dock._on_tower_slot_pressed(slot)

func _show_contest_intro() -> void:
	modals._show_contest_intro()

func _on_contest_intro_ok_pressed() -> void:
	modals._on_contest_intro_ok_pressed()

func _show_attribute_cell_intro() -> void:
	modals._show_attribute_cell_intro()

func _on_attribute_cell_intro_ok_pressed() -> void:
	modals._on_attribute_cell_intro_ok_pressed()

func _show_blackout_intro() -> void:
	modals._show_blackout_intro()

func _on_blackout_intro_ok_pressed() -> void:
	modals._on_blackout_intro_ok_pressed()

func _show_force_turn_prompt() -> void:
	modals._show_force_turn_prompt()

func _on_force_turn_ok_pressed() -> void:
	modals._on_force_turn_ok_pressed()

func _on_force_turn_cancel_pressed() -> void:
	modals._on_force_turn_cancel_pressed()

func _show_comeback_lane_intro() -> void:
	modals._show_comeback_lane_intro()

func _on_comeback_lane_intro_ok_pressed() -> void:
	modals._on_comeback_lane_intro_ok_pressed()

func _show_event_intro() -> void:
	modals._show_event_intro()

func _fill_event_modal() -> void:
	modals._fill_event_modal()

func _on_event_intro_ok_pressed() -> void:
	modals._on_event_intro_ok_pressed()

func _sync_event_intro_visibility() -> void:
	modals._sync_event_intro_visibility()

func _begin_dual_confirm(kind: String, modal: Panel, timeout_seconds: float = -1.0) -> void:
	modals._begin_dual_confirm(kind, modal, timeout_seconds)

func _confirm_dual_ok(kind: String, modal: Panel) -> void:
	modals._confirm_dual_ok(kind, modal)

func _cancel_dual_confirm(kind: String, modal: Panel) -> void:
	modals._cancel_dual_confirm(kind, modal)

func _finish_dual_confirm_if_ready(kind: String, modal: Panel) -> void:
	modals._finish_dual_confirm_if_ready(kind, modal)



func _update_dual_confirm_timer() -> void:
	modals._update_dual_confirm_timer()

func _update_dual_confirm_ok_button(modal: Panel) -> void:
	modals._update_dual_confirm_ok_button(modal)

func _dual_confirm_modal(kind: String) -> Panel:
	return modals._dual_confirm_modal(kind)


func _sync_client_dual_confirm() -> void:
	modals._sync_client_dual_confirm()

## O SPEED2X de verdade (2026-09-18, ver scripts/match/speed2x_vote.gd). O
## clique só acende o MEU voto — a velocidade real e o texto do botão são
## recalculados todo quadro em MatchUIHud._update_ui, a partir do estado dos
## dois lados. Desligar é sempre unilateral: clicar de novo apaga na hora,
## mesmo que o outro lado continue com o voto aceso.
func _toggle_game_speed_2x() -> void:
	if game.speed2x_vote == null or game.game_over:
		return
	# Trava anti-clique-repetido (ver Speed2xButtonFx.accept_click).
	if game.speed2x_fx != null and not game.speed2x_fx.accept_click():
		return
	if MatchConfig.mode != MatchConfig.Mode.ONLINE:
		# Contra IA/PC não existe "outro jogador" pra concordar — o clique liga
		# os dois lados de uma vez, na hora.
		var solo_want: bool = not game.speed2x_vote.want("blue")
		game.speed2x_vote.set_want("blue", solo_want)
		game.speed2x_vote.set_want("red", solo_want)
		return
	var me: String = game._local_build_team()
	var want: bool = not game.speed2x_vote.want(me)
	# Cliente acende na hora e manda a intenção; quem escreve o estado de
	# verdade é o host, e o retrato seguinte confirma ou desfaz (mesmo padrão
	# de MatchUIDock._on_wave_hold_pressed).
	if game.net_match != null and game.net_match.is_client():
		game.net_match.client_send_speed2x_want(want)
	game.speed2x_vote.set_want(me, want)

func _show_game_over_screen(blue_won: bool, is_draw: bool = false) -> void:
	game_over._show_game_over_screen(blue_won, is_draw)

func _on_game_over_replay_pressed() -> void:
	game_over._on_game_over_replay_pressed()

func _on_game_over_menu_pressed() -> void:
	game_over._on_game_over_menu_pressed()

func _make_panel(panel_name: String, position: Vector2, size: Vector2, border_color: Color) -> Panel:
	var panel := Panel.new()
	panel.name = panel_name
	panel.position = position
	panel.size = size
	panel.add_theme_stylebox_override("panel", _panel_style(border_color, Color(0.035, 0.025, 0.085, 0.96)))
	return panel

func _panel_style(border_color: Color, background: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = background
	style.border_width_left = 2
	style.border_width_top = 2
	style.border_width_right = 2
	style.border_width_bottom = 2
	style.border_color = border_color
	style.corner_radius_top_left = 8
	style.corner_radius_top_right = 8
	style.corner_radius_bottom_left = 8
	style.corner_radius_bottom_right = 8
	style.shadow_color = Color(0, 0, 0, 0.5)
	style.shadow_size = 4
	return style

func _update_ui() -> void:
	hud._update_ui()

func _dress_interrupt_button(button: Button, cost_label: Label) -> void:
	dock._dress_interrupt_button(button, cost_label)

func _update_hero_skill_button() -> void:
	dock._update_hero_skill_button()

func _update_hero_buff_row() -> void:
	dock._update_hero_buff_row()


func _update_core_hit_vignette() -> void:
	hud._update_core_hit_vignette()

func _team_action_text(team: String) -> String:
	return hud._team_action_text(team)

func _planning_text() -> String:
	return hud._planning_text()

func _short_team_state(team: String) -> String:
	return hud._short_team_state(team)


func _relit(button: Button, base: Color) -> Color:
	return dock._relit(button, base)


func _mouse_is_over_ui() -> bool:
	# Qualquer painel que o mouse esteja em cima AGORA conta — nao so as duas barras…
	# ver docs/notas/ui__MatchUI.md#hovered
	var hovered := game.get_viewport().gui_get_hovered_control()
	if hovered != null:
		return true
	# Rede de seguranca pros vaos ENTRE os botoes, onde as vezes nao ha Control nenhum…
	# ver docs/notas/ui__MatchUI.md#bloco-15
	return DockFrames.contains_point(game.hud, game.get_viewport().get_mouse_position())

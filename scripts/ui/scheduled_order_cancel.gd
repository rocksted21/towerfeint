extends RefCounted
class_name ScheduledOrderCancel
## scheduled_order_cancel.gd — o botãozinho de CANCELAR da ordem AGENDADA
## (2026-09-06, pedido do usuário: "abaixo da setinha amarela da ação agendada,
## coloca um botão de CANCELAR — pode ser um ícone — pra caso eu queira desistir
## da ação agendada").
## ver docs/notas/ui__scheduled_order_cancel.md#cabecalho

## Mesma instância de tuning que o carimbo da ampulheta lê (match_renderer.
## BADGE_TUNING) — o X se pendura no `schedule_offset` dela, então se o carimbo
## mudar de lugar o X acompanha sem número novo.
const BADGE_TUNING: TowerBadgeTuning = preload("res://tuning/tower_badge_tuning.tres")
const SellCastCancel = preload("res://scripts/ui/sell_cast_cancel.gd")

## Lado do quadrado do botão, em pixel de TELA. 34 é o mesmo alvo de toque dos
## outros controles da dock — o jogo é pra celular (ver
## [[project_padrao_layout_telas]]), nada de ícone minúsculo.
## 2026-09-17: +50% (34 -> 51), pedido do usuário — mais fácil de acertar com o dedo.
const BUTTON_SIZE := 51.0

var game: Node2D
var _button: Button = null
var _button_layer: CanvasLayer = null
var _sell_cancel = null
## A ordem que o X está seguindo agora é do lado SUL do campo? Quem responde é
## _chip_world_anchor (mesma regra de RenderOrders._schedule_chip_anchor), e o
## tick lê logo em seguida — só o NORTE leva o empurrão extra pra baixo.
var _anchor_south := false


func _init(match_node: Node2D) -> void:
	game = match_node


## Cria uma camada de tela própria, escondida. Chamada de MatchUI._make_ui,
## logo depois de game.hud existir.
func build() -> void:
	if game.hud == null:
		return
	_button_layer = CanvasLayer.new()
	_button_layer.name = "ScheduledOrderCancelLayer"
	_button_layer.layer = 30
	game.add_child(_button_layer)
	_button = Button.new()
	_button.name = "ScheduledOrderCancel"
	_button.theme = game.ARCANE_THEME
	# "X" em ASCII de propósito: a fonte pixel-art da ARCANE_THEME pode não ter o
	# glifo "✕" (U+2715). O contexto (carimbo de agendada logo acima + tracejado
	# em volta da célula) e o tooltip já dizem o que ele cancela.
	_button.text = "X"
	_button.tooltip_text = "Cancelar ordem agendada"
	_button.visible = false
	_button.size = Vector2(BUTTON_SIZE, BUTTON_SIZE)
	# FOCUS_NONE: sem isto o botão fica com o foco do teclado depois do clique e
	# um ESPAÇO/ENTER seguinte (que o jogo usa pra cortar a janela de decisão)
	# "apertaria" o botão de novo.
	_button.focus_mode = Control.FOCUS_NONE
	_button.add_theme_font_size_override("font_size", 16)
	# Vermelho apagado: lê como destrutivo sem gritar. Mesma família do resto
	# do dock (ARCANE_THEME), só re-tingido.
	_button.modulate = Color("ff7a7a")
	# A camada própria mantém o controle acima dos painéis/overlays da HUD.
	_button.z_index = 1
	_button.pressed.connect(_on_pressed)
	game.match_ui._add_ui_hover_sound(_button)
	_button_layer.add_child(_button)
	_sell_cancel = SellCastCancel.new(game, _button_layer)


## UMA vez por quadro, do fim de MatchUI._update_ui. Mostra/esconde e, quando
## visível, reancora embaixo do carimbo da ampulheta em pixel de tela.
func tick() -> void:
	if _sell_cancel != null:
		_sell_cancel.tick()
	if _button == null:
		return
	if not _should_show():
		_button.visible = false
		return
	var world_anchor: Vector2 = _chip_world_anchor()
	# get_global_transform_with_canvas(), e não a transformada crua do viewport:
	# é a MESMA conta que order_planning usa pra ir de tela pra mundo, então o X
	# cai exatamente onde o dedo do jogador lê o carimbo.
	var screen: Vector2 = game.get_global_transform_with_canvas() * world_anchor
	# O X fica logo abaixo do carimbo, em vez de ser empurrado para uma borda
	# escolhida pelos docks (que pode sair do espaço de coordenadas da HUD).
	var view: Vector2 = game.get_viewport_rect().size
	# NORTE (2026-09-22, pedido do usuário: "desça 16 pixels desse X apenas das
	# ações agendadas ao norte"): lá o carimbo senta ACIMA da torre, então o X
	# nascia em cima da arte dela. No sul, sobe 8 px para caber no quadro.
	var north_drop: float = 0.0 if _anchor_south else BADGE_TUNING.schedule_cancel_north_drop
	var south_raise: float = 8.0 if _anchor_south else 0.0
	var top_left := Vector2(screen.x - BUTTON_SIZE * 0.5, screen.y + BADGE_TUNING.schedule_height * 0.5 + 8.0 + north_drop - south_raise)
	top_left.x = clampf(top_left.x, 4.0, view.x - BUTTON_SIZE - 4.0)
	top_left.y = clampf(top_left.y, 4.0, view.y - BUTTON_SIZE - 4.0)
	_button.position = top_left
	_button.visible = true


## O ponteiro caiu EM CIMA do X agora? order_planning pergunta isto antes de
## abrir o menu da Forja ou fechar menu aberto: os dois rodam em `_input`, que
## vem ANTES da GUI, e chamam set_input_as_handled — sem esta pergunta o clique
## no X morria no caminho e o botão nunca era apertado.
## Mesmo papel de TouchPlaceAim.confirm_button_contains.
func contains_point(screen_pos: Vector2) -> bool:
	if _sell_cancel != null and _sell_cancel.contains_point(screen_pos):
		return true
	return _button != null and _button.visible and _button.get_global_rect().has_point(screen_pos)


func handle_sell_press(screen_pos: Vector2) -> bool:
	return _sell_cancel != null and _sell_cancel.handle_pointer_press(screen_pos)


## Ponto de MUNDO logo abaixo do centro do carimbo — mesma conta de
## match_renderer._draw_premeditated_order_marker (centro do footprint +
## schedule_offset).
func _chip_world_anchor() -> Vector2:
	var order: Dictionary = game.queued_order
	var target: Vector2i = order.target
	var order_type: String = str(order.get("type", ""))
	var footprint: Array[Vector2i] = [target]
	if order.has("slot"):
		footprint = game.tower_system._tower_footprint_cells(target, str(order.slot))
	var min_cell: Vector2i = footprint[0]
	var max_cell: Vector2i = footprint[0]
	for cell in footprint:
		min_cell.x = mini(min_cell.x, cell.x)
		min_cell.y = mini(min_cell.y, cell.y)
		max_cell.x = maxi(max_cell.x, cell.x)
		max_cell.y = maxi(max_cell.y, cell.y)
	# MESMA conta de render_orders._draw_premeditated_order_marker: o carimbo se
	# centra no meio do footprint INTEIRO, não na célula-âncora (numa torre
	# 1x2/2x2 a âncora fica numa ponta e o X saía torto).
	var half: float = game.CELL * 0.5
	var center: Vector2 = (game._cell_to_pos(min_cell) - Vector2(half, half) + game._cell_to_pos(max_cell) + Vector2(half, half)) * 0.5
	# MESMA regra de RenderOrders._schedule_chip_anchor: é o pé do footprint que
	# decide de que lado o carimbo espelha.
	_anchor_south = max_cell.y * 2 >= int(game.ROWS)
	if game.renderer != null and game.renderer.orders != null:
		var visual_center: Variant = game.renderer.orders._premeditated_visual_center(order_type, target)
		if visual_center != null:
			center = visual_center
	return game.renderer.orders._schedule_chip_anchor(center, max_cell) if game.renderer != null and game.renderer.orders != null else center + BADGE_TUNING.schedule_offset


func _should_show() -> bool:
	if game.game_over or not game.capture_contest.is_empty():
		return false
	if not game.order_sealed or game.queued_order.is_empty():
		return false
	if not MatchConfig.SCHEDULED_ORDERS_ENABLED:
		var order_type: String = str(game.queued_order.get("type", ""))
		if not MatchConfig.can_schedule_without_gold(order_type):
			return false
		var team: String = game._local_build_team()
		if GoldLedger.gold_of(game, team) >= int(game.queued_order.get("cost", 0)):
			return false
	# "wave" mira uma LANE, não uma célula — sem `target` não há onde ancorar o botão (e…
	# ver docs/notas/ui__scheduled_order_cancel.md#bloco-2
	if not game.queued_order.has("target"):
		return false
	return true


## Limpa a ordem agendada. Fora de order_planning de propósito: não há mira nem
## ação nova pra armar, só desfazer o que já estava selado.
func _on_pressed() -> void:
	cancel_order()


## Usada também ao tocar novamente na torre que está aguardando upgrade.
func cancel_order() -> void:
	if game.game_over or not game.capture_contest.is_empty():
		return
	if game.queued_order.is_empty() or not game.order_sealed:
		return
	var cancelled_type := str(game.queued_order.get("type", ""))
	AudioManager.play_ui("Erro")
	# ONLINE (cliente): a prévia é só local — o host ainda tem a intenção em…
	# ver docs/notas/ui__scheduled_order_cancel.md#bloco-3
	if game.net_match != null and game.net_match.is_client():
		NetManager.send_order({"action": "cancel_queued"})
	game.queued_order = {}
	game.order_sealed = false
	if cancelled_type == "hero_ultimate":
		game.blue_hero_ultimate_armed = false
	game.selected_action = ""
	game.pending_tower_slot = ""
	# A torre/feint agendada deixava um FANTASMA congelado na célula (ver
	# order_planning._plan_at → _confirm_tower_ghost). Sem isto ele ficaria
	# preso ali sem ordem por trás. Null-safe e barato pra qualquer tipo.
	game.tower_system._clear_tower_ghost()
	game.status = "Ordem agendada CANCELADA."
	game.match_ui._update_ui()
	game._redraw_world()

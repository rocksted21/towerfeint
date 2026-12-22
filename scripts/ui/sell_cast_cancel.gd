extends RefCounted
## X da venda em canalização, ancorado abaixo da moeda do próprio jogador.
const BADGE = preload("res://tuning/tower_badge_tuning.tres")
const BUTTON_SIZE := 51.0
## Folga invisível ao redor do X, em pixels da HUD.
const HIT_PADDING := 18.0
const DEDUPE_MS := 250
const DEDUPE_PX := 30.0

var game: Node2D
var button: Button
var _target := Vector2i(-1, -1)
var _started_beat := -1
var _blocked_rect := Rect2()
var _last_press_ms := -100000
var _last_press_pos := Vector2.INF


func _init(match_node: Node2D, layer: CanvasLayer) -> void:
	game = match_node
	button = Button.new()
	button.name = "SellCastCancel"
	button.theme = game.ARCANE_THEME
	button.text = "X"
	button.tooltip_text = Lang.t("Cancelar venda")
	button.focus_mode = Control.FOCUS_NONE
	button.size = Vector2(BUTTON_SIZE, BUTTON_SIZE)
	button.add_theme_font_size_override("font_size", 16)
	button.modulate = Color("ff7a7a")
	button.visible = false
	button.z_index = 1
	layer.add_child(button)
	button.pressed.connect(_on_pressed)
	game.match_ui._add_ui_hover_sound(button)


func tick() -> void:
	var team: String = game._local_build_team()
	var project: Dictionary = game.ritual_system._project(team)
	button.visible = not game.game_over and game.capture_contest.is_empty() \
		and str(project.get("type", "")) == "sell" and BADGE.ritual_coin_icon != null
	if not button.visible:
		_blocked_rect = Rect2()
		return
	_target = project.get("target", Vector2i(-1, -1))
	_started_beat = int(project.get("started_beat", -1))
	var center: Vector2 = game.ritual_system._project_footprint_center(project)
	var orders = game.renderer.orders
	var below: bool = game.ritual_system._ritual_block_below(team, project)
	var coin_y: float = orders.ritual_coin_center_y(center, orders._cast_bar_top(team), below)
	# Centraliza no footprint da torre, sem o deslocamento da moeda para o troco.
	# Reserva o tamanho máximo da moeda; o X fica firme enquanto ela quica.
	var bottom := Vector2(center.x, coin_y + BADGE.ritual_coin_size * (1.0 + BADGE.ritual_coin_pulse) * 0.5)
	var screen: Vector2 = game.get_global_transform_with_canvas() * bottom
	button.position = screen + Vector2(-BUTTON_SIZE * 0.5, 8.0)
	# O mesmo footprint que o renderer cerca com tracejado. Todo o corpo fica
	# protegido, inclusive nas torres de alcance e especiais, que são maiores.
	var world_rect := Rect2()
	var half := Vector2.ONE * float(game.CELL) * 0.5
	var cells: Array[Vector2i] = game.ritual_system._footprint_cells_for_target(_target, str(project.get("slot", "")))
	for i in cells.size():
		var cell_rect := Rect2(game._cell_to_pos(cells[i]) - half, half * 2.0)
		world_rect = cell_rect if i == 0 else world_rect.merge(cell_rect)
	var transform: Transform2D = game.get_global_transform_with_canvas()
	_blocked_rect = Rect2(transform * world_rect.position, world_rect.size * transform.get_scale().abs()).grow(2.0)


func contains_point(screen_pos: Vector2) -> bool:
	return button.visible and (_blocked_rect.has_point(screen_pos) or button.get_global_rect().grow(HIT_PADDING).has_point(screen_pos))


## Antes da GUI e do tabuleiro: perto do X cancela; no resto do tracejado
## apenas absorve o toque. Não deixa o mesmo toque abrir o anel após cancelar.
func handle_pointer_press(screen_pos: Vector2) -> bool:
	var now := Time.get_ticks_msec()
	if now - _last_press_ms < DEDUPE_MS and screen_pos.distance_to(_last_press_pos) < DEDUPE_PX:
		return true
	tick()
	if not contains_point(screen_pos):
		return false
	_last_press_ms = now
	_last_press_pos = screen_pos
	if button.get_global_rect().grow(HIT_PADDING).has_point(screen_pos):
		_on_pressed()
	return true


func _on_pressed() -> void:
	var team: String = game._local_build_team()
	if game.net_match != null and game.net_match.is_client():
		NetManager.send_order({"action": "cancel_sell_cast", "target": [_target.x, _target.y], "started_beat": _started_beat})
		return
	if TowerSell.cancel_cast(game, team, _target, _started_beat):
		AudioManager.play_ui("Clique")
		game.match_ui._update_ui()
		game._redraw_world()

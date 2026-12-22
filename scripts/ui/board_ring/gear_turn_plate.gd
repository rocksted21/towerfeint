extends Control
## gear_turn_plate.gd — ENGRENAGEM + VIRADA no canto de cima à esquerda (2026-09-29,
## pedido dele: o contador de turno "faz parte da engrenagem", em cima do ouro do P1,
## do mesmo tamanho dela). Placa no estilo do painel de ouro: a engrenagem num
## quadrado, o número da virada no outro. O voo do "TURNO 03" pousa aqui.
## ver docs/notas/ui__board_ring__gear_turn_plate.md

const SideTuning = preload("res://tuning/side_resources_hud_tuning.tres")

var game: Node2D
## Lado dos dois quadrados (engrenagem e virada) e o corpo do número.
var square := 40.0
var turn_px := 20
var _style := StyleBoxFlat.new()
var _key: Array = []
var _refresh := UiRefresh.new()


## Cria a placa atrás da LeftDock (a engrenagem desenha por cima) e leva a engrenagem pra dentro.
static func build(match_node: Node2D, tuning) -> Control:
	var plate = new()
	plate.name = "GearTurnPlate"
	plate.game = match_node
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plate.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	plate.turn_px = int(tuning.corner_turn_size)
	plate.position = Vector2(float(SideTuning.edge_margin), float(tuning.corner_top))
	plate.size = Vector2(float(SideTuning.panel_width), float(tuning.corner_height))
	plate._style.bg_color = SideTuning.background
	plate._style.border_color = SideTuning.border
	plate._style.set_border_width_all(1)
	plate._style.set_corner_radius_all(5)
	match_node.hud.add_child(plate)
	var dock: Node = match_node.hud.get_node_or_null("LeftDock")
	if dock != null:
		match_node.hud.move_child(plate, dock.get_index())
	var gear := match_node.hud.get_node_or_null("LeftDock/SettingsButton") as Control
	if gear != null:
		plate.square = maxf(gear.size.x, gear.size.y)
		gear.global_position = plate.global_position + plate.gear_rect().position
	return plate


## Quadrado da engrenagem e o da virada, em coordenada local (metade esquerda / direita).
func gear_rect() -> Rect2:
	return Rect2(Vector2(roundf(size.x * 0.25 - square * 0.5), roundf((size.y - square) * 0.5)), Vector2(square, square))


func turn_rect() -> Rect2:
	return Rect2(Vector2(roundf(size.x * 0.75 - square * 0.5), roundf((size.y - square) * 0.5)), Vector2(square, square))


## Onde o número da virada pousa, em pixel de TELA (canto de cima à esquerda do número).
func beat_slot_global() -> Vector2:
	return global_position + _slot()


func beat_font_size() -> int:
	return turn_px


func _slot() -> Vector2:
	var text := "%02d" % int(game.beat)
	var box: Rect2 = turn_rect()
	var w: float = NameplateText.measure(text, turn_px)
	var h: float = NameplateText.font().get_height(turn_px)
	return Vector2(roundf(box.get_center().x - w * 0.5), roundf(box.get_center().y - h * 0.5))


func _announcing() -> bool:
	return game.beat_flight != null and game.beat_flight.has_announcement()


# Redesenha só quando a virada muda ou o número sai/volta do voo (portão de 20 Hz).
func _process(_delta: float) -> void:
	if game == null or not _refresh.due():
		return
	var key: Array = [int(game.beat), _announcing(), size]
	if key != _key:
		_key = key
		queue_redraw()


func _draw() -> void:
	if game == null:
		return
	draw_style_box(_style, Rect2(Vector2.ZERO, size))
	var mid: float = roundf(size.x * 0.5)
	draw_line(Vector2(mid, 6.0), Vector2(mid, size.y - 6.0), Color(SideTuning.border, 0.45), 1.0)
	# O compartimento fica SEMPRE (vazio enquanto o número voa, senão lê como buraco).
	var box: Rect2 = turn_rect()
	draw_rect(box, Color(game.GOLD.r, game.GOLD.g, game.GOLD.b, 0.14), true)
	draw_rect(box, Color(game.GOLD.r, game.GOLD.g, game.GOLD.b, 0.34), false, 1.0)
	if not _announcing():
		NameplateText.draw(self, "%02d" % int(game.beat), turn_px, _slot(), game.GOLD)

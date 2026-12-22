extends Control
class_name TowerSendBanner
## tower_send_banner.gd — o modal "TORRE ENVIADA": TowerMarch.launch_leaving
## (host) e TowerMarch.load_net_state (cliente) chamam announce() no mesmo
## instante em que o congelamento de saída ("tower_rise") começa. A duração
## aqui é a MESMA do congelamento — o modal e o destaque na torre somem
## sozinhos quando RitualFreeze descongela.
## ver docs/notas/towers__tower_march.md#anuncio-de-envio
const FONT_PX := 22

var game: Node2D

var _cell := Vector2i(-1, -1)
var _team := ""
var _start_ms := -1
var _duration := 1.0

var _card: NinePatchRect
var _label: Label


static func build(match_node: Node2D) -> TowerSendBanner:
	var layer := CanvasLayer.new()
	layer.name = "TowerSendBannerLayer"
	# Abaixo da placa do HERÓI DE GUERRA (7); acima da HUD comum.
	layer.layer = 6
	match_node.add_child(layer)
	var node := TowerSendBanner.new()
	node.name = "TowerSendBanner"
	node.game = match_node
	node.set_anchors_preset(Control.PRESET_FULL_RECT)
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(node)
	node.visible = false
	return node


## `text` vem de tuning.announce_text (editável no Inspector, ver
## TowerMarchTuning) — nunca const aqui. O cartão é remontado a cada chamada:
## `UIKit.card(tint, box)` só encolhe a moldura 9-patch pro tamanho certo se
## já nascer sabendo o `box` (ver UIKit.frame) — por isso não dá pra criar um
## cartão fixo uma vez só e só trocar o texto.
func announce(cell: Vector2i, team: String, seconds: float, text: String) -> void:
	_cell = cell
	_team = team
	_duration = maxf(seconds, 0.2)
	_start_ms = Time.get_ticks_msec()
	var shown := UIKit.fold_accents(text)
	var text_size: Vector2 = GameLogo.pixel_font().get_string_size(shown, HORIZONTAL_ALIGNMENT_CENTER, -1, FONT_PX)
	var card_size: Vector2 = text_size + Vector2(56.0, 34.0)
	if _card != null and is_instance_valid(_card):
		_card.queue_free()
	var team_color: Color = game.BLUE if team == "blue" else game.RED
	_card = UIKit.card(team_color, card_size)
	_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card.custom_minimum_size = card_size
	_card.size = card_size
	_card.pivot_offset = card_size * 0.5
	add_child(_card)
	_label = UIKit.pixel_label(shown, FONT_PX, UIKit.INK, HORIZONTAL_ALIGNMENT_CENTER)
	_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_card.add_child(_label)


func _process(_delta: float) -> void:
	if game == null or _start_ms < 0:
		visible = false
		return
	var t := float(Time.get_ticks_msec() - _start_ms) / 1000.0
	if t >= _duration:
		_start_ms = -1
		visible = false
		return
	visible = true
	_layout(t)
	queue_redraw()


## Entra com estouro de tamanho (~0,15s), segura, sai encolhendo no fim —
## o mesmo tempo dos dois lados garante que ela nunca fica "presa" na tela
## depois que o congelamento já descongelou.
func _layout(t: float) -> void:
	var open_t := clampf(t / 0.15, 0.0, 1.0)
	var close_t := clampf((t - (_duration - 0.15)) / 0.15, 0.0, 1.0)
	var pop := _pop(open_t) * (1.0 - close_t)
	var vp: Vector2 = get_viewport_rect().size
	var card_size: Vector2 = _card.size
	_card.position = (Vector2(vp.x * 0.5, vp.y * 0.3) - card_size * 0.5).round()
	_card.scale = Vector2.ONE * maxf(pop, 0.001)
	_card.modulate.a = clampf(pop * 3.0, 0.0, 1.0)


## O destaque na torre: um anel pulsando em cima dela, em relógio de PAREDE
## (o mundo está com time_scale 0 durante o congelamento — ver
## feedback_frozen_block_wall_clock na memória do usuário).
func _draw() -> void:
	if _start_ms < 0 or game == null:
		return
	var t := float(Time.get_ticks_msec() - _start_ms) / 1000.0
	var open_t := clampf(t / 0.15, 0.0, 1.0)
	var close_t := clampf((t - (_duration - 0.15)) / 0.15, 0.0, 1.0)
	var amount := _pop(open_t) * (1.0 - close_t)
	if amount <= 0.01:
		return
	var node := game.tower_nodes.get(_cell) as Node2D
	var world_pos: Vector2 = node.position if node != null else game._cell_to_pos(_cell)
	var screen_pos: Vector2 = game.get_global_transform_with_canvas() * world_pos
	var team_color: Color = game.BLUE if _team == "blue" else game.RED
	var pulse := 0.75 + 0.25 * sin(t * TAU * 2.2)
	var glow := team_color
	glow.a = 0.45 * amount
	draw_circle(screen_pos, 28.0 * pulse, glow)
	draw_arc(screen_pos, 32.0 * pulse, 0.0, TAU, 28, Color(1.0, 1.0, 1.0, 0.8 * amount), 2.5)


## 0 -> passa do tamanho -> assenta em 1 (mesma curva de WarHeroBanner._pop).
func _pop(x: float) -> float:
	if x >= 1.0:
		return 1.0
	if x < 0.65:
		return lerpf(0.0, 1.15, 1.0 - pow(1.0 - x / 0.65, 3.0))
	return lerpf(1.15, 1.0, (x - 0.65) / 0.35)

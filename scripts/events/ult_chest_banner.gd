extends Node2D
class_name UltChestBanner
## ult_chest_banner.gd — a FAIXA DO RESULTADO do leilão do baú (2026-09-23). Ele
## testou e só soube que "perdeu" pelas moedas caindo — e era um EMPATE. Agora
## o resultado é dito grande, no alto da tela, na perspectiva de quem olha:
## VOCÊ LEVOU / RIVAL LEVOU / EMPATE + o placar + o que cada um ganha.
## Vive na CanvasLayer da HUD, relógio de parede, some sozinha.
## ver docs/notas/events__ult_chest.md#resultado

const GameLogo := preload("res://scripts/ui/kit/game_logo.gd")
const UIKit := preload("res://scripts/ui/kit/ui_kit.gd")
const WIDTH := 640.0
const TOP := 40.0

var game: Node2D
var tuning: UltChestTuning
var _lines: Array = []
var _started_ms := 0
var _die_at_ms := 0


## `winner` "" = empate. Lances de cada time como ficaram (já limitados ao ouro).
func setup(match_node: Node2D, chest_tuning: UltChestTuning, winner: String, blue_bid: int, red_bid: int) -> void:
	game = match_node
	tuning = chest_tuning
	var me: String = game._local_build_team()
	var my_bid: int = blue_bid if me == "blue" else red_bid
	var rival_bid: int = red_bid if me == "blue" else blue_bid
	var gold: Color = game.GOLD
	var my_color: Color = (game.BLUE if me == "blue" else game.RED).lerp(Color.WHITE, 0.3)
	var rival_color: Color = (game.RED if me == "blue" else game.BLUE).lerp(Color.WHITE, 0.3)
	var score := tuning.result_score_text % [my_bid, rival_bid] if tuning.result_score_text.count("%d") == 2 else tuning.result_score_text
	if winner.is_empty():
		_lines = [
			[tuning.result_tie_text, tuning.result_title_size, gold],
			[score, tuning.result_line_size, Color("fff5e6")],
			[tuning.result_tie_line, tuning.result_line_size, Color("fff5e6")],
		]
	elif winner == me:
		_lines = [
			[tuning.result_won_text, tuning.result_title_size, my_color],
			[score, tuning.result_line_size, Color("fff5e6")],
		]
	else:
		var loser_line := tuning.result_loser_text % rival_bid if tuning.result_loser_text.contains("%d") else tuning.result_loser_text
		_lines = [
			[tuning.result_lost_text, tuning.result_title_size, rival_color],
			[score, tuning.result_line_size, Color("fff5e6")],
			[loser_line, tuning.result_line_size, gold],
		]
	_started_ms = Time.get_ticks_msec()
	_die_at_ms = _started_ms + int(tuning.result_seconds * 1000.0)
	z_index = 45


func _process(_delta: float) -> void:
	if Time.get_ticks_msec() >= _die_at_ms:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	if game == null or _lines.is_empty():
		return
	var t := float(Time.get_ticks_msec() - _started_ms) / 1000.0
	var total: float = maxf(tuning.result_seconds, 0.2)
	# Entra rápido (cresce + acende) e só sai no último quarto de segundo.
	var alpha := clampf(t / 0.18, 0.0, 1.0) * clampf((total - t) / 0.25, 0.0, 1.0)
	var grow := lerpf(0.85, 1.0, clampf(t / 0.18, 0.0, 1.0))
	var screen_w: float = get_viewport_rect().size.x
	var height := 24.0
	for line in _lines:
		height += float(line[1]) + 14.0
	var box := Rect2(Vector2((screen_w - WIDTH) * 0.5, TOP), Vector2(WIDTH, height))
	var center := box.get_center()
	draw_set_transform(center, 0.0, Vector2(grow, grow))
	var local_box := Rect2(box.position - center, box.size)
	draw_rect(local_box, Color(0.04, 0.03, 0.08, 0.92 * alpha))
	draw_rect(local_box, Color(game.GOLD.r, game.GOLD.g, game.GOLD.b, alpha), false, 3.0)
	var font: Font = GameLogo.pixel_font()
	var y: float = local_box.position.y + 12.0
	for line in _lines:
		var size_px: int = int(line[1])
		y += float(size_px) + 4.0
		var text := UIKit.fold_accents(Lang.t(str(line[0])))
		var pos := Vector2(local_box.position.x, y)
		var color: Color = line[2]
		draw_string_outline(font, pos, text, HORIZONTAL_ALIGNMENT_CENTER, WIDTH, size_px, 8, Color(0, 0, 0, 0.95 * alpha))
		draw_string(font, pos, text, HORIZONTAL_ALIGNMENT_CENTER, WIDTH, size_px, Color(color.r, color.g, color.b, alpha))
		y += 10.0
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

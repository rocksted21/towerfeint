extends RefCounted
class_name RitualCoinGlyph
## ritual_coin_glyph.gd — A MOEDA DA VENDA (2026-09-14): sobre a torre que está
## sendo vendida quica uma moeda, pulsando. Pedido do usuário — vender é a
## única ação que APAGA uma torre do tabuleiro sem ninguém atacar, e o
## adversário precisa ver isso a tempo de INTERROMPER.
##
## O BLEFE MOSTRA A MESMA MOEDA, de propósito: se a mentira não fosse idêntica
## à venda de verdade, não haveria o que morder.
## ver docs/notas/rendering__ritual_coin_glyph.md#cabecalho

## Este ritual mostra a moeda?
static func applies(project: Dictionary) -> bool:
	return str(project.get("type", "")) in ["sell", "feint_sell"]

## Altura do quique agora, em px (negativo = pra cima). Meio seno por período:
## sobe, cai e BATE no chão — a moeda tem que pousar, senão vira um balanço
## igual ao do selo de evoluir (ver RitualStateGlyph._bob_offset).
##
## TEMPO DE PAREDE, não `delta`: a moeda precisa continuar quicando durante a
## revelação e as pausas dramáticas, que é exatamente quando o adversário está
## olhando pra ela ([[feedback_frozen_block_wall_clock]]).
static func _hop_offset(tuning: TowerBadgeTuning) -> float:
	var period: float = maxf(0.05, tuning.ritual_coin_hop_period)
	var phase: float = fmod(float(Time.get_ticks_msec()) / 1000.0, period) / period
	return -absf(sin(phase * PI)) * tuning.ritual_coin_hop_height

## O tamanho agora: o corpo da moeda respirando em volta do tamanho base.
static func _pulsed_size(tuning: TowerBadgeTuning) -> float:
	var period: float = maxf(0.05, tuning.ritual_coin_pulse_period)
	var phase: float = fmod(float(Time.get_ticks_msec()) / 1000.0, period) / period
	return tuning.ritual_coin_size * (1.0 + tuning.ritual_coin_pulse * sin(phase * TAU))

## Altura reservada na pilha de selos — o tamanho cheio mais o pulo, pra moeda
## nunca invadir o que estiver desenhado acima dela.
static func height(tuning: TowerBadgeTuning) -> float:
	return tuning.ritual_coin_size * (1.0 + tuning.ritual_coin_pulse) + tuning.ritual_coin_hop_height

## `refund` = quanto entra no cofre quando a venda fechar (ver
## TowerSell.refund_for). O número anda GRUDADO na moeda: os dois quicam
## juntos, mas só a moeda pulsa — número mudando de corpo o tempo todo não se
## lê, e este número é a informação que o adversário precisa pra decidir se
## vale gastar uma carga de INTERROMPER.
static func draw(canvas: CanvasItem, center_x: float, center_y: float, tuning: TowerBadgeTuning, alpha: float, refund: int = 0, renderer = null) -> void:
	var tex: Texture2D = tuning.ritual_coin_icon
	if tex == null:
		return
	var coin: float = _pulsed_size(tuning)
	var cy: float = center_y + _hop_offset(tuning)
	var coin_x: float = coin_x_for(center_x, coin, refund, tuning)
	var rect := Rect2(coin_x - coin * 0.5, cy - coin * 0.5, coin, coin)
	# Mesmo contorno de 8 direções do RitualTypeGlyph/RitualStateGlyph: a pilha
	# inteira cruza arte clara e escura da torre e tem que ler igual nas duas.
	var shadow := Color(0.04, 0.03, 0.02, 0.7 * alpha)
	for off in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1), Vector2(0, -1), Vector2(0, 1), Vector2(-1, 0), Vector2(1, 0)]:
		canvas.draw_texture_rect(tex, Rect2(rect.position + off, rect.size), false, shadow)
	canvas.draw_texture_rect(tex, rect, false, Color(1, 1, 1, alpha))
	if refund <= 0 or renderer == null:
		return
	draw_refund(canvas, coin_x + coin * 0.5 + tuning.ritual_coin_text_gap, cy, refund, tuning, alpha, renderer)


## Centro X da moeda. O GRUPO (moeda + número) é que fica centrado em center_x —
## senão a moeda ficaria no meio e o número pendurado pra fora da pilha.
static func coin_x_for(center_x: float, coin: float, refund: int, tuning: TowerBadgeTuning) -> float:
	var text_w: float = ThemeDB.fallback_font.get_string_size(str(refund), HORIZONTAL_ALIGNMENT_LEFT, -1, tuning.ritual_coin_font_size).x if refund > 0 else 0.0
	var group_w: float = coin + (tuning.ritual_coin_text_gap + text_w if refund > 0 else 0.0)
	return center_x - group_w * 0.5 + coin * 0.5


## O número do troco, com a borda esquerda em `text_x` e centrado em `cy`.
static func draw_refund(canvas: CanvasItem, text_x: float, cy: float, refund: int, tuning: TowerBadgeTuning, alpha: float, renderer) -> void:
	var font := ThemeDB.fallback_font
	var label: String = str(refund)
	var font_size: int = tuning.ritual_coin_font_size
	var text_w: float = font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	# A CHAPA ESCURA é a mesma dos números de nível (ver RitualLevelPair.
	# _draw_level): é o mesmo tipo de dado sobre a mesma torre, tem que ser o
	# mesmo desenho.
	var plate := Rect2(
		Vector2(text_x, cy - float(font_size) * 0.5) - tuning.identity_plate_pad,
		Vector2(text_w, float(font_size)) + tuning.identity_plate_pad * 2.0
	)
	var plate_color: Color = tuning.identity_plate_color
	canvas.draw_rect(plate, Color(plate_color.r, plate_color.g, plate_color.b, plate_color.a * alpha), true)
	# Baseline centrada de verdade (ascent/descent), não "+2" no olho.
	var baseline: float = cy + (font.get_ascent(font_size) - font.get_descent(font_size)) * 0.5
	var color: Color = tuning.ritual_coin_text_color
	renderer._draw_outlined_text(Vector2(text_x, baseline), label, font_size, Color(color.r, color.g, color.b, alpha), canvas)

extends RefCounted
class_name ForgeOwnerArrow
## forge_owner_arrow.gd — a SETA DE POSSE DA FORJA (2026-09-13). É a MESMA seta
## que a guia da primeira partida usa pra apontar o núcleo (ver
## scripts/ui/first_match/core_arrow_marker.gd): cabeça triangular + cabo, com
## contorno preto por baixo pra não sumir no cenário.
##
## Aqui ela mora no MEIO da relíquia neutra e aponta pro lado de QUEM A
## CAPTUROU, na cor dele — a relíquia sem dono não aponta nada. Desenhada ANTES
## do selo (ver tower_hint_chips.draw_capture_hint), então fica por baixo do
## ícone que já estava lá.
## ver docs/notas/rendering__forge_owner_arrow.md#cabecalho

const TUNING: TowerBadgeTuning = preload("res://tuning/tower_badge_tuning.tres")


## `direction`: -1 aponta pra ESQUERDA (azul), +1 pra DIREITA (vermelho), 0 não
## desenha. Relógio de PAREDE — a revelação congela o animation_clock.
static func draw(canvas: CanvasItem, center: Vector2, color: Color, direction: float, alpha: float = 1.0) -> void:
	if not TUNING.forge_arrow_enabled or is_zero_approx(direction):
		return
	draw_at(canvas, center + TUNING.forge_arrow_offset, color, direction, alpha)


## A MESMA seta num ponto QUALQUER do mundo, sem o offset e sem o gate da
## forja — quem chama já escolheu onde ela mora. Usada pela dica de faixa de
## marcha (ver scripts/rendering/march_band_troop_hint.gd), pra o jogo ter uma seta
## só em vez de duas parecidas. `scale` multiplica todas as medidas do tuning.
static func draw_at(canvas: CanvasItem, origin: Vector2, color: Color, direction: float, alpha: float = 1.0, scale: float = 1.0) -> void:
	if is_zero_approx(direction):
		return
	var beat: float = 0.5 + 0.5 * sin(float(Time.get_ticks_msec()) / 1000.0 * TAU * TUNING.forge_arrow_pulse_hz)
	# A seta "bate" pra fora e volta no mesmo pulso, como a da guia.
	var tip_x: float = origin.x + direction * (TUNING.forge_arrow_reach + TUNING.forge_arrow_travel * beat) * scale
	var back_x: float = tip_x - direction * TUNING.forge_arrow_length * scale
	var half: float = TUNING.forge_arrow_height * 0.5 * scale
	var ink := color.lerp(Color.WHITE, 0.35)
	ink.a = alpha * lerpf(TUNING.forge_arrow_alpha_min, 1.0, beat)
	var edge := Color(0.0, 0.0, 0.0, ink.a * 0.8)
	var grow: float = TUNING.forge_arrow_outline * scale
	canvas.draw_colored_polygon(PackedVector2Array([
		Vector2(tip_x + direction * grow, origin.y),
		Vector2(back_x - direction * grow, origin.y - half - grow),
		Vector2(back_x - direction * grow, origin.y + half + grow),
	]), edge)
	canvas.draw_colored_polygon(PackedVector2Array([
		Vector2(tip_x, origin.y),
		Vector2(back_x, origin.y - half),
		Vector2(back_x, origin.y + half),
	]), ink)
	var tail_h: float = half * 0.5
	var tail_len: float = TUNING.forge_arrow_tail * scale
	var tail := Rect2(
		Vector2(minf(back_x, back_x - direction * tail_len), origin.y - tail_h),
		Vector2(tail_len, tail_h * 2.0))
	canvas.draw_rect(tail.grow(grow), edge, true)
	canvas.draw_rect(tail, ink, true)

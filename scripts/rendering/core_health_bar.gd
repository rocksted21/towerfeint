extends RefCounted
## PAINEL FIXO ligado = a vida vira "NÚCLEO x/30" em cima dele (ver side_resources_hud.gd).
const SIDE_HUD_TUNING = preload("res://tuning/side_resources_hud_tuning.tres")
## core_health_bar.gd — a VIDA do núcleo desenhada como barra, colada nele.
## ver docs/notas/rendering__core_health_bar.md#cabecalho

const TEAMS_EPS := 0.001


## Desenha a barra de um núcleo. `center` já vem com a tremida do golpe
## aplicada, então a barra sacode junto com a arte — se ficasse parada,
## denunciaria que são duas peças e não uma coisa só.
static func draw(canvas: CanvasItem, tuning: Resource, center: Vector2, life: float, ghost: float, pulse_t: float, color: Color, side: float = 1.0) -> void:
	if not bool(tuning.bar_enabled) or bool(SIDE_HUD_TUNING.enabled):
		return
	if bool(tuning.bar_vertical):
		_draw_vertical(canvas, tuning, center, life, ghost, pulse_t, color, side)
		return
	var w: float = float(tuning.bar_width)
	var h: float = float(tuning.bar_height)
	var origin: Vector2 = center + Vector2(tuning.bar_offset) - Vector2(w * 0.5, h * 0.5)

	# RUÍNA: com a vida no fim a barra inteira pulsa, igual ao halo. É o
	# "está pra cair" que se vê da outra ponta do tabuleiro.
	var glow: float = 1.0
	if life <= float(tuning.ruin_ratio):
		var hz: float = float(tuning.ruin_pulse_hz)
		glow = lerpf(0.65, 1.35, 0.5 + 0.5 * sin(float(Time.get_ticks_msec()) / 1000.0 * TAU * hz))

	# 1. moldura + trilho. A moldura é um retângulo maior por baixo: contorno
	# de verdade custa quatro draw_rect e some no zoom do celular.
	var pad: float = float(tuning.bar_border)
	if pad > 0.0:
		canvas.draw_rect(Rect2(origin - Vector2(pad, pad), Vector2(w + pad * 2.0, h + pad * 2.0)), Color(tuning.bar_border_color), true)
	canvas.draw_rect(Rect2(origin, Vector2(w, h)), Color(tuning.bar_track_color), true)

	# 2. fantasma do golpe: de `life` até `ghost` (a vida de antes da pancada).
	if ghost > life + TEAMS_EPS and pulse_t > 0.0:
		var gx: float = w * life
		var gw: float = w * (ghost - life)
		var ghost_color: Color = Color(tuning.bar_ghost_color)
		ghost_color.a *= pulse_t
		canvas.draw_rect(Rect2(origin + Vector2(gx, 0.0), Vector2(gw, h)), ghost_color, true)

	# 3. preenchimento. Clareia no instante do golpe pelo mesmo motivo da arte:
	# o estalo tem que existir em todas as peças do núcleo ao mesmo tempo.
	var fill_w: float = w * life
	if fill_w > 0.0:
		var fill: Color = Color(color.r, color.g, color.b, 1.0)
		fill = fill.lerp(Color(tuning.bar_low_color), 1.0 - life) * glow
		fill = fill.lerp(Color.WHITE, pulse_t * 0.5)
		fill.a = 1.0
		canvas.draw_rect(Rect2(origin, Vector2(fill_w, h)), fill, true)
		# Fio claro no topo: dá volume de barra em vez de tira chapada, e é o
		# mesmo truque das barras de vida das tropas.
		canvas.draw_rect(Rect2(origin, Vector2(fill_w, maxf(h * 0.28, 1.0))), Color(1.0, 1.0, 1.0, float(tuning.bar_gloss)), true)

	# marcas de escala. Só as INTERNAS — uma marca colada na borda vira sujeira.
	var step: int = maxi(int(tuning.bar_tick_step), 0)
	var total: int = maxi(int(tuning.bar_tick_total), 1)
	if step > 0 and step < total:
		var tick_color: Color = Color(tuning.bar_tick_color)
		var n: int = step
		while n < total:
			var x: float = origin.x + w * (float(n) / float(total))
			canvas.draw_rect(Rect2(Vector2(x - 0.5, origin.y), Vector2(1.0, h)), tick_color, true)
			n += step


## A mesma barra EM PÉ (2026-09-16): enche de baixo pra cima, fantasma logo
## acima do preenchimento, marcas na horizontal.
## `side` espelha o X do offset: -1 no vermelho, pra coluna ficar ATRÁS dele
## (do lado de fora do campo), igual ao azul.
static func _draw_vertical(canvas: CanvasItem, tuning: Resource, center: Vector2, life: float, ghost: float, pulse_t: float, color: Color, side: float = 1.0) -> void:
	var w: float = float(tuning.bar_vertical_thickness)
	var h: float = float(tuning.bar_vertical_length)
	var off: Vector2 = Vector2(tuning.bar_vertical_offset)
	off.x *= side
	var origin: Vector2 = center + off - Vector2(w * 0.5, h * 0.5)
	var bottom: float = origin.y + h

	var glow: float = 1.0
	if life <= float(tuning.ruin_ratio):
		var hz: float = float(tuning.ruin_pulse_hz)
		glow = lerpf(0.65, 1.35, 0.5 + 0.5 * sin(float(Time.get_ticks_msec()) / 1000.0 * TAU * hz))

	var pad: float = float(tuning.bar_border)
	if pad > 0.0:
		canvas.draw_rect(Rect2(origin - Vector2(pad, pad), Vector2(w + pad * 2.0, h + pad * 2.0)), Color(tuning.bar_border_color), true)
	canvas.draw_rect(Rect2(origin, Vector2(w, h)), Color(tuning.bar_track_color), true)

	if ghost > life + TEAMS_EPS and pulse_t > 0.0:
		var gh: float = h * (ghost - life)
		var ghost_color: Color = Color(tuning.bar_ghost_color)
		ghost_color.a *= pulse_t
		canvas.draw_rect(Rect2(Vector2(origin.x, bottom - h * ghost), Vector2(w, gh)), ghost_color, true)

	var fill_h: float = h * life
	if fill_h > 0.0:
		var fill: Color = Color(color.r, color.g, color.b, 1.0)
		fill = fill.lerp(Color(tuning.bar_low_color), 1.0 - life) * glow
		fill = fill.lerp(Color.WHITE, pulse_t * 0.5)
		fill.a = 1.0
		canvas.draw_rect(Rect2(Vector2(origin.x, bottom - fill_h), Vector2(w, fill_h)), fill, true)
		# Fio claro na lateral esquerda, o volume da barra deitada girado.
		canvas.draw_rect(Rect2(Vector2(origin.x, bottom - fill_h), Vector2(maxf(w * 0.28, 1.0), fill_h)), Color(1.0, 1.0, 1.0, float(tuning.bar_gloss)), true)

	var step: int = maxi(int(tuning.bar_tick_step), 0)
	var total: int = maxi(int(tuning.bar_tick_total), 1)
	if step > 0 and step < total:
		var tick_color: Color = Color(tuning.bar_tick_color)
		var n: int = step
		while n < total:
			var y: float = bottom - h * (float(n) / float(total))
			canvas.draw_rect(Rect2(Vector2(origin.x, y - 0.5), Vector2(w, 1.0)), tick_color, true)
			n += step

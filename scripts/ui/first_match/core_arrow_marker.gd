extends Control
class_name CoreArrowMarker
## core_arrow_marker.gd — a SETONA da guia (2026-09-09). Aponta a COISA da
## etapa: na etapa "spawn" é o NÚCLEO INIMIGO (a tropa vai atrás dele); nas
## etapas do INTERROMPER é o RITUAL que o oponente está lançando. Quem diz o
## que marcar é o coach (marker_world_rect), nunca este arquivo.
##
## Duas coisas só: o alvo pulsando (anéis saindo da moldura) e uma seta grande
## batendo na direção dele. Mais o ANEL DO BOTÃO, quando a etapa também precisa
## dizer ONDE SE CLICA (marker_button_rect) — é o par "olhe isto / aperte
## aquilo". Nada aqui toca no jogo: é desenho numa CanvasLayer por cima da HUD.
## ver docs/notas/ui__first_match__core_arrow_marker.md#cabecalho

const TUNING: FirstMatchCoachTuning = preload("res://tuning/first_match_coach_tuning.tres")
const VisualThemeRef = preload("res://scripts/data/visual_theme.gd")
const CoreHitbox = preload("res://scripts/match/core_hitbox.gd")

var coach = null


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _process(_delta: float) -> void:
	visible = coach != null and coach.marker_active()
	if visible:
		queue_redraw()


func _draw() -> void:
	if coach == null:
		return
	var game = coach.game
	if game == null or not game.is_inside_tree():
		return
	# RELÓGIO DE PAREDE: as etapas com lição seguram o mundo, delta chega zerado.
	var clock := float(Time.get_ticks_msec()) / 1000.0
	var beat := 0.5 + 0.5 * sin(clock * TAU * TUNING.core_pulse_hz)
	var color: Color = coach.marker_color()

	# O ANEL DO BOTÃO vem primeiro porque vale mesmo quando não há alvo no
	# campo (um ritual que acabou de acabar, por exemplo).
	_draw_button_ring(beat)

	var world: Rect2 = coach.marker_world_rect()
	if world.size == Vector2.ZERO:
		return
	var xform: Transform2D = game.get_global_transform_with_canvas()
	var box := Rect2(xform * world.position, world.size * xform.get_scale().abs())

	# NÚCLEO PULSANDO: anéis concêntricos abrindo pra fora da moldura e sumindo.
	for i in TUNING.core_ring_count:
		var phase: float = fposmod(beat + float(i) / float(maxi(TUNING.core_ring_count, 1)), 1.0)
		var ring := color
		ring.a = (1.0 - phase) * TUNING.core_ring_alpha
		draw_rect(box.grow(TUNING.core_ring_spread * phase), ring, false, TUNING.core_ring_width)

	# SETA: mora do lado do MEIO DA TELA (é de lá que a pessoa está olhando) e
	# bate na direção do núcleo, entrando e saindo no mesmo pulso.
	var center := box.get_center()
	var from_left: bool = center.x > get_viewport_rect().size.x * 0.5
	var dir: float = 1.0 if from_left else -1.0
	var tip_x: float = center.x - dir * (box.size.x * 0.5 + TUNING.core_arrow_gap + TUNING.core_arrow_travel * (1.0 - beat))
	var len_px: float = TUNING.core_arrow_length
	var half: float = TUNING.core_arrow_height * 0.5
	var tip := Vector2(tip_x, center.y)
	var back_x: float = tip_x - dir * len_px
	var head := PackedVector2Array([
		tip,
		Vector2(back_x, center.y - half),
		Vector2(back_x, center.y + half),
	])
	var ink := color.lerp(Color.WHITE, 0.35)
	ink.a = lerpf(0.55, 1.0, beat)
	# Contorno preto por baixo (mesma razão do texto: a seta some no cenário).
	var out := PackedVector2Array([
		tip + Vector2(dir * 3.0, 0.0),
		Vector2(back_x - dir * 3.0, center.y - half - 3.0),
		Vector2(back_x - dir * 3.0, center.y + half + 3.0),
	])
	draw_colored_polygon(out, Color(0.0, 0.0, 0.0, ink.a * 0.8))
	draw_colored_polygon(head, ink)
	# Cabo da seta, atrás da cabeça.
	var tail_h: float = half * 0.5
	var tail := Rect2(
		Vector2(minf(back_x, back_x - dir * TUNING.core_arrow_tail), center.y - tail_h),
		Vector2(TUNING.core_arrow_tail, tail_h * 2.0))
	draw_rect(tail.grow(3.0), Color(0.0, 0.0, 0.0, ink.a * 0.8), true)
	draw_rect(tail, ink, true)


## ANEL NO BOTÃO DO DOCK (INTERROMPER e MENTIR): a lição diz o que olhar no
## campo E onde se aperta. Coordenadas de TELA — o coach entrega o retângulo
## pronto (Button.get_global_rect), aqui é só o pulso. Tem compasso próprio
## (button_ring_hz), mais rápido que o do núcleo — "é pra ele ver".
func _draw_button_ring(_beat: float) -> void:
	var box: Rect2 = coach.marker_button_rect()
	if box.size == Vector2.ZERO:
		return
	var beat := 0.5 + 0.5 * sin(float(Time.get_ticks_msec()) / 1000.0 * TAU * TUNING.button_ring_hz)
	var color: Color = VisualThemeRef.GOLD
	# LAVAGEM por dentro: o botão ACENDE, não só ganha anel.
	if TUNING.button_ring_flash > 0.0:
		var wash := color
		wash.a = TUNING.button_ring_flash * lerpf(0.35, 1.0, beat)
		draw_rect(box.grow(-1.0), wash, true)
	for i in TUNING.button_ring_count:
		var phase: float = fposmod(beat + float(i) / float(maxi(TUNING.button_ring_count, 1)), 1.0)
		var ring := color
		ring.a = (1.0 - phase) * TUNING.button_ring_alpha
		draw_rect(box.grow(TUNING.button_ring_inset + TUNING.button_ring_spread * phase), ring, false, TUNING.button_ring_width)
	# Moldura sempre acesa, grossa, batendo de leve.
	var edge := color.lerp(Color.WHITE, 0.25)
	edge.a = lerpf(0.75, 1.0, beat)
	draw_rect(box.grow(TUNING.button_ring_inset), edge, false, TUNING.button_ring_width)

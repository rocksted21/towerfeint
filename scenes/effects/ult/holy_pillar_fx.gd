extends Node2D
## holy_pillar_fx.gd — COLUNA DE LUZ do JULGAMENTO (Vossan, 2026-10-05): cai do céu no alvo,
## brilha no chão e some. Desenho na unha (provisório trocável por arte); morre sozinha.
## ver docs/notas/heroes__ult_strikes.md#julgamento

@export var height_px := 120.0
@export var width_px := 12.0
@export var drop_seconds := 0.09
@export var hold_seconds := 0.22
@export var fade_seconds := 0.3
@export var edge_color := Color(1.0, 0.8, 0.3, 0.85)
@export var core_color := Color(1.0, 0.98, 0.86, 1.0)
@export var glow_color := Color(1.0, 0.88, 0.45, 0.6)

var _t := 0.0


func _process(delta: float) -> void:
	_t += delta
	if _t >= drop_seconds + hold_seconds + fade_seconds:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var drop := clampf(_t / maxf(drop_seconds, 0.01), 0.0, 1.0)
	var fade := clampf((_t - drop_seconds - hold_seconds) / maxf(fade_seconds, 0.01), 0.0, 1.0)
	var a := 1.0 - fade
	var w := roundf(width_px * (1.0 - 0.6 * fade))
	var top := -height_px
	var bottom := lerpf(top, 0.0, drop)
	draw_rect(Rect2(-w * 0.5, top, w, bottom - top), Color(edge_color, edge_color.a * a))
	draw_rect(Rect2(-maxf(w * 0.2, 1.0), top, maxf(w * 0.4, 2.0), bottom - top), Color(core_color, core_color.a * a))
	if drop < 1.0:
		return
	# Clarão no chão + faíscas subindo pelo feixe.
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.4))
	var r := width_px * (1.3 + 0.9 * fade)
	draw_circle(Vector2.ZERO, r, Color(glow_color, glow_color.a * a))
	draw_circle(Vector2.ZERO, r * 0.5, Color(core_color, 0.8 * a))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	for i in 5:
		var px := roundf((float(i) - 2.0) * width_px * 0.4)
		var py := -roundf(fmod(_t * 110.0 + float(i) * 23.0, height_px * 0.7))
		draw_rect(Rect2(px - 1.0, py - 1.0, 2.0, 2.0), Color(core_color, a))

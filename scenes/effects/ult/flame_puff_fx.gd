extends Node2D
## flame_puff_fx.gd — LABAREDA do rastro do METEORO (Zarak, 2026-10-05): nasce no corpo dele
## durante o voo, sobe um pouco e apaga. Desenho na unha (provisório); morre sozinha.
## ver docs/notas/heroes__ult_strikes.md#meteoro

@export var seconds := 0.35
@export var size_px := 7.0
@export var outer := Color(1.0, 0.42, 0.1, 0.9)
@export var inner := Color(1.0, 0.85, 0.35, 1.0)

var _t := 0.0


func _process(delta: float) -> void:
	_t += delta
	if _t >= seconds:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var k := clampf(_t / maxf(seconds, 0.01), 0.0, 1.0)
	var s := roundf(size_px * (1.0 - k * 0.7))
	var y := -roundf(8.0 * k)
	draw_rect(Rect2(-s * 0.5, y - s * 0.5, s, s), Color(outer, outer.a * (1.0 - k)))
	draw_rect(Rect2(-s * 0.25, y - s * 0.25, s * 0.5, s * 0.5), Color(inner, 1.0 - k))

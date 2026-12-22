extends Node2D
## arrow_stuck_fx.gd — a FLECHA cravada no chão + poeirinha, no fim da queda (ARQUEIROS, Aldran).
## `lean` (+1/-1) inclina pro lado de onde ela veio. Some sozinha. ver docs/notas/heroes__ult_strikes.md#arqueiros

@export var lean := 1.0
@export var stay_seconds := 0.45
@export var fade_seconds := 0.25
@export var length_px := 11.0
@export var shaft := Color(0.55, 0.38, 0.2)
@export var fletch := Color(0.95, 0.95, 0.95)
@export var outline := Color(0.1, 0.08, 0.07)
@export var dust := Color(0.78, 0.7, 0.55, 0.75)

var _t := 0.0


func _process(delta: float) -> void:
	_t += delta
	if _t >= stay_seconds + fade_seconds:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var a := 1.0 - clampf((_t - stay_seconds) / maxf(fade_seconds, 0.01), 0.0, 1.0)
	var puff := clampf(_t / 0.25, 0.0, 1.0)
	if puff < 1.0:
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.4))
		draw_circle(Vector2.ZERO, 4.0 + 6.0 * puff, Color(dust, dust.a * (1.0 - puff)))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# Haste saindo do chão, inclinada pra trás (de onde a flecha veio).
	var tail := Vector2(-lean * length_px * 0.6, -length_px)
	draw_line(Vector2.ZERO, tail, Color(outline, a), 3.0)
	draw_line(Vector2.ZERO, tail, Color(shaft, a), 1.0)
	draw_rect(Rect2(tail - Vector2(1.5, 1.5), Vector2(3.0, 3.0)), Color(fletch, a))

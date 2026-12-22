extends Control
## ready_tick.gd — o "tickzinho" de PRONTO no canto do retrato da sala
## (2026-09-25). Desenhado com linhas: a fonte pixel não tem ✓ (vira tofu).
## ver docs/notas/ui__lobby__room_ready.md#tick

const FILL := Color(0.25, 0.78, 0.38)
const EDGE := Color(0.05, 0.12, 0.06)

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(40, 40)
	size = custom_minimum_size
	visible = false

func _draw() -> void:
	var r := minf(size.x, size.y) * 0.5
	var c := size * 0.5
	draw_circle(c, r, EDGE)
	draw_circle(c, r - 3.0, FILL)
	var pts := PackedVector2Array([
		c + Vector2(-r * 0.45, 0.0),
		c + Vector2(-r * 0.1, r * 0.35),
		c + Vector2(r * 0.5, -r * 0.35),
	])
	draw_polyline(pts, Color.WHITE, 5.0)

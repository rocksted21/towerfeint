extends Node2D

var age := 0.0
var duration := 0.28

func _ready() -> void:
	z_index = 3
	queue_redraw()

func _process(delta: float) -> void:
	age += delta
	queue_redraw()
	if age >= duration:
		queue_free()

func _draw() -> void:
	var t := clampf(age / duration, 0.0, 1.0)
	var alpha := 1.0 - t
	for radius in [8.0, 14.0, 20.0]:
		draw_arc(Vector2.ZERO, radius * (0.6 + t * 0.7), -0.85, 0.85, 12, Color(1.0, 0.78, 0.22, alpha * 0.75), 2.0)
	draw_line(Vector2(-6.0, 0.0), Vector2(13.0 + t * 10.0, 0.0), Color(1.0, 0.95, 0.45, alpha), 3.0)

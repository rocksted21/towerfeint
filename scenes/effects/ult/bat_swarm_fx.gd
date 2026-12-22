extends Node2D
## bat_swarm_fx.gd — a VELARA VIRANDO MORCEGOS (e voltando): um bando sai do corpo em leque
## (`gather` false) ou chega de fora e se junta no ponto (`gather` true). Local nos dois
## lados, pelo mesmo relógio da entrada. Some sozinho. ver docs/notas/heroes__ult_strikes.md#revoada

const BAT := preload("res://scenes/effects/ult/BatFlyFX.tscn")

@export var gather := false
@export var count := 7
@export var radius_px := 40.0
@export var seconds := 0.4
@export var puff := Color(0.35, 0.12, 0.42, 0.8)

var _t := 0.0


func _ready() -> void:
	for i in count:
		var angle := TAU * float(i) / float(count) + randf_range(-0.3, 0.3)
		var out := Vector2(cos(angle), sin(angle) * 0.6) * radius_px * randf_range(0.7, 1.2)
		var bat := BAT.instantiate() as Node2D
		bat.position = out if gather else Vector2.ZERO
		add_child(bat)
		var tween := bat.create_tween()
		tween.tween_property(bat, "position", Vector2.ZERO if gather else out, seconds) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN if gather else Tween.EASE_OUT)
	var life := create_tween()
	life.tween_interval(seconds)
	life.tween_property(self, "modulate:a", 0.0, 0.15)
	life.tween_callback(queue_free)


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	# Fumaça roxa no ponto: lê como "virou/voltou" mesmo de longe.
	var k := clampf(_t / maxf(seconds, 0.01), 0.0, 1.0)
	var a := (1.0 - k) if not gather else k
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.7))
	draw_circle(Vector2(0.0, -14.0), 10.0 + 10.0 * (k if not gather else 1.0 - k), Color(puff, puff.a * a))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

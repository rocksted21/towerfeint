extends Node2D
## thorn_burst_fx.gd — ESPINHOS do ESPINHAL (Mykora, 2026-10-05): brotam do chão, furam e
## somem (não prendem ninguém). Desenho na unha (provisório trocável por arte); morre sozinho.
## ver docs/notas/heroes__ult_strikes.md#espinhal

@export var rise_seconds := 0.07
@export var hold_seconds := 0.2
@export var sink_seconds := 0.16
@export var spike_height := 20.0
@export var spike_width := 7.0
@export var outline := Color(0.12, 0.08, 0.05)
@export var wood := Color(0.45, 0.29, 0.14)
@export var leaf := Color(0.33, 0.6, 0.22)
@export var dirt := Color(0.3, 0.22, 0.14, 0.7)

## (x, altura relativa, inclinação) de cada espinho do tufo.
const SPIKES := [Vector3(-7.0, 0.7, -0.35), Vector3(0.0, 1.0, 0.05), Vector3(7.0, 0.62, 0.4)]

var _t := 0.0


func _process(delta: float) -> void:
	_t += delta
	if _t >= rise_seconds + hold_seconds + sink_seconds:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var rise := clampf(_t / maxf(rise_seconds, 0.01), 0.0, 1.0)
	var sink := clampf((_t - rise_seconds - hold_seconds) / maxf(sink_seconds, 0.01), 0.0, 1.0)
	var k := rise * (1.0 - sink)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.35))
	draw_circle(Vector2.ZERO, spike_width * 1.9, Color(dirt, dirt.a * (1.0 - sink)))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if k <= 0.02:
		return
	for s in SPIKES:
		var h := roundf(spike_height * s.y * k)
		var half := spike_width * 0.5
		var tip := Vector2(roundf(s.x + s.z * h * 0.5), -h)
		var left := Vector2(s.x - half, 0.0)
		var right := Vector2(s.x + half, 0.0)
		draw_colored_polygon(PackedVector2Array([left + Vector2(-1.5, 1.0), tip + Vector2(0.0, -2.0), right + Vector2(1.5, 1.0)]), outline)
		draw_colored_polygon(PackedVector2Array([left, tip, right]), wood)
		draw_colored_polygon(PackedVector2Array([left, tip, Vector2(s.x, 0.0)]), leaf)

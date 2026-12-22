extends Node2D
## beholder_eye_burst.gd — estouro da "Explosão Ocular" (ver
## beholder_eye_shot.gd) ao chegar no alvo: os mesmos anéis do olho se abrem
## rápido pra fora e desaparecem, com fagulhas vermelhas espalhando (mesmo
## estilo de traço do antimagic_field.gd, que esta skill substituiu).
## Autodestrói sozinho no fim do tween — nasce mesmo sem ninguém pra
## machucar mais (ver _resolve_beholder_eye_impact em troop_abilities.gd).

const MAX_RADIUS := 26.0
const SPARK_COUNT := 8
const SPARK_LENGTH := 6.0
const COLOR_RING := Color(0.72, 0.56, 0.44, 0.9)
const COLOR_GLOW := Color(0.5, 0.07, 0.07, 0.35)
const COLOR_SPARK := Color(0.95, 0.3, 0.15, 0.95)
const EXPAND_DURATION := 0.3
const PROJECTILE_VISUAL_DEPTH := preload("res://scripts/rendering/projectile_visual_depth.gd")

var _radius := 0.0

func _ready() -> void:
	PROJECTILE_VISUAL_DEPTH.set_below_actors(self)
	var tween := create_tween()
	tween.tween_method(_set_radius, 0.0, MAX_RADIUS, EXPAND_DURATION)
	tween.parallel().tween_property(self, "modulate:a", 0.0, EXPAND_DURATION)
	tween.tween_callback(queue_free)

func _set_radius(value: float) -> void:
	_radius = value
	queue_redraw()

func _draw() -> void:
	draw_circle(Vector2.ZERO, _radius, COLOR_GLOW)
	draw_arc(Vector2.ZERO, _radius, 0.0, TAU, 40, COLOR_RING, 3.0)
	for i in SPARK_COUNT:
		var angle := TAU * float(i) / float(SPARK_COUNT)
		var dir := Vector2.RIGHT.rotated(angle)
		draw_line(dir * _radius, dir * (_radius + SPARK_LENGTH), COLOR_SPARK, 2.0)

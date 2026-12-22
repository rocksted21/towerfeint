extends Node2D
## ghost_eye.gd — "olho fantasma" desenhado 100% em código (_draw), sem
## sprite. Usado como rastro do Projectile_Infernal_alcance_lvl3 (projétil que
## invoca o Beholder) e no burst de impacto: cada instância nasce, pisca
## por um instante e se apaga sozinha (queue_free no fim do tween).

const SCLERA_RADIUS := 7.0
const IRIS_RADIUS := 3.6
const PUPIL_RADIUS := 1.5
const GLOW_RADIUS := 11.0

const COLOR_GLOW := Color(0.55, 0.85, 0.6, 0.25)
const COLOR_SCLERA := Color(0.93, 0.95, 0.9, 0.9)
const COLOR_IRIS := Color(0.3, 0.55, 0.4, 1.0)
const COLOR_PUPIL := Color(0.05, 0.05, 0.05, 1.0)

const FADE_DURATION := 0.35

## false = olho "núcleo" (o próprio corpo do projétil): nasce já visível e
## fica parado até alguém dar queue_free nele — sem o pisca-apaga do rastro.
@export var trailing := true

func _ready() -> void:
	if not trailing:
		modulate.a = 1.0
		return
	modulate.a = 0.0
	var tween := create_tween()
	tween.tween_property(self, "modulate:a", 1.0, FADE_DURATION * 0.25)
	tween.parallel().tween_property(self, "scale", scale * 1.15, FADE_DURATION * 0.25)
	tween.tween_property(self, "modulate:a", 0.0, FADE_DURATION * 0.75)
	tween.parallel().tween_property(self, "scale", scale * 0.7, FADE_DURATION * 0.75)
	tween.tween_callback(queue_free)
	set_process(false)

func _draw() -> void:
	draw_circle(Vector2.ZERO, GLOW_RADIUS, COLOR_GLOW)
	draw_circle(Vector2.ZERO, SCLERA_RADIUS, COLOR_SCLERA)
	draw_circle(Vector2.ZERO, IRIS_RADIUS, COLOR_IRIS)
	draw_circle(Vector2.ZERO, PUPIL_RADIUS, COLOR_PUPIL)

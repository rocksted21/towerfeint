extends Node2D

## Anel de choque desenhado à mão (ver ground_slam_effect.gd, que tweena
## scale/modulate deste nó) — só um círculo vazado que estica e some,
## reforça a leitura de "onda no chão" além das partículas dos anéis.

const RADIUS := 18.0
const WIDTH := 5.0
const RING_COLOR := Color(0.55, 0.47, 0.38, 1.0)

func _draw() -> void:
	draw_arc(Vector2.ZERO, RADIUS, 0.0, TAU, 40, RING_COLOR, WIDTH, true)

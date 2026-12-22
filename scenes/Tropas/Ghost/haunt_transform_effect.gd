extends Node2D
## haunt_transform_effect.gd — estouro espectral no instante em que o
## Fantasma vira "haunting" (ver "backline_raid_chance"/"haunting" em
## troop_movement.gd) e atravessa a linha de frente rumo à retaguarda
## inimiga. Antes a única pista era o troop ficar 50% translúcido (ver
## "haunting" em troop_visuals.gd) — fácil de nunca notar no meio da luta,
## já que só acontece com 30% de chance. Nasce em cima do Fantasma no
## instante da transformação. Se autodestrói sozinha.

@onready var swirl: CPUParticles2D = $Swirl

const LIFETIME := 0.5
const FADE_OUT_DURATION := 0.18

func _ready() -> void:
	swirl.emitting = true
	get_tree().create_timer(LIFETIME).timeout.connect(_fade_and_free)

## Sumico em alpha (2026-08-30) em vez de corte seco.
func _fade_and_free() -> void:
	var fade := create_tween()
	fade.tween_property(self, "modulate:a", 0.0, FADE_OUT_DURATION)
	fade.tween_callback(queue_free)

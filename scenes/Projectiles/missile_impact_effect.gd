extends Node2D

## Estouro de partículas de quando o Míssil Arcano do Lich acerta (ver
## _fire_lich_missile em troop_system.gd). Só o visual — sem dano, sem som
## (já toca por AudioManager.play_troop_attack separadamente). Se
## autodestrói sozinha, quem instancia não precisa lembrar de dar
## queue_free().


const FADE_OUT_DURATION := 0.18
@onready var particles: CPUParticles2D = $Particles

func _ready() -> void:
	particles.emitting = true
	await get_tree().create_timer(particles.lifetime + 0.05).timeout
	# Sumico em alpha (2026-08-30, pedido do usuario) em vez de queue_free()
	# seco: a rajada ja terminou de emitir, mas a cena inteira ainda cortava
	# de uma vez no frame seguinte — agora ela desbota primeiro.
	var fade := create_tween()
	fade.tween_property(self, "modulate:a", 0.0, FADE_OUT_DURATION)
	fade.tween_callback(queue_free)

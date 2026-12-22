extends Node2D

## Explosão de partículas de quando o escudo do Bastião pousa (no aliado
## bufado ou no inimigo do ricochete, ver _fire_shield_projectile em
## arcane_feint_match.gd). Só o visual — sem dano, sem som (o som já é
## tocado por AudioManager.play_tower_impact/play_tower_ricochet_impact
## separadamente). Se autodestrói sozinha, quem instancia não precisa
## lembrar de dar queue_free().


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

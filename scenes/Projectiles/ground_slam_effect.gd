extends Node2D

## Soco do Gnoll de Pedra no chão — 1ª tentativa (2026-08-21), guardada à
## parte pelo usuário pra usar depois em outra coisa. NÃO é mais o efeito
## ativo da tropa (ver GammaWaveEffect.tscn/gamma_wave_effect.gd pro efeito
## em uso hoje) — só existe pra manter GroundSlamEffect_backup.tscn
## funcionando, que referencia este script e o de Shockwave junto. Três
## anéis de partículas (Ring1/2/3, cada um maior que o anterior) disparam em
## sequência com um pequeno atraso entre eles — simula o chão estourando
## pra fora em ondas, uma atrás da outra — mais uma nuvem de detritos
## (Rubble) subindo reto no ponto do impacto. Sem dano, sem som. Se
## autodestrói sozinha, quem instancia não precisa lembrar de dar
## queue_free().

const RING_STAGGER := 0.08
const FADE_OUT_DURATION := 0.18

@onready var rubble: CPUParticles2D = $Rubble
@onready var ring_1: CPUParticles2D = $Ring1
@onready var ring_2: CPUParticles2D = $Ring2
@onready var ring_3: CPUParticles2D = $Ring3
@onready var shockwave: Node2D = $Shockwave

func _ready() -> void:
	rubble.emitting = true
	shockwave.scale = Vector2(0.2, 0.2)
	shockwave.modulate.a = 0.9
	var tween := create_tween()
	tween.tween_property(shockwave, "scale", Vector2(1.6, 1.6), 0.32) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(shockwave, "modulate:a", 0.0, 0.32) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	ring_1.emitting = true
	await get_tree().create_timer(RING_STAGGER).timeout
	ring_2.emitting = true
	await get_tree().create_timer(RING_STAGGER).timeout
	ring_3.emitting = true
	var longest_lifetime: float = maxf(rubble.lifetime, ring_3.lifetime + 2.0 * RING_STAGGER)
	await get_tree().create_timer(longest_lifetime + 0.05).timeout
	# Sumico em alpha (2026-08-30) em vez de corte seco.
	var fade := create_tween()
	fade.tween_property(self, "modulate:a", 0.0, FADE_OUT_DURATION)
	fade.tween_callback(queue_free)

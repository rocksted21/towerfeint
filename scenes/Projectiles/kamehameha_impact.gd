extends Node2D
## kamehameha_impact.gd — o estouro que nasce na ponta do feixe do Beholder
## a CADA tick de dano (ver projectile_kamehameha.gd/sustain). Cena à parte,
## instanciada no nó da partida em vez de ficar pendurada no projétil, pelo
## As partículas também ficam abaixo de tropas/heróis, na mesma faixa do feixe.
##
## As partículas PRECISAM de textura: CPUParticles2D sem `texture` no Godot 4
## desenha um quad de 1x1 px. Por isso os emissores usam o kenney_particle_pack
## (512px de lado), com scale_amount na casa dos 0.02-0.05 pra caber nesta
## grade de 32px.
##
## Reforçado 2026-08-28 (dano triplicado do kamehameha, pedido do usuário —
## "um effect impact digno dessa torre"): 3º emissor "Shockwave" (anel que se
## expande e some) somado a mais partículas/maior alcance em Flash e Sparks,
## pra o estouro ler como um golpe muito mais pesado, condizente com o
## cooldown agora bem mais raro.

@onready var flash: CPUParticles2D = $Flash
@onready var sparks: CPUParticles2D = $Sparks
@onready var shockwave: CPUParticles2D = $Shockwave

const LIFETIME := 0.55
const FADE_OUT_DURATION := 0.18

func _ready() -> void:
	flash.emitting = true
	sparks.emitting = true
	shockwave.emitting = true
	get_tree().create_timer(LIFETIME).timeout.connect(_fade_and_free)

## Sumico em alpha (2026-08-30) em vez de corte seco.
func _fade_and_free() -> void:
	var fade := create_tween()
	fade.tween_property(self, "modulate:a", 0.0, FADE_OUT_DURATION)
	fade.tween_callback(queue_free)

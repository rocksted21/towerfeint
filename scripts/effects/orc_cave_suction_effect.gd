extends Node2D
## orc_cave_suction_effect.gd — puff de poeira/pedra na boca da Caverna do Orc
## no instante em que ela agarra um inimigo (pedido do usuário 2026-08-28:
## "precisamos criar algo pra mostrar visualmente que a caverna puxou o
## inimigo" — até aqui só existia a provocação em texto, pequena e fácil de
## perder no meio da luta, ver world_alert_overlay.gd). Instanciada por
## ver docs/notas/effects__orc_cave_suction_effect.md#cabecalho

@onready var suck: CPUParticles2D = $Suck
@onready var puff: CPUParticles2D = $Puff

const LIFETIME := 0.55

func _ready() -> void:
	z_as_relative = false
	z_index = 0
	suck.emitting = true
	puff.emitting = true
	get_tree().create_timer(LIFETIME).timeout.connect(queue_free)

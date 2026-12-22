extends Node2D
## orc_cave_pull_trail.gd — poeira arrastando atrás de quem a Caverna do Orc
## agarrou (troop.outro == "entering_cave", ver _sync_pull_trail em
## troop_visuals.gd e _orc_cave_pull_one em orc_tower.gd). Pedido do usuário
## 2026-08-28, junto com o puff na boca (orc_cave_suction_effect.gd): "algo
## pra mostrar visualmente que a caverna puxou o inimigo" — isto aqui marca
## ver docs/notas/effects__orc_cave_pull_trail.md#cabecalho

@onready var dust: CPUParticles2D = $Dust

func _ready() -> void:
	dust.emitting = true

## Para de soltar poeira nova e se libera depois que a última already-emitida
## termina de sumir (mesmo tempo de "lifetime" do emissor).
func extinguish() -> void:
	dust.emitting = false
	var fade := create_tween()
	fade.tween_interval(dust.lifetime)
	fade.tween_callback(queue_free)

extends Node2D
## Chama residual do Altar do Demônio (Torre Infernal MeleeBase) — cena À
## PARTE, instanciada por projectile_altar_demonio.gd na hora do impacto em
## vez de tocar aqui dentro do próprio projétil. Pedido do usuário
## O impacto usa a mesma faixa dos projéteis: abaixo de tropas/heróis e acima
## do chão, mesmo quando aparece como nó independente depois do disparo.

@onready var impact_fire: CPUParticles2D = $ImpactFire

const IGNITE_DELAY := 0.05
const IMPACT_LINGER_DURATION := 0.6
const FADE_OUT_DURATION := 0.18

func _ready() -> void:
	var ignite_timer := get_tree().create_timer(IGNITE_DELAY)
	ignite_timer.timeout.connect(func(): impact_fire.emitting = true)
	var free_timer := get_tree().create_timer(IGNITE_DELAY + IMPACT_LINGER_DURATION)
	free_timer.timeout.connect(_fade_and_free)

## Sumico em alpha (2026-08-30) em vez de corte seco — a brasa residual
## para de emitir e a cena toda desbota antes de sumir de verdade.
func _fade_and_free() -> void:
	impact_fire.emitting = false
	var fade := create_tween()
	fade.tween_property(self, "modulate:a", 0.0, FADE_OUT_DURATION)
	fade.tween_callback(queue_free)

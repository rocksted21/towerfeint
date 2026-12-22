extends Node2D
## lifesteal_heal_effect.gd — pulso verde de cura, disparado por QUALQUER
## tropa com "lifesteal" > 0 (Fantasma, Lich, Cobra do Vampiro — ver
## _apply_lifesteal em troop_combat.gd) no instante em que a mordida/golpe
## rouba vida. Antes o roubo de vida não tinha NENHUM feedback visual —
## pedido do usuário 2026-08-26: "nem sabia que isso existia". Nasce em cima
## de quem curou, sobe e some. Se autodestrói sozinha.

@onready var sparkle: CPUParticles2D = $Sparkle

const LIFETIME := 0.5
const FADE_OUT_DURATION := 0.18

func _ready() -> void:
	sparkle.emitting = true
	get_tree().create_timer(LIFETIME).timeout.connect(_fade_and_free)

## Sumico em alpha (2026-08-30) em vez de corte seco.
func _fade_and_free() -> void:
	var fade := create_tween()
	fade.tween_property(self, "modulate:a", 0.0, FADE_OUT_DURATION)
	fade.tween_callback(queue_free)

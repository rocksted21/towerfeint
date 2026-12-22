extends Node2D

## Estouro visual no instante em que a espada persistente do Orc acompanha
## o golpe normal (ver TroopCombat._land_weapon_attack). A marca torna o
## contato legível sem criar uma segunda fonte de dano.
##
## Só visual: o dano, o empurrão e o som já são de quem chama. Se
## autodestrói sozinha, igual ShieldImpactEffect (ver
## shield_impact_effect.gd) — quem instancia não precisa lembrar do
## queue_free.
##
## Nada de X de corte aqui: o usuário mandou tirar o X-Slash desta jogada em
## 2026-08-22 e a decisão continua valendo. O que marca o acerto é lascas e
## poeira do impacto, não um símbolo desenhado por cima.

const FADE_OUT_DURATION := 0.18

func _ready() -> void:
	var longest := 0.0
	for child in get_children():
		var particles := child as CPUParticles2D
		if particles == null:
			continue
		particles.emitting = true
		longest = maxf(longest, particles.lifetime)
	await get_tree().create_timer(longest + 0.05).timeout
	# Sumico em alpha (2026-08-30) em vez de corte seco.
	var fade := create_tween()
	fade.tween_property(self, "modulate:a", 0.0, FADE_OUT_DURATION)
	fade.tween_callback(queue_free)

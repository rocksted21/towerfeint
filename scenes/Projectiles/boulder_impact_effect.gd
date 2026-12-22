extends Node2D

## Impacto do pedregulho do Gnoll de Pedra ao pousar (ver
## troop_abilities.gd/_land_boulder_throw e orc_tower.gd/_orc_boulder_land).
##
## 2026-08-30: ganhou o mesmo tratamento da Onda Gama (gamma_wave_effect.gd —
## que o usuário curtiu): um ANEL de placas de terra irrompendo em volta do
## ponto de impacto + um anel de choque desenhado à mão, por cima do estouro de
## poeira que já existia. Radial (a pedra cai de cima), não uma fileira
## direcional como a onda. Só visual, sem dano, sem som. Se autodestrói.
##
## 2026-09-14 (pedido do usuário: "tira o earth pilar"): o ANEL DE PLACAS saiu —
## sobraram a poeira e o anel de choque. As placas continuam vivas na Onda Gama
## do Gnoll de Pedra (gamma_wave_effect.gd), que é quem as usa de verdade.

const FADE_OUT_DURATION := 0.18

@onready var particles: CPUParticles2D = $Particles

func _ready() -> void:
	particles.emitting = true
	add_child(_ShockRing.new())
	await get_tree().create_timer(particles.lifetime + 0.4).timeout
	# Sumico em alpha em vez de queue_free() seco (2026-08-30): a cena inteira
	# cortava de uma vez no frame seguinte; agora desbota primeiro.
	var fade := create_tween()
	fade.tween_property(self, "modulate:a", 0.0, FADE_OUT_DURATION)
	fade.tween_callback(queue_free)


## Anel de choque no ponto do impacto (mesma peça do gamma_wave_effect.gd): um
## arco marrom que estica e some. Se autodestrói.
class _ShockRing extends Node2D:
	const LIFETIME := 0.4
	var _t := 0.0

	func _ready() -> void:
		z_index = -1

	func _process(delta: float) -> void:
		_t += delta
		if _t >= LIFETIME:
			queue_free()
			return
		queue_redraw()

	func _draw() -> void:
		var k := _t / LIFETIME
		var radius := lerpf(4.0, 30.0, ease(k, 0.35))
		var alpha := (1.0 - k) * 0.5
		draw_arc(Vector2.ZERO, radius, 0.0, TAU, 44, Color(0.42, 0.34, 0.26, alpha), 1.0 + 3.5 * (1.0 - k), true)

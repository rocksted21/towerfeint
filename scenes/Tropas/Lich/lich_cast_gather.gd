extends Node2D

## Reunindo Chamas — o momento de cast do Lich antes de QUALQUER uma das 2
## skills (Tornado/Pilares, ver LICH_SKILL_ROTATION em troop_combat.gd).
## Pedido do usuário 2026-08-27: "ele tá muito apressado... faz ele
## reunindo chamas ao redor". Instanciado como FILHO do corpo do Lich (ver
## _spawn_lich_cast_gather em troop_combat.gd) — as brasas giram em volta
## dele e vão FECHANDO O CERCO (raio de emissão encolhendo) conforme o
## cast avança, terminando bem apertadas no instante do golpe. Se
## autodestrói sozinho.

## Setado por quem instancia, ANTES do add_child (script lê no _ready(),
## mesma convenção de "direction_x" em gamma_wave_effect.gd) — mesmo tempo
## do "cast_duration" da tropa (troop_registry.gd).
var duration := 0.6

func _ready() -> void:
	modulate.a = 0.0
	var swirl := $Swirl as CPUParticles2D
	var tween := create_tween()
	# Alpha sobe rápido (chama "acendendo") e o raio fecha até o fim do
	# cast inteiro — no instante do golpe as brasas já estão bem coladas
	# nele, prontas pra "estourar" pra fora na skill.
	tween.tween_property(self, "modulate:a", 1.0, minf(duration * 0.35, 0.25)) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(swirl, "emission_sphere_radius", 3.0, duration) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.parallel().tween_property(swirl, "orbit_velocity_min", 3.2, duration)
	tween.parallel().tween_property(swirl, "orbit_velocity_max", 4.2, duration)
	await get_tree().create_timer(duration).timeout
	queue_free()

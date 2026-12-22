extends Node2D

## Era o anel de choque desenhado à mão (draw_arc + tween de scale/alpha,
## histórico: ground_slam_shockwave.gd -> anel de geada da Nova de Gelo ->
## anel de fogo dos Pilares de Fogo/Tornado). Pedido do usuário 2026-08-27:
## "eu fiz um node novo lá chamado Faiscas, eu quero que ele seja usado em
## vez do seu código" — trocou o anel desenhado por um burst de partículas
## (CPUParticles2D "Faiscas", one_shot, ver a cena). Continua se
## autodestruindo sozinho: instancia, dá add_child, pronto.

const FADE_OUT_DURATION := 0.18

func _ready() -> void:
	var faiscas := $Faiscas as CPUParticles2D
	faiscas.emitting = true
	# Some sozinho depois que a rajada de partículas termina — lifetime é
	# lido do PRÓPRIO node (não duplicado aqui), então ajustar no editor
	# não precisa mexer no script.
	await get_tree().create_timer(faiscas.lifetime + 0.1).timeout
	# Sumico em alpha (2026-08-30) em vez de corte seco.
	var fade := create_tween()
	fade.tween_property(self, "modulate:a", 0.0, FADE_OUT_DURATION)
	fade.tween_callback(queue_free)

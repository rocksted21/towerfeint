extends Node2D

## Estouro de terra de quando o pedregulho da Torre_Orc_Alcance pousa (ver
## _land_orc_boulder em orc_tower.gd). Pedido do usuário 2026-09-14, depois de
## mandar tirar o BoulderImpactEffect dali: "faça um efeito de impacto pra esse
## projétil, cpu particule simples" — então é UM CPUParticles2D e nada mais.
## Sem anel de choque, sem placa de terra, sem dano e sem som (o baque já toca
## por AudioManager.play_gnoll_boulder_impact).
##
## Todo o ajuste (quantidade, vida, gravidade, velocidade, cor) mora no nó
## "Particles" da cena, editável no Inspector — regra do projeto: valor de
## tuning não vira const espalhada em código. O gradiente termina em alpha 0 e
## a curva de escala encolhe junto, pra o grão DISSIPAR em vez de cortar.
##
## Se autodestrói: quem instancia não precisa lembrar de dar queue_free().

const FADE_OUT_DURATION := 0.16

@onready var particles: CPUParticles2D = $Particles

func _ready() -> void:
	particles.emitting = true
	await get_tree().create_timer(particles.lifetime + 0.05).timeout
	var fade := create_tween()
	fade.tween_property(self, "modulate:a", 0.0, FADE_OUT_DURATION)
	fade.tween_callback(queue_free)

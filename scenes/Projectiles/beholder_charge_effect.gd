extends Node2D
## beholder_charge_effect.gd — o olho do Beholder "carregando" o kamehameha
## durante o cooldown (pedido do usuário 2026-08-28, junto com o dano/
## cooldown triplicados: "ele tem que demorar e ser forte"; "tenta fazer um
## particles2d onde ele fique carregando o poder ali (que é o tempo do
## cooldown) e quando terminar o cooldown o efeito sai e o kamehameha é
## solto"). Instanciada por infernal_tower.gd logo depois de CADA disparo, no
## marcador "Tiro1" da torre — o mesmo ponto de onde o feixe sai.
##
## charge(duration) começa a puxar motas de energia pro centro (Gather, via
## radial_accel NEGATIVO — CPUParticles2D nasce numa esfera ao redor do olho e
## é sugado pro meio) e vai crescendo (escala do próprio emissor) ao longo de
## toda a duração do cooldown — quanto mais perto do próximo tiro, mais
## "puxado" o olho fica. release() é chamado por infernal_tower.gd bem na hora
## em que a rajada seguinte sai: dá um pequeno "pop" e se desfaz, entregando a
## vez pro flash do próprio disparo (KamehamehaImpact, que nasce lá no ALVO,
## não aqui).
##
## 2026-08-28: a cena nasceu com Glow (Sprite2D) e Burst (CPUParticles2D)
## também, mas o usuário apagou os dois direto no editor — só sobrou Gather,
## então o script segue só com ele (ver feedback_tscn_edit_reread_before_
## patch: reler a cena antes de mexer de novo, não repor o que foi apagado).
##
## _safety_free existe pra torre destruída/capturada no meio da carga não
## deixar o efeito preso pra sempre: se release() nunca vier (porque a torre
## sumiu antes do próximo disparo), ele se apaga sozinho um pouco depois do
## tempo que a carga deveria ter durado.

@onready var gather: CPUParticles2D = $Gather

var _released := false

func _ready() -> void:
	z_as_relative = false
	z_index = 0
	gather.scale = Vector2.ONE * 0.4

func charge(duration: float) -> void:
	var safe_duration := maxf(duration, 0.2)
	gather.emitting = true
	var grow := create_tween()
	grow.tween_property(gather, "scale", Vector2.ONE * 1.5, safe_duration)
	# Rede de segurança: se release() nunca chamar (torre sumiu no meio da
	# carga), o efeito se apaga sozinho em vez de ficar aceso pra sempre.
	get_tree().create_timer(safe_duration * 1.5).timeout.connect(_safety_free)

## Chamado por infernal_tower.gd no exato momento em que a rajada seguinte
## sai — dá um pop rápido no aglomerado de energia e libera o kamehameha.
func release() -> void:
	if _released:
		return
	_released = true
	gather.emitting = false
	var pop := create_tween()
	pop.tween_property(gather, "scale", gather.scale * 1.3, 0.08)
	pop.parallel().tween_property(gather, "modulate:a", 0.0, 0.3)
	pop.tween_callback(queue_free)

func _safety_free() -> void:
	if _released or not is_inside_tree():
		return
	queue_free()

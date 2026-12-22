extends Node2D
## impacto_slime.gd — o SPLAT do impacto de qualquer projétil de gosma
## (2026-08-26). Cena à parte (ImpactoSlime.tscn), instanciada por
## projectile_slime.gd no instante em que o projétil chega, e não tocada
## dentro do próprio projétil — mesmo motivo do Altar do Demônio (ver
## impacto_chao_altar_demonio.gd): um respingo grudado no projétil ficaria
## cobrindo o exército inteiro por 0,5s. A cena nasce como filho de `game`
## (z -3) com z_index 1 relativo → z efetivo -2, uma abaixo da camada de
## tropa (troop_body_layer, z efetivo -1) — é gosma no CHÃO.
##
## Os dois campos abaixo vêm de fora (projectile_slime.gd copia os dele
## antes de adicionar na árvore): é o mesmo splat pras quatro torres, só
## muda a cor e o tamanho, então não existem quatro cenas quase iguais pra
## manter em sincronia.

## Cor da gosma que espirra. Cada projétil passa a própria (verde escuro da
## Poça, verde-limão do Ácido, etc).
@export var tint: Color = Color(0.35, 0.75, 0.36, 0.9)
## Multiplicador do tamanho do respingo. 1.0 é o hit comum; a Catapulta usa
## mais porque a bola dela é maior.
@export var impact_scale: float = 1.0

@onready var splat: CPUParticles2D = $Splat
@onready var pingos: CPUParticles2D = $Pingos

## Quanto tempo a cena fica viva depois de nascer. Precisa ser MAIOR que o
## lifetime das duas partículas, senão o respingo é cortado no meio.
const LINGER_DURATION := 0.7
const FADE_OUT_DURATION := 0.18

func _ready() -> void:
	for particles in [splat, pingos]:
		particles.color = tint
		# O GRADIENTE também tem que virar a cor do projétil (2026-09-05,
		# relato do usuário: "ele solta um projétil azul da cor dele mas
		# quando dá dano fica poça verde no chão"). Os dois emissores foram
		# desenhados no editor com um `color_ramp` verde FIXO, e em
		# CPUParticles2D o ramp entra por cima do `color` — então pintar só o
		# `color` acima não mudava nada do que aparece na tela: todo impacto de
		# gosma saía verde, inclusive o tiro de gelo azul do Slime à Distância
		# e a bola ciano do Núcleo.
		#
		# Reescreve só o RGB de cada ponto e PRESERVA offsets e alpha, que é o
		# que o editor ajustou: o perfil de dissipação (terminar em alpha 0,
		# regra de partícula do projeto) continua exatamente o mesmo.
		_tint_ramp(particles)
		# Multiplica em cima do valor que a cena já tem, nunca grava um
		# número absoluto: cada emissor foi ajustado no editor com um
		# tamanho próprio, e sobrescrever apagaria essa diferença.
		particles.scale_amount_min *= impact_scale
		particles.scale_amount_max *= impact_scale
		particles.emitting = true
	get_tree().create_timer(LINGER_DURATION).timeout.connect(_fade_and_free)

## Repinta o color_ramp de um emissor com o `tint`, mantendo o alpha e os
## offsets que a cena já tinha (ver o porquê no _ready). Duplica o Gradient
## antes de mexer: o recurso vem da CENA e é COMPARTILHADO por toda instância
## do splat — escrever no original pintaria retroativamente todos os impactos
## que ainda estiverem na tela, e o próximo de outra cor levaria a cor deste.
func _tint_ramp(particles: CPUParticles2D) -> void:
	var ramp := particles.color_ramp as Gradient
	if ramp == null:
		return
	var tinted := ramp.duplicate() as Gradient
	for index in tinted.get_point_count():
		var original := tinted.get_color(index)
		tinted.set_color(index, Color(tint.r, tint.g, tint.b, original.a))
	particles.color_ramp = tinted

## Sumico em alpha (2026-08-30, pedido do usuário) em vez do corte seco de
## sempre — a poça já parou de brotar partícula nova, mas a cena toda
## desaparecia no mesmo frame do timer. Agora ela desbota primeiro.
func _fade_and_free() -> void:
	var fade := create_tween()
	fade.tween_property(self, "modulate:a", 0.0, FADE_OUT_DURATION)
	fade.tween_callback(queue_free)

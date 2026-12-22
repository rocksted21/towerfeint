extends Node2D

## Fogo saindo da PONTA DO TRIDENTE do Demônio no instante da estocada (6º
## frame, ver "demon" em impact_frames.gd) — mesmo molde do respingo do
## Zumbi (vomit_splash_effect.gd), pedido do usuário 2026-08-24.
##
## A cena tem TRÊS nós de partícula, um por nível de upgrade do Demônio
## (Nivel1 foguinho fraco / Nivel2 médio / Nivel3 forte). Quem instancia seta
## `level` (e `direction_x`) ANTES do add_child; só o nó do nível escolhido
## emite, os outros dois são apagados na hora. Para mexer na aparência de um
## nível, mexa no nó dele no editor — nenhum número de visual mora aqui.
## Se autodestrói sozinha.

## 1..3 — nível do Demônio que deu o golpe (troop.visual_level).
var level := 1
## +1.0 o fogo sai pra direita (time azul), -1.0 pra esquerda (vermelho) —
## mesma convenção de vomit_splash_effect.gd/gamma_wave_effect.gd.
var direction_x := 1.0

func _ready() -> void:
	var wanted := "Nivel%d" % clampi(level, 1, 3)
	var chosen: CPUParticles2D = null
	for child in get_children():
		var particles := child as CPUParticles2D
		if particles == null:
			continue
		if particles.name == wanted:
			chosen = particles
		else:
			particles.queue_free()
	if chosen == null:
		queue_free()
		return
	# A direção de cada nível é escrita aqui em vez de vir da cena porque ela
	# depende do TIME de quem bateu, não do nível — no editor os três nós
	# ficam mirando pra direita e o time vermelho espelha em tempo de jogo.
	chosen.direction = Vector2(direction_x, -0.15).normalized()
	chosen.emitting = true
	await get_tree().create_timer(chosen.lifetime + 0.05).timeout
	queue_free()

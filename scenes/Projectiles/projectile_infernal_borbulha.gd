extends Node2D
## Borbulha de Fogo — projétil da Fornalha de Ossos (infernal, melee_especial,
## caldeirão, 2026-08-27, ver _infernal_cauldron_fire em infernal_tower.gd).
## Viaja pelo tween RETO de tower_system._fire_tower_projectile (sem arco
## próprio, ao contrário do sopro do Diabrete) — o Nucleo é o "corpo"
## sólido da bolha, Rastro deixa fagulhas subindo atrás dela enquanto voa.
##
## TRAJETÓRIA — duas metadatas na RAIZ da .tscn (elas moram lá, mas a
## explicação mora aqui: o editor do Godot apaga comentário de .tscn toda vez
## que a cena é salva).
##
##   metadata/flight_style = "chafariz"
##     Tira a cena do sorteio estável por caminho de .tscn — que tinha calhado
##     em "zigzag", e o usuário queria o contrário disso (2026-09-05: "quero
##     que o projétil saia do caldeirão pelo Tiro1 indo pra CIMA, como se
##     estivesse saindo do caldeirão pra fora, uma espécie de chafariz"). O
##     estilo é uma parábola comum como a de todo mundo; o que faz dele um
##     jorro é a ALTURA ser maior que a distância (ver _style_arc_height em
##     tower_projectile_flight.gd), o que põe a saída a ~74° da horizontal.
##
##   metadata/travel_time = 0.95
##     Tempo de voo só desta cena. O padrão do jogo são 0,4s — o bastante pra
##     uma flecha, curto demais pra um voo cuja graça é a curva ("eu mal tô
##     conseguindo ver o projétil saindo do caldeirão, acho que está muito
##     rápida a velocidade"). É o botão principal do efeito: mais alto = jorro
##     mais preguiçoso e mais legível.
##
## O que NÃO fazer aqui, porque já foi tentado e reprovado: deformar o tempo
## do avanço horizontal (t² em vez de t) pra "reforçar" o jorro. O usuário
## pegou na primeira olhada — "quando a torre está no sul, o projétil vai pra
## cima e depois vai em teleguiado no inimigo". Acelerar de lado no meio do ar
## não tem força que explique, e o olho lê como míssil corrigindo rota.
##
## `play_impact()` é o opt-in de core._fire_tower_projectile: some o corpo,
## para o rastro e estoura o "plopo" (Estouro) — depois se autodestrói
## sozinha quando a partícula mais longa termina.

@onready var nucleo: Sprite2D = $Nucleo
@onready var rastro: CPUParticles2D = $Rastro
@onready var estouro: CPUParticles2D = $Estouro
@onready var faiscas: CPUParticles2D = $Faiscas
## Corpo animado que o usuário acrescentou à cena em 2026-09-05 (spritesheet
## All_Fire_Bullet_Pixel_16x16). get_node_or_null porque ele é OPCIONAL: a
## cena funcionava sem ele antes e volta a funcionar se ele for removido.
@onready var corpo_animado: AnimatedSprite2D = get_node_or_null("AnimatedSprite2D")

func play_impact() -> void:
	nucleo.visible = false
	# Sem isto a bala continua desenhada, parada, por cima do próprio estouro
	# durante toda a animação do "plopo".
	if corpo_animado != null:
		corpo_animado.visible = false
	rastro.emitting = false
	estouro.emitting = true
	faiscas.emitting = true
	await get_tree().create_timer(maxf(estouro.lifetime, faiscas.lifetime) + 0.05).timeout
	queue_free()

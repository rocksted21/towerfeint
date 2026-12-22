extends Node2D
## projectile_altar_demonio.gd — bola de fogo do Altar do Demônio (Torre
## Infernal MeleeBase). Pedido do usuário 2026-08-23: "quando ela atinge o
## alvo a cena inteira está sumindo de uma vez" — o voo (tween em
## tower_system._fire_tower_projectile) parava e dava queue_free() na
## chegada, matando Core/Trail/Smoke no mesmo frame, sem deixar nada
## dissipar. (O nó "Fireball", sprite de explosão que tocaria no impacto,
## foi removido pelo usuário — destoava do resto da arte do jogo.)
##
## play_impact() é o gancho que _fire_tower_projectile chama em vez do
## queue_free direto quando o projétil tem este método (ver
## has_method("play_impact") lá). Pedido do usuário 2026-08-24: antes ficava
## 0.6s parado no chão depois do golpe pra chama residual acender — como a
## chama era filha DESTE nó, herdava o mesmo z_index e cobria tropas por
## cima. Desde 2026-08-27 a chama residual (ImpactoChaoAltarDemonio, sem
## textura nas partículas — quase invisível, "não tá legal") saiu de vez, e em
## 2026-08-27 o estouro BurnExplosion.tscn que a substituiu saiu também
## (pedido do usuário) — play_impact() hoje só dá queue_free(), sem nada
## instanciado no golpe. O voo e todos os descendentes agora usam a faixa
## comum de projéteis, abaixo de tropas/heróis e acima do chão.
##
## O ARCO: quem move a raiz deste nó é o tween externo em
## tower_system._fire_tower_projectile (tweena `position` reto, origem até
## alvo) — em vez de brigar por essa propriedade, o arco é só um bob vertical
## em cima do filho "Visual" (que carrega Smoke/Trail/Core), somado por
## CIMA da posição reta que o pai já está controlando. Pedido do usuário
## 2026-08-23: RigidBody2D foi descartado (quebraria o padrão de tween que
## toda torre usa) — isto dá o mesmo "peso" só com Tween.

@onready var visual: Node2D = $Visual

## Duração do bob do arco — casa com o tempo de voo comum de torre
## (game.RANGED_PROJECTILE_TRAVEL_TIME, hoje 0.24s); se aquele valor mudar
## bastante, ajustar aqui também (não dá pra ler a const do jogo daqui sem
## acoplar a cena a arcane_feint_match.gd).
const ARC_DURATION := 0.22
const ARC_HEIGHT := 10.0

## Reaplica a faixa comum depois do voo iniciar; o tween e os emissores do
## projétil continuam preservando sua animação e ordem interna.
const PROJECTILE_VISUAL_DEPTH := preload("res://scripts/rendering/projectile_visual_depth.gd")

func _ready() -> void:
	var arc_tween := create_tween()
	arc_tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	arc_tween.tween_property(visual, "position:y", -ARC_HEIGHT, ARC_DURATION / 2.0)
	arc_tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	arc_tween.tween_property(visual, "position:y", 0.0, ARC_DURATION / 2.0)
	_apply_z_index.call_deferred()

func _apply_z_index() -> void:
	PROJECTILE_VISUAL_DEPTH.set_below_actors(self)

func play_impact() -> void:
	queue_free()

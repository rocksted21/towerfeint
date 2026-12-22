extends Resource
class_name TowerRangeShapeTuning
## tower_range_shape_tuning.gd — O ANEL de alcance de cada arquétipo de torre,
## num Resource só (regra do projeto: valor de tuning vira .tres editável no
## Inspector, não const espalhada pelo script).
## Instância padrão em res://tuning/tower_range_shape_tuning.tres.
## ver docs/notas/towers__tower_range_shape.md#cabecalho

## Alcance é RAIO, em grids, medido do corpo da torre pra todos os lados:
## raio 1 são as 8 células em volta (lados e diagonais), raio 2 é o quadrado
## seguinte, e assim por diante.
## `near` é o primeiro anel que a torre PEGA e `far` é o último. Com near > 1
## ela fica CEGA nos anéis de dentro — é o ponto cego do arquétipo, não um
## detalhe: sniper não defende o próprio pé.

## BASE — tudo até 3 grids. É a régua do jogo, sem ponto cego.
@export_group("Base")
@export_range(1, 6, 1) var base_ring_near: int = 1
@export_range(1, 6, 1) var base_ring_far: int = 3
## Cima/baixo na tela: o +1 lateral pedido NÃO vale aqui (2026-09-25).
@export_range(1, 6, 1) var base_ring_far_vertical: int = 2

## ELITE — COLUNA: estreita nos lados (2 para cada lado + o grid da torre) e
## FUNDA (2026-09-21: vertical subiu de 1 para 2 grids — com 1 ela pegava uma
## fileira de marcha só e ficava parada). A largura nunca cresce — é a troca
## com a base, que alarga pros lados e continua rasa.
@export_group("Elite")
@export_range(1, 6, 1) var elite_ring_near: int = 1
@export_range(1, 6, 1) var elite_ring_far_sides: int = 3
@export_range(1, 6, 1) var elite_ring_far_vertical: int = 2

## ESPECIAL — anéis 2 e 3. Cega no 1: se chegou no pé dela, ela é indefesa.
@export_group("Especial")
@export_range(1, 6, 1) var especial_ring_near: int = 2
@export_range(1, 6, 1) var especial_ring_far: int = 4
@export_range(1, 6, 1) var especial_ring_far_vertical: int = 3

## ALCANCE — anéis 3 a 6. O grid extra no raio abre mais uma célula para cada
## lado horizontal, mantendo a torre de longo alcance dependente de proteção
## perto do próprio pé.
@export_group("Alcance")
@export_range(1, 6, 1) var alcance_ring_near: int = 3
@export_range(1, 6, 1) var alcance_ring_far: int = 6
## Continua limitada à própria lane; o raio longo de 5 grids é lateral.
@export_range(1, 6, 1) var alcance_ring_far_vertical: int = 2


## O NÍVEL AUMENTA O ALCANCE SÓ PARA OS LADOS — ESQUERDA/DIREITA NA TELA.
## A Elite é exceção: o alcance dela fica fixo em 5 grids totais na própria lane.
## (2026-09-16, correção: em 09-15 o bônus foi pro eixo y e a torre crescia pra
## CIMA/BAIXO, o contrário do pedido). O bônus entra só no eixo x; cima/baixo
## NUNCA cresce com nível para a Elite: os cinco grids dela ficam fixos na
## mesma lane em todos os níveis.
## ver docs/notas/towers__tower_range_shape.md#level-bonus
@export_group("Bônus de nível base/especial/alcance (só esquerda/direita)")
@export_range(0, 4, 1) var lv2_bonus_sides: int = 1
@export_range(0, 4, 1) var lv3_bonus_sides: int = 2
## Nível 4 só existe na Forja capturada (ver TowerState._tower_level): segue o 3.
@export_range(0, 4, 1) var lv4_bonus_sides: int = 2

## A ELITE não ganha alcance ao subir de nível. Estes valores ficam zerados para
## preservar os 5 grids totais na mesma lane em todos os níveis.
@export_group("Bônus de nível da ELITE (só para frente)")
@export_range(0, 4, 1) var elite_lv2_bonus_depth: int = 0
@export_range(0, 4, 1) var elite_lv3_bonus_depth: int = 0
@export_range(0, 4, 1) var elite_lv4_bonus_depth: int = 0


## Quanto o nível empurra a coluna da elite campo adentro. Valores ABSOLUTOS.
func elite_depth_bonus(level: int) -> Vector2i:
	if level >= 4:
		return Vector2i(0, elite_lv4_bonus_depth)
	if level == 3:
		return Vector2i(0, elite_lv3_bonus_depth)
	if level == 2:
		return Vector2i(0, elite_lv2_bonus_depth)
	return Vector2i.ZERO


## Quanto o nível acrescenta ao raio de FORA: x = esquerda/direita na tela,
## y = cima/baixo, sempre 0. Valores ABSOLUTOS por nível, não somados.
func level_bonus(level: int) -> Vector2i:
	if level >= 4:
		return Vector2i(lv4_bonus_sides, 0)
	if level == 3:
		return Vector2i(lv3_bonus_sides, 0)
	if level == 2:
		return Vector2i(lv2_bonus_sides, 0)
	return Vector2i.ZERO


## O anel do arquétipo: `near` é o primeiro grid que pega; `far` é o último
## para arquétipos simétricos. A Elite usa `far_x`/`far_y` para ter alcance
## lateral diferente do vertical.
## Arquétipo desconhecido cai em melee_base — mesmo fallback de
## TowerSystem._tower_slot.
func ring(slot: String) -> Dictionary:
	match slot:
		"melee_especial":
			return {"near": elite_ring_near, "far_x": elite_ring_far_sides, "far_y": elite_ring_far_vertical}
		"alcance":
			return {"near": alcance_ring_near, "far_x": alcance_ring_far, "far_y": alcance_ring_far_vertical}
		"especial":
			return {"near": especial_ring_near, "far_x": especial_ring_far, "far_y": especial_ring_far_vertical}
	return {"near": base_ring_near, "far_x": base_ring_far, "far_y": base_ring_far_vertical}

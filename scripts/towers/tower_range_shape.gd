extends RefCounted
class_name TowerRangeShape
## tower_range_shape.gd — a CONTA do anel de alcance (2026-09-11). Saiu de
## TowerGeometry._tower_range_rect, que virou repasse.
## Cada arquétipo pega um ANEL — um raio de entrada (`near`) e um de saída
## (`far`). Quem tem near > 1 fica CEGO no miolo: é o ponto cego que obriga a
## compor torres. O upgrade engrossa esse anel SÓ pra esquerda/direita na tela
## (eixo x); cima/baixo nunca cresce com nível.
## ver docs/notas/towers__tower_range_shape.md#cabecalho
const TUNING := preload("res://tuning/tower_range_shape_tuning.tres")

## O raio de FORA já com o bônus de nível, em grids: `x` é esquerda/direita na
## tela (o único que o nível engorda) e `y` é cima/baixo.
## ver docs/notas/towers__tower_range_shape.md#far-for
static func far_for(slot: String, level: int) -> Vector2i:
	var ring := TUNING.ring(slot)
	var far_x := int(ring.get("far_x", ring.get("far", 1)))
	var far_y := int(ring.get("far_y", ring.get("far", 1)))
	var bonus: Vector2i = TUNING.level_bonus(level)
	if slot == "melee_especial":
		# A Elite mantém alcance fixo: não cresce para os lados nem para outra lane.
		bonus = Vector2i.ZERO
	return Vector2i(far_x + bonus.x, far_y + bonus.y)


## O quadrado de FORA do anel (raio `far`). Continua sendo o retângulo que o
## resto do jogo usa como gatilho grosso (Entrada da Caverna do orc, Névoa do
## vampiro, Olho do Beholder) — quem precisa do buraco do meio chama
## `reaches`.
static func rect_for(game: Node2D, footprint: Array[Vector2i], slot: String, level: int = 1) -> Rect2:
	# MINA DE OURO: não tem alcance (ver gold_mine.gd).
	if slot == "mina":
		return Rect2()
	var far := far_for(slot, level)
	return _grown_rect(game, footprint, far.x, far.y)


## O buraco do meio: o quadrado que a torre NÃO alcança. Vazio quando o
## arquétipo enxerga desde o anel 1 (base e elite). NÃO cresce com o nível —
## subir de nível engrossa o anel pra fora, o ponto cego do arquétipo fica.
static func hole_for(game: Node2D, footprint: Array[Vector2i], slot: String) -> Rect2:
	var near := int(TUNING.ring(slot).near)
	if near <= 1:
		return Rect2()
	return _grown_rect(game, footprint, near - 1, near - 1)


## O teste de alcance de verdade: dentro do anel de fora E fora do buraco.
static func reaches(game: Node2D, footprint: Array[Vector2i], slot: String, point: Vector2, level: int = 1) -> bool:
	if not rect_for(game, footprint, slot, level).has_point(point):
		return false
	var hole := hole_for(game, footprint, slot)
	return hole.size == Vector2.ZERO or not hole.has_point(point)


## O corpo crescido `reach_x` grids pra esquerda/direita e `reach_y` pra
## cima/baixo. game._cell_to_pos devolve o CENTRO da célula, por
## isso a meia célula de folga.
static func _grown_rect(game: Node2D, footprint: Array[Vector2i], reach_x: int, reach_y: int) -> Rect2:
	var min_cell := footprint[0]
	var max_cell := footprint[0]
	for cell in footprint:
		min_cell.x = mini(min_cell.x, cell.x)
		min_cell.y = mini(min_cell.y, cell.y)
		max_cell.x = maxi(max_cell.x, cell.x)
		max_cell.y = maxi(max_cell.y, cell.y)
	var half := float(game.CELL) * 0.5
	var grow := Vector2(float(reach_x) * float(game.CELL) + half, float(reach_y) * float(game.CELL) + half)
	var top_left: Vector2 = game._cell_to_pos(min_cell) - grow
	var bottom_right: Vector2 = game._cell_to_pos(max_cell) + grow
	return Rect2(top_left, bottom_right - top_left)

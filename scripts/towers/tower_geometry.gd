extends RefCounted
class_name TowerGeometry
const TowerStats = preload("res://scripts/data/tower_stats.gd")
## tower_geometry.gd — geometria de torre: FOOTPRINT (as células que a torre
## reserva), ÂNCORA (onde o pé pousa a partir do clique) e ALCANCE (o quadrado
## que o tiro e o tapete laranja leem). Tirado de tower_system.gd em
## 2026-08-31 (mesma leva de tower_combat/tower_projectile_flight; só
## reorganização, nenhum comportamento mudou).
## ver docs/notas/towers__tower_geometry.md#cabecalho
var game: Node2D
var core: TowerSystem

func _init(match_node: Node2D, tower_system: TowerSystem) -> void:
	game = match_node
	core = tower_system

## Quais células do tabuleiro o alcance de uma torre cobre — a lista que o desenho do…
## ver docs/notas/towers__tower_geometry.md#vampire-cannon-scan-row
func _vampire_cannon_scan_row(anchor: Vector2i) -> int:
	var zone_base := _tower_zone_base_row(anchor.y)
	if zone_base < 0:
		return anchor.y
	var lane_row: int = game._nearest_lane(anchor.y)
	return zone_base if absi(zone_base - lane_row) <= absi(zone_base + 1 - lane_row) else zone_base + 1

## --------------------------------------------------------------------------- ALCANCE…
## ver docs/notas/towers__tower_geometry.md#tower-range-rect
## A CONTA mudou de casa em 2026-09-11: o ANEL de cada arquétipo mora em
## TowerRangeShape (+ tuning/tower_range_shape_tuning.tres). Aqui ficou só o
## footprint + o repasse.
func _tower_footprint_or_self(anchor: Vector2i, slot: String) -> Array[Vector2i]:
	var footprint: Array[Vector2i] = _tower_footprint_cells(anchor, slot)
	# Torre fora de uma zona de construção (não tem as 2 fileiras reservadas):
	# mede da própria célula. Hoje só cai aqui a torre neutra, que nem usa este
	# caminho — é rede de segurança pra qualquer torre solta futura.
	if footprint.is_empty():
		footprint.append(anchor) # .append, não `= [anchor]`: Array[Vector2i] não aceita literal solto
	return footprint


## O quadrado de FORA do anel (raio `far`). Quem precisa do buraco do meio
## chama _tower_reaches, não este retângulo. `level` cai em 1 quando o
## chamador está medindo uma torre que ainda não existe (fantasma de obra).
func _tower_range_rect(anchor: Vector2i, slot: String, level: int = 1) -> Rect2:
	return TowerRangeShape.rect_for(game, _tower_footprint_or_self(anchor, slot), slot, level)


## O teste de alcance de TODA torre já construída: o alvo em `point` está dentro do…
## ver docs/notas/towers__tower_geometry.md#tower-reaches
func _tower_reaches(cell: Vector2i, point: Vector2) -> bool:
	# Torre marchando: o anel do footprint ficou pra trás, vale o círculo do pé
	# dela na lane (ver TowerMarch.reaches).
	if game.tower_march != null and game.tower_march.marching(cell):
		return game.tower_march.reaches(cell, point)
	if cell == game.neutral_tower_cell:
		return game._cell_to_pos(cell).distance_to(point) <= game.NEUTRAL_TOWER_RANGE
	var slot: String = core._tower_slot(cell)
	if not TowerRangeShape.reaches(game, _tower_footprint_or_self(cell, slot), _range_shape_slot(cell, slot), point, core._tower_level(cell)):
		return false
	return _in_own_lane(cell, slot, point)


## Formato de alcance da torre: o do próprio slot, salvo exceção por herói
## (TowerStats.RANGE_SHAPE_BY_HERO — a especial do Vossan usa o da base).
func _range_shape_slot(anchor: Vector2i, slot: String, hero: String = "") -> String:
	if hero.is_empty():
		hero = _tower_hero(anchor)
	return str(TowerStats.RANGE_SHAPE_BY_HERO.get(hero, {}).get(slot, slot))


## Herói dono da torre em `cell` ("" se não tem torre). Relíquia neutra e
## torre capturada contam como Infernal, igual a _built_tower_range_cells.
func _tower_hero(cell: Vector2i) -> String:
	var owner: String = str(game.towers.get(cell, ""))
	if owner.is_empty():
		return ""
	return "infernal" if owner == "neutral" or game.captured_towers.has(cell) else str(game._hero_id_for_team(owner))


## 2026-09-28: toda torre ataca SÓ a própria lane (norte/sul) — nada de plantar
## no sul e bater no norte. Exceção: a ESPECIAL, que segue com o anel dela.
## ver docs/notas/towers__tower_geometry.md#so-a-propria-lane
func _in_own_lane(anchor: Vector2i, slot: String, point: Vector2) -> bool:
	if slot == "especial":
		return true
	var row_f: float = (point.y - game.ORIGIN.y) / game.CELL
	if game.wide_central_lane:
		var mid := float(game.FIELD_LANE) + float(game.FIELD_SPAN) * 0.5
		var north_zone := _tower_zone_base_row(anchor.y) == int(game.tower_rows[0])
		return row_f < mid if north_zone else row_f > mid
	var feeder_row := int(game.tower_feeder_row.get(anchor, anchor.y))
	return int(game._nearest_lane(int(round(row_f)))) == int(game._nearest_lane(feeder_row))


## De onde a torre mede distância pra escolher alvo: a célula, ou o pé dela
## na lane quando está marchando (ver TowerMarch.origin).
func _tower_origin(cell: Vector2i) -> Vector2:
	if game.tower_march != null and game.tower_march.marching(cell):
		return game.tower_march.origin(cell)
	return _tower_visual_position(cell, core._tower_slot(cell), core._tower_level(cell))


func _tower_range_cells(anchor: Vector2i, slot: String, hero: String, level: int) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	# Torre neutra: círculo, a exceção documentada em _tower_reaches.
	if anchor == game.neutral_tower_cell:
		var origin: Vector2 = game._cell_to_pos(anchor)
		for x in range(game.COLS):
			for y in range(game.min_active_row, game.inactive_row):
				if _tower_zone_base_row(y) >= 0:
					continue
				var neutral_cell := Vector2i(x, y)
				if game._cell_to_pos(neutral_cell).distance_to(origin) <= game.NEUTRAL_TOWER_RANGE:
					cells.append(neutral_cell)
		return cells
	# Todo o resto: o MESMO quadrado que o tiro usa (_tower_reaches), sem nenhum caso…
	# ver docs/notas/towers__tower_geometry.md#rect
	for x in range(game.COLS):
		for y in range(game.min_active_row, game.inactive_row):
			if _tower_zone_base_row(y) >= 0:
				continue
			var cell := Vector2i(x, y)
			if _tower_reaches_for_overlay(anchor, slot, level, cell, hero):
				cells.append(cell)
	return cells

func _tower_reaches_for_overlay(anchor: Vector2i, slot: String, level: int, target_cell: Vector2i, hero: String = "") -> bool:
	var point: Vector2 = game._cell_to_pos(target_cell)
	if not TowerRangeShape.reaches(game, _tower_footprint_or_self(anchor, slot), _range_shape_slot(anchor, slot, hero), point, level):
		return false
	return _in_own_lane(anchor, slot, point)


## O alcance da torre que já está de pé em `cell` (ver _tower_range_cells).
func _built_tower_range_cells(cell: Vector2i) -> Array[Vector2i]:
	var empty: Array[Vector2i] = []
	var owner: String = str(game.towers.get(cell, ""))
	if owner.is_empty():
		return empty
	# A relíquia neutra se comporta como Altar do Demônio pra qualquer dono
	# (ver _tower_fire_once) — o alcance mostrado tem que seguir a mesma
	# regra, não o herói de quem capturou.
	var hero: String = "infernal" if owner == "neutral" or game.captured_towers.has(cell) else game._hero_id_for_team(owner)
	return _tower_range_cells(cell, core._tower_slot(cell), hero, core._tower_level(cell))


## Quais lanes o reforço de uma torre pode usar, em ordem de preferência.
## ver docs/notas/towers__tower_geometry.md#tower-reinforcement-lane-pool
func _tower_reinforcement_lane_pool(feeder_row: int) -> Array[int]:
	if game.footer_lane_active and feeder_row == game.FOOTER_FEEDER_ROW:
		var footer_only: Array[int] = [int(game.FOOTER_LANE)]
		return footer_only
	if game.top_lane_active and feeder_row == game.TOP_FEEDER_ROW:
		var top_only: Array[int] = [int(game.TOP_LANE)]
		return top_only
	# A zona NORTE alimenta a lane de cima, a SUL a de baixo — a zona inteira aponta pra…
	# ver docs/notas/towers__tower_geometry.md#bloco-8
	if game.wide_central_lane:
		# A lane central continua sendo a produção-base de toda torre. A cópia
		# para a faixa de virada é enfileirada à parte por TowerReinforcements,
		# sem tirar a leva normal do campo.
		var field_only: Array[int] = [int(game.FIELD_LANE)]
		return field_only
	var lanes: Array = game.WIDE_CENTRAL_LANES if game.wide_central_lane else game.CENTRAL_LANES
	var north_base: int = int(game.tower_rows[0])
	var north_first := _tower_zone_base_row(feeder_row) == north_base
	var pool: Array[int] = [
		int(lanes[0] if north_first else lanes[1]),
		int(lanes[1] if north_first else lanes[0]),
	]
	return pool


## Lane adicional que recebe uma cópia dos reforços desta torre, ou -1.
## A faixa não redireciona a leva-base: só a zona encostada nela gera cópias.
func _tower_comeback_echo_lane(feeder_row: int) -> int:
	if not game.wide_central_lane:
		return -1
	var comeback = game.comeback_lane_system
	if comeback == null or not comeback.active:
		return -1
	var feeds_open_strip: bool = (
		(bool(comeback.open_north) and feeder_row < int(game.FIELD_LANE))
		or (not bool(comeback.open_north) and feeder_row > int(game.FIELD_LANE + game.FIELD_SPAN))
	)
	return int(comeback.lane_row) if feeds_open_strip else -1


func _is_tower_cell(cell: Vector2i) -> bool:
	return cell.y in game.tower_rows

func _tower_footprint_size(slot: String) -> Vector2i:
	return game.TOWER_FOOTPRINTS.get(slot, Vector2i(1, 2))

## Linha de topo da zona de construção (1 ou 5) que contém `y`, ou -1 se `y`
## não é uma fileira de torre — toda torre reserva as DUAS linhas da zona.
func _tower_zone_base_row(y: int) -> int:
	# game.tower_rows já vem na ordem [topo da zona norte, baixo, topo da zona
	# sul, baixo] — [1,2,5,6] no clássico, [0,1,6,7] com lanes largas.
	var rows: Array = game.tower_rows
	if y == int(rows[0]) or y == int(rows[1]):
		return int(rows[0])
	if y == int(rows[2]) or y == int(rows[3]):
		return int(rows[2])
	return -1

## Resolve, a partir de qualquer célula mirada (mouse ou clique), a âncora da torre…
## ver docs/notas/towers__tower_geometry.md#resolve-tower-anchor
func _resolve_tower_anchor(slot: String, cell: Vector2i, team := "blue") -> Vector2i:
	if _tower_zone_base_row(cell.y) < 0:
		return Vector2i(-1, -1)
	var size := _tower_footprint_size(slot)
	var lo := 0
	var hi: int = game.blue_zone_max_x() - size.x + 1
	if team == "red":
		lo = game.red_zone_min_x()
		hi = game.COLS - 1 - size.x + 1
	if hi < lo:
		return Vector2i(-1, -1)
	var anchor_x := clampi(cell.x - _tower_anchor_x_shift(slot), lo, hi)
	var row := _tower_anchor_row(slot, cell.y)
	return Vector2i(_slide_anchor_x_to_fit(slot, cell.x, anchor_x, row, lo, hi), row)

## Âncora preferida não cabe? Desliza pra outra que ainda cubra a célula mirada.
## ver docs/notas/towers__tower_geometry.md#slide-anchor-x-to-fit
func _slide_anchor_x_to_fit(slot: String, cell_x: int, preferred_x: int, row: int, lo: int, hi: int) -> int:
	if _is_tower_footprint_free(Vector2i(preferred_x, row), slot):
		return preferred_x
	var width := _tower_footprint_size(slot).x
	for step in range(1, width):
		for dir in [-1, 1]:
			var x: int = preferred_x + step * dir
			if x < lo or x > hi or cell_x < x or cell_x > x + width - 1:
				continue
			if _is_tower_footprint_free(Vector2i(x, row), slot):
				return x
	return preferred_x

## Quantas células a âncora fica à ESQUERDA da célula mirada, pra largura par sobrar…
## ver docs/notas/towers__tower_geometry.md#tower-anchor-x-shift
func _tower_anchor_x_shift(slot: String) -> int:
	return int((_tower_footprint_size(slot).x - 1) / 2)

## Linha em que o pé da torre para dentro da zona mirada.
## ver docs/notas/towers__tower_geometry.md#tower-anchor-row
func _tower_anchor_row(_slot: String, y: int) -> int:
	var base_row := _tower_zone_base_row(y)
	if base_row < 0:
		return y
	return base_row + 1

## Altura que a arte da torre ocupa naquele nível, em células.
func _tower_visual_height(slot: String, level: int) -> int:
	if level <= 1 and slot in game.TOWER_SINGLE_CELL_AT_LEVEL_1:
		return 1
	return _tower_footprint_size(slot).y

## Célula onde o "pé" da torre (o nó) fica de fato — pode diferir da âncora…
## ver docs/notas/towers__tower_geometry.md#tower-foot-cell
func _tower_foot_cell(anchor: Vector2i, slot: String, level: int) -> Vector2i:
	var visual_x := anchor.x + _tower_anchor_x_shift(slot)
	var base_row := _tower_zone_base_row(anchor.y)
	if base_row < 0 or _tower_visual_height(slot, level) < 2:
		return Vector2i(visual_x, anchor.y)
	return Vector2i(visual_x, base_row + 1)

## Posição visual do corpo da torre: segue o pé do footprint e o alinhamento
## definido nas cenas do editor, sem deslocamentos especiais por herói.
func _tower_visual_position(anchor: Vector2i, slot: String, level: int, _hero_id: String = "") -> Vector2:
	var foot_cell := _tower_foot_cell(anchor, slot, level)
	# A origem das cenas de torre fica no centro da arte. Para footprints de
	# largura par (Alcance ocupa 2 células), esse centro cai ENTRE duas células;
	# apoiar o nó no centro inteiro de foot_cell deslocava a torre meia célula.
	var footprint_width: int = _tower_footprint_size(slot).x
	var visual_x: float = float(anchor.x) + float(footprint_width - 1) * 0.5
	return Vector2(game.ORIGIN.x + visual_x * game.CELL, game._cell_to_pos(foot_cell).y)

## O espaço reservado é sempre a zona de construção INTEIRA (as duas linhas)…
## ver docs/notas/towers__tower_geometry.md#tower-footprint-cells
func _tower_footprint_cells(anchor: Vector2i, slot: String) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	if anchor.x < 0:
		return cells
	var base_row := _tower_zone_base_row(anchor.y)
	if base_row < 0:
		return cells
	var size := _tower_footprint_size(slot)
	for dy in range(size.y):
		for dx in range(size.x):
			cells.append(Vector2i(anchor.x + dx, base_row + dy))
	return cells

## Verdadeiro só se TODAS as células do footprint estiverem livres — nem ocupadas por…
## ver docs/notas/towers__tower_geometry.md#is-tower-footprint-free
func _is_tower_footprint_free(anchor: Vector2i, slot: String) -> bool:
	var cells := _tower_footprint_cells(anchor, slot)
	if cells.is_empty():
		return false
	for cell in cells:
		if not game._valid_cell(cell) or not _is_tower_cell(cell):
			return false
		if game.towers.has(cell) or game.tower_footprint_owner.has(cell):
			return false
		if _cell_reserved_by_tower_build(cell):
			return false
	return true

## Algum lugar do lado deste time ainda comporta o arquétipo? A dock usa esta
## pergunta pra apagar e bloquear ícones grandes quando o grid já não comporta
## aquele footprint.
func _has_free_tower_footprint(slot: String, team: String) -> bool:
	var size := _tower_footprint_size(slot)
	var min_x := 0
	var max_x: int = game.blue_zone_max_x() - size.x + 1
	if team == "red":
		min_x = game.red_zone_min_x()
		max_x = game.COLS - size.x
	if max_x < min_x:
		return false
	for zone_index in [0, 2]:
		var base_row := int(game.tower_rows[zone_index])
		for x in range(min_x, max_x + 1):
			var anchor := Vector2i(x, base_row + 1)
			if _is_tower_footprint_free(anchor, slot):
				return true
	return false

## Uma construção ocupa seu footprint desde que a ordem começa, antes de a
## torre entrar em `game.towers`. Inclui o herói a caminho, projetos ativos e
## pausados; sem isso uma ação agendada podia marcar o mesmo grid como livre.
func _cell_reserved_by_tower_build(cell: Vector2i) -> bool:
	return _build_order_occupies_cell(game.blue_active, cell) \
		or _build_order_occupies_cell(game.red_active, cell) \
		or _build_order_occupies_cell(game.blue_arrived_order, cell) \
		or _build_order_occupies_cell(game.red_arrived_order, cell) \
		or _build_order_occupies_cell(game.blue_project, cell) \
		or _build_order_occupies_cell(game.red_project, cell) \
		or _build_order_occupies_cell(game.blue_paused_project, cell) \
		or _build_order_occupies_cell(game.red_paused_project, cell)

func _build_order_occupies_cell(order: Dictionary, cell: Vector2i) -> bool:
	var order_type := str(order.get("type", ""))
	if order_type != "tower" and not (order_type == "feint" and order.has("slot")):
		return false
	var target: Vector2i = order.get("target", Vector2i(-1, -1))
	var base_row := _tower_zone_base_row(target.y)
	if target.x < 0 or base_row < 0:
		return false
	var slot := str(order.get("slot", core._tower_slot(target)))
	var size := _tower_footprint_size(slot)
	return cell.x >= target.x and cell.x < target.x + size.x \
		and cell.y >= base_row and cell.y < base_row + size.y

func _register_tower_footprint(anchor: Vector2i, slot: String) -> void:
	for cell in _tower_footprint_cells(anchor, slot):
		game.tower_footprint_owner[cell] = anchor

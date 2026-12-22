extends RefCounted
class_name TowerAIPlacement
## tower_ai_placement.gd — pedaço de tower_system.gd (quebra de 2026-09-09):
## ONDE a IA constrói e QUAL torre ela evolui. Mede a pressão de cada metade
## do campo e de cada lane, escolhe a fileira do pé da torre (com o caso
## especial do campo largo da cena2), acha a âncora livre mais barata, conta
## torres e escolhe o slot/arquétipo da vez.
## ver docs/notas/towers__tower_ai_placement.md#cabecalho
var game: Node2D
var core: TowerSystem

func _init(match_node: Node2D, tower_system: TowerSystem) -> void:
	game = match_node
	core = tower_system

## A IA também escolhe livremente entre os 4 arquétipos — em vez de um menu, ela roda…
## ver docs/notas/towers__tower_ai_placement.md#find-ai-tower-anchor
func _find_ai_tower_anchor(slot: String, forced_rows: Array = []) -> Vector2i:
	var size := core._tower_footprint_size(slot)
	var max_x: int = game.COLS - 1 - size.x + 1
	# Linhas coladas nas rotas (2 e 5); pra torre que já nasce com 2 células de altura…
	# ver docs/notas/towers__tower_ai_placement.md#rows
	var rows: Array = forced_rows if not forced_rows.is_empty() else _ai_tower_foot_rows()
	for foot_row in rows:
		for anchor_x in range(game.red_zone_min_x(), max_x + 1):
			var anchor := Vector2i(anchor_x, core._tower_anchor_row(slot, foot_row))
			if core._is_tower_footprint_free(anchor, slot):
				# Deixado pra quem chamou ler logo em seguida (ver game.ai_tower_feeder_row) — é a…
				# ver docs/notas/towers__tower_ai_placement.md#bloco-4
				game.ai_tower_feeder_row = int(foot_row)
				return anchor
	return Vector2i(-1, -1)

## Linha de baixo da zona de construção vermelha, no mapa em uso (ver…
## ver docs/notas/towers__tower_ai_placement.md#ai-south-foot-row
func _ai_south_foot_row() -> int:
	if game.wide_central_lane:
		return int(game.tower_rows[2])
	return 5

## Ordem em que a IA tenta as duas zonas de construção.
## ver docs/notas/towers__tower_ai_placement.md#ai-tower-foot-rows
func _ai_tower_foot_rows() -> Array[int]:
	# Mapa de lanes largas (cena2): as linhas 2 e 5 do caminho clássico abaixo
	# viraram ROTA, não zona de construção — mirar nelas aqui faria a IA tentar
	# plantar torre em cima da lane. As zonas são outras, ver _wide_ai_tower_foot_rows.
	if game.wide_central_lane:
		return _least_towered_rows(_wide_ai_tower_foot_rows())
	if game.footer_lane_active and _row_tower_count("blue", game.FOOTER_FEEDER_ROW) > _row_tower_count("red", game.FOOTER_FEEDER_ROW):
		var footer_first: Array[int] = [game.FOOTER_FEEDER_ROW, 2]
		return _least_towered_rows(footer_first)
	if game.top_lane_active and _row_tower_count("blue", game.TOP_FEEDER_ROW) > _row_tower_count("red", game.TOP_FEEDER_ROW):
		var top_flank_first: Array[int] = [game.TOP_FEEDER_ROW, 5]
		return _least_towered_rows(top_flank_first)
	var centered: Array[int] = [2, 5]
	return _least_towered_rows(centered)

## Mantém primeiro a fileira estrategicamente preferida quando há empate,
## mas alterna para outra lane sempre que ela tiver menos torres.
func _least_towered_rows(preferred_rows: Array[int]) -> Array[int]:
	var rows := preferred_rows.duplicate()
	rows.sort_custom(func(a: int, b: int) -> bool:
		var a_count := _row_tower_count("red", a)
		var b_count := _row_tower_count("red", b)
		if a_count == b_count:
			return preferred_rows.find(a) < preferred_rows.find(b)
		return a_count < b_count
	)
	return rows

## Zonas de construção no mapa de lanes largas, na ordem em que a IA tenta.
## ver docs/notas/towers__tower_ai_placement.md#ai-field-half-pressure
func _ai_field_half_pressure(top: bool) -> int:
	var middle := float(game.FIELD_LANE) + float(game.FIELD_SPAN) * 0.5
	var total := 0
	for troop in game.troops:
		if game.troop_system._group_count(troop) <= 0:
			continue
		var row := float(game._troop_visual_row(troop))
		if (row < middle) == top:
			total += 1
	return total

func _wide_ai_tower_foot_rows() -> Array[int]:
	# As QUATRO fileiras de construção são quatro FAIXAS de marcha desde
	# 2026-09-14 (ver scripts/troops/march_band.gd), então a IA escolhe altura,
	# não só zona. Dentro de cada zona a linha de DENTRO vem primeiro: é ela
	# que joga a leva pro meio do campo, a resposta direta à pressão.
	var north: Array[int] = [int(game.tower_rows[1]), int(game.tower_rows[0])]
	var south: Array[int] = [int(game.tower_rows[2]), int(game.tower_rows[3])]
	var ordered: Array[int] = []
	if _ai_field_half_pressure(false) > _ai_field_half_pressure(true):
		ordered.append_array(south)
		ordered.append_array(north)
		return ordered
	ordered.append_array(north)
	ordered.append_array(south)
	return ordered

## Quantos corpos o JOGADOR tem a mais que a IA nesta lane.
## ver docs/notas/towers__tower_ai_placement.md#ai-lane-pressure
func _ai_lane_pressure(lane: int) -> int:
	var pressure := 0
	for troop in game.troops:
		if int(troop.lane) != lane:
			continue
		var count: int = game.troop_system._group_count(troop)
		pressure += count if str(troop.team) == "blue" else -count
	return pressure

## Quantas torres de `team` MIRAM a linha `row` (ver game.tower_feeder_row) — não…
## ver docs/notas/towers__tower_ai_placement.md#row-tower-count
func _row_tower_count(team: String, row: int) -> int:
	var total := 0
	for cell in game.towers:
		if str(game.towers[cell]) == team and int(game.tower_feeder_row.get(cell, cell.y)) == row:
			total += 1
	return total

## Qual torre "red" a IA evolui agora (ver ritual_system._choose_enemy_order), ou…
## ver docs/notas/towers__tower_ai_placement.md#pick-ai-upgradable-tower
func _pick_ai_upgradable_tower() -> Vector2i:
	var best := Vector2i(-1, -1)
	var best_level := 99
	var best_cost := 0
	for cell in game.towers:
		if game.towers[cell] != "red":
			continue
		var level := core.state._tower_level(cell)
		if level >= 3:
			continue
		var cost := core.state._tower_upgrade_cost(cell)
		if best.x < 0 or level < best_level or (level == best_level and cost < best_cost):
			best = cell
			best_level = level
			best_cost = cost
	return best

## Quantas torres a IA já tem no chão (ver ritual_system.AI_MIN_TOWERS): é o que…
## ver docs/notas/towers__tower_ai_placement.md#ai-tower-count
func _ai_tower_count() -> int:
	var owned := 0
	for cell in game.towers:
		if game.towers[cell] == "red":
			owned += 1
	return owned

func _pick_ai_tower_slot() -> String:
	var slots: Array = game.TOWER_ROW_TROOP_SLOT.values()
	var start := _ai_tower_count() % slots.size()
	for offset in slots.size():
		var candidate := str(slots[(start + offset) % slots.size()])
		# A torre especial está temporariamente fora do repertório da IA. Esta
		# trava fica aqui também para proteger chamadas durante o bootstrap, quando
		# `ritual_ai` ainda pode não estar conectado ao jogo.
		if candidate == "especial":
			continue
		if game.ritual_ai == null or game.ritual_ai._ai_tower_slot_allowed(candidate):
			return candidate
	return "melee_base"

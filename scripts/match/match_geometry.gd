extends RefCounted
class_name MatchGeometry
## match_geometry.gd — a RÉGUA do tabuleiro (quebra de arcane_feint_match.gd,
## 2026-09-09). Converte célula <-> mundo, diz que fileira é lane, acha a lane
## mais perto, monta caminho em L, resolve a célula sob o ponteiro, nomeia
## célula/lane/time e responde se um alvo serve pra ação escolhida.
## ver docs/notas/match__match_geometry.md#cabecalho
var game: Node2D

func _init(match_node: Node2D) -> void:
	game = match_node

func _hero_cell(team: String) -> Vector2i:
	return game.blue_cell if team == "blue" else game.red_cell

## Esta FILEIRA é clicável como lane? Normalmente é só olhar troop_lanes; na
## lane larga (cena2) as duas fileiras centrais valem, mesmo a de baixo não
## tendo id próprio — quem clica nela está mirando a mesma lane larga.
func _is_lane_row(row: int) -> bool:
	# Campo unico: as 4 fileiras do meio (FIELD_LANE ate FIELD_LANE+FIELD_SPAN)
	# sao todas a mesma lane, entao clicar em qualquer uma mira o campo.
	if game.wide_central_lane:
		# Faixa de virada (ver comeback_lane_system.gd): as fileiras novas dela
		# valem igual — as DUAS, não só a de cima que carrega o id da lane.
		if game.comeback_lane_system != null and game.comeback_lane_system.owns_row(row):
			return true
		# Mapa ILHA: o campo é o tabuleiro inteiro, então quem NÃO é lane são as
		# fileiras da ilha — clicar nelas é construir, não mirar a marcha.
		if MapIsland.is_active(game):
			return not game.tower_rows.has(row)
		return row >= game.FIELD_LANE and row <= game.FIELD_LANE + int(game.FIELD_SPAN)
	return row in game.troop_lanes

func _nearest_lane(row: int) -> int:
	## ver arcane_feint_match_notes.md → nota-160-campo-unico-o-campo-field-lane-r
	if game.wide_central_lane:
		if game.comeback_lane_system != null and game.comeback_lane_system.owns_row(row):
			return game.comeback_lane_system.lane_row
		return game.FIELD_LANE
	# int() explícito: troop_lanes virou Array (não mais const Array[int]), então
	# o elemento chega como Variant e o `:=` não consegue inferir o tipo.
	var nearest: int = int(game.troop_lanes[0])
	var distance := 99
	for lane in game.troop_lanes:
		var lane_row := int(lane)
		if abs(row - lane_row) < distance:
			nearest = lane_row
			distance = abs(row - lane_row)
	return nearest

func _manhattan_path(from: Vector2i, to: Vector2i) -> Array[Vector2i]:
	var path: Array[Vector2i] = []
	var current := from
	while current.x != to.x:
		current.x += 1 if to.x > current.x else -1
		path.append(current)
	while current.y != to.y:
		current.y += 1 if to.y > current.y else -1
		path.append(current)
	return path

func _world_to_cell(point: Vector2) -> Vector2i:
	return Vector2i(roundi((point.x - game.ORIGIN.x) / game.CELL), roundi((point.y - game.ORIGIN.y) / game.CELL))

## A CÉLULA QUE A MIRA APONTA AGORA — a única pergunta que o desenho faz (o fantasma…
## ver docs/notas/match__match_geometry.md#pointer-cell
func _pointer_cell() -> Vector2i:
	if game.touch_place_aim != null and game.touch_place_aim.aiming():
		return game.touch_place_aim.aim_cell
	return _world_to_cell(game.get_global_mouse_position())

func _cell_to_pos(cell: Vector2i) -> Vector2:
	return game.ORIGIN + Vector2(cell) * game.CELL

func _valid_cell(cell: Vector2i) -> bool:
	return cell.x >= 0 and cell.x < game.COLS and cell.y >= game.min_active_row and cell.y < game.inactive_row

## ver arcane_feint_match_notes.md → _resolve_cell
func _resolve_cell(cell: Vector2i) -> Vector2i:
	# A FORJA não tem mais caso especial aqui (2026-09-22): ela reserva o
	# footprint dela como qualquer torre, em MapLayout.
	# ver docs/notas/match__match_geometry.md#forge-halo
	if game.tower_footprint_owner.has(cell):
		return game.tower_footprint_owner[cell]
	## ver arcane_feint_match_notes.md → nota-163-o-blefe-de-constru-o-conta-igual
	for project in [game.blue_project, game.blue_paused_project, game.red_project, game.red_paused_project]:
		if project.is_empty():
			continue
		if project.type != "tower" and not (project.type == "feint" and project.has("slot")):
			continue
		var anchor: Vector2i = project.target
		if cell in game.ritual_system._footprint_cells_for_target(anchor, str(project.get("slot", ""))):
			return anchor
	return cell

func _team_name(team: String) -> String:
	return "Azul" if team == "blue" else "Vermelho"

## O time que o jogador LOCAL comanda.
## ver docs/notas/match__match_geometry.md#local-build-team
func _local_build_team() -> String:
	return "red" if (game.net_match != null and game.net_match.is_client()) else "blue"

func _lane_name(lane: int) -> String:
	## ver arcane_feint_match_notes.md → nota-166-lanes-largas-usam-outros-ids-2-e
	if game.wide_central_lane:
		if game.comeback_lane_system != null and game.comeback_lane_system.is_lane(lane):
			return "de virada (%s)" % ("norte" if game.comeback_lane_system.open_north else "sul")
		return "central"
	return str(game.LANE_NAMES.get(lane, "inferior"))

## ver arcane_feint_match_notes.md → _troop_visual_row
func _troop_visual_row(troop: Dictionary) -> float:
	# Esta função é uma consulta pura e é chamada dentro de cada cálculo de
	# distância de combate. Não aplique o lock aqui: targeting chama isso em
	# laços aninhados e uma correção mutável nesse ponto multiplicava o custo por
	# tropa. O lock já é aplicado no ciclo de movimento e nos limites de entrada.
	# CLIENTE ONLINE: fileira livre já suavizada no relógio do host (NetTroopBuffer).
	# Só existe no cliente e só enquanto a tropa desce/volta; o host nunca escreve.
	if troop.has("_net_row"):
		return float(troop["_net_row"])
	# O esqueleto do Caixão também cruza a lane larga numa fileira absoluta;
	# lane + wide_offset somaria uma faixa aleatória à rota dele.
	if str(troop.get("outro", "")) == "charging" and troop.has("charge_row"):
		return float(troop["charge_row"])
	# CORREDOR da faixa de virada (2026-09-13, ver TroopRunnerRoute): metade da
	# rota dele acontece FORA de qualquer lane, então a altura vem pronta em
	# fileiras absolutas em vez de sair de lane + wide_offset.
	if troop.has(TroopRunnerRoute.ROW):
		return float(troop[TroopRunnerRoute.ROW])
	var lane := float(troop.get("lane", 0))
	## ver arcane_feint_match_notes.md → intro
	var intro := str(troop.get("intro", ""))
	if intro == "reviving" or intro == "walking_in":
		return lane
	# Mesmo raciocínio pro "outro" da Entrada da Caverna do orc…
	# ver docs/notas/match__match_geometry.md#bloco-4
	if str(troop.get("outro", "")) == "entering_cave":
		return lane
	## ver arcane_feint_match_notes.md → span
	var span: float = _lane_row_span(int(lane))
	if span > 0.0:
		return lane + clampf(float(troop.get("wide_offset", 0.0)), 0.0, 1.0) * span
	return lane

## ver arcane_feint_match_notes.md → _lane_row_span
func _lane_row_span(lane: int) -> float:
	if not game.wide_central_lane:
		return 0.0
	if game.comeback_lane_system != null and game.comeback_lane_system.is_lane(lane):
		return ComebackLaneSystem.LANE_SPAN
	return game.FIELD_SPAN if lane == game.FIELD_LANE else 0.0

## ver arcane_feint_match_notes.md → _starting_tower_cell
func _starting_tower_cell(column: int) -> Vector2i:
	return game.map_layout._starting_tower_cell(column)

func _cell_name(cell: Vector2i) -> String:
	return "%d:%d" % [cell.x + 1, cell.y + 1]

func _is_valid_target_for_selected_action(cell: Vector2i) -> bool:
	return game.order_planning._is_valid_target_for_selected_action(cell)

## Todas as células-alvo válidas da ação armada agora (ver targeting_layer.gd /
## MatchRenderer._draw_targeting_overlay). Repasse pro OrderPlanning.
func _valid_action_target_cells() -> Array[Vector2i]:
	return game.order_planning._valid_action_target_cells()

func _facing_from_vector(movement: Vector2) -> String:
	if absf(movement.x) > absf(movement.y):
		return "side"
	return "down" if movement.y > 0.0 else "up"

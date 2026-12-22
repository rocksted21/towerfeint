extends RefCounted
class_name MapLayout
## map_layout.gd — bloco de LAYOUT DO TABULEIRO + SKINS DE TERRENO tirado do
## arcane_feint_match.gd (2026-08-31, refactor de lógica — bloco 4/4 do plano
## em REFACTOR_NOTES.md).
## ver docs/notas/match__map_layout.md#cabecalho
var game: Node2D
const FORGE = preload("res://tuning/forge_tuning.tres")

## Terreno da partida: MUDOU em 2026-09-08.
## ver docs/notas/match__map_layout.md#init


func _init(match_node: Node2D) -> void:
	game = match_node


func _apply_map_layout() -> void:
	# Mapa ILHA (ver map_island.gd): zona única no meio, marcha nas bordas. Ele
	# carimba a própria distância entre trilhos, então todo outro mapa precisa
	# limpar o carimbo antes.
	MarchBand.set_map_gap_override(-1.0)
	if MapIsland.is_active(game):
		MapIsland.apply(game)
		MarchBand.set_map_gap_override(MapIsland.march_gap())
		_move_starting_towers_to_zone()
		return
	game.footer_lane_active = MatchConfig.map_lanes >= 2
	game.top_lane_active = MatchConfig.map_lanes >= 3
	# Lanes largas (cena2): continuam DUAS lanes, cada uma com 2 fileiras, e as zonas de…
	# ver docs/notas/match__map_layout.md#bloco-3
	if game.wide_central_lane:
		game.footer_lane_active = false
		game.top_lane_active = false
		# Campo unico: uma "lane" so pro jogo inteiro (ver FIELD_LANE). O que era
		# a escolha entre duas rotas virou a escolha de ALTURA dentro do campo.
		game.troop_lanes = [game.FIELD_LANE]
		game.tower_rows = game.WIDE_TOWER_ROWS.duplicate()
		# O tabuleiro inteiro entra em jogo: [0, 8).
		game.min_active_row = 0
		game.inactive_row = game.ROWS
		_move_starting_towers_to_zone()
		return
	game.troop_lanes = game.CENTRAL_LANES.duplicate()
	game.tower_rows = game.TOWER_ROWS.duplicate()
	game.min_active_row = game.TOP_FEEDER_ROW
	game.inactive_row = game.FOOTER_FEEDER_ROW + 1
	if game.footer_lane_active:
		game.troop_lanes.append(game.FOOTER_LANE)
		# A fileira do rodapé deixa de ser espaço morto: passa a ser clicável
		# (ver _valid_cell) e desenhada (ver MatchRenderer.draw_everything e
		# tower_system._tower_range_cells, que varrem até inactive_row).
		game.inactive_row = game.FOOTER_LANE + 1
	if game.top_lane_active:
		game.troop_lanes.append(game.TOP_LANE)
		game.min_active_row = game.TOP_LANE


## As torres de abertura (e a neutra do meio) nascem escritas na fileira 2 — a linha…
## ver docs/notas/match__map_layout.md#move-starting-towers-to-zone
func _move_starting_towers_to_zone() -> void:
	game.starting_tower_row = int(game.tower_rows[1])
	game.neutral_tower_cell = Vector2i(game.NEUTRAL_TOWER_CELL.x, game.starting_tower_row)
	game.towers = _rekey_starting_row(game.towers)
	game.tower_levels = _rekey_starting_row(game.tower_levels)
	game.tower_archetypes = _rekey_starting_row(game.tower_archetypes)
	game.tower_variants = _rekey_starting_row(game.tower_variants)
	# FORJA DESLIGADA (2026-09-29): a célula continua sendo o "meio", mas sem torre.
	if not FORGE.enabled:
		for table in [game.towers, game.tower_levels, game.tower_archetypes, game.tower_variants]:
			table.erase(game.neutral_tower_cell)
	# A posição física da torre central é a fileira inferior da zona de
	# construção, mas isso não é a faixa que ela alimenta. O registro explícito
	# carimba a ZONA NORTE (ver MarchBand.band_for_row), então a leva da Forja
	# marcha na metade de cima do campo.
	if game.towers.has(game.neutral_tower_cell):
		game.tower_feeder_row[game.neutral_tower_cell] = int(game.tower_rows[0])
		# FOOTPRINT DA FORJA (2026-09-22): ela é a única torre que nasce pronta,
		# então nunca passou por _register_tower_footprint e o clique na arte
		# alta dela dependia de um caso especial em _resolve_cell. Agora ela
		# reserva as duas fileiras da zona, igual a qualquer torre.
		# ver docs/notas/match__map_layout.md#footprint-da-forja
		for row in [int(game.tower_rows[0]), int(game.tower_rows[1])]:
			game.tower_footprint_owner[Vector2i(game.neutral_tower_cell.x, row)] = game.neutral_tower_cell


## Copia um dicionário indexado por célula trocando só a fileira das células
## que estão na fileira de abertura original (2). Coluna e valor não mudam.
func _rekey_starting_row(source: Dictionary) -> Dictionary:
	var moved := {}
	for cell in source:
		var key: Vector2i = Vector2i(cell.x, game.starting_tower_row) if cell.y == 2 else cell
		moved[key] = source[cell]
	return moved


## Célula de uma torre de abertura já na fileira certa do layout atual. Todo
## lugar que tinha Vector2i(x, 2) solto (IA, torre neutra, torre extra do PC)
## passa por aqui — a fileira 2 virou LANE no mapa de lanes largas.
func _starting_tower_cell(column: int) -> Vector2i:
	return Vector2i(column, game.starting_tower_row)


func _apply_hero_terrain_skins() -> void:
	game.terrain_arena = TerrainArena.new(game)
	game.terrain_arena.build()

extends RefCounted
class_name MapIsland
## map_island.gd — o mapa ILHA (2026-09-21, pedido do usuário: "fazer a parte
## de construção de torres no meio do mapa, e a marcha no sul e outra no
## norte, dividindo os tiros"). As DUAS zonas de construção saem das bordas e
## se juntam numa ILHA de 4 fileiras no meio; as duas faixas de marcha vão pras
## bordas. Mesmas 8 fileiras, mesmas vagas de torre, mesmos dois trilhos por
## faixa — só viraram do avesso.
## ver docs/notas/match__map_island.md#cabecalho
const TUNING: IslandMapTuning = preload("res://tuning/island_map_tuning.tres")
## A altura das DUAS faixas é a mesma do resto do jogo — só os sub-trilhos
## mudam (ver #sub-lane-offset). Este arquivo lê o .tres direto, e não
## `MarchBand.TUNING`: MarchBand já chama MapIsland, e a volta fecharia um
## ciclo de class_name.
const MARCH: MarchBandTuning = preload("res://tuning/march_band_tuning.tres")


static func is_active(game: Node2D) -> bool:
	return bool(game.island_map)


## O campo passa a ser o tabuleiro INTEIRO (band 0 = fileira 0, band 1 = a
## última): o que sumiu foi a zona nas bordas, não a altura de marcha.
## ver docs/notas/match__map_island.md#apply
static func apply(game: Node2D) -> void:
	game.wide_central_lane = true
	game.footer_lane_active = false
	game.top_lane_active = false
	game.FIELD_LANE = 0
	game.FIELD_SPAN = float(game.ROWS - 1)
	game.troop_lanes = [game.FIELD_LANE]
	game.tower_rows = TUNING.tower_rows.duplicate()
	game.min_active_row = 0
	game.inactive_row = game.ROWS


## A distância entre dois trilhos vizinhos deste mapa — o teto da coleira de
## TroopBandLock. Quem carimba em MarchBand é o MapLayout (ver o ciclo acima).
static func march_gap() -> float:
	return TUNING.sub_lane_offset * 2.0


static func row_to_band(game: Node2D, row: float) -> float:
	return clampf((row - float(game.FIELD_LANE)) / maxf(float(game.FIELD_SPAN), 0.001), 0.0, 1.0)


## Qual trilho a torre desta fileira alimenta. A METADE da ilha escolhe o lado
## (as duas de cima mandam pro norte, as de baixo pro sul) e a BORDA escolhe o
## trilho: a fileira colada na marcha alimenta o trilho colado na ilha.
## ver docs/notas/match__map_island.md#band-for-row
static func band_for_row(game: Node2D, feeder_row: int) -> float:
	var north: float = MARCH.north
	var south: float = MARCH.south
	var off: float = TUNING.sub_lane_offset
	match game.tower_rows.find(feeder_row):
		0: return clampf(north + off, 0.0, 1.0)
		1: return clampf(north - off, 0.0, 1.0)
		2: return clampf(south + off, 0.0, 1.0)
		3: return clampf(south - off, 0.0, 1.0)
	# Fileira que não é da ilha (a wave, a âncora): a própria altura decide.
	var height: float = row_to_band(game, float(feeder_row))
	return north if absf(height - north) <= absf(height - south) else south


## Os dois trilhos da faixa que esta fileira alimenta — a alternância dos
## reforços, na mesma ordem de fora pra dentro do resto do jogo.
static func tower_spawn_bands(game: Node2D, feeder_row: int) -> Array:
	var index: int = game.tower_rows.find(feeder_row)
	if index < 0:
		return [band_for_row(game, feeder_row)]
	var base: float = MARCH.north if index < 2 else MARCH.south
	var off: float = TUNING.sub_lane_offset
	return [clampf(base - off, 0.0, 1.0), clampf(base + off, 0.0, 1.0)]

extends RefCounted
class_name MarchBand
## march_band.gd — QUAL FAIXA do campo a torre alimenta. O campo único tem 4
## fileiras (FIELD_LANE..FIELD_LANE+FIELD_SPAN) partidas em DUAS faixas de
## marcha (2026-09-14, pedido do usuário: "com 4 lanes ficou confuso, tenho
## que ficar achando onde o oponente criou"): a ZONA onde a torre foi plantada
## escolhe a metade do campo em que a leva dela marcha — construiu em cima,
## briga em cima. Dentro da lane larga, cada torre alterna seus reforços entre
## os dois grids dessa metade.
## Números em res://tuning/march_band_tuning.tres.
## ver docs/notas/troops__march_band.md#cabecalho
## Faixa que ninguém escolheu (o fallback da âncora + a wave sorteada):
## ver docs/notas/troops__march_band.md#grid-errada
const TUNING: MarchBandTuning = preload("res://tuning/march_band_tuning.tres")

## A faixa (0..1 dentro do campo) de quem MIRA `feeder_row`. Qualquer fileira
## da zona NORTE alimenta a faixa de cima e qualquer uma da SUL a de baixo —
## a leitura que o jogador faz do próprio clique. Fora das zonas devolve o
## meio: é o caso da faixa de virada, que tem rota própria e não passa aqui.
static func band_for_row(game: Node2D, feeder_row: int) -> float:
	if MapIsland.is_active(game):
		return MapIsland.band_for_row(game, feeder_row)
	var top_row := int(game.FIELD_LANE)
	var bottom_row := int(game.FIELD_LANE + game.FIELD_SPAN)
	if TUNING.band_count >= 4:
		# MODO 4 FAIXAS (a chave de medição, ver #band-count): a fileira MIRADA
		# dentro da zona volta a escolher, como era antes de 2026-09-14 à tarde.
		if feeder_row < top_row:
			return TUNING.inner_north if feeder_row == top_row - 1 else TUNING.outer_north
		if feeder_row > bottom_row:
			return TUNING.inner_south if feeder_row == bottom_row + 1 else TUNING.outer_south
		return 0.5
	# SUB-TRILHO (ver #sub-trilho): a ZONA escolhe a metade. A FILEIRA escolhe o
	# grid do primeiro spawn; os reforços seguintes alternam entre os dois grids
	# da metade (ver tower_spawn_bands). Continuam na mesma lane.
	if feeder_row < top_row:
		return clamp_to_selected_lane(TUNING.north + _sub_lane(game, feeder_row))
	if feeder_row > bottom_row:
		return clamp_to_selected_lane(TUNING.south + _sub_lane(game, feeder_row))
	return 0.5


## Mantém as rotas norte e sul afastadas do vão central; elite/corredores
## continuam livres pela própria exceção da trava de faixa.
static func clamp_to_selected_lane(band: float) -> float:
	if TUNING.band_count >= 4:
		return clampf(band, 0.0, 1.0)
	var half_gap: float = clampf(TUNING.midfield_gap_fraction, 0.0, 0.5) * 0.5
	if band < 0.5:
		return clampf(minf(band, 0.5 - half_gap), 0.0, 1.0)
	if band > 0.5:
		return clampf(maxf(band, 0.5 + half_gap), 0.0, 1.0)
	return 0.5


## O desencosto desta fileira dentro da zona: a de FORA (longe do campo) puxa
## pra borda, a de DENTRO puxa pro meio do campo. Zero fora das zonas.
static func _sub_lane(game: Node2D, feeder_row: int) -> float:
	if TUNING.sub_lane_offset <= 0.0 or TUNING.band_count >= 4:
		return 0.0
	var rows: Array = game.tower_rows
	if rows.size() < 4:
		return 0.0
	if feeder_row == int(rows[0]):
		return -TUNING.sub_lane_offset
	if feeder_row == int(rows[1]):
		return TUNING.sub_lane_offset
	if feeder_row == int(rows[2]):
		return -TUNING.sub_lane_offset
	if feeder_row == int(rows[3]):
		return TUNING.sub_lane_offset
	return 0.0

## A faixa inicial desta torre já construída. TowerReinforcements alterna os
## reforços seguintes entre os dois grids da lane larga.
static func for_tower(game: Node2D, cell: Vector2i) -> float:
	return band_for_row(game, feeder_row_of(game, cell))


## Os dois grids físicos dentro da lane alimentada pela zona da torre.
## ver docs/notas/troops__march_band.md#tower-spawn-alternation
static func tower_spawn_bands(game: Node2D, feeder_row: int) -> Array:
	if MapIsland.is_active(game):
		return MapIsland.tower_spawn_bands(game, feeder_row)
	var current_band := band_for_row(game, feeder_row)
	if not game.wide_central_lane:
		return [current_band]
	var top_row := int(game.FIELD_LANE)
	var bottom_row := int(game.FIELD_LANE + game.FIELD_SPAN)
	if feeder_row < top_row:
		if TUNING.band_count >= 4:
			return [TUNING.outer_north, TUNING.inner_north]
		var north_offset := TUNING.sub_lane_offset
		if north_offset <= 0.0:
			north_offset = absf(TUNING.inner_north - TUNING.outer_north) * 0.5
		return [clamp_to_selected_lane(TUNING.north - north_offset), clamp_to_selected_lane(TUNING.north + north_offset)]
	if feeder_row > bottom_row:
		if TUNING.band_count >= 4:
			return [TUNING.inner_south, TUNING.outer_south]
		var south_offset := TUNING.sub_lane_offset
		if south_offset <= 0.0:
			south_offset = absf(TUNING.outer_south - TUNING.inner_south) * 0.5
		return [clamp_to_selected_lane(TUNING.south - south_offset), clamp_to_selected_lane(TUNING.south + south_offset)]
	return [current_band]


## A FILEIRA que esta torre alimenta — com uma resposta segura pra torre que
## não tem registro em game.tower_feeder_row.
##
## No campo com duas faixas, a fileira diz a ZONA e o grid do primeiro spawn;
## os seguintes alternam dentro da metade. Sem registro, devolve a fileira de
## FORA da zona porque é o padrão canônico (MapLayout carimba o mesmo pra Forja)
## e `cell.y` pode mentir: a âncora de torres altas fica na fileira de dentro.
static func feeder_row_of(game: Node2D, cell: Vector2i) -> int:
	var known: Variant = game.tower_feeder_row.get(cell, null)
	if known != null:
		return int(known)
	return outer_row_of_zone(game, int(cell.y))


## A fileira de TRÁS da zona de construção que contém `row` — o registro
## canônico da zona. Fileira que não é de torre volta igual.
static func outer_row_of_zone(game: Node2D, row: int) -> int:
	var rows: Array = game.tower_rows
	if rows.size() < 4:
		return row
	if row == int(rows[0]) or row == int(rows[1]):
		return int(rows[0])
	if row == int(rows[2]) or row == int(rows[3]):
		return int(rows[3])
	return row


## As DUAS faixas, na ordem norte -> sul. Dono único da lista (TroopBandLock
## lê daqui): quem mede distância entre grids e quem escolhe uma delas têm que
## estar olhando pro mesmo lugar.
##
## CACHE, e não um literal novo (2026-09-14, queda de FPS): esta função está no
## caminho mais quente do jogo — `TroopBandLock.same_grid` chama `grid_index`
## pras DUAS tropas de cada par, e os laços de combate são O(n²). Devolver
## `[a, b]` aqui alocava um Array por tropa por par por quadro; com 40 tropas
## isso é dezenas de milhares de alocações por quadro, e o coletor do GDScript
## paga por todas. A lista só muda se alguém editar o .tres no Inspector, então
## ela é remontada apenas quando um dos dois valores muda.
## ver docs/notas/troops__march_band.md#cache-das-faixas
static var _bands_cache: Array = []
static var _bands_cache_mid := 0.5
static var _bands_cache_pairs := false
## As entradas do cache, comparadas UMA A UMA. Nada de montar uma String de
## chave aqui: `all_bands`/`midpoint`/`is_pair` rodam dentro dos laços O(n²) do
## combate, e a String seria a mesma alocação por chamada que este cache existe
## pra matar.
static var _key_count := -1
static var _key_a := INF
static var _key_b := INF
static var _key_c := INF
static var _key_d := INF

static func _refresh_band_cache() -> void:
	var count: int = TUNING.band_count
	var a: float = TUNING.north if count < 4 else TUNING.outer_north
	var b: float = TUNING.south if count < 4 else TUNING.inner_north
	var c: float = 0.0 if count < 4 else TUNING.inner_south
	var d: float = 0.0 if count < 4 else TUNING.outer_south
	if count == _key_count and a == _key_a and b == _key_b and c == _key_c and d == _key_d:
		return
	_key_count = count
	_key_a = a
	_key_b = b
	_key_c = c
	_key_d = d
	if count >= 4:
		_bands_cache = [TUNING.outer_north, TUNING.inner_north, TUNING.inner_south, TUNING.outer_south]
		_bands_cache_pairs = false
	else:
		_bands_cache = [TUNING.north, TUNING.south]
		_bands_cache_pairs = true
	_bands_cache_mid = (float(_bands_cache[0]) + float(_bands_cache[_bands_cache.size() - 1])) * 0.5


static func all_bands() -> Array:
	_refresh_band_cache()
	return _bands_cache


## A menor distância entre duas ALTURAS DE MARCHA vizinhas — as faixas em si no
## modo 4, e os SUB-TRILHOS (ver #sub-trilho) no modo 2. É o que a coleira de
## TroopBandLock usa como teto: nenhuma tropa pode passear o bastante pra
## invadir o trilho do vizinho, senão o desencosto que evita o empilhamento não
## serve pra nada. O resultado fica em cache fora do laço O(n²) de `grid_index`.
static var _min_march_gap_cache := INF
static var _gap_key_count := -1
static var _gap_key_north := INF
static var _gap_key_south := INF
static var _gap_key_sub_lane_offset := INF
static var _gap_key_midfield := INF
static var _gap_key_outer_north := INF
static var _gap_key_inner_north := INF
static var _gap_key_inner_south := INF
static var _gap_key_outer_south := INF

## Mapa que não usa os sub-trilhos do .tres (ver map_island.gd) carimba aqui a
## própria distância entre trilhos vizinhos. -1 = mapa normal.
static var _map_gap_override := -1.0


static func set_map_gap_override(gap: float) -> void:
	_map_gap_override = gap


static func min_march_gap() -> float:
	if _map_gap_override > 0.0:
		return _map_gap_override
	var count: int = TUNING.band_count
	var north: float = TUNING.north
	var south: float = TUNING.south
	var sub_lane_offset: float = TUNING.sub_lane_offset
	var midfield: float = TUNING.midfield_gap_fraction
	var outer_north: float = TUNING.outer_north
	var inner_north: float = TUNING.inner_north
	var inner_south: float = TUNING.inner_south
	var outer_south: float = TUNING.outer_south
	if count == _gap_key_count and north == _gap_key_north and south == _gap_key_south \
			and sub_lane_offset == _gap_key_sub_lane_offset and midfield == _gap_key_midfield \
			and outer_north == _gap_key_outer_north and inner_north == _gap_key_inner_north \
			and inner_south == _gap_key_inner_south and outer_south == _gap_key_outer_south:
		return _min_march_gap_cache
	_gap_key_count = count
	_gap_key_north = north
	_gap_key_south = south
	_gap_key_sub_lane_offset = sub_lane_offset
	_gap_key_midfield = midfield
	_gap_key_outer_north = outer_north
	_gap_key_inner_north = inner_north
	_gap_key_inner_south = inner_south
	_gap_key_outer_south = outer_south
	if count >= 4:
		var north_gap := absf(inner_north - outer_north)
		var midfield_gap := absf(inner_south - inner_north)
		var south_gap := absf(outer_south - inner_south)
		_min_march_gap_cache = maxf(minf(north_gap, minf(midfield_gap, south_gap)), 0.01)
		return _min_march_gap_cache
	var north_offset := sub_lane_offset
	var south_offset := sub_lane_offset
	if sub_lane_offset <= 0.0:
		# Alternância sem offset usa as alturas calibradas outer/inner.
		north_offset = absf(inner_north - outer_north) * 0.5
		south_offset = absf(outer_south - inner_south) * 0.5
	var north_outer_band := clamp_to_selected_lane(north - north_offset)
	var north_inner_band := clamp_to_selected_lane(north + north_offset)
	var south_inner_band := clamp_to_selected_lane(south - south_offset)
	var south_outer_band := clamp_to_selected_lane(south + south_offset)
	_min_march_gap_cache = maxf(minf(absf(north_inner_band - north_outer_band), minf(absf(south_inner_band - north_inner_band), absf(south_outer_band - south_inner_band))), 0.01)
	return _min_march_gap_cache


## Duas faixas? Só aí `midpoint()` responde sozinho por `grid_index`; com
## quatro é preciso achar a mais próxima de verdade.
static func is_pair() -> bool:
	_refresh_band_cache()
	return _bands_cache_pairs


## O meio entre as duas faixas — quem está acima pertence à de cima. Atalho de
## `nearest_band` sem laço nem Array, pro caminho quente de
## `TroopBandLock.grid_index`. Só vale com `is_pair()`.
static func midpoint() -> float:
	_refresh_band_cache()
	return _bands_cache_mid


## O índice da faixa de uma altura — o que `TroopBandLock.grid_index` chama, e
## por isso a função mais executada deste arquivo. UMA revalidação de cache por
## chamada (era uma por `is_pair()` + outra por `midpoint()`), e com duas faixas
## nem laço nem Array: é só de que lado do meio a altura está.
static func band_index_for(height: float) -> int:
	_refresh_band_cache()
	if _bands_cache_pairs:
		return 0 if height < _bands_cache_mid else 1
	var best_index := 0
	var best_distance := INF
	for index in _bands_cache.size():
		var distance := absf(height - float(_bands_cache[index]))
		if distance < best_distance:
			best_distance = distance
			best_index = index
	return best_index


## A faixa mais perto de uma altura qualquer. O trilho não tem meio-termo: toda
## tropa nasce EM uma das duas faixas, nunca entre elas (ver TroopBandLock).
static func nearest_band(height: float) -> float:
	var bands: Array = all_bands()
	var best: float = float(bands[0])
	var best_distance := INF
	for band in bands:
		var distance: float = absf(height - float(band))
		if distance < best_distance:
			best_distance = distance
			best = float(band)
	return best


## A faixa de uma fileira QUALQUER do tabuleiro — a mesma regra da torre,
## estendida pra quem mira o campo em vez da zona: dentro das zonas é a faixa
## que aquela fileira alimenta; dentro do campo é a faixa na altura da fileira
## clicada. É por aqui que a WAVE passou a escolher grid (2026-09-14): antes
## ela sorteava uma altura solta e caía fora de qualquer grid.
static func band_for_any_row(game: Node2D, row: int) -> float:
	var top_row := int(game.FIELD_LANE)
	var bottom_row := int(game.FIELD_LANE + game.FIELD_SPAN)
	if row < top_row or row > bottom_row:
		return band_for_row(game, row)
	var span: float = maxf(float(game.FIELD_SPAN), 1.0)
	return nearest_band(float(row - top_row) / span)

## A faixa que a célula `cell` vai alimentar SE uma torre for plantada nela —
## a prévia, antes de existir game.tower_feeder_row (ver march_band_troop_hint.gd).
static func band_for_cell(game: Node2D, cell: Vector2i) -> float:
	return band_for_row(game, int(cell.y))

## A altura da faixa em FILEIRA do tabuleiro, pronta pra virar posição.
static func row_for_band(game: Node2D, band: float) -> float:
	return float(game.FIELD_LANE) + clampf(band, 0.0, 1.0) * float(game.FIELD_SPAN)


## TODAS as fileiras do campo que esta faixa cobre — a metade de cima (2 e 3)
## ou a de baixo (4 e 5). É o que o halo acende: com 2 faixas gordas, marcar
## uma fileira só mostraria um terço do terreno que a leva vai ocupar.
## ver docs/notas/troops__march_band.md#halo-da-metade
static func rows_for_band(game: Node2D, band: float) -> Array[int]:
	var top_row := int(game.FIELD_LANE)
	var bottom_row := int(game.FIELD_LANE + game.FIELD_SPAN)
	# `band` pode ser um SUB-TRILHO (ver #sub-trilho), não o centro da faixa —
	# o halo marca a FAIXA, então a pergunta é a qual delas essa altura pertence.
	var index := band_index_for(clampf(band, 0.0, 1.0))
	var rows: Array[int] = []
	for row in range(top_row, bottom_row + 1):
		if band_index_for(band_for_any_row(game, row)) == index:
			rows.append(row)
	if not is_pair():
		# Com QUATRO faixas cada uma é uma fileira só — o halo volta a ser uma
		# linha, como era antes (ver #band-count).
		rows.clear()
	if rows.is_empty():
		rows.append(int(round(row_for_band(game, band))))
	return rows

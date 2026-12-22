extends Resource
class_name IslandMapTuning
## island_map_tuning.gd — os números do mapa ILHA (ver map_island.gd),
## editáveis no Inspector. Instância padrão em res://tuning/island_map_tuning.tres.
## ver docs/notas/match__map_island.md#tuning

## As fileiras de construção, do norte pro sul: a ilha inteira. São as MESMAS
## quatro que hoje moram nas bordas — só mudaram de lugar.
@export var tower_rows: Array[int] = [2, 3, 4, 5]

## Metade da distância entre os DOIS trilhos de uma faixa, em altura de campo
## (0..1 cobre o tabuleiro inteiro neste mapa). Com 0.04 e 8 fileiras os
## trilhos do norte caem nas fileiras 0.14 e 0.84, e os do sul em 6.02 e 6.58.
## ver docs/notas/match__map_island.md#sub-lane-offset
@export_range(0.0, 0.2, 0.005) var sub_lane_offset: float = 0.04

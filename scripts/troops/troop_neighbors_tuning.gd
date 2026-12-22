extends Resource
class_name TroopNeighborsTuning
## troop_neighbors_tuning.gd — os números do ÍNDICE DE VIZINHOS (ver
## troop_neighbors.gd), editáveis no Inspector.
## Instância padrão em res://tuning/troop_neighbors_tuning.tres.
## ver docs/notas/troops__troop_neighbors.md#cabecalho

@export_group("Índice de vizinhos")
## Desligado, todo chamador volta a varrer `game.troops` inteiro (regra antiga).
@export var enabled: bool = true
## Folga (células) somada à janela de busca. O índice é montado no começo do
## quadro e as tropas andam DEPOIS: a folga cobre esse deslocamento, então a
## janela nunca perde um vizinho que a varredura antiga teria visto.
## Tropa anda no máximo `troop_speed` (1,0) × 3 (velocidade 3x) × delta.
@export_range(0.25, 4.0, 0.25, "suffix:cel") var pad_cols: float = 1.0

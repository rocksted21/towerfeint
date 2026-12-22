extends Resource
class_name TroopCoreApproachTuning
## troop_core_approach_tuning.gd — os números da CHEGADA NO NÚCLEO (ver
## troop_core_approach.gd), editáveis no Inspector.
## Instância padrão em res://tuning/troop_core_approach_tuning.tres.

## Desliga e a tropa volta a pontuar na coluna da borda do hitbox, sem
## caminhar até ele.
@export var enabled: bool = true

## A quantas células (no eixo da marcha) da borda do hitbox a tropa larga o
## trilho da faixa e passa a caminhar direto pro núcleo.
@export_range(0.5, 6.0, 0.1, "suffix:células") var approach_cells: float = 0.8

## Velocidade vertical da caminhada até o núcleo, em fileiras por segundo.
@export_range(0.2, 6.0, 0.1, "suffix:fileiras/s") var rows_per_sec: float = 1.6

## Folga do toque: quanto o retângulo do HitBox cresce (em pixels) pra contar
## o corpo da tropa encostando, e não só o ponto central dela.
@export_range(0.0, 32.0, 1.0, "suffix:px") var touch_margin_pixels: float = 8.0

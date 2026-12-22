extends Resource
class_name RitualColumnTuning
## ritual_column_tuning.gd — os números da COLUNA DO RITUAL (ver
## scripts/rituals/ritual_column.gd). Instância em
## res://tuning/ritual_column_tuning.tres.
## ver docs/notas/rituals__ritual_column_tuning.md#cabecalho

## ──────────────── QUEM NÃO PODE FICAR NA FRENTE DE QUEM ──────────────── Custo de…
## ver docs/notas/rituals__ritual_column_tuning.md#side-cell-cost
@export var side_cell_cost: float = 100.0
## Custo de parar do MESMO LADO em que o bloco palavra+barra mora, quando esse lado é…
## ver docs/notas/rituals__ritual_column_tuning.md#block-side-cost
@export var block_side_cost: float = 260.0

## ──────────────── LANE PROIBIDA (2026-09-17) ──────────────── O herói NUNCA para na…
## ver docs/notas/rituals__ritual_column_tuning.md#lane-cell-cost
@export var lane_cell_cost: float = 1000.0
## Custo de parar EM CIMA de uma torre vizinha (célula do corpo ou âncora) — a…
## ver docs/notas/rituals__ritual_column_tuning.md#tower-cell-cost
@export var tower_cell_cost: float = 500.0

## ──────────── O DUELO DO INTERROMPER (2026-09-07) ──────────── "Faz animação um do…
## ver docs/notas/rituals__ritual_column_tuning.md#duel-max-steps
@export var duel_max_steps: int = 3
## Custo de cada passo a mais de distância do inimigo — o mais colado ganha.
@export var duel_step_cost: float = 10.0
## Custo de contornar e aparecer do lado ERRADO do mapa (o lado do adversário).
## ver docs/notas/rituals__ritual_column_tuning.md#duel-wrong-side-cost
@export var duel_wrong_side_cost: float = 60.0

## ──────────────── FICAR DENTRO DO MAPA (2026-09-07) ──────────────── Pedido do…
## ver docs/notas/rituals__ritual_column_tuning.md#off-frame-cost-per-pixel
@export var off_frame_cost_per_pixel: float = 6.0
## Folga contada pra dentro da borda de cima antes de começar a cobrar.
@export var frame_margin: float = 4.0
## Folga da MESMA borda de cima, mas pra PLACA (ver RitualColumn.plate_pull).
## ver docs/notas/rituals__ritual_column_tuning.md#plate-frame-margin
@export var plate_frame_margin: float = 0.0

## Respiro entre duas plaquinhas que acabaram de se separar (ver
## RitualColumn.plate_shove). Sem ele elas param encostadas, e duas bordas
## coladas leem como uma caixa só.
@export var plate_gap: float = 5.0

## ──────────────── A PLACA NÃO SAI DE QUADRO ──────────────── Com o herói no flanco…
## ver docs/notas/rituals__ritual_column_tuning.md#plate-frame-guard
@export var plate_frame_guard: bool = true

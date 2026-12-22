extends Resource
class_name SlimeFusionTuning
## slime_fusion_tuning.gd — números da FUSÃO do Slime (ver slime_fusion.gd).
## Instância em res://tuning/slime_fusion_tuning.tres.
## ver docs/notas/troops__slime_fusion.md#tuning

## Liga/desliga a regra (com false a slime só morre).
@export var enabled: bool = true

## Até quantas células (na mesma lane) a slime que morre procura a aliada.
@export_range(0.5, 8.0, 0.25, "suffix:células") var radius_cells: float = 3.0

## Fração da vida MÁXIMA da morta que vira vida (e tamanho) na que recebe.
@export_range(0.1, 1.0, 0.05) var hp_ratio: float = 0.25

## Teto da vida máxima de quem recebe, em múltiplos da vida original dela.
@export_range(1.0, 4.0, 0.25, "suffix:x") var max_hp_growth: float = 1.5

## Quanto o corpo cresce a cada fusão e o teto desse crescimento.
@export_range(0.0, 0.5, 0.01) var scale_per_fusion: float = 0.12
@export_range(1.0, 2.0, 0.05, "suffix:x") var max_scale: float = 1.4

## Duração do "gole" (corpo inchado) no instante da fusão.
@export_range(0.0, 1.0, 0.05, "suffix:s") var gulp_seconds: float = 0.3

## Voo da gosma até a aliada (ver scenes/effects/slime_fusion_blob.gd).
@export_range(0.1, 1.5, 0.05, "suffix:s") var blob_seconds: float = 0.45
@export_range(0.0, 60.0, 1.0, "suffix:px") var blob_arc_height: float = 18.0

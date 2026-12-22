extends Resource
class_name SlimeRicochetTuning
## slime_ricochet_tuning.gd — números do Quique do Slime à Distância (ver
## slime_ricochet.gd), num Resource editável pelo Inspector em vez de const
## espalhada pelo script (regra do projeto: valor de tuning vira .tres — mesmo
## padrão de SkeletonReanimateTuning / TroopVisualTuning).
## Instância padrão em res://tuning/slime_ricochet_tuning.tres.
## ver docs/notas/troops__slime_ricochet_tuning.md#cabecalho

## Quantos saltos EXTRAS depois do acerto no alvo mirado, por visual_level (índice 0 =…
## ver docs/notas/troops__slime_ricochet_tuning.md#bounces-by-level
@export var bounces_by_level: PackedInt32Array = PackedInt32Array([1, 2, 3])

## Quanto do dano sobra a cada salto (0.6 = o primeiro quique tira 60% do golpe, o…
## ver docs/notas/troops__slime_ricochet_tuning.md#bloco-3
@export_range(0.1, 1.0, 0.05) var damage_falloff: float = 0.6

## Distância MÁXIMA de um salto, em grids (medida por TroopCombat._combat_distance…
## ver docs/notas/troops__slime_ricochet_tuning.md#bloco-4
@export_range(0.5, 5.0, 0.1) var bounce_radius: float = 2.0

## Tempo de voo de CADA salto, em segundos.
## ver docs/notas/troops__slime_ricochet_tuning.md#bloco-5
@export_range(0.05, 0.6, 0.01) var bounce_travel_time: float = 0.16

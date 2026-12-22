extends Resource
class_name TroopConvergeTuning
## troop_converge_tuning.gd — os números do ÍMÃ DE ALINHAMENTO (ver
## TroopPathing._wide_converge_offset), editáveis no Inspector.
## Instância padrão em res://tuning/troop_converge_tuning.tres.
## ver docs/notas/troops__troop_pathing.md#ima-de-alinhamento

## Desligado, valem as consts antigas do troop_pathing.gd.
@export var enabled: bool = true

## PORRADA: quantas FILEIRAS de diferença de altura ainda fazem a tropa se
## alinhar com o inimigo. Este é o número que virava montoeira: em 1.6 (51px)
## ele cobria a METADE INTEIRA do campo (48px), então a leva toda era puxada
## pra altura do MESMO inimigo. Em 0.5 (16px) só se alinha quem já está quase
## na linha dele — as outras seguem no próprio trilho.
@export_range(0.1, 3.0, 0.05, "suffix: fileiras") var melee_attraction_max_rows: float = 0.5

## PORRADA: de quantas células à frente ela já começa a buscar a linha.
@export_range(0.25, 4.0, 0.05, "suffix: células") var melee_attraction_range: float = 2.0

## ALCANCE/ESPECIAL: a mesma régua de altura, mais curta desde sempre.
@export_range(0.1, 3.0, 0.05, "suffix: fileiras") var converge_max_rows: float = 0.7

## ALCANCE/ESPECIAL: a mesma régua de distância.
@export_range(0.25, 4.0, 0.05, "suffix: células") var converge_range: float = 1.25

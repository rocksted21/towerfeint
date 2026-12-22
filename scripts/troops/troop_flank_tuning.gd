extends Resource
class_name TroopFlankTuning
## troop_flank_tuning.gd — os números da MANOBRA DE FLANCO da elite (ver
## troop_flank.gd), editáveis no Inspector.
## Instância padrão em res://tuning/troop_flank_tuning.tres.
## ver docs/notas/troops__troop_flank.md#vaga-de-flanco

## Desligada, a vaga some e a leva inteira volta a rodear o mesmo alvo.
@export var enabled: bool = true

## Quantas elites do MEU time podem estar rodeando o MESMO inimigo. É a irmã da
## vaga de briga (TroopBandDodge.engage_slots): a primeira rodeia, as outras
## seguem a marcha e procuram outro alvo. Sem isto a leva calcula o mesmo
## `goal_row` e converge pro mesmo pixel.
@export_range(1, 4, 1) var flank_slots: int = 1

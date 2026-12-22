extends Resource
class_name TroopBodyCorridorTuning
## troop_body_corridor_tuning.gd — os números do CORREDOR DO CORPO (ver
## troop_body_corridor.gd), editáveis no Inspector.
## Instância padrão em res://tuning/troop_body_corridor_tuning.tres.
## ver docs/notas/troops__troop_body_corridor.md#cabecalho

## Desligado, o corredor volta a ser PORTA SÓ DE IDA: quem abriu uma vez anda
## solto na metade inteira pelo resto da partida (comportamento até 2026-09-17).
@export var enabled: bool = true

## Quanto tempo a manobra tem o corredor largo. Renovado a cada empurrão ou
## desvio novo — é um prazo de MANOBRA, não um cronômetro de vida.
@export_range(0.2, 10.0, 0.1, "suffix:s") var open_seconds: float = 1.5

## Depois do prazo, a que velocidade o corredor ENCOLHE de volta pro trilho,
## em fileiras por segundo. Quem encolhe é o limite, não a tropa: ela é
## reconduzida sem teleporte.
@export_range(0.05, 4.0, 0.05) var return_rows_per_second: float = 0.7

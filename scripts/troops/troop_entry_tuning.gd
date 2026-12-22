extends Resource
class_name TroopEntryTuning
## troop_entry_tuning.gd — os números da ENTRADA EM CENA da tropa (2026-09-06).
## ver docs/notas/troops__troop_entry_tuning.md#cabecalho

## Quantos grids ATRÁS da própria borda o reforço da BASE nasce.
## ver docs/notas/troops__troop_entry_tuning.md#base-lead-cells
@export var base_lead_cells: float = 1.0

## Em quantos grids a tropa termina de MATERIALIZAR, contando da própria borda pra…
## ver docs/notas/troops__troop_entry_tuning.md#fade-cells
@export var fade_cells: float = 1.0

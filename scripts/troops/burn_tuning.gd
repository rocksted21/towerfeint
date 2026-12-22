extends Resource
class_name BurnTuning
## burn_tuning.gd — duração e dano ÚNICOS do fogo do Zarak (Ossos, Demônio, Diabrete e
## Lich, 2026-09-25). Instância em res://tuning/burn_tuning.tres.
## ver docs/notas/troops__troop_combat_fire.md#apply-burn

## Segundos de fogo no nível 1.
@export_range(0.5, 10.0, 0.5, "suffix:s") var base_seconds: float = 3.0

## Segundos a mais por nível acima do 1.
@export_range(0.0, 5.0, 0.5, "suffix:s") var per_level_seconds: float = 1.0

## Vida por tique (a cada 0.5s), por brasa — igual pras 4 tropas.
@export_range(1, 5, 1) var damage_per_tick: int = 1

extends Resource
class_name OrcFuryTuning
## orc_fury_tuning.gd — números da FÚRIA do Orc pela vida que falta (ver
## _refresh_fury em troop_status.gd). Instância em res://tuning/orc_fury_tuning.tres.
## ver docs/notas/troops__troop_status.md#gain-fury

## Vida RESTANTE (0..1) em que a fúria bate o teto (FURY_MAX_STACKS). 0.25 =
## com 25% da vida o orc já está no máximo; cheio de vida, fúria zero.
@export_range(0.05, 0.9, 0.05) var full_fury_hp_ratio: float = 0.25

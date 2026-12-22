extends Resource
class_name MatchPaceTuning
## match_pace_tuning.gd — o RITMO da partida num lugar só (2026-09-16).
## Tropa mais rápida encurta a travessia; a torre ganha cadência na mesma
## proporção pra dar os mesmos tiros por travessia.
## Instância padrão em res://tuning/match_pace_tuning.tres.
## ver docs/notas/match__match_pace_tuning.md

## Marcha em células por segundo. Era 0.68 (const TROOP_SPEED).
@export_range(0.2, 2.0, 0.01) var troop_speed: float = 0.9
## Divide o cooldown de TODA torre. 1.0 = cadência antiga.
## 0.9 / 0.68 = 1.32 mantém os tiros por travessia.
@export_range(0.5, 3.0, 0.01) var tower_attack_speed_mult: float = 1.32

extends Resource
class_name ReligiososTowerTuning
## religiosos_tower_tuning.gd — números das torres dos Religiosos que não são
## quadro de contato (esses moram nos religiosos_*_tuning.tres de OrcBruteSwing).
## Instância em res://tuning/religiosos_tower_tuning.tres.
## ver docs/notas/towers__religiosos_tower.md#tuning

## ABSOLVIÇÃO do Relicário (especial): quanta vida cada aliado no alcance
## recupera por toque, por nível (1/2/3).
@export var absolve_heal_by_level: PackedInt32Array = PackedInt32Array([2, 3, 5])

## De onde a POMBA sai, em px a partir do pé da torre, por nível: o ponto em
## que a pomba DESENHADA está no quadro de contato (ela vira o projétil ali).
## ver docs/notas/towers__religiosos_tower.md#pomba
@export var dove_spawn_offset_by_level: PackedVector2Array = PackedVector2Array([Vector2(-13, -29), Vector2(0, -20), Vector2(0, -28)])

## Força da POMBA VERMELHA por nível: fatia do dano da régua da especial
## (3/4/5) — 1.0/1.5/2.0 dá 3/6/10 antes do painel global (2026-09-30).
@export var dove_attack_share_by_level: PackedFloat32Array = PackedFloat32Array([1.0, 1.5, 2.0])

## Onde, no ciclo de ataque, sai a POMBA BRANCA: 0.5 = no meio do cooldown
## (ataque 2 s → cura 1 s depois da vermelha). Nunca as duas juntas.
@export_range(0.1, 0.9, 0.05) var dove_heal_cycle_fraction: float = 0.5

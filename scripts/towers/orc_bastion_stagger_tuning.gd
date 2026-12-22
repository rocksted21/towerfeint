extends Resource
class_name OrcBastionStaggerTuning
## orc_bastion_stagger_tuning.gd — o HIT STOP do escudo do Bastião do Orc
## (pedido do usuário 2026-09-18), editável no Inspector.
## Instância padrão em res://tuning/orc_bastion_stagger_tuning.tres.
## ver docs/notas/towers__orc_tower.md#orc-bastion-stagger

@export var enabled: bool = true

## Quanto o escudo trava no ar (brilhando) e o alvo trava junto — os dois pelo
## MESMO tempo. Por nível da torre.
@export_range(0.0, 1.0, 0.01, "suffix:s") var level_1_seconds: float = 0.22
@export_range(0.0, 1.0, 0.01, "suffix:s") var level_2_seconds: float = 0.26
@export_range(0.0, 1.0, 0.01, "suffix:s") var level_3_seconds: float = 0.3

## Multiplicador de brilho do escudo travado (a própria cor dele, mais intensa).
@export_range(1.0, 3.0, 0.05) var glow_intensity: float = 1.8

func seconds_for_level(level: int) -> float:
	if not enabled:
		return 0.0
	if level <= 1:
		return level_1_seconds
	if level == 2:
		return level_2_seconds
	return level_3_seconds

extends Resource
class_name InfernalFireballTuning
## Tuning da bola de fogo da Torre Infernal de Alcance (troca do sopro de
## partículas por sprite, 2026-09-17). Instância em res://tuning/infernal_fireball_tuning.tres.
## ver docs/notas/projectiles__infernal_fireball.md

## Segundos do Centro até o alvo. É TAMBÉM o atraso do dano (InfernalTower
## usa este número no lugar do antigo INFERNAL_DRAGON_BREATH_HIT_DELAY).
@export var travel_time: float = 0.2

## Escala do nó por nível (a arte é 128px com a bola ~30px).
@export var scale_by_level: PackedFloat32Array = PackedFloat32Array([0.45, 0.55, 0.65])

func scale_for(level: int) -> float:
	if scale_by_level.is_empty():
		return 1.0
	return scale_by_level[clampi(level - 1, 0, scale_by_level.size() - 1)]

extends Resource
class_name OrcBastionGuardTuning
## orc_bastion_guard_tuning.gd — números da BOLHA DO GUARDA-COSTAS do Totem
## (Orc melee_base, 2026-09-16). Instância em res://tuning/orc_bastion_guard_tuning.tres.
## ver docs/notas/towers__orc_bastion_guard.md

## Vida EXTRA da bolha, em % da vida máxima do grupo protegido. Índice 0 = nível 1.
@export var hp_bonus_pct_by_level: PackedInt32Array = PackedInt32Array([50, 100, 200])

## Redução de dano (%) que fica na tropa depois que a bolha estoura, até ela morrer.
@export var reduction_after_break_by_level: PackedInt32Array = PackedInt32Array([0, 25, 35])

## Raio (px) do empurrão nos inimigos quando a bolha estoura. 0 = não empurra.
@export var push_radius_by_level: PackedFloat32Array = PackedFloat32Array([0.0, 0.0, 48.0])

## Enquanto a bolha vive, as torres inimigas só miram nela (se ela estiver no alcance).
@export var taunt_enabled: bool = true

## Intervalo mínimo entre buscas de alvo da torre que ainda não arremessou nesta virada.
@export var scan_interval: float = 0.5


func level_value(values: Variant, level: int, fallback: Variant) -> Variant:
	var arr: Array = Array(values)
	if arr.is_empty():
		return fallback
	return arr[clampi(level - 1, 0, arr.size() - 1)]

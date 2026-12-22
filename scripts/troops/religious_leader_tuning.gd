extends Resource
class_name ReligiousLeaderTuning
## Decreto e Consagração do Líder. Ver docs/notas/troops__religious_leader.md.

@export var enabled: bool = true
@export_range(1.0, 20.0, 0.5) var decree_speed_grids: float = 8.0
@export_range(0.1, 1.0, 0.05) var decree_half_width_grids: float = 0.45
@export_range(0.25, 3.0, 0.25) var decree_damage_mult: float = 1.0
@export_range(0.02, 0.2, 0.01) var hit_scan_interval: float = 0.05
@export_range(1, 12, 1) var min_frames_between_scans: int = 2
@export_range(1.0, 13.0, 0.5) var consecration_range_grids: float = 6.0
@export_range(0.5, 3.0, 0.25) var attack_pressure_grids: float = 1.25
@export_range(0.1, 1.5, 0.05) var blessing_travel_seconds: float = 0.55
@export_range(3.0, 6.0, 0.25) var consecrated_strike_mult: float = 4.0
@export_range(0.1, 1.0, 0.05) var empowered_shot_seconds: float = 0.4

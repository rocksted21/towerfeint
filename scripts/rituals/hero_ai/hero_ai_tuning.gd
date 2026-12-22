extends Resource
## Estratégia dos cinco heróis. ver docs/notas/rituals__hero_ai.md
@export var enabled: bool = true
@export_range(0.5, 2.0, 0.1, "suffix:s") var observation_seconds: float = 0.5
@export_range(10.0, 90.0, 1.0, "suffix:s") var memory_seconds: float = 40.0
@export_range(10.0, 60.0, 1.0, "suffix:s") var stance_seconds: float = 24.0
@export_range(0.0, 0.15, 0.01) var decision_noise: float = 0.05
@export_range(0.0, 20.0, 1.0) var close_choice_margin: float = 7.0
@export_range(0.0, 2.0, 0.1, "suffix:s") var reaction_min_seconds: float = 0.4
@export_range(0.0, 3.0, 0.1, "suffix:s") var reaction_max_seconds: float = 1.2
@export_range(0.0, 1.0, 0.05) var defensive_core_ratio: float = 0.35
@export_range(0.0, 1.0, 0.05) var emergency_danger: float = 0.8
@export_range(0.0, 1.0, 0.05) var sell_life_ratio: float = 0.55
@export_range(1, 4, 1) var minimum_towers_after_sale: int = 2
@export_range(10.0, 60.0, 1.0, "suffix:s") var sale_spacing_seconds: float = 25.0
@export_range(0.5, 2.0, 0.1) var easy_skill_scale: float = 0.8

@export_group("Investimento em minas de torre")
@export_range(0.0, 60.0, 1.0, "suffix:s") var mine_invest_spacing_seconds: float = 12.0
@export_range(0.0, 1.0, 0.05) var mine_max_danger: float = 0.3
@export_range(0, 5, 1) var mine_profit_margin_turns: int = 1

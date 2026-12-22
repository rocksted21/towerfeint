extends Resource
## core_relocation_tuning.gd — o PULO do núcleo pro vão da dock quando a faixa de
## virada abre (turno 15). Instância em res://tuning/core_relocation_tuning.tres.

## Desligado, o núcleo fica onde estava (atrás da dock no zoom out).
@export var enabled: bool = true
## Quando o pulo começa, em fração do movimento de câmera (0 = junto, 1 = no fim).
@export_range(0.0, 1.5, 0.05) var start_ratio: float = 0.3
## Duração do pulo, em segundos de PAREDE (o mundo está congelado na revelação).
@export var duration: float = 0.8
## Altura do arco, em pixels de mundo.
@export var height: float = 24.0

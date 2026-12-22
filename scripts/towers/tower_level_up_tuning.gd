extends Resource
class_name TowerLevelUpTuning
## tower_level_up_tuning.gd — o PALCO DO LEVEL UP da torre neutra (Forja),
## 2026-09-24. Instância padrão em res://tuning/tower_level_up_tuning.tres.
## ver docs/notas/towers__tower_level_up_stage.md

## Quanto o mundo fica parado. A conclusão da virada (torre nascendo/evoluindo)
## só roda DEPOIS disto — o level up não divide a tela com ninguém.
@export_range(0.5, 5.0, 0.1, "suffix:s") var freeze_seconds: float = 3.0
## Entrada/saída do P&B. No meio ele fica cheio, sem piscar.
@export_range(0.0, 1.0, 0.01, "suffix:s") var veil_fade_seconds: float = 0.15
## A torre sobe acima do véu e fica colorida inteira (sem círculo).
@export var tower_above_veil: bool = true

@export_group("Pisca da torre")
## Uma piscada inteira (aceso + apagado). Pisca o palco INTEIRO. Sem dono
## ela acende na cor dela (sai do cinza); capturada, estoura em
## `blink_flash_color`. 0 = não pisca.
## ver docs/notas/towers__tower_level_up_stage.md#pisca
@export_range(0.0, 1.0, 0.01, "suffix:s") var blink_period_seconds: float = 0.2
## Espera antes da 1ª piscada (deixa o P&B assentar).
@export_range(0.0, 1.0, 0.01, "suffix:s") var blink_delay_seconds: float = 0.15
## Aceso da torre JÁ colorida (capturada): acima de 1 = clarão.
@export var blink_flash_color: Color = Color(1.7, 1.7, 1.7)

@export_group("Modal")
## Corpo em pixel de TELA (o mesmo em qualquer zoom).
@export_range(8, 64, 1) var heading_font_px: int = 34
@export_range(8, 64, 1) var detail_font_px: int = 22
## Distância do pé da torre até o TOPO do modal (positivo = abaixo), pixel de mundo.
@export var offset_y: float = 18.0
## "Plim" de entrada: escala 0 → 1 + overshoot → 1.
@export_range(0.0, 1.0, 0.01, "suffix:s") var pop_seconds: float = 0.22
@export_range(0.0, 1.0, 0.01) var pop_overshoot: float = 0.25

extends Resource
class_name ManaChargeFxTuning
## Ajuste do HERÓI ENERGIZANDO A MANA (ver scripts/ui/mana_charge_fx.gd).
## Instância em res://tuning/mana_charge_fx_tuning.tres.
## ver docs/notas/ui__mana_charge_fx.md

@export var enabled: bool = true
@export var glow_color: Color = Color("9cc4ff")

@export_group("Batida (enchendo)")
## De quanto em quanto tempo a barra BATE enquanto o herói está em casa.
@export_range(0.2, 2.0, 0.05, "suffix:s") var beat_seconds: float = 0.6
## Quanto o pip que enche clareia no pico da batida (0 = nada, 1 = branco).
@export_range(0.0, 1.0, 0.05) var beat_whiten: float = 0.55
## Halo em volta da fileira: distância (px no tamanho do painel) e força no pico.
@export var halo_px: float = 3.0
@export_range(0.0, 1.0, 0.05) var halo_alpha: float = 0.8
## Fio claro na frente do enchimento (px no tamanho do painel).
@export var front_px: float = 2.0

@export_group("Clarão (pip fechou)")
@export_range(0.1, 1.5, 0.05, "suffix:s") var flash_seconds: float = 0.5
## Quanto o contorno do pip cresce durante o clarão (px no tamanho do painel).
@export var flash_grow_px: float = 6.0

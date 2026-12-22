extends Resource
class_name KillBountyTuning
## kill_bounty_tuning.gd — OURO DE ABATE (2026-09-28): tropa inimiga que morre
## paga ouro pro time que matou, e uma moedinha voa até o OURO.
## Instância em res://tuning/kill_bounty_tuning.tres.
## ver docs/notas/match__kill_bounty.md#cabecalho

## A CHAVE: desligado = nada paga, nada voa.
@export var enabled: bool = true

@export_group("Ouro")
## Ouro por tropa morta, pelo nível dela (índice 0 = nv1 ... 3 = nv4).
@export var gold_by_level: PackedInt32Array = PackedInt32Array([1, 1, 2, 2])
## Pedaço de slime que nasceu da divisão paga também? (false = só a original.)
@export var pay_split_children: bool = false
## Tipos de tropa que nunca pagam (ex.: "torre_andante").
@export var skip_types: PackedStringArray = PackedStringArray()

@export_group("Selo +N ao lado do OURO")
@export var show_chip: bool = true
## O ganho do RIVAL também aparece do lado do ouro dele?
@export var show_rival_chip: bool = false
@export_range(16, 40, 1) var chip_font_size: int = 22
@export_range(12.0, 40.0, 1.0) var chip_coin_size: float = 18.0
## Distância do painel de OURO (pixel de tela, pro lado do campo).
@export var chip_gap: float = 8.0
## Entrada: desliza pra fora do painel com um pulo.
@export_range(0.05, 1.0, 0.01, "suffix:s") var chip_enter_seconds: float = 0.22
## Fica parado depois do ÚLTIMO abate (abates seguidos somam no mesmo selo).
@export_range(0.2, 3.0, 0.05, "suffix:s") var chip_hold_seconds: float = 1.0
## Saída: sobe e apaga devagar.
@export_range(0.1, 1.5, 0.05, "suffix:s") var chip_exit_seconds: float = 0.45
@export var chip_exit_rise: float = 14.0
## Pulo de cada abate novo (1 = nada).
@export_range(1.0, 2.0, 0.05) var chip_bump_scale: float = 1.3

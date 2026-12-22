extends Resource
## Ajuste do OURO SE MEXENDO NO PAINEL (ver scripts/ui/gold_flow_fx.gd).
## Instância em res://tuning/gold_flow_fx_tuning.tres.
## ver docs/notas/ui__gold_flow_fx.md

## Desligado: o número volta a trocar seco (o tremor do "sem ouro" continua).
@export var enabled: bool = true
@export var gain_color: Color = Color("ffd16b")
@export var spend_color: Color = Color("ff4a4a")

@export_group("Brilho (ganhou / gastou)")
@export_range(0.1, 1.5, 0.05, "suffix:s") var flash_seconds: float = 0.6
## Banho de luz dentro da linha do ouro, no pico do brilho.
@export_range(0.0, 1.0, 0.05) var glow_alpha: float = 0.45
## Quanto o contorno cresce durante o brilho (px de tela).
@export var flash_grow_px: float = 6.0
## Ganho/gasto deste tamanho pra cima brilha inteiro (a renda); menor brilha proporcional (o abate).
@export var flash_full_amount: int = 10
## Piso do brilho de um ganho pequeno (0..1).
@export_range(0.0, 1.0, 0.05) var flash_min: float = 0.4
## Quanto a moeda pula num ganho (0 = parada).
@export_range(0.0, 1.0, 0.05) var coin_pop: float = 0.35

@export_group("Caça-níquel do número")
## Duração de um giro (a plaquinha antiga do herói usava 0,9 s).
@export_range(0.1, 1.5, 0.05, "suffix:s") var reel_seconds: float = 0.5
## Quanto o número corre na vertical, em fração da fonte (a plaquinha usava 1,15).
@export_range(0.2, 1.5, 0.05) var reel_travel: float = 0.6

@export_group("Selo ao lado do ouro")
## +N em todo ganho (abate, renda, venda). Tamanho e tempo do selo: kill_bounty_tuning.
@export var chip_gains: bool = true
## -N em todo gasto (obra, evolução...).
@export var chip_spends: bool = true
## FALTAM N no toque sem ouro.
@export var chip_need: bool = true
## O selo do RIVAL também aparece do lado do ouro dele?
@export var chip_rival: bool = false

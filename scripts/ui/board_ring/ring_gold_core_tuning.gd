extends Resource
## Ajuste do COFRE NO MEIO DO ANEL (ver scripts/ui/board_ring/ring_gold_core.gd).
## Instância em res://tuning/ring_gold_core_tuning.tres.
## ver docs/notas/ui__board_ring__ring_gold_core.md

## Desligado: o anel volta a não ter o ouro no meio (o cinza das trancadas continua).
@export var enabled: bool = true

@export_group("Cofre")
## Placa do número (px de tela). Não coube entre as opções = não aparece.
@export var plaque_size: Vector2 = Vector2(62, 30)
@export var plaque_corner: int = 8
## Corpo do número (piso de celular 17: encolhe até lá se não couber).
@export_range(17, 28, 1) var number_size: int = 22
## A moeda em cima da placa e quanto dela entra na placa.
@export var coin_px: float = 16.0
@export var coin_overlap: float = 6.0
## Giro do número e o curso dele (fração da fonte).
@export_range(0.1, 1.5, 0.05, "suffix:s") var reel_seconds: float = 0.45
@export_range(0.2, 1.5, 0.05) var reel_travel: float = 0.6
## Pulso do cofre quando o ouro muda: duração, quanto o aro abre e o pulo da moeda.
@export_range(0.1, 1.5, 0.05, "suffix:s") var pulse_seconds: float = 0.45
@export var pulse_grow_px: float = 8.0
@export_range(0.0, 1.0, 0.05) var coin_pop: float = 0.4

@export_group("Ignição (o ouro alcançou o preço)")
@export var thread_color: Color = Color(1.0, 0.83, 0.42)
## Respiro entre o número do cofre chegar no preço e a moeda sair (o giro assenta).
@export_range(0.0, 0.6, 0.01, "suffix:s") var launch_delay: float = 0.18
## A moeda voando do cofre até o preço: duração e quanto o arco sobe (px).
@export_range(0.1, 1.0, 0.02, "suffix:s") var fly_seconds: float = 0.4
@export var fly_lift_px: float = 46.0
## Tamanho da moeda no alto do arco (32 = a arte inteira) e quantas vezes ela vira.
@export var fly_coin_px: float = 30.0
@export_range(0, 8, 1) var fly_flips: int = 3
@export_range(0, 12, 1) var trail_steps: int = 6
## Várias destravando de uma vez saem em fila, com este intervalo.
@export_range(0.0, 0.5, 0.01, "suffix:s") var stagger_seconds: float = 0.14
## O fio dourado (cofre -> preço) fica aceso este tempo depois do pouso.
@export_range(0.05, 1.0, 0.05, "suffix:s") var thread_fade_seconds: float = 0.35
## O pouso: a opção sai do cinza em `pop_seconds`; onda e faíscas duram `burst_seconds`.
@export_range(0.1, 1.0, 0.05, "suffix:s") var burst_seconds: float = 0.5
@export_range(0.05, 0.6, 0.05, "suffix:s") var pop_seconds: float = 0.25
@export_range(1.0, 2.0, 0.05) var price_bump: float = 1.5
@export_range(1.0, 1.5, 0.01) var option_pop: float = 1.12
@export_range(0.0, 1.0, 0.05) var flash_alpha: float = 0.75
@export_range(0.0, 1.5, 0.05) var shock_grow: float = 0.6
@export_range(0, 24, 1) var sparks: int = 10
@export var spark_speed: float = 120.0

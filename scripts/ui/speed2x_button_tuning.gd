extends Resource
class_name Speed2xButtonTuning
## speed2x_button_tuning.gd — os números do botão 2x (ver
## scripts/ui/speed2x_button_fx.gd) no Inspector. Instância padrão em
## res://tuning/speed2x_button_tuning.tres.
## ver docs/notas/ui__speed2x_button_fx.md#pedido-na-cara

@export_group("Pedido do adversário (chamando você)")
## O PULO em loop enquanto o outro lado pediu o 2x e você ainda não aceitou.
## Bem maior que o pulso normal (3 px / 1.04) de propósito: tem que ser na cara.
@export_range(0.0, 40.0, 1.0) var request_hop_px: float = 16.0
@export_range(1.0, 1.8, 0.01) var request_peak_scale: float = 1.3
## Tempo da subida e da descida de cada pulo, e a pausa parada entre dois.
@export_range(0.05, 1.0, 0.01) var request_up_time: float = 0.12
@export_range(0.05, 1.0, 0.01) var request_down_time: float = 0.2
@export_range(0.0, 2.0, 0.05) var request_rest_time: float = 0.3
## O PULO de chegada: um só, maior ainda, no instante em que o pedido chega.
@export_range(0.0, 60.0, 1.0) var arrival_hop_px: float = 26.0
@export var arrival_squash: Vector2 = Vector2(1.5, 0.8)

@export_group("Trava de clique")
## Depois de um clique, os próximos são ignorados por este tempo (segundos de
## RELÓGIO, não de jogo — o 2x acelera o jogo).
@export_range(0.0, 3.0, 0.05) var click_lock_sec: float = 0.6
## Quando o 2x LIGA (o outro aceitou), o botão ignora cliques por este tempo:
## o clique que sobrou da ansiedade não desliga o que acabou de ligar.
@export_range(0.0, 5.0, 0.1) var accepted_lock_sec: float = 1.5

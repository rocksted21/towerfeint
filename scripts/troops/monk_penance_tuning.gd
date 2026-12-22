extends Resource
class_name MonkPenanceTuning
## monk_penance_tuning.gd — números da PENITÊNCIA do Monge (ver monk_penance.gd).
## Instância em res://tuning/monk_penance_tuning.tres.
## ver docs/notas/troops__monk_penance.md#tuning

## Liga/desliga a regra (com false o Monge é uma porrada comum).
@export var enabled: bool = true

## Multiplicador do soco que sai com a Penitência cheia.
@export_range(1.0, 6.0, 0.25, "suffix:x") var strike_mult: float = 3.0

## Quanto o corpo dele DOURA a cada golpe tomado (0..1 na carga cheia).
@export_range(0.0, 1.0, 0.05) var tint_max: float = 0.55

## Cor da carga (multiplica em cima da arte, então só esquenta).
@export var tint_color: Color = Color(1.0, 0.86, 0.35)

@export_group("Cruz de luz (soco da Penitência)")
## A CRUZ que estoura na vítima no quadro do impacto (cor = tint_color). ver penance_cross.gd
@export var cross_enabled: bool = true
## Quanto dura, do clarão até sumir.
@export_range(0.15, 1.5, 0.05, "suffix:s") var cross_seconds: float = 0.65
## Altura da cruz, em células.
@export_range(0.4, 3.0, 0.05) var cross_cells: float = 0.55
## Quanto maior ela ENTRA antes de assentar (o "tapa").
@export_range(1.0, 3.0, 0.05, "suffix:x") var cross_punch: float = 1.5
## Quanto acima do centro da vítima a cruz nasce (em cima da cabeça), em células.
@export_range(0.0, 2.0, 0.05) var cross_lift_cells: float = 0.8

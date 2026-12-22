extends Resource
class_name CoreDestroyHintTuning
## core_destroy_hint_tuning.gd — a dica DESTRUA + seta no núcleo inimigo (2026-09-29).
## Instância em res://tuning/core_destroy_hint_tuning.tres.
## ver docs/notas/ui__action_hints__core_destroy_hint.md#cabecalho

## A CHAVE: desligado = sem DESTRUA.
@export var enabled: bool = true

@export_group("Ritmo")
## Segundos depois da 1ª torre sua antes de aparecer.
@export_range(0.0, 30.0, 0.5, "suffix:s") var delay_after_tower: float = 1.0
## Teto em segundos de pé (0 = só some quando sua tropa bate no núcleo).
@export_range(0.0, 300.0, 1.0, "suffix:s") var max_seconds: float = 0.0
@export_range(0.05, 1.0, 0.05, "suffix:s") var fade_seconds: float = 0.25

@export_group("Caixa")
@export var text: String = "DESTRUA"
@export var color: Color = Color("ff6a5a")
@export_range(18, 36, 1) var font_size: int = 22
@export_range(4.0, 24.0, 1.0) var pad: float = 10.0
## A caixa não tem setinha própria: quem aponta é a seta grande.
@export_range(0.0, 20.0, 1.0) var tail_size: float = 0.0
## Folga entre a caixa e o cabo da seta (pixel de tela).
@export_range(0.0, 40.0, 1.0) var box_gap: float = 8.0
## Não usados aqui (a caixa é a mesma das dicas de ação, sem custo).
var pip_width: float = 14.0
var pip_height: float = 9.0
var coin_size: float = 16.0

@export_group("Seta")
## Comprimento da cabeça e altura da seta (pixel de tela).
@export_range(16.0, 160.0, 2.0) var arrow_length: float = 44.0
@export_range(16.0, 160.0, 2.0) var arrow_height: float = 48.0
## Cabo atrás da cabeça.
@export_range(0.0, 160.0, 2.0) var arrow_tail: float = 34.0
## Distância da ponta até a borda do núcleo, e quanto ela vai e volta batendo.
@export_range(0.0, 80.0, 1.0) var arrow_gap: float = 10.0
@export_range(0.0, 60.0, 1.0) var arrow_travel: float = 16.0
@export_range(0.2, 4.0, 0.1) var pulse_hz: float = 1.4

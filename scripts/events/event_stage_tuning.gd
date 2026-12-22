extends Resource
class_name EventStageTuning
## event_stage_tuning.gd — os tempos da CHEGADA DE EVENTO (2026-09-07).
## ver docs/notas/events__event_stage_tuning.md#cabecalho

@export_group("Cartaz da virada")
## Quanto tempo o número do turno fica sozinho no cartaz (ver
## scripts/ui/match_beat_flight.gd) antes de a palavra EVENTO entrar embaixo
## dele. É o "dá uns 2 segundos" do pedido.
@export var number_seconds: float = 2.0
## Quanto a palavra EVENTO fica na tela antes de a janela de aviso abrir.
@export var word_seconds: float = 2.0
## Quanto a palavra leva pra aparecer (fade curto — ela CHEGA, não desliza).
@export var word_fade_seconds: float = 0.25
## Tempo que o cartaz tem pra SAIR (o número voando pro dock) antes de a janela abrir.
## ver docs/notas/events__event_stage_tuning.md#fly-seconds
@export var fly_seconds: float = 0.85

@export_group("Janela de aviso")
## Prazo do aviso de evento, em segundos.
## ver docs/notas/events__event_stage_tuning.md#modal-seconds
@export var modal_seconds: float = 20.0

@export_group("Holofote")
## SEM ZOOM (2026-09-07, 2ª passada): o véu P&B continua, a câmera não se mexe mais.
## ver docs/notas/events__event_stage_tuning.md#ramp-seconds
@export var ramp_seconds: float = 0.35
@export var out_seconds: float = 0.4
## Pulsação do holofote enquanto o aviso está de pé: `mix` oscila entre
## pulse_min e 1.0 nesta frequência. É o "só o ícone do evento ficar pulsando
## e brilhando" — o resto da tela fica em P&B o tempo todo.
@export var pulse_hz: float = 1.2
@export_range(0.0, 1.0, 0.05) var pulse_min: float = 0.62

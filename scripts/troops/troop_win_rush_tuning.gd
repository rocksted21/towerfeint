extends Resource
class_name TroopWinRushTuning
## troop_win_rush_tuning.gd — os números da ARRANCADA (ver troop_win_rush.gd),
## editáveis no Inspector. Instância padrão em res://tuning/troop_win_rush_tuning.tres.
## ver docs/notas/troops__troop_win_rush.md#cabecalho

## Desliga tudo em 1 clique: quem vence o 1x1 volta a só andar.
@export var enabled: bool = true
## Quanto mais rápido ela anda enquanto corre (soma com o desvio, 1,2).
@export_range(1.0, 3.0, 0.05) var speed_mult: float = 1.5
## Quanto dura a corrida. 4 s ≈ cruzar as torres inimigas correndo a 1,5x.
@export_range(0.5, 10.0, 0.25, "suffix:s") var seconds: float = 4.0
## Enquanto corre não pega briga nova (passa ao lado igual quem desvia). Depois
## do prazo volta a brigar — a coroa do Herói de Guerra continua possível.
@export var no_new_fights: bool = true

@export_group("Rastro")
## Os risquinhos de velocidade atrás dela e o anel do disparo.
@export var trail_enabled: bool = true
@export var trail_color: Color = Color(1, 1, 1, 0.85)
@export_range(1, 6, 1) var trail_lines: int = 3
## Comprimento do risco do meio (os de fora saem com 3/4 disso).
@export_range(4.0, 40.0, 1.0, "suffix:px") var trail_length: float = 14.0
## Distância entre um risco e outro, na altura.
@export_range(1.0, 12.0, 1.0, "suffix:px") var trail_spacing: float = 5.0
@export_range(1.0, 4.0, 1.0, "suffix:px") var trail_width: float = 2.0
## Folga entre o corpo e o começo do risco.
@export_range(0.0, 30.0, 1.0, "suffix:px") var trail_gap: float = 8.0
## Sobe o rastro do pé pro meio do corpo (mesma régua da linha de duelo).
@export_range(-16.0, 24.0, 1.0, "suffix:px") var trail_lift: float = 6.0
## Quantas vezes por segundo cada risco estica e encolhe.
@export_range(0.0, 20.0, 0.5) var trail_flicker_hz: float = 8.0
## Quanto o rastro leva pra sumir quando a corrida acaba.
@export_range(0.05, 1.0, 0.05, "suffix:s") var trail_fade_seconds: float = 0.25
## Anel que abre no instante em que ela dispara (0 desliga).
@export_range(0.0, 1.0, 0.05, "suffix:s") var burst_seconds: float = 0.35
@export_range(4.0, 40.0, 1.0, "suffix:px") var burst_radius: float = 18.0
## De quanto em quanto tempo o rastro relê quem está correndo (nunca por quadro).
@export_range(0.05, 1.0, 0.05, "suffix:s") var rescan_seconds: float = 0.1

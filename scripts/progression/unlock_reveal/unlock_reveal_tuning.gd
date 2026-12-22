extends Resource
class_name UnlockRevealTuning
## unlock_reveal_tuning.gd — os números da janela de DESBLOQUEIO do fim de
## partida (ver unlock_reveal_window.gd). Instância padrão em
## res://tuning/unlock_reveal_tuning.tres.
## ver docs/notas/progression__unlock_reveal__unlock_reveal_window.md#tuning

## Respiro entre o fim da partida e a janela (ela vem ANTES da tela de fim).
## Tempo de parede: o 3x não encurta.
@export_range(0.0, 5.0, 0.1) var delay_s: float = 0.4
## Quantos cartões cabem; o resto vira "+N NO BUILDS".
@export_range(1, 5, 1) var max_cards: int = 3

@export_group("Entrada")
## Clarão dourado na tela inteira no instante em que a janela abre.
@export_range(0.0, 1.0, 0.05) var flash_alpha: float = 0.55
@export_range(0.05, 1.5, 0.05) var flash_fade_s: float = 0.45
## O painel nasce menor e estoura até o tamanho certo.
@export_range(0.3, 1.0, 0.05) var panel_start_scale: float = 0.8
@export_range(0.05, 1.0, 0.05) var panel_pop_s: float = 0.28
## Cartões entram um de cada vez, depois do painel.
@export_range(0.0, 1.0, 0.02) var card_first_delay_s: float = 0.25
@export_range(0.0, 1.0, 0.02) var card_stagger_s: float = 0.22
@export_range(0.05, 1.0, 0.05) var card_pop_s: float = 0.3
@export_range(0.3, 1.0, 0.05) var card_start_scale: float = 0.6

@export_group("Título")
## Pulso do DESBLOQUEADO!: quanto cresce e quantas vezes (0 = parado).
@export_range(1.0, 1.4, 0.01) var title_pulse_scale: float = 1.1
@export_range(0.1, 2.0, 0.05) var title_pulse_s: float = 0.45
@export_range(0, 20, 1) var title_pulses: int = 6

@export_group("Som")
## Nome do perfil em AudioManager/UI. Vazio = mudo.
@export var open_sound: String = "ConquistaEvento"
## Toca em cada cartão que entra. Vazio = mudo.
@export var card_sound: String = ""

extends Resource
class_name TroopEscortTuning
## troop_escort_tuning.gd — os números da ESCOLTA (ver troop_escort.gd),
## editáveis no Inspector.
## Instância padrão em res://tuning/troop_escort_tuning.tres.
## ver docs/notas/troops__troop_escort.md#cabecalho

## Desliga e o alcance volta a parar sozinho na linha de tiro, empoçando.
@export var enabled: bool = true

## A quantas casas ATRÁS do melee que ela guarda a tropa de alcance marcha.
## Curto demais e ela entra na briga; longe demais e o melee morre sozinho
## antes de o tiro chegar.
@export_range(0.5, 5.0, 0.1) var gap_cols: float = 1.6

## Folga antes de sair andando atrás do melee. Sem ela o atirador corrige a
## posição quadro a quadro e fica tremendo no lugar.
@export_range(0.05, 1.5, 0.05) var follow_slack_cols: float = 0.35

## O atirador segura a marcha quando passa do ponto de escolta — e SÓ quando o
## melee que ele guarda está na FRENTE dele. Esperar por um melee que ficou
## pra trás congelava o atirador no meio do campo. Desligado, ele nunca espera:
## só corre atrás.
@export var hold_when_ahead: bool = true

@export_group("Linha de escolta")
## Tracejado do alcance até o aliado que ele guarda (ver
## rendering/escort_line_layer.gd). Ritmo de aparecer/sumir, traço e altura
## vêm da linha de duelo (troop_pairing_tuning.tres) — é a mesma língua.
@export var show_lines: bool = true
## Mais fina e mais apagada que a de duelo: apoio é pano de fundo, briga é o
## que o olho tem que achar.
@export_range(1.0, 6.0, 0.5, "suffix:px") var line_width_pixels: float = 1.5
@export_range(0.05, 1.0, 0.05) var line_max_alpha: float = 0.45
## Distância (células) em que a linha COMEÇA a esmaecer e em que já sumiu:
## o alcance marcha `gap_cols` atrás do guardado, então o piso fica abaixo
## disso pra linha viver enquanto a escolta está no posto.
@export_range(0.5, 6.0, 0.1) var line_fade_start_cols: float = 1.2
@export_range(0.1, 3.0, 0.05) var line_fade_end_cols: float = 0.6

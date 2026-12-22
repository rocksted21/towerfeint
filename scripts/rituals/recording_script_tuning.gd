extends Resource
## recording_script_tuning.gd — números do ROTEIRO DE GRAVAÇÃO (ver
## scripts/rituals/recording_script.gd). Instância em
## res://tuning/recording_script_tuning.tres.
## ver docs/notas/rituals__recording_script.md#cabecalho

## Virada (a do relógio, "14/20") em que a IA começa a morder. Antes dela, a IA
## nunca cancela nada. Dali em diante morde UM ritual azul por virada, real ou
## blefe — se a tomada der errado, a virada seguinte é a segunda chance.
@export_range(1, 20, 1) var first_bite_beat: int = 14

## Segundos com o ritual azul aceso no campo antes de o herói dela sair
## correndo. Tempo pra câmera (e o público) ver a obra antes do golpe.
@export_range(0.0, 10.0, 0.25) var bite_delay_seconds: float = 2.5

## VÁLVULA: se o herói dela não chegar em tanto tempo depois de sair, o golpe
## resolve na marra (herói preso atrás de tropa não pode estragar a tomada).
@export_range(1.0, 15.0, 0.5) var fallback_seconds: float = 6.0

## A IA blefa durante a gravação? Desligado: blefe dela na tela confunde o
## vídeo e, de pé, trava o INTERROMPER dela (FeintLock).
@export var ai_bluffs: bool = false

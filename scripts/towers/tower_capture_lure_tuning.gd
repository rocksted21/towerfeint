extends Resource
class_name TowerCaptureLureTuning
## tower_capture_lure_tuning.gd — os números do CHAMARIZ DA RELÍQUIA
## (2026-09-21): a torre neutra respirando pra dizer "me clica".
## ver docs/notas/towers__tower_capture_lure_tuning.md#cabecalho

## Liga/desliga o chamariz inteiro. Desligado, a torre neutra volta a ficar
## parada no cinza dela.
@export var enabled: bool = true

## Só chama quando o jogador TEM o ouro da captura. Sem isto, a torre pisca e
## o botão CAPTURAR chega bloqueado — chamariz que mente vira reclamação.
@export var only_when_affordable: bool = true

## A cor pra onde o corpo da torre é puxado no auge da respirada. Ouro morno:
## é a mesma língua do estandarte/seta de posse da relíquia.
## ver docs/notas/towers__tower_capture_lure_tuning.md#glow-color
@export var glow_color: Color = Color(1.0, 0.88, 0.55)

## Quanto do caminho até `glow_color` o auge percorre (0 = nada, 1 = a torre
## some dentro do ouro). Pedido é "piscar LEVEMENTE".
@export_range(0.0, 1.0, 0.01) var glow_strength: float = 0.34

## Velocidade da respirada, em radianos por MILISSEGUNDO de relógio de parede
## (mesma unidade do chip_blink_speed dos selos). 0.004 ≈ 0,64 Hz — metade da
## pressa da piscada da torre selada, que é aviso, não convite.
@export var blink_speed: float = 0.004

## Quanto a torre incha no auge. Pouco: é o movimento que o olho pega no
## celular, não o tamanho.
@export_range(0.0, 0.2, 0.005) var scale_pulse: float = 0.025

## De quanto em quanto tempo a lista de torres que merecem chamariz é refeita.
## REGRA DE OURO do CLAUDE.md: varredura de torre/fase/ouro nunca por quadro.
@export_range(0.1, 2.0, 0.05) var rescan_seconds: float = 0.5

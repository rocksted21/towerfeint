extends Resource
class_name ComebackLaneTuning
## comeback_lane_tuning.gd — números ajustáveis da "lane de virada" (ver
## comeback_lane_system.gd) num Resource próprio, editável pelo Inspector sem
## mexer em código (regra do projeto: valor de tuning vira .tres, não const
## espalhado pelo script). Instância padrão em
## res://tuning/comeback_lane_tuning.tres, carregada via preload em
## ver docs/notas/match__comeback_lane_tuning.md#cabecalho

## A CHAVE (2026-09-24): false = a faixa nunca abre ("vamos tirar essa lane
## adicional... deixar só as duas lanes, simplificar"). O código fica inteiro,
## guardado; ligar de novo devolve a faixa como era.
## ver docs/notas/match__comeback_lane_tuning.md#enabled
@export var enabled: bool = true

## Segundos de partida (relógio de PAREDE, ver…
## ver docs/notas/match__comeback_lane_tuning.md#trigger-seconds
@export var trigger_seconds: float = 240.0

## O mesmo gatilho em VIRADAS, pra partida que acaba por número de viradas
## (2026-09-16, ver CombatPhaseTuning.match_turn_limit): a faixa abre no começo
## desta virada. Só é lido com o fim por virada ligado; senão vale
## trigger_seconds. 0 desliga a faixa nesse modo.
@export var trigger_beat: int = 15

## Zoom da câmera enquanto a faixa de virada está aberta (ver…
## ver docs/notas/match__comeback_lane_tuning.md#bloco-6
@export_range(1.0, 2.0, 0.05) var opened_camera_zoom: float = 1.6

## ── FIM POR TEMPO ── Minutos de relógio de PAREDE até a partida acabar sozinha.
## ver docs/notas/match__comeback_lane_tuning.md#match-time-limit-seconds
@export var match_time_limit_seconds: float = 420.0

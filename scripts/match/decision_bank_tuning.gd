extends Resource
class_name DecisionBankTuning
## decision_bank_tuning.gd — números do BANCO DE TEMPO da fase de decisão (ver
## scripts/match/decision_bank.gd) num Resource editável pelo Inspector.
## Instância padrão em res://tuning/decision_bank_tuning.tres.
## ver docs/notas/match__decision_bank.md#tuning

## Desligado = a janela volta a ser TurnPhaseTuning.decision_seconds fixos,
## sem cobrança por demorar.
@export var enabled: bool = true

## Segundos NORMAIS de cada janela. Quem decide antes disto DEVOLVE a sobra
## pro banco; quem passa disto GASTA do banco.
@export_range(1.0, 60.0, 0.5) var base_seconds: float = 14.0

## Teto do banco. Janela máxima = base_seconds + max_seconds.
@export_range(0.0, 60.0, 0.5) var max_seconds: float = 10.0

## Com quanto cada jogador começa a partida.
@export_range(0.0, 60.0, 0.5) var start_seconds: float = 10.0

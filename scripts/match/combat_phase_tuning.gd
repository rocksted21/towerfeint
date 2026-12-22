extends Resource
class_name CombatPhaseTuning
## combat_phase_tuning.gd — números do COMBATE SEM RELÓGIO (ver
## scripts/match/combat_phase.gd) e do FIM DA PARTIDA POR VIRADA, num Resource
## editável pelo Inspector. Instância padrão em res://tuning/combat_phase_tuning.tres.
## ver docs/notas/match__combat_phase.md#tuning

## Desligado = a virada volta a durar BEAT_LENGTH fixo (7s) e a partida volta
## a acabar pelo relógio de parede (ComebackLaneTuning.match_time_limit_seconds).
@export var enabled: bool = true

## PISO do combate, em segundos de SIMULAÇÃO (anda com o 3x, para no
## congelamento). Sem tropa nenhuma o combate ainda dura isto — é a janela em
## que o ritual do rival fica aceso pra ser LIDO e INTERROMPIDO.
@export_range(0.0, 20.0, 0.5) var min_seconds: float = 5.0

## TETO de segurança. Uma frente travada de verdade (dois pelotões se curando
## pra sempre) acaba aqui. 0 desliga.
@export_range(0.0, 180.0, 1.0) var max_seconds: float = 60.0

## Ninguém andou nem apanhou por este tempo = campo travado, fecha a virada.
## 0 desliga.
@export_range(0.0, 30.0, 0.5) var stall_seconds: float = 8.0

## Respiro DEPOIS que a última tropa caiu/pontuou, antes de a virada fechar.
## É também a última borda em que o INTERROMPER ainda vale
## (TurnPhaseTuning.interrupt_input_guard_seconds corta um pouco antes).
@export_range(0.1, 5.0, 0.1) var settle_seconds: float = 0.8

## Em quantos segundos de combate a BARRA DE CAST do ritual enche. Cosmético:
## o ritual fecha quando a virada fecha, não quando a barra enche — o respiro
## acima puxa a barra até o fim se o combate acabou antes disto.
@export_range(1.0, 30.0, 0.5) var cast_bar_seconds: float = 7.0

@export_group("Fim da partida")
## A partida acaba quando o combate desta virada fechar: quem tiver mais vida
## no núcleo vence, empate se igual. 0 desliga e devolve o fim por relógio.
@export_range(0, 60, 1) var match_turn_limit: int = 20

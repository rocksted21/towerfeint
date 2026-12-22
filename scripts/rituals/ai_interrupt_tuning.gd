extends Resource
class_name AIInterruptTuning
## ai_interrupt_tuning.gd — números do INTERROMPER REATIVO DA IA
## (ver scripts/rituals/ai_interrupt_watch.gd) num Resource próprio, editável
## pelo Inspector sem mexer em código. Instância padrão em
## res://tuning/ai_interrupt_tuning.tres.
## ver docs/notas/rituals__ai_interrupt_tuning.md#cabecalho

## Desliga o cancelamento reativo e devolve a IA ao estado de 2026-09-06: ela
## simplesmente não cancela mais nada (a escolha na janela nunca pega nada com
## ritual de 1 virada — ver AIBrain.reactive_interrupt_option).
@export var enabled: bool = true

## TEMPO DE REAÇÃO, sorteado a cada virada entre os dois. A faixa ampla evita
## que a IA pareça sempre responder no mesmo instante; o limite do combate é
## rechecado antes de executar a interrupção.
## ver docs/notas/rituals__ai_interrupt_tuning.md#think-seconds-min
@export var think_seconds_min: float = 0.25
@export var think_seconds_max: float = 2.8

## Piso de ESPERANÇA DE GANHO pra valer a corrida (ver o campo "expected" em…
## ver docs/notas/rituals__ai_interrupt_tuning.md#min-expected-value
@export var min_expected_value: float = 0.0

## Quando a decisão foi SIM mas o corpo não pôde sair agora (herói dela ainda andando…
## ver docs/notas/rituals__ai_interrupt_tuning.md#retry-seconds
@export var retry_seconds: float = 0.35

## MORDIDA DA AULA (etapa MENTIR): tempo claro para o jogador enxergar o blefe
## antes da IA cancelar. A contagem começa quando o ritual falso fica visível
## no campo, não no mesmo frame do clique.
## ver docs/notas/rituals__ai_interrupt_tuning.md#tutorial-bite-delay-seconds
@export_range(0.0, 10.0, 0.25) var tutorial_bite_delay_seconds: float = 5.0
## VÁLVULA da aula (2026-09-26): se o herói dela não morder em delay + isto,
## o golpe resolve na marra (a IA travava sem caminho e o tutorial parava).
@export_range(1.0, 15.0, 0.5) var tutorial_bite_fallback_seconds: float = 4.0

## Compatibilidade com ajustes antigos do Inspector. O tutorial usa o valor
## explícito acima; esta propriedade permanece para não quebrar cenas/tunings
## antigos que ainda a tenham salvo.
## ver docs/notas/rituals__ai_interrupt_tuning.md#tutorial-bite-delay-ratio
@export_range(0.0, 1.0, 0.05) var tutorial_bite_delay_ratio: float = 0.6

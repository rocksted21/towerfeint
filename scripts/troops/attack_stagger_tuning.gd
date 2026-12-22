extends Resource
class_name AttackStaggerTuning
## attack_stagger_tuning.gd — números do ESPAÇAMENTO DOS GOLPES (ver
## scripts/troops/troop_attack_stagger.gd) num Resource próprio, editável pelo
## Inspector sem mexer em código (regra do projeto: valor de tuning vira .tres,
## não const espalhada). Instância padrão em
## res://tuning/attack_stagger_tuning.tres.
## ver docs/notas/troops__attack_stagger_tuning.md#cabecalho

## Desliga a mudança inteira e devolve o comportamento de antes de 2026-09-07
## (todo mundo armado no mesmo ponto, sem teto por quadro). Serve pra comparar
## as duas versões lado a lado num playtest sem trocar de build.
@export var enabled: bool = true

## DESSINCRONIZAÇÃO — fração do ciclo de ataque sorteada, POR TROPA e uma vez só (ver…
## ver docs/notas/troops__attack_stagger_tuning.md#phase-jitter
@export var phase_jitter: float = 0.35

## Teto ABSOLUTO, em segundos, pro atraso acima.
## ver docs/notas/troops__attack_stagger_tuning.md#phase-jitter-max-seconds
@export var phase_jitter_max_seconds: float = 0.25

## VÁLVULA DE SEGURANÇA — quantos golpes podem COMEÇAR no mesmo quadro, no jogo…
## ver docs/notas/troops__attack_stagger_tuning.md#max-swings-per-frame
@export var max_swings_per_frame: int = 8

## PISO DE REESCANEIO — nenhuma busca por tropa (vaga, mira, bloqueio...) volta
## antes deste número de quadros. 0 desliga.
## ver docs/notas/troops__attack_stagger_tuning.md#min-frames-between-scans
@export var min_frames_between_scans: float = 4.0

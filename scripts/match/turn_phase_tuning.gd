extends Resource
class_name TurnPhaseTuning
## turn_phase_tuning.gd — números da SEPARAÇÃO ENTRE DECIDIR E ASSISTIR
## (ver scripts/match/turn_phase.gd) num Resource próprio, editável pelo
## Inspector sem mexer em código (regra do projeto: valor de tuning vira
## .tres, não const espalhada). Instância padrão em
## res://tuning/turn_phase_tuning.tres.
## ver docs/notas/match__turn_phase_tuning.md#cabecalho

## Desliga a mudança inteira e devolve o comportamento de antes de 2026-09-06
## (janela de 3s só demonstrativa + dock livre o turno todo). Serve pra
## comparar as duas versões lado a lado num playtest sem trocar de build.
@export var enabled: bool = true

## Segundos da FASE DE DECISÃO.
## ver docs/notas/match__turn_phase_tuning.md#decision-seconds
@export var decision_seconds: float = 20.0

## Abre a FASE DE DECISÃO em TODA virada, mesmo quando não há entrada nenhuma pra…
## ver docs/notas/match__turn_phase_tuning.md#always-open
@export var always_open: bool = true

## Sub-fase de LEITURA no começo da janela: durante estes segundos o mundo já está…
## ver docs/notas/match__turn_phase_tuning.md#read-seconds
@export var read_seconds: float = 0.0

## Quanto tempo o ANÚNCIO fica na tela: o véu escuro + as placas de ordem (ver…
## ver docs/notas/match__turn_phase_tuning.md#announce-seconds
@export var announce_seconds: float = 2.4

## Pausa de leitura das ordens ao começar o combate em mapas com mais de uma lane.
@export var combat_intro_seconds: float = 2.0

## Trava TODO input de ação (dock, clique no tabuleiro, menu de torre) fora da fase de…
## ver docs/notas/match__turn_phase_tuning.md#lock-actions-in-combat
@export var lock_actions_in_combat: bool = true

## SÓ COMBATE (2026-09-26): sem janela de decisão — a ordem selada começa na hora
## e a onda nova só vem com o campo limpo. ver docs/notas/match__live_orders.md#cabecalho
@export var combat_only: bool = false
## Só combate: de quanto em quanto tempo (s de jogo) a ordem guardada tenta começar.
@export_range(0.1, 2.0, 0.05) var live_scan_seconds: float = 0.25
## Só combate: a IA pensa uma jogada nova a cada N segundos, com o herói dela livre.
@export_range(0.5, 10.0, 0.5) var ai_think_seconds: float = 2.5
## Só combate: segundos de cast de toda obra (torre, evoluir, capturar, mentir...).
## 0 = a obra fecha na virada, como antes. ver docs/notas/rituals__ritual_cast_timer.md
@export_range(0.0, 30.0, 0.5) var cast_seconds: float = 5.0

## O ULTIMATE de herói anda AO CONTRÁRIO do resto do dock, igualzinho ao INTERROMPER…
## ver docs/notas/match__turn_phase_tuning.md#ultimate-combat-only
## LEGADO: mantido para compatibilidade com arquivos de tuning antigos. A regra
## atual é fixa: Ultimate só pode ser usado durante o combate e dispara no
## mesmo clique; o código não usa mais este seletor.
@export var ultimate_combat_only: bool = true

## ESPAÇO/ENTER cortam a fase de decisão pra quem já decidiu e quer ver o combate logo…
## ver docs/notas/match__turn_phase_tuning.md#allow-early-end
@export var allow_early_end: bool = true

## Margem de segurança no fim da virada para o INTERROMPER. A ordem precisa
## chegar ao host antes do anúncio da próxima virada; sem esta margem, um toque
## no último frame podia aparecer depois do "TURNO N" no online.
@export var interrupt_input_guard_seconds: float = 0.35

## O 5º SLOT DA DOCK ESQUERDA TEM DOIS DONOS (2026-09-22): VENDER na fase de
## ritual, ULTIMATE no combate — e a fase vira SOZINHA, sem o jogador tocar em
## nada. Como o ultimate dispara no mesmo clique e é um uso por partida, o slot
## nasce MORTO por estes segundos depois de cada troca: o dedo que estava
## descendo no VENDER não gasta o golpe. 0 desliga a guarda.
## ver docs/notas/ui__phase_slot_swap.md#guarda
@export var slot_swap_guard_seconds: float = 0.4

## Piso pro corte acima: nem o jogador mais apressado pula a sub-fase de
## leitura. Sem isto, apertar ESPAÇO reflexivamente no primeiro frame apaga a
## revelação antes de ela terminar de aparecer.
@export var early_end_min_seconds: float = 0.35

## AUTO-AVANÇO QUANDO NÃO HÁ O QUE DECIDIR (2026-09-06, pedido do usuário: "eu não…
## ver docs/notas/match__turn_phase_tuning.md#auto-advance-scheduled-seconds
@export var auto_advance_scheduled_seconds: float = 0.6

## ─── CUSTO NO ONLINE, LEIA ANTES DE SUBIR decision_seconds ─── A pausa da decisão é…
## ver docs/notas/match__turn_phase_tuning.md#bloco-10

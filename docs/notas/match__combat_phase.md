# Notas de `scripts/match/combat_phase.gd` e `combat_phase_tuning.gd`

<a id="cabecalho"></a>
## `cabecalho`

```
O COMBATE SEM RELÓGIO + FIM POR VIRADA (2026-09-16).

DE ONDE VEIO (palavras do usuário)
"no TD bloons por exemplo o turno só acaba quando todos os balões estouraram
ou quando eles passaram pra pontuar... no nosso jogo as tropas continuam
spawnando sem parar... quando tenho uma tropa grande e ela matou todos os
inimigos, e da minha tropa eu perdi metade, ou seja eu venci aquele turno,
porém o turno acabou e nasce um pelotão inteiro e dizima meu pelotão que
ganhou o turno anterior... é exatamente isso que tá me causando BRIGA
CENTRALIZADA no meio do mapa, fica esse efeito sanfona... deveria deixar os
turnos de combate até a última tropa viva, daí a gente tira o tempo da fase
de combate e o jogo fica pra terminar no turno 20 por exemplo."
"pq aí depois da tropa inimiga morrer a minha tropa vai ter que passar
pelas torres... acho que isso vai ser legal!!"

A REGRA
A virada não dura BEAT_LENGTH (7s). Dura até o campo LIMPAR: nenhuma tropa
viva (troop_system._group_count > 0) e nenhuma esperando na fila
(pending_troop_spawns — a leva das torres nasce com atraso escalonado, e uma
lane cheia segura reforço na fila; os dois contam como "ainda vem gente").
Quem venceu o choque no meio segue marchando e tem que atravessar as torres
do outro: pontua ou morre. Só então a virada fecha e nasce a próxima leva.

A sequência que o usuário descreveu: choque entre as levas -> sobreviventes
avançam pelas torres -> pontuam ou morrem -> próxima virada.

PISO / TETO / TRAVA
- min_seconds (5s): sem tropa nenhuma o combate ainda dura isto. É a janela
  em que o ritual do rival fica ACESO pra ser lido e INTERROMPIDO — o
  INTERROMPER é verbo de batalha (ver [[project_fase_decisao_vs_combate]]),
  e sem piso uma virada de early game sem tropa fecharia no mesmo quadro.
  (Antes eram 7s de combate fixo; 5 é o mínimo pra IA e jogador reagirem.)
- max_seconds (60s): dois pelotões se curando pra sempre acabam aqui. Neste
  encerramento forçado, filas de spawn e efeitos de morte residuais são
  descartados para não vazarem para a próxima virada; tropas vivas permanecem.
- stall_seconds (8s): assinatura do campo (posição + vida de todo mundo) que
  não muda por 8s = travou, fecha. Cobre tropa presa em canto que o teto de
  60s levaria uma eternidade pra resolver.
- settle_seconds (0.8s): o campo limpou, beat_left conta de 0,8 a zero. É
  aqui que o INTERROMPER ainda vale até interrupt_input_guard_seconds antes
  do zero — a guarda continua funcionando porque beat_left continua sendo
  "segundos até a virada fechar" nesse trecho.

COMO CONVIVE COM beat_left
Todo mundo lê game.beat_left (HUD, guarda do INTERROMPER no host e no
net_match, retrato, guia da primeira partida que zera pra forçar a virada).
Em vez de trocar a variável, CombatPhase.tick a mantém coerente:
  briga rolando   -> beat_left = BEAT_LENGTH (cheio, sem fim previsto)
  campo limpou    -> beat_left = settle_seconds e desce a zero
  zero            -> MatchLoop dispara start_beat como sempre
Fim forçado por fora (beat_left <= 0 vindo do FirstMatchCoach) é respeitado.

ONDE ELE NÃO MANDA
- Leilão aberto (capture_contest): o lance precisa de prazo conhecido, o
  painel diz "REVELA EM 4.2s" — volta ao `beat_left -= delta` de 7s.
- Antes do primeiro commit_orders (turno zero, primeira batida): relógio
  antigo (o TurnZero seta beat_left = first_beat_delay_seconds).
- enabled = false: tudo como antes, fim por relógio de parede.

FIM POR VIRADA (match_turn_limit = 20)
A partida acaba quando o COMBATE da virada 20 fechar (decidido na borda, no
MatchLoop, antes de começar a 21): quem tiver mais vida no núcleo vence,
empate se igual — a mesma tela/regra do teto de tempo
(MatchTimeLimit._finish_by_points, texto "ÚLTIMA VIRADA"). Com isso:
- MatchTimeLimit.tick deixa de olhar o relógio de parede (turn_limit_active).
- A FAIXA DE VIRADA abre na virada 15
  (ComebackLaneTuning.trigger_beat) em vez de aos 4 min.
- A trilha agressiva entra por virada (MusicManager.aggressive_threshold_beat
  = 17, mesma altura que 360s de 420s).
- A cápsula do dock diz "07/20" (MatchClockDock).
O relógio de parede (_match_elapsed_seconds) continua existindo — sondas de
debug leem — mas não decide mais nada. Isso também fecha o outro pedido:
"pausar o tempo de jogo durante a fase do player... eu posso manipular o
jogo segurando a vez quando vejo que vou perder". Sem fim por tempo, segurar
a janela não ganha nada — e o banco de tempo (decision_bank.gd) ainda cobra.
```

<a id="tick"></a>
## `tick`

```
Chamada de MatchLoop no lugar do `game.beat_left -= delta`, dentro do mesmo
`if not _clock_hold` (o ULTIMATE segura o relógio da virada como antes).
`delta` já vem escalado pelo Engine.time_scale: no 3x o combate anda 3x, e
no congelamento (INTERROMPER) não anda — _elapsed é tempo de SIMULAÇÃO.
```

<a id="field-clear"></a>
## `field_clear`

```
Vivos + fila. NÃO conta: joining_troop_visuals (corpo que ainda anda pra se
fundir ao grupo — o membro já está no grupo), fallen_troops (cadáver),
projétil em voo. Tudo cosmético. Tropa em "outro" (sugada, arrastada pro
Núcleo de Runas) continua em game.troops até sair de vez, então conta.
```

<a id="beat-progress"></a>
## `beat_progress`

```
A barra de cast do ritual (RitualLabels._project_progress_ratio) e a barra
do turno da HUD (MatchUIHud) liam (BEAT_LENGTH - beat_left)/BEAT_LENGTH — a
fração da virada. Sem fim previsto isso não existe, então: a barra enche em
cast_bar_seconds (7s, o antigo BEAT_LENGTH) e, se o campo limpou antes, o
respiro final PUXA a barra até o fim (max com o progresso do settle). O
ritual continua fechando quando a virada fecha (_advance_projects em
start_beat), a barra é só o desenho — _peak_ratio mantém ela monotônica.
No cliente online o número chega pronto no retrato ("cp_prog").
```

<a id="tuning"></a>
## `tuning`

```
enabled           true
min_seconds       5.0   piso (leitura + INTERROMPER)
max_seconds       60.0  teto de segurança (0 desliga)
stall_seconds     8.0   anti-travamento (0 desliga)
settle_seconds    0.8   respiro depois da última tropa
cast_bar_seconds  7.0   em quantos segundos a barra de cast enche (cosmético)
match_turn_limit  20    0 = volta o fim por relógio de parede
BANCADA (2026-09-16, clone APFS, orc x vampiro, IA sozinha): virada sem
tropa = 6,0s de simulação (5 + 0,8 de respiro); virada com UMA tropa solta
atravessando o campo = 20-26s (TROOP_SPEED 0,68 célula/s × 11 colunas — ela
vai até o núcleo e pontua, é o desenho); "ÚLTIMA VIRADA — venceu por pontos"
saiu na borda da 20. O que vigiar no playtest: se o piso de 5s parecer morto
no early game, e se uma tropa sozinha atravessando 16s parecer lento — aí a
resposta é torre matando, não relógio.
```

<a id="heroi-nao-segura"></a>
## o herói não segura a virada (2026-09-18)

`field_clear` ignora quem é `HeroLaneUnit.is_unit`.

O herói é uma tropa pra todo o resto do jogo, mas dois heróis sozinhos na lane
manteriam a virada aberta pra sempre — que é exatamente o problema que o
redesenho do ultimate veio resolver (*"está fazendo com que o jogo se
prolongue quando era pra ter terminado"*). Quem decide o fim é o resto do
campo; eles saem junto, por `HeroLaneUnit.withdraw_all`, chamado no mesmo
instante em que `_should_settle` vira true.

Mesmo raciocínio de `TowerMarch._field_clear_besides_walkers`.


## removido-2026-09-22

O **botão 1x/3x** (`MatchHUD.tscn#SpeedToggle`, o atalho de gamedev no rodapé) e
a **barra de tempo da virada** (`TurnBarBg`/`TurnBarFill`, os 720px no rodapé)
foram REMOVIDOS a pedido do usuário ("não usamos mais isso"). Saiu junto tudo
que só existia por causa deles:

- `game.GAME_SPEED_FAST`, `game.REVEAL_FAST_SCALE`, `game.TURN_BAR_WIDTH`
- `MatchUI._toggle_debug_speed()` e o fio do botão em `_make_ui`
- `CombatPhase.turn_bar_fraction()` (`beat_progress()` FICOU — é a barra de
  cast do ritual, ver RitualLabels._project_progress_ratio)
- `TurnPhase.window_scale()` e `TurnPhaseTuning.fast_scale`
- `DecisionBank._scale` e a chave de rede `db_sc`; `on_window_opened()` não
  recebe mais escala. O banco já contava em segundos de 1x, e a janela nunca
  acelerou — o SPEED2X só vale dentro do combate.

O que FICOU: o botão **SPEED2X** (`MatchHUD.tscn#Speed2x`, ao lado da
RightDock), `game.speed_multiplier`, `GAME_SPEED_2X` e `Speed2xVote`. E
`beat_left`/`BEAT_LENGTH`, que continuam sendo regra (combate, guarda do
INTERROMPER, Turno Zero) — só o desenho da barra saiu.

## live
2026-09-29 — `running()` depende de `_armed`, que só o HOST liga (`begin_combat` roda no BeatCycle do host).
No cliente online ele era sempre false e a carta SKILL ficava PRETA mesmo com mana. `live()` usa no cliente a
mesma leitura do `can_force_end` (beat_left do retrato > 0 e sem leilão). Quem mostra/libera toque usa `live()`;
regra de simulação (mana, spawn) continua em `running()`.

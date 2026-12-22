# Notas de `scripts/match/interrupt_final_stretch.gd`

<a id="cabecalho"></a>
## `cabecalho`

```
interrupt_final_stretch.gd — INTERROMPER FECHA NA RETA FINAL (2026-09-23).

O PROBLEMA (playtest): o INTERROMPER é o verbo do combate, e o combate acaba
quando a última tropa morre ou pontua. Dava pra esperar a última tropa
encostar no núcleo e só então interromper — o adversário não tinha como
responder, a virada fechava na cara dele. Isso troca LEITURA por REFLEXO, num
jogo de celular.

A REGRA: quando todas as tropas que ainda seguram a virada estão a até 2 grids
da linha de chegada do núcleo que atacam (o do oponente ou o seu, tanto faz), o
INTERROMPER fecha pros DOIS até a virada seguinte. Com uma tropa em campo, ela
é a última. Trava de virada: uma vez fechado, não reabre nesta virada nem se
nascer outra tropa.

O QUE ELA NÃO CANCELA: clique dado ANTES de fechar. A investida já em curso,
a interrupção pendente (herói chegou antes do ritual) e a fila do ultimate
seguem valendo — a regra pega o reflexo do último instante, não a leitura
feita a tempo. Por isso ela NÃO mora em InterruptCharges.can_spend (como o
FeintLock): o can_spend também é perguntado na RESOLUÇÃO, e lá ele derrubaria
uma investida legítima que só chegou depois.

UMA PERGUNTA, UM LUGAR — `closed()`. Quem pergunta:
  - TurnPhase.can_interrupt(): botão do dock (can_interrupt_key na dock_key
    de MatchUIHud -> apaga com o cinza de DockRelightLayer.locked()), clique
    (OrderPlanning._select_action), pulso do botão (TurnPhaseDock), aviso do
    blefe (InterruptLockNotice) e a aula da 1ª partida — todos já perguntavam
    pro can_interrupt, então concordam sozinhos;
  - NetMatch, na chegada da intenção do cliente (o host é quem decide);
  - AIInterruptWatch (a IA também não morde na reta final).

ONLINE: só o host varre o campo. A virada em que fechou (`ifs_beat`) vai no
retrato; o cliente só compara com a virada atual. Há uma janela de latência
em que o botão do cliente ainda está aceso e o host já fechou — o clique é
recusado em silêncio no host (o cliente vê "INTERROMPER enviado." e nada
acontece). Não testado ao vivo.
```

<a id="closed"></a>
## `closed`

```
Compara a virada da trava com a virada atual: vira falso sozinho quando a
próxima virada começa, sem ninguém precisar limpar nada (host e cliente).
```

<a id="tick"></a>
## `tick`

```
FPS (regras 1 e 3 do CLAUDE.md): a varredura de game.troops NÃO roda por
quadro. Olha o campo a cada `final_stretch_scan_seconds` (0,5 s de JOGO =
2x por segundo em 1x). Ela sai na PRIMEIRA tropa fora da reta final, que no
combate é quase sempre a primeira da lista — então quase todo passe é O(1).
Depois de fechar, nem isso: `closed()` corta o tick.

Relógio de JOGO e não de parede: a reta final é medida em células, e a tropa
anda células por segundo de jogo. No 3x (solo) isto vira 6 olhadas por
segundo real — ainda há margem para a tropa avançar entre duas olhadas. Custo
desprezível pelo motivo acima.

Só roda com o CombatPhase armado (combate sem relógio): fora dele o turno não
acaba "na última tropa" e a regra não tem sentido.
```

<a id="field-on-final-stretch"></a>
## `_field_on_final_stretch`

```
"Toda tropa que ainda segura a virada já está na reta final?"

Com UMA tropa em campo isto é exatamente a regra pedida. Com duas chegando
juntas no mesmo núcleo, fecha também — o mesmo reflexo de último instante
existia ali, e esperar uma delas pontuar não mudaria nada pro adversário.
Qualquer tropa longe (uma defensora parada no meio, uma leva ainda na fila de
nascimento) mantém aberto.

Quem conta, igual a CombatPhase.field_clear (a mesma definição de "a virada
ainda está viva"):
  - tropa viva (_group_count > 0);
  - herói em campo (HeroLaneUnit) só enquanto holds_turn;
  - pending_troop_spawns e efeitos de fim de turno pendentes = ainda não é a
    última.

A RÉGUA, em CÉLULAS (nunca pixel):
  - tropa do campo: distância em colunas até a linha de chegada,
    TroopPathing._score_goal_x (= CoreHitbox.near_edge_column), no sentido
    da marcha. Colada no HitBox (TroopCoreApproach) a distância é 0.
  - CORREDOR da faixa de virada: o resto da rota inteira até o núcleo
    (TroopRunnerRoute.cells_to_finish). O x dele sozinho mente — ele desce
    pelo flanco por fora e encosta pelas costas do núcleo.
  - saqueador voltando pra base (HeroLooter.is_returning): não ataca núcleo
    nenhum, nunca está na reta final.

`final_stretch_cells` é medido em células antes da linha de chegada; o valor
atual é 2.0, então a trava começa quando todas as tropas estão a até 2 grids
da linha do núcleo.
```

<a id="aviso"></a>
## O aviso (2026-09-23)

```
A caixa ao lado do INTERROMPER (InterruptLockNotice, a mesma do "OU BLEFA, OU
INTERROMPE!") aparece automaticamente quando a trava fecha, com a frase
"NÃO DÁ MAIS / PRA INTERROMPER" (`interrupt_stretch_text`, em duas linhas).
O cliente faz o mesmo ao receber o estado fechado no retrato do host. Tocar no
botão depois continua podendo chamar a mesma caixa.
```

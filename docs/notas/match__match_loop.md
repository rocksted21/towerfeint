# Notas de `scripts/match/match_loop.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
O _process DA PARTIDA — extraído de arcane_feint_match.gd em 2026-09-06 (ver
REFACTOR_NOTES.md). Só mudou de arquivo: os portões de cliente/turno zero/
menu online/congelamento, a ordem fixa dos ticks de simulação e o disparo da
virada. `arcane_feint_match._process` virou um repasse de 1 linha.

Regras de sincronia do ONLINE continuam valendo AQUI (ver o checklist no
CLAUDE.md do projeto): o cliente sai cedo em client_process, o host chama
host_stream em TODO caminho de saída, e Engine.time_scale == 0 mata a Fusion.
```

<a id="hold-turn-deadlines"></a>
## `_hold_turn_deadlines`

```
EMPURRA OS PRAZOS DO TURNO enquanto o ultimate segura o relógio.

BUG que isto conserta (2026-09-07, relato do usuário depois do ult do Zarak:
"na wave seguinte as tropas dele não nasceram, apenas na próxima... e ele
começou a construir torres no turno de combate"). A causa é minha, do dia
anterior: eu parei o `beat_left` durante o golpe, mas a JANELA DE DECISÃO não
corre em beat_left — ela corre em relógio de PAREDE (reveal_started_ms /
reveal_until_ms, ver TurnPhase.elapsed/decision_left). Com um dos dois
parado e o outro andando, os dois saem de fase: a janela vencia no meio do
golpe, a virada de turno não vinha junto, e a IA acabava agindo na fase
errada (construir é ação de DECISÃO) enquanto o nascimento de tropa, que
acontece na virada, ficava pra depois.

Empurrar os DOIS carimbos pela frente pelo mesmo delta congela a janela sem
mexer em nada mais: `elapsed()` (agora - started) e `decision_left()` (until
- agora) ficam parados no valor em que estavam, e o online continua
sincronizando normal (o host manda os dois recalculados, ver
NetMatch._apply_freeze_window).
```

<a id="bloco-3"></a>
## `bloco-3`

```
CONGELAMENTO DO DESENHO — ver scripts/fx/world_animation_gate.gd. Antes
do early-return do cliente DE PROPÓSITO: os dois lados param a lane no
mesmo momento (o cliente nunca mexeu em Engine.time_scale, então as
tropas dele animavam durante a janela enquanto as do host ficavam
paradas). Idempotente — só varre a cena quando o estado muda.
```

<a id="ultimate-scene"></a>
## `_ultimate_scene`

```
O ULTIMATE SEGURA O RELÓGIO (2026-09-07, pedido do usuário: "quando está
ultando, vamos fazer o tempo do cronômetro PARAR, e só voltar a contar
depois que terminar o ult — isso porque o ult está ficando às vezes entre
um turno e outro").

O golpe é uma CENA: câmera em cima do herói, tarjas, o dock travado. Um
show de vários segundos correndo por cima do relógio de parede fazia a
virada de turno cair no meio dele — o jogador voltava do espetáculo já em
outra rodada, sem ter decidido nada. A chegada já parava o mundo inteiro
(congelamento dramático); agora o RESTO do golpe também para o que é
relógio: o cronômetro da partida, o teto de tempo, a faixa de virada e a
barra do turno.

O mundo continua andando (tropas marcham, torres atiram, o golpe acerta) —
quem para é só a CONTAGEM. É a mesma distinção que o menu de opções já
fazia, com o mesmo pause_clock.
```

<a id="bloco-5"></a>
## `bloco-5`

```
Mesmo lugar e mesmo motivo do tick acima: relógio de PAREDE, tem que
correr mesmo numa batida parada. Vem depois da faixa de propósito — ela
segura o tempo durante o evento, e o teto respeita isso (ver
MatchTimeLimit.tick).
```

<a id="bloco-6"></a>
## `bloco-6`

```
Antes do "if game_over": mesmo se a partida terminar NO MEIO do
congelamento da relíquia, a câmera/véu precisam voltar ao repouso —
ritual_system._thaw() (chamado logo abaixo) zera freeze_kind sem passar
por aqui de novo.
```

<a id="online-event-stage"></a>
## `_online_event_stage`

```
CHEGADA DE EVENTO (ver scripts/events/event_stage.gd): o cartaz "EVENTO"
segura o mundo antes de a janela de aviso abrir, e no online ele para
pelo mesmo portão manual que a janela — nunca por Engine.time_scale, que
mata a Fusion.
```

<a id="bloco-8"></a>
## `bloco-8`

```
`pulsing()`: PULSO DE REDE (2026-09-06, ver scripts/net/
net_freeze_pulse.gd). Um punhado de quadros por segundo em que o
time_scale destrava só pra Fusion do host escoar a fila — sem isto a
conexão morria dentro da janela de decisão de 20s. Eles continuam
entrando AQUI, no bloco parado: o mundo (virada, tropas, barras) não
anda num quadro de rede. Foi por isso que o portão deixou de ser só
"o tempo está zerado?".
```

<a id="bloco-9"></a>
## `bloco-9`

```
Parado de vez: nada avança (nem barra de cast, nem tropa, nem a
virada) — só o desenho continua rodando pra mostrar o instante
parado, e os efeitos do cancelamento, que contam tempo real e são
o único movimento permitido aqui.
```

<a id="bloco-10"></a>
## `bloco-10`

```
A HUD continua respondendo: a pausa é longa o bastante pro
jogador clicar numa ação, e sem isso o clique dele só apareceria
na tela depois dela — parecia clique perdido. Vale em dobro na
revelação, que existe justamente pra ele PENSAR a próxima jogada.
VOLTA PRO CANTINHO (ver scripts/heroes/hero_homecoming.gd): o
herói que acabou o ritual não fica plantado em cima dele a fase
de decisão inteira. É a ÚNICA coisa que anda com o tempo parado.
```

<a id="bloco-11"></a>
## `bloco-11`

```
ver arcane_feint_match_notes.md → nota-128-ainda-descendo-a-rampa-da-c-mera
`event_stage.holding_time()`: a revelação das ordens não pode começar por
baixo do cartaz "EVENTO" — ela abre um congelamento próprio ("reveal") e
o jogador perderia a chegada do evento inteira. Ela volta a tentar sozinha
no quadro seguinte, é só o portão fechar (mesmo comportamento que o
congelamento dramático já dava a este trecho).
```

<a id="beat-left-vs-resolve-pending"></a>
## `beat-left-vs-resolve-pending`

```
NÃO comece a virada N+1 com o commit_orders() da N ainda pendente
(2026-09-10, bug relatado pelo usuário: apagão às vezes chegava um turno
atrasado — quase sempre no 2º/3º apagão — e o atordoamento por morder
blefe ora durava 2 viradas, ora nenhuma).

O relógio fixo da virada (`beat_left`, decrementado logo abaixo
independente de `beat_resolve_pending`) não esperava a virada anterior
FECHAR de verdade. Se a revelação/freeze/leilão/dual-confirm segurasse
`commit_orders()` por mais tempo que BEAT_LENGTH, `beat_left` zerava de
novo e chamava `start_beat()` da virada seguinte — cujo `conclude_beat()`
reseta `beat_resolve_pending = false` (beat_cycle.gd) ANTES que o
`commit_orders()` da virada anterior tivesse rodado.

Dois efeitos, mesma causa:
- `_deploy_blackout_if_due()` só roda dentro de `commit_orders()`
  (beat_cycle.gd) — ficava pendurado até o `commit_orders()` atrasado
  finalmente rodar, só que aí `game.beat` já tinha avançado: o apagão
  saía carimbado com a virada ERRADA (a de baixo), um turno tarde. Pior
  no 2º/3º apagão porque a partida já tem mais interromper/leilão/feint
  disputando a mesma janela de congelamento.
- `apply_feint_bite`/`apply_feint_missed` (hero_stun.gd) leem `game.beat`
  na hora da mordida — se a virada avançou "dobrado" sem o commit_orders()
  do meio, o alvo do atordoamento nascia contra um `game.beat` que não
  era mais o que o jogador via na tela, dando ora 2 viradas de castigo,
  ora nenhuma.

Fix: `start_beat()` só dispara quando `beat_left <= 0.0` E a virada
anterior já fechou (`not game.beat_resolve_pending`). O relógio pode ficar
negativo enquanto espera — ele soma BEAT_LENGTH de novo assim que dispara,
então não acumula atraso além do necessário pra terminar o que estava
pendente.
```

<a id="reta-final"></a>
## `interrupt_final_stretch.tick` (2026-09-23)

```
Logo depois do CombatPhase.tick e dentro do mesmo `if` (nem na janela de
decisão, nem com o relógio segurado pelo golpe). O tick só olha o campo a
cada 0,5 s de jogo — ver docs/notas/match__interrupt_final_stretch.md#tick.
O cliente online sai do laço antes daqui: quem varre é só o host.
```

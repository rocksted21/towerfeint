# Notas de `scripts/ui/match_ui_hud.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
match_ui_hud.gd — a HUD POR FRAME (quebra de MatchUI.gd, 2026-09-09). O
`_update_ui` que roda todo quadro (ouro, cargas, barras, estado dos botões),
a vinheta vermelha quando o núcleo apanha e os textos curtos que resumem o
que cada lado está fazendo.
```

<a id="bloco-2"></a>
## `bloco-2`

```
FASE DO TURNO (2026-09-06, ver scripts/match/turn_phase.gd). Fica AQUI, e
não no _process da partida, porque este é o único ponto por onde host e
cliente passam todo quadro: o _process do host tem meia dúzia de `return`
antecipados (menu pausado, congelamento dramático, turno zero) e o
cliente nem chega na parte de simulação — mas todos chamam _update_ui
antes de sair. É tick() quem detecta a borda decisão -> combate.
```

<a id="bloco-3"></a>
## `bloco-3`

```
CHEGADA DE EVENTO (ver scripts/events/event_stage.gd): avança cartaz ->
janela -> saída. Aqui pelo mesmo motivo do turn_phase acima — é o único
ponto por onde host e cliente passam TODO quadro, inclusive com o mundo
parado (e a chegada de evento acontece inteira com o mundo parado).
```

<a id="bloco-4"></a>
## `bloco-4`

```
NENHUM dos dois docks mostra mais OURO ou VIDA (2026-09-06). Os números
do adversário já tinham saído em 2026-09-04 pra placa do herói dele; o
usuário pediu o mesmo do lado de cá — "tirar o ouro da dock e botar no
meu herói, igual fica o do P2, pra ficar simétrico; tá estranho olhar
pro ouro do P2 e depois pro meu herói e não ter nada". Agora os dois
lados leem a MESMA plaquinha em cima da MESMA cabeça (ver
scripts/heroes/hero_status_pip.gd e status_pip_enemy_only em
hero_nameplate_tuning.gd), e o dock só tem BOTÃO.

A vida saiu junto porque o NÚCLEO voltou pro tabuleiro: a barra de vida
já está desenhada no campo, e o número repetido no rodapé do dock era a
terceira cópia da mesma informação.

O rótulo "BATIDA NN" saiu da HUD antes disso (2026-08-22, ilegível no
celular); desde 2026-09-01 o número da virada mora ao lado do cronômetro
(hoje no topo do dock direito, ver scripts/ui/match_clock_dock.gd, que lê
game.beat direto — sem depender de nenhum rótulo daqui), e o ANÚNCIO da
virada é um cartaz próprio no meio da tela (match_beat_flight.gd).

O susto de dano continua: a vinheta vermelha da tela inteira, que lê o
mesmo pulso que o número lia.
```

<a id="bloco-5"></a>
## `bloco-5`

```
Durante a FASE DE DECISÃO o mundo está parado e esta barra fica CONGELADA
no lugar — duas barras na tela, uma andando (a da placa de fase) e uma
imóvel, lê como bug. Apaga a imóvel: o único relógio que vale naquele
momento é o da decisão, e ele mora na placa (ver turn_phase_banner.gd).
```

<a id="reveal-hint"></a>
## `reveal_hint`

```
Temporizador do leilão: é o mesmo relógio da virada (beat_left) — o
leilão sempre revela no início da próxima batida, então mostrar
quanto falta pra ISSO é mostrar quanto falta pro leilão. Pedido do
usuário 2026-08-24.
```

<a id="phase-locked"></a>
## `phase_locked`

```
FASE DE COMBATE (2026-09-06, ver scripts/match/turn_phase.gd): os botões
ficam APAGADOS mas CLICÁVEIS. `disabled` seria o reflexo óbvio e está
errado: um Button desabilitado não emite `pressed`, e sem esse sinal o
clique do jogador no meio da luta não teria como ser GUARDADO (ver
TurnPhase.buffer) — ele voltaria a ser um clique perdido, que é
exatamente o que o buffer existe pra consertar. Quem recusa/guarda é o
handler (_select_action / _on_tower_slot_pressed); o véu aqui é só a
leitura visual de "não é a hora", pra não ler como botão quebrado.
```

<a id="can-interrupt-now"></a>
## `can_interrupt_now`

```
INTERROMPER lê ao CONTRÁRIO do resto do dock (ver TurnPhase.can_interrupt):
aceso durante a batalha, apagado na janela de decisão. É o sinal visual
mais importante da tela nova — é ele que ensina, sem tutorial, que a
batalha tem uma jogada e que ela é essa.
```

<a id="bloco-9"></a>
## `bloco-9`

```
...e agora também precisa ter CARGA (2026-09-06). Um botão aceso que
recusa o clique é pior que um botão apagado: o jogador aprende que o
INTERROMPER "às vezes não funciona" em vez de aprender que ele tem
munição contável.
```

<a id="action-armed"></a>
## `action_armed`

```
Feint continua "aceso" durante o sub-passo de escolher o arquétipo
(selected_action vira "feint_tower", ver
tower_system._start_tower_feint) — senão o botão apaga bem na hora
em que o jogador mais precisa saber que ainda está blefando.
```

<a id="action-cost-label"></a>
## `action_cost_label`

```
O número do chip de custo era FIXO na cena (MatchHUD.tscn escrevia
"10"/"30"/"30"/"30" e ninguém nunca atualizava). Passou a ser escrito
aqui em 2026-09-04, quando o custo das ações virou degrau por virada
(ver EconomyTuning): sem isto o botão mostraria 30 enquanto a ação já
cobra 45. Mesmo laço por quadro que os arquétipos de torre já usam.
```

<a id="bloco-12"></a>
## `bloco-12`

```
A faixa de buff/debuff de TROPA (por time, no rodapé ao lado de cada dock)
foi removida em 2026-09-08 — "no meio do quebra-pau eu nem olho pra isso, eu
vejo na tela o que tá acontecendo". Só ficou o buff PERMANENTE (célula de
atributo, _update_hero_buff_row acima). Código guardado inteiro em
scripts/ui/_backup/troop_status_strip_2026-09-08.gd.txt, com instruções de
como recolocar (aqui + nos nós TroopStatus* de MatchHUD.tscn).
```

<a id="update-core-hit-vignette"></a>
## `_update_core_hit_vignette`

```
Sangria vermelha nas bordas quando o núcleo do time LOCAL leva dano. Lê o
mesmo estado de pulso que o número de vida do dock lia (game._pulse_core) e
joga no alpha do nó CoreHitVignette da HUD. Desde 2026-09-06 ela é o ÚNICO
susto de dano na HUD: o número saiu do dock (o núcleo voltou pro tabuleiro
e a plaquinha do herói mostra a vida), então esta vinheta virou a coisa que
avisa "você tomou".
```

<a id="local-team"></a>
## `local_team`

```
ORDEM PRÉ-MARCADA (pedido do usuário 2026-08-31): esta linha recalcula
todo frame (ver _update_ui), então basta comparar contra o ouro atual —
sem precisar guardar nenhum estado "aguardando" à parte. Passa a mostrar
o progresso pro custo (X/Y) até o saldo cobrir; a partir daí volta ao
texto de sempre.
Ouro do TIME LOCAL: online, quem lê esta linha pode ser o cliente, que
joga de vermelho (ver NetMatch._seal_client_preview, que sela a prévia
dele nos mesmos campos). Fora de online _local_build_team() é "blue" e
nada muda.
```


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


## interrupt-pips-overlay

2026-09-26 (relato do usuário: "resquícios do botão de interromper em cima
do PASSAR no P2 — ficou a barrinha de carga e o número"). A linha 88-101
já apagava o BOTÃO do INTERROMPER quando o anel está aberto e o PASSAR
acende (`dockless and reveal_active`) — mas `InterruptChargeDockPips`
(a barra de recarga + "2/2") nasce como IRMÃO do botão, não filho
(`InterruptChargeDockPips.apply`, comentário "IRMÃO do botão, não filho:
a tonalidade cinza de botão desabilitado não deve apagar a leitura do
estoque"), então `interrupt_btn.visible = false` nunca o alcançava.

Só aparecia colado em cima do PASSAR no lado VERMELHO porque o canto do
PASSAR espelha pra o lado do tabuleiro do time local
(`reveal_skip_button._corner_layout`, ver
`ui__reveal_skip_button.md#lado-do-canto`): pro AZUL o PASSAR ocupa a vaga
do ULTIMATE (canto esquerdo), que já é escondida por outro caminho
(`PhaseSlotSwap.shows_sell`); pro VERMELHO o PASSAR ocupa o canto DIREITO
— o mesmo canto físico onde o INTERROMPER (e o selo dele) sempre moram
(`DocklessHud._place_interrupt`, sem espelho por time). Fix: busca o
irmão `InterruptChargePipsOverlay` pelo nome e replica o mesmo `visible`
do botão.

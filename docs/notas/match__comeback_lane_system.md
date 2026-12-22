# Notas de `scripts/match/comeback_lane_system.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

> **Atualização 2026-09-15:** a faixa não tem produção independente. Quando
> abre ao norte ou ao sul, cada reforço das torres da zona adjacente continua
> entrando no campo central e também ganha uma cópia na faixa nova. A zona
> oposta continua alimentando só o campo. Os trechos abaixo que descrevem
> portais e bônus do Altar são registro histórico da implementação removida.

> **2026-09-13:** a arte dos portais foi REMOVIDA. A faixa instanciava
> `NucleoP1.tscn`/`NucleoP2.tscn` nas duas bordas e, com o zoom out da
> revelação, a tela mostrava dois pares de núcleo. Ficaram só os núcleos do
> mapa. As âncoras `portal-scenes`, `spawn-portal-nodes` e `pulse` abaixo são
> HISTÓRICO; `portal_pulse_fx.gd` ficou sem uso.

<a id="cabecalho"></a>
## `cabecalho`

```
comeback_lane_system.gd — mecânica "FAIXA DE VIRADA" (2026-09-01, pedido do
usuário: partida empatada no late game precisa de mais uma via de pressão pra
não travar). O gatilho atual é aos 4 minutos (240 segundos).

Depois de TUNING.trigger_seconds de relógio de PAREDE (ver
game._match_elapsed_seconds), o mapa GANHA STRIP_ROWS fileiras novas de um
lado só — norte OU sul, sorteado na hora — e a câmera afasta pra mostrar.
Nunca os dois lados juntos: o usuário testou visualmente e com os dois a
câmera fica longe demais / o sprite pequeno demais.

── ESTA MECÂNICA É DO CAMPO ÚNICO (cena2), NÃO DO MAPA CLÁSSICO ──
Ela nasceu (2026-09-01, mais cedo no mesmo dia) escrita em cima das lanes
clássicas — TOP_LANE/FOOTER_LANE/footer_lane_active/top_lane_active. Aquilo
nunca rodou no jogo de verdade: a única cena que se joga é cena2.tscn, que
roda com `wide_central_lane = true`, e nesse mapa as fileiras 0 e 7 já são
ZONA DE CONSTRUÇÃO — não sobra flanco pra abrir, e o próprio
map_layout._apply_map_layout desliga footer/top_lane_active. Reescrita
inteira aqui em cima da geometria que cena2 realmente usa (FIELD_LANE /
FIELD_SPAN / WIDE_TOWER_ROWS). O sistema de lanes clássicas NÃO É TOCADO
por este arquivo — em mapa clássico esta mecânica simplesmente não liga
(ver a guarda `wide_central_lane` em tick()).

── GEOMETRIA ──
O campo único já usa as 8 fileiras inteiras (0-1 zona norte, 2-5 campo de
combate, 6-7 zona sul), então a faixa nova não tem como sair de dentro do
tabuleiro: ela é acrescentada PRA FORA, além da zona de construção do lado
sorteado. Nenhum índice de fileira existente se move — a faixa norte usa
fileiras negativas (-2, -1) e a sul as fileiras 8 e 9. Assim torre, herói,
terreno e câmera de todo o resto do mapa continuam exatamente onde estavam;
o que muda é só o limite jogável (game.min_active_row / game.inactive_row).

  faixa NORTE:  fileiras -2 e -1, logo acima da zona de construção norte
  faixa SUL:    fileiras  8 e  9, logo abaixo da zona de construção sul

A faixa é UMA lane só (id = a fileira de cima dela, mesmo padrão de
FIELD_LANE) com STRIP_ROWS fileiras de área — a tropa espalha dentro dela
pelo mesmo `wide_offset` 0..1 do campo, só que sobre LANE_SPAN fileiras em
vez de FIELD_SPAN (ver game._lane_row_span, fonte única dessa conta).

A faixa fica ATRÁS das torres da zona daquele lado, e isso é de propósito:
quem construiu lá já defende a faixa de graça (o alcance quadrado das torres
alcança as fileiras novas sem nenhum código a mais, ver
tower_geometry._tower_range_rect), e quem não construiu daquele lado
descobre o flanco aberto.

── O PORTAL ──
Cada lado ganha um PORTAL na faixa, na borda dele (coluna 0 pro azul,
COLS-1 pro vermelho, ver portal_cell). Ele despeja tropa na faixa TODA
BATIDA, de graça, sozinho, pros dois lados — a faixa é um fluxo constante,
não um recurso que se compra.

Foi a segunda tentativa. A primeira (2026-09-01, de manhã) era o oposto: a
faixa só enchia gastando ouro, numa ordem de ritual em que o herói andava até
o portal e canalizava. O usuário jogou e vetou — "não está bom ter que ficar
colocando dinheiro ali pra ter respawn naquela lane, acho que devemos deixar
ela fluida sempre; se a gente quiser, a gente profana o núcleo do oponente".
Ele está certo pelo motivo que a mecânica existe: a faixa nasceu pra
DESTRAVAR uma partida empatada, e cobrar por ela punha o preço mais alto
justamente em quem está sem ouro, ou seja, em quem está perdendo.

O botão de decisão mudou de lado junto: em vez de PAGAR pra abrir o seu
fluxo, você PROFANA o portal do inimigo pra fechar o dele (ordem "profane"
de sempre — ver tower_system._is_profanable_tower, que passou a aceitar o
portal inimigo). Continua sendo herói andando até lá e canalizando, continua
custando game.PROFANAR_COST, continua interrompível. A diferença é que agora
a ação é ofensiva e opcional, em vez de um pedágio obrigatório.

O portal NÃO é o núcleo: o núcleo é o alvo de vitória/derrota, mora fora do
grid (game.CORE_POS_*), não tem arte no mundo e não abre menu nenhum. A arte
do PORTAL é cena do usuário — ver PORTAL_SCENES logo abaixo.

── QUEM ENCHE A FAIXA ──
  1) Os dois PORTAIS, toda batida, de graça. O que sai de cada um é uma
     FRAÇÃO do que as torres daquele time acabaram de mandar pro campo na
     mesma batida (TUNING.portal_share_of_tower_spawn, metade por padrão),
     aplicada TIPO A TIPO: 4 porrada + 2 alcance no campo → 2 porrada + 1
     alcance na faixa (ver _tick_portal_spawn / last_beat_tower_spawns_by_
     type). O spawn do campo NÃO é dividido, a faixa é tropa a mais. Assim a
     faixa escala com a partida E espelha o exército que o jogador de fato
     construiu — quem fez torre de vampiro vê zumbi entrando lá. A ESPECIAL
     fica de fora por padrão (TUNING.portal_includes_special).
  2) O dono do Altar (torre neutra) ganha corpos EXTRA no portal dele
     (TUNING.neutral_tower_reinforcement_per_beat) — motivo novo pra disputar
     o Altar perto do fim de jogo, quando ele só dava bônus de marcha.
As torres da zona continuam alimentando SÓ o campo (o pool de reforço delas é
fixo em [FIELD_LANE], ver tower_geometry._tower_reinforcement_lane_pool): a
faixa é do portal, o campo é das torres.

Números (segundos pro gatilho, zoom da câmera) moram em TUNING
(res://tuning/comeback_lane_tuning.tres) — Resource
editável pelo Inspector, não const espalhado (regra do projeto). NENHUM
destes números foi jogado/testado ainda — são chutes de partida. Pra bater o
olho sem esperar 4 minutos, ver o botão de DEBUG da tela de herói
(MatchConfig.debug_start_beat).

── ONLINE ── (2026-09-03: passou a existir de verdade)
Antes disto a faixa ficava FORA do online, e isso era pior do que parecia:
tick() só roda no host, então numa partida longa (a faixa abre aos 4min) o
TABULEIRO DO HOST CRESCIA E O DO CLIENTE NÃO — chão, fileiras, portais e
enquadramento de câmera diferentes dos dois lados.

A sincronização não manda geometria: manda a DECISÃO. Tudo que a faixa faz
(lane_row, min_active_row/inactive_row, troop_lanes, portais, câmera) é
derivado de UM bit — `open_north`, sorteado em _pick_side. Então o retrato
carrega só {aberta?, norte?, fase} e o cliente roda o MESMO _open() local,
chegando exatamente no mesmo tabuleiro. Ver open_from_host/client_tick
aqui embaixo e net_match.build_snapshot/_apply_snapshot.

O que continua host-only: o relógio que decide QUANDO abrir (_should_trigger),
o congelamento do tempo (Engine.time_scale — no cliente ele vem pelo
retrato, ver NetMatch._apply_freeze_window) e o spawn de tropa pelo portal
(tropa é estado, chega pronta no retrato).
```

<a id="strip-rows"></a>
## `STRIP_ROWS`

```
Quantas FILEIRAS a faixa nova acrescenta ao tabuleiro ("2 fileiras a mais",
pedido do usuário). É geometria do mapa, não número de balanceamento — por
isso fica aqui e não no .tres: mudar isto muda o enquadramento da câmera, o
desenho do chão e o espalhamento da tropa juntos.
```

<a id="portal-scenes"></a>
## `PORTAL_SCENES`

```
Arte de cada portal — cena do usuário, uma por time (ver
_spawn_portal_nodes). O nome "Nucleo*" é herança de um mal-entendido do dia
em que elas nasceram (iam ser os núcleos) e ficou por pedido dele, que já
estava editando os arquivos. O que elas são de fato é a torre de spawn da
faixa.

O jogo só INSTANCIA e posiciona: o desenho, o tamanho e a animação são da
cena. O único estado que o código pinta por cima é a profanação (X +
contagem, ver comeback_lane_draw.gd) — assim a cena não precisa prever
nenhum estado de jogo.
```

<a id="lane-span"></a>
## `LANE_SPAN`

```
Quantas fileiras 1.0 de `wide_offset` vale DENTRO da faixa (ver
game._lane_row_span). STRIP_ROWS fileiras de área = STRIP_ROWS - 1 de
amplitude, mesma relação que FIELD_LANE/FIELD_SPAN tem no campo (4 fileiras
de área, 3 de amplitude). Escrito à mão, e não como `STRIP_ROWS - 1`, porque
const de GDScript não aceita conversão de tipo em expressão — se STRIP_ROWS
mudar, este número muda junto.
```

<a id="reframe-seconds"></a>
## `REFRAME_SECONDS`

```
Segundos do movimento de câmera que revela a faixa. Não é enfeite: o mapa
inteiro muda de escala, e cortar direto pro zoom novo faz o jogador perder
onde as coisas estavam. Anima o PAR DE REPOUSO da câmera (ver
game.camera_base_position/zoom) porque é dele que todo mundo parte —
MatchUI._update_event_dim_and_zoom, o zoom da relíquia e a ultimate do herói
voltam pro repouso, então animar o repouso é a única forma de o movimento
não brigar com eles.
```

<a id="phase-closed"></a>
## `PHASE_CLOSED`

```
── FASES ──
O evento não é instantâneo: ele PARA o jogo, explica, e só então muda o
mapa — com o jogo ainda parado (pedido do usuário 2026-09-01: "faça o
timestop que já temos, e uma janela de aviso com botão de OK... ao dar ok,
continue com a afastada da câmera, a criação da lane, mas isso ainda deve
estar com o TIMESTOP ativado, pro player entender o que tá acontecendo").

  CLOSED    nada aconteceu ainda; tick() só olha o relógio.
  ANNOUNCE  Engine.time_scale = 0 e o modal de aviso na tela. Quem devolve
            o controle é MatchUI._finish_dual_confirm_if_ready, chamando
            on_intro_confirmed() — no OK do jogador OU no estouro dos 7s.
  REVEAL    modal fechado, jogo AINDA parado: a faixa já existe no mapa e a
            câmera está afastando até ela. Termina em _finish_reveal().
  OPEN      faixa aberta e jogo andando de novo.

`active` (a faixa existe no mapa?) é coisa diferente da fase: ele vira true
no começo de REVEAL, porque a partir daí o desenho, o portal e as fileiras
novas já são reais — só o TEMPO é que ainda não voltou.
```

<a id="open-beat"></a>
## `open_beat`

```
A VIRADA em que a faixa abriu de verdade (ver _open() — roda igual nos dois
lados, host e cliente, então não precisa de campo novo no retrato: `active`
já viaja, `game.beat` já viaja, e os dois já concordam em quando isso
acontece). -1 enquanto fechada. Usado por MapEventSystem._schedule_late_
game_cell (2026-09-08, pedido do usuário: "o terceiro evento [de célula]
tem que ocorrer durante a fase da lane adicional, uns 3 turnos depois que
ela aparecer") pra ancorar a 3ª janela da célula NA FAIXA de verdade, não
num turno fixo chutado.
```

<a id="reveal-started-ms"></a>
## `_reveal_started_ms`

```
Relógio da revelação em MILISSEGUNDOS DE PAREDE (Time.get_ticks_msec), não
em delta: a revelação inteira roda com Engine.time_scale = 0, onde o delta
do _process chega ~0 e um contador em segundos de jogo nunca andaria.
Mesma escolha do congelamento dramático (ver game.freeze_until_ms).
```

<a id="owns-row"></a>
## `owns_row`

```
Esta FILEIRA pertence à faixa de virada? A faixa ocupa
[lane_row, lane_row + STRIP_ROWS) nos dois lados (no norte lane_row é
negativo, no sul é >= game.ROWS). Fonte única pra game._is_lane_row,
game._nearest_lane e o desenho.
```

<a id="holding-time"></a>
## `holding_time`

```
O evento está segurando o tempo agora (aviso na tela OU revelação rolando)?
Engine.time_scale é global do MOTOR: sair da partida no meio do evento sem
devolver o tempo deixaria o menu inteiro congelado (ver
arcane_feint_match._exit_tree, mesma rede das outras pausas).
```

<a id="tick"></a>
## `tick`

```
Chamado 1x por frame de arcane_feint_match._process (só no host — cliente
online só aplica o retrato que o host manda, ver net_match.client_process).
Roda ANTES de qualquer corte por congelamento no _process, de propósito: a
fase REVEAL acontece justamente com o jogo parado.
```

<a id="bloco-12"></a>
## `bloco-12`

```
CLIENTE online não decide nada aqui: quem abre a faixa é o host (ver
open_from_host). Sem esta guarda o relógio de _should_trigger correria
nos dois lados e a faixa podia abrir sozinha no cliente, num sorteio de
lado diferente do host.
```

<a id="bloco-13"></a>
## `bloco-13`

```
Reafirma o congelamento todo frame enquanto o aviso está de pé. O
usuário reportou o jogo ANDANDO com o aviso na tela; Engine.
time_scale é global do motor e vários sistemas o devolvem pro
repouso (ver _thaw, _toggle_game_speed, o tutorial). Escrever zero
aqui é barato e fecha a porta pra qualquer um deles.
```

<a id="bloco-14"></a>
## `bloco-14`

```
Não entra POR CIMA de outra pausa. O modal do evento zera o time_scale
igual o leilão e a 1ª relíquia fazem; abrir dois ao mesmo tempo faz um
devolver o tempo que o outro acabou de tirar (mesmo bug que
reveal_phase._begin_order_reveal já se protege desde 2026-08-31).
```

<a id="announce-at-beat-start"></a>
## `announce_at_beat_start` — o aviso entra no COMEÇO DA VIRADA (2026-09-17)

Pedido do usuário: *"o aviso de abertura de nova lane deve ser avisado no
começo do turno do player antes dele decidir a ação do turno"*.

Antes o `tick()` disparava o aviso pelo relógio, no meio do combate — e a
`_should_trigger` até recusava entrar durante a janela de decisão
(`reveal_active`), então o jogador sempre via a faixa DEPOIS de já ter
decidido. Agora `tick()` não dispara mais nada na fase CLOSED: quem chama é
`BeatCycle.start_beat`, logo antes de `_begin_order_reveal`. Com o aviso de
pé, a revelação não abre (`dual_confirm_kind` cheio) e a virada cai em
`reveal_pending_pause`; `match_loop` reabre a janela quando o aviso fechou e
a câmera assentou (`not holding_time()`). Ordem final: aviso → OK → câmera
revela a faixa → janela de decisão da mesma virada.

A condição continua a mesma (`_should_trigger`: `trigger_beat` com fim por
virada, senão `trigger_seconds` de parede) — só o MOMENTO mudou: a primeira
virada em que ela vale.

`mirror_side` é o espelho do cliente online: o lado chega no retrato já na
fase ANNOUNCE (chave `comeback.n`), pra janela escrever NORTE/SUL antes de a
faixa abrir. A palavra vai em azul e maior (`ComebackLaneModal.write_side`).

<a id="begin-announce"></a>
## `_begin_announce`

```
PARA o jogo e põe o aviso na tela. A faixa ainda NÃO existe aqui — o mapa só
muda depois do OK (ver on_intro_confirmed), pro jogador ler a explicação
olhando o tabuleiro que ele conhece e ver a mudança acontecer, em vez de
voltar do modal pra um mapa que já mudou sozinho.
```

<a id="pick-side"></a>
## `_pick_side`

```
Sorteia NORTE ou SUL. Roda no ANÚNCIO, não na abertura, porque o aviso já
diz de que lado a faixa vem — é a informação que faz o jogador saber pra
onde olhar quando a câmera começar a afastar. Só sorteia uma vez: _open()
chama de novo por causa da cena de teste (que pula o anúncio e vai direto),
e a segunda chamada não pode trocar o lado que o aviso acabou de prometer.
```

<a id="on-intro-confirmed"></a>
## `on_intro_confirmed`

```
Chamado por MatchUI._finish_dual_confirm_if_ready quando o modal fecha — no
OK do jogador ou no estouro do cronômetro. NÃO devolve o tempo: a revelação
inteira (câmera + fileiras novas) roda parada, e quem destrava é
_finish_reveal().
```

<a id="bloco-18"></a>
## `bloco-18`

```
O anúncio pra rede vai DEPOIS do _open(): é ele que liga `active`, e é
`active` que o cliente lê pra abrir a faixa do lado dele (ver
NetMatch._apply_snapshot / open_from_host). Mandar antes seria mandar um
retrato dizendo "faixa fechada" e só então parar o tempo — com o tempo
parado a Fusion não escoa mais nada (ver
arcane_feint_match.begin_net_freeze_grace), então o cliente só
descobriria a faixa quando a revelação acabasse. Mesma armadilha de
ordem que derrubou o zoom do cliente em ritual_system._begin_dramatic_freeze.
```

<a id="bloco-19"></a>
## `bloco-19`

```
Mesma reafirmação da fase de anúncio, pelo mesmo motivo: Engine.time_scale
é global do motor e a revelação roda sem passar por freeze_until_ms, então
qualquer sistema que "devolva o tempo ao repouso" neste meio soltaria o
mundo no meio do movimento de câmera.
```

<a id="bloco-20"></a>
## `bloco-20`

```
Chamada direta por scripts/test/test_lane_preview_config.gd pra pular os
4 minutos — por isso a guarda de mapa está repetida aqui, e não só no
tick(): abrir a faixa num mapa clássico mexeria em min_active_row/
inactive_row de um tabuleiro que não tem chão nem geometria pra ela.
```

<a id="bloco-21"></a>
## `bloco-21`

```
Entrar em troop_lanes é o que faz a faixa existir pro resto do jogo sem
código novo: wave mira ela, a fase de revelação sabe nomeá-la, a IA pode
escolhê-la. Quem NÃO pode confundir a faixa com o campo é
game._nearest_lane (uma torre da zona da borda ficaria mais perto da faixa
que do campo e passaria a mirar pra trás) — a guarda está lá, usando
owns_row() acima.
```

<a id="bloco-22"></a>
## `bloco-22`

```
A trilha vira AGRESSIVA junto com a faixa (pedido do usuário 2026-09-07).
Roda nos dois lados: no host, MusicManager.play() anuncia a escolha pra
rede; no cliente ele espera a escolha do host — mesmo caminho de qualquer
outra troca de contexto. Antes disto a agressiva só entrava no Apagão
Total depois dos 6min, e numa partida que fecha aos 7min quase nunca dava
tempo — era o "elas não estão mais tocando" relatado.
```

<a id="open-from-host"></a>
## `open_from_host`

```
CLIENTE online: abre a faixa por ORDEM DO HOST, com o lado que ELE
sorteou — nunca sorteia o seu. `host_phase` diz se o cliente ainda pega a
encenação de câmera (o host acabou de abrir) ou se chegou atrasado, com a
faixa já aberta lá (reconexão, revanche, retrato perdido): nesse caso a
câmera vai direto pro enquadramento final, sem animar um movimento que já
aconteceu.
```

<a id="portal-row"></a>
## `portal_row`

```
---------------------------------------------------------------------------
PORTAL
---------------------------------------------------------------------------
Fileira do portal: a fileira INTERNA da faixa, a que fica colada na zona de
construção. Nos dois lados — no norte é a de baixo (lane_row + 1), no sul a
de cima (lane_row) — porque é a que deixa o herói andar menos pra chegar, e
a que fica mais perto do resto do tabuleiro na hora de olhar.
```

<a id="portal-cell"></a>
## `portal_cell`

```
Célula do portal de um time: a borda dele. É uma célula NORMAL do tabuleiro
(diferente do núcleo, que mora fora do grid em game.CORE_POS_*) — é isso que
deixa o herói inimigo andar até uma célula vizinha e canalizar a PROFANAÇÃO
ali, reusando _find_free_adjacent_cell/_hero_near sem nenhum caso especial.
```

<a id="spawn-portal-nodes"></a>
## `_spawn_portal_nodes`

```
Põe a arte dos dois portais no tabuleiro, na abertura da faixa. z_index 1 = o
mesmo das torres: acima do chão e do tabuleiro, abaixo da tropa (2), do herói
(5) e dos avisos (10) — quem marcha pelo portal tem que passar NA FRENTE
dele.
```

<a id="pulse"></a>
## `pulse`

```
Pulsação do portal alheio enquanto ele não foi profanado (ver
portal_pulse_fx.gd) — o próprio nó decide se pulsa ou não, olhando
time local e disabled_towers, então não precisa de nada novo no
retrato de rede.
```

<a id="begin-reframe"></a>
## `_begin_reframe`

```
---------------------------------------------------------------------------
CÂMERA
---------------------------------------------------------------------------
O tabuleiro cresce STRIP_ROWS fileiras pra UM lado: o centro do conteúdo
desce (faixa sul) ou sobe (faixa norte) meia faixa, e o zoom precisa abrir
pra caber a altura nova (ver TUNING.opened_camera_zoom).
```

<a id="on-beat-reinforcements"></a>
## `on_beat_reinforcements`

```
---------------------------------------------------------------------------
FLUXO DA FAIXA
---------------------------------------------------------------------------
Chamado 1x por batida — ver arcane_feint_match.gd, mesmo ponto que chama
tower_system._spawn_tower_reinforcements().
```

<a id="bloco-30"></a>
## `bloco-30`

```
PROFANADO: o portal fica calado pelos turnos da profanação (mesma
contagem, mesmo dicionário e mesmo tique-taque de uma torre profanada —
ver tower_system._tick_disabled_towers). É a única coisa que interrompe o
fluxo da faixa, e é a jogada que substituiu o antigo pedágio em ouro.
```

<a id="share"></a>
## `share`

```
ECO do campo, TIPO A TIPO: o portal repete na faixa uma fração do que as
torres deste time acabaram de mandar pro campo nesta MESMA batida,
separado por tipo de tropa (ver game.last_beat_tower_spawns_by_type,
preenchido por tower_system._spawn_tower_reinforcements logo antes desta
chamada). "Se eu tenho 4 porrada no campo, saem 2 porrada na faixa" —
pedido do usuário 2026-09-03. O spawn do campo continua inteiro: a faixa é
tropa A MAIS, metade de CADA tipo.

ceilf, não round: com um tipo que soltou 1 corpo só (1 x 0.5 = 0.5) o
arredondamento normal daria zero e aquele tipo sumiria da faixa. Pra cima
garante pelo menos 1.
```

<a id="special-types"></a>
## `special_types`

```
A ESPECIAL fica de fora por padrão (empilha rápido demais na faixa, mesma
razão do teto "1 especial vivo por lane" do campo). special_types junta os
tipos que nascem de torre de slot "especial" deste time — um troop_type
pertence a um slot só, então marcar o tipo basta.
```

<a id="spawn-into-strip"></a>
## `_spawn_into_strip`

```
Entrada na faixa: mesma borda de sempre (x = 0 pro azul, COLS-1 pro
vermelho) e altura sorteada DENTRO da faixa — sem o sorteio os reforços de
uma batida nascem todos na mesma altura e saem empilhados, que é o mesmo
amontoado que o campo único foi criado pra resolver.
```

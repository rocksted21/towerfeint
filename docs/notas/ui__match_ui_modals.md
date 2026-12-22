# Notas de `scripts/ui/match_ui_modals.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
match_ui_modals.gd — as JANELAS (quebra de MatchUI.gd, 2026-09-09). Toda
caixa que para o jogo e pede um OK: intro da disputa, da célula de atributo,
do APAGÃO, da faixa de virada e do evento da vez — mais a CONFIRMAÇÃO DUPLA
(os dois lados apertando OK, o relógio dela e o espelho do cliente no
online).
```

<a id="show-contest-intro"></a>
## `_show_contest_intro`

```
Alterna 1x/3x (pedido do usuário 2026-08-22). Não mexe em time_scale
durante o congelamento dramático (ver ritual_system._begin_dramatic_freeze)
— ele já está pilotando esse valor pra rampa de câmera lenta; a troca só
é aplicada de fato quando _thaw() devolver o controle (ver
ritual_system._thaw, que agora usa speed_multiplier em vez de 1.0 fixo).
Pausa o jogo (Engine.time_scale = 0, mesmo truque do congelamento do
INTERROMPER, ver ritual_system._begin_dramatic_freeze — mas sem rampa) e
mostra a explicação da disputa. O tabuleiro já fica bloqueado sozinho
aqui: _unhandled_input já ignora qualquer clique enquanto capture_contest
não estiver vazio.

CONFIRMAÇÃO DUPLA (2026-08-28, pedido do usuário): o modal não fecha mais
com um OK só — os dois lados precisam confirmar, ou o cronômetro de
game.DUAL_CONFIRM_SECONDS (7s, igual uma batida) zera e ele fecha sozinho
de qualquer jeito. Ver _begin_dual_confirm/_confirm_dual_ok/
_update_dual_confirm_timer, compartilhados com o modal da célula abaixo.
```

<a id="show-attribute-cell-intro"></a>
## `_show_attribute_cell_intro`

```
Explicação da célula de atributo (GAME_DESIGN.md §9.2.1, 2026-08-28) —
mesmo mecanismo do _show_contest_intro acima, mesma confirmação dupla.
Chamada uma única vez, na primeira célula que aparecer na partida (ver
map_event_system._announce_prize, guardado por game.
attribute_cell_intro_shown).
```

<a id="show-blackout-intro"></a>
## `_show_blackout_intro`

```
Aviso do APAGÃO (ver BlackoutIntroModal em MatchHUD.tscn, 2026-09-04) —
mesmo mecanismo dos dois acima, chamado uma única vez por partida, na
primeira janela de aviso do apagão (ver TowerSystem._tick_blackout,
guardado por game.blackout_intro_shown). Existe porque o apagão era o
único evento de mapa que nunca ENSINAVA a própria interação: o GERADOR
nasce e morre dentro de uma virada só, então não há segunda chance de
descobrir sozinho que dava pra clicar na célula.
```

<a id="show-comeback-lane-intro"></a>
## `_show_comeback_lane_intro`

```
Aviso do evento FAIXA DE VIRADA (ver ComebackLaneSystem._begin_announce) —
mesmo mecanismo dos dois acima, com UMA diferença: ao fechar, este NÃO
devolve o tempo (ver _finish_dual_confirm_if_ready). O lado sorteado só é
escrito aqui, na hora de mostrar: o painel nasce junto com a HUD, muito
antes de o evento existir.
```

<a id="show-event-intro"></a>
## `_show_event_intro`

```
CHEGADA DE EVENTO (2026-09-07, ver scripts/events/event_stage.gd): a janela
única dos três eventos de mapa. Chamada pelo EventStage quando o cartaz
"TURNO NN / EVENTO" termina — não por quem faz o evento nascer. Prazo de 20s
(EventStageTuning.modal_seconds) em vez dos 7s dos outros avisos: este é o
aviso que os dois jogadores precisam LER.
```

<a id="fill-event-modal"></a>
## `_fill_event_modal`

```
Escreve título e linha do evento da vez. Roda nos DOIS lados: no host antes
de abrir a janela, e no cliente toda vez que ele a mostra (ver
_sync_client_dual_confirm) — o texto sai do id do prêmio, que já viaja no
retrato, então nenhuma string precisa passar pela rede.
```

<a id="sync-event-intro-visibility"></a>
## `_sync_event_intro_visibility`

```
FECHO REDUNDANTE do aviso de evento (2026-09-08, relato do usuário: "aviso
modal de evento não some no cliente"). O caminho normal é o dual_confirm
genérico (kind vindo no retrato, ver _sync_client_dual_confirm) — mas ele
também é a autoridade de OUTROS três avisos, e um pacote perdido bem no
instante em que `dual_confirm_kind` volta pra "" deixa o cliente sem saber
que fechou até o retrato seguinte confirmar. `event_stage.phase` já viaja
sozinho no retrato (chave "event_stage", aplicado em EventStage.apply_net) e
é lido em TODO frame, então serve de segunda fonte de verdade,
independente: o painel só pode estar visível na fase "modal" — em
qualquer outra fase (inclusive as de saída/holofote) ele tem que estar
escondido, ponto final. Roda nos dois lados; no host isto não compete com
_begin_dual_confirm porque os dois concordam sempre (quem manda na fase é
o próprio host).
```

<a id="bloco-9"></a>
## `bloco-9`

```
Preenche o texto também por este caminho — não só pelo de
_sync_client_dual_confirm — pra o painel nunca abrir em branco (ou com
o texto do evento anterior) se as duas sincronizações chegarem em
ordens diferentes num quadro de rede ruim.
```

<a id="begin-dual-confirm"></a>
## `_begin_dual_confirm`

```
Abre um modal de aviso em modo confirmação dupla — ver a var game.
dual_confirm_kind pro contrato completo. red_ok: sem cliente online de
verdade (solo/tutorial/IA), nasce marcado — o vermelho é só IA local, sem
ninguém pra clicar em nada. COM cliente online (2026-09-02: era o "campo já
existe pronto pra um vermelho online confirmar por conta própria um dia"
do comentário antigo — esse dia chegou, ver _confirm_dual_ok /
net_match._on_order_received "dual_confirm_ok"), nasce PENDENTE — o cliente
real precisa confirmar. O cronômetro abaixo (DUAL_CONFIRM_SECONDS, sempre
ligado nos 3 avisos que existem hoje) já garante que o modal fecha sozinho
mesmo se o cliente nunca responder (caiu, alt-tabbed) — sem risco do modal
travar a partida pra sempre.
`timeout_seconds = 0` desliga o cronômetro (o aviso fica de pé até alguém
clicar OK). NINGUÉM usa isso hoje, e é de propósito que continue assim: a
faixa de virada chegou a usar por algumas horas em 2026-09-01, e o usuário
mandou devolver o prazo no mesmo dia — "se o oponente quiser trollar, ele
pode não dar OK e o jogo fica nisso pra sempre". Todo aviso deste jogo tem
que conseguir se fechar sozinho. O parâmetro fica pra um aviso futuro que
seja puramente local (sem um segundo jogador pra travar a partida).
```

<a id="bloco-11"></a>
## `bloco-11`

```
Manda o anúncio ANTES de parar o tempo — ver
arcane_feint_match.begin_net_freeze_grace. Sem isto o aviso era a pior
vítima do problema: com o tempo em 0 a Fusion não escoa nada, os 7s
inteiros do modal passavam com ZERO retrato saindo, o cliente nunca via
o painel e o host fechava por estouro de prazo (visto no log de
2026-09-03: "[dual] HOST fechou kind=contest (ready=false timeout=true)").
ONLINE: este aviso NÃO congela por Engine.time_scale.

Ele é a única pausa do jogo que precisa de IDA E VOLTA enquanto está de
pé — os dois lados têm que apertar OK. E com o tempo em 0 a Fusion não
escoa NEM ENVIO NEM RECEBIMENTO (ver
arcane_feint_match.begin_net_freeze_grace): o host não recebia o OK do
cliente, e o aviso só fechava por estouro de prazo. A carência de 90ms
resolve o ANÚNCIO sair, mas não a resposta voltar.

Então aqui, no online, a simulação para pelo GATE MANUAL do _process (o
mesmo padrão já usado pro menu de opções do host, ver
online_local_menu_open) em vez de pelo motor: o tabuleiro não avança,
mas a rede continua viva nos dois sentidos e os dois OK chegam. O preço
é que animação/tween seguem tocando no lugar durante o aviso — o mundo
não ANDA, só não fica estátua. Solo/IA continuam com o congelamento de
sempre, sem mudança nenhuma.
```

<a id="confirm-dual-ok"></a>
## `_confirm_dual_ok`

```
O clique do jogador local só marca o OK dele — não fecha nada sozinho,
quem decide se já pode fechar é _finish_dual_confirm_if_ready (chamada
aqui e a cada frame por _update_dual_confirm_timer, pro cronômetro
também conseguir fechar sem clique nenhum).

Este botão existe (e agora fica visível — ver net_match._sync_dual_confirm_
modal) NOS DOIS LADOS: dual_confirm_* é autoridade do HOST (só ele decide
quando fecha), então o CLIENTE não pode mexer no dicionário local — só
avisa o host que confirmou (2026-09-02: modal nunca aparecia pro cliente,
relatado pelo usuário — a causa era dual_confirm_* nunca viajar no retrato
nenhum; ver net_match.gd).
```

<a id="bloco-13"></a>
## `bloco-13`

```
FAIXA DE VIRADA: o jogo continua PARADO depois do OK. O afastamento da
câmera e o nascimento das fileiras novas acontecem com o tempo em zero,
pro jogador ver o mapa mudar em vez de descobrir depois (pedido do
usuário 2026-09-01). Quem devolve o tempo é ComebackLaneSystem
._finish_reveal, no fim da revelação.
```

<a id="bloco-14"></a>
## `bloco-14`

```
CHEGADA DE EVENTO: o holofote P&B não morre junto com a janela — ele se
dissolve na fase "out" do EventStage (ver event_stage.gd). O tempo volta
aqui do mesmo jeito; o que continua na tela por mais uns décimos é só
desenho.
```

<a id="update-dual-confirm-timer"></a>
## `_update_dual_confirm_timer`

```
Chamada todo frame por _update_ui (que já roda mesmo com o jogo pausado —
ver arcane_feint_match._process) enquanto um modal de confirmação dupla
estiver de pé: anda a barra de tempo (mesma arte de TimerBarBg/Fill do
leilão) em tempo REAL (Time.get_ticks_msec(), não delta — delta é ~0 com
Engine.time_scale=0) e fecha sozinha se estourar os 7s sem os dois OK.
```

<a id="total-ms"></a>
## `total_ms`

```
O denominador é o prazo REAL deste aviso (game.dual_confirm_total_
seconds, escrito em _begin_dual_confirm), não a constante de 7s: a
janela de chegada de evento dura 20s (ver EventStageTuning) e com o
7s fixo aqui a barra nascia estourada e só começava a andar no fim.
```

<a id="bloco-17"></a>
## `bloco-17`

```
CLIENTE online NÃO decide o fechamento — dual_confirm_* é autoridade do
HOST e o cliente só espelha o que vier no retrato (é o que o comentário
de _sync_client_dual_confirm sempre disse, mas ESTA chamada furava a
regra: _update_ui roda todo frame no cliente também). Duas consequências
reais, as duas achadas em 2026-09-03:
  1. o cliente podia FECHAR o aviso sozinho ao bater o próprio prazo
     (que é reconstruído no relógio local e vence uns milissegundos
     antes do prazo do host) — e como _sync_client_dual_confirm não
     atualiza `_client_dual_confirm_shown` nesse caminho, ela achava que
     o painel ainda estava na tela e NUNCA MAIS o remostrava enquanto o
     host mantinha o aviso aberto;
  2. pior, no aviso da FAIXA DE VIRADA esse fechamento chamava
     `comeback_lane_system.on_intro_confirmed()` NO CLIENTE, que abria a
     faixa localmente com um lado SORTEADO NA HORA — podendo cair no
     lado oposto ao do host (ver ComebackLaneSystem.open_from_host, que
     agora é o único caminho válido no cliente).
```

<a id="update-dual-confirm-ok-button"></a>
## `_update_dual_confirm_ok_button`

```
Botão OK dos 3 avisos de confirmação dupla, DEPOIS que o lado LOCAL já
confirmou — relatado pelo usuário 2026-09-03: "quando eu der OK, tanto faz
P1 ou P2, esse botão deve ficar esmaecido ou sumir, e dizer Aguardando
P2/P1". Antes disto o botão continuava com cara de clicável pros dois
lados o tempo todo, sem nenhum sinal de que a sua metade já tinha sido
registrada — só sumia quando os DOIS confirmavam. Chamado todo frame (host
via _update_dual_confirm_timer, cliente via _sync_client_dual_confirm)
enquanto o painel está de pé, dos dois lados: `_local_build_team()` decide
qual das duas flags (dual_confirm_blue_ok/red_ok, ambas já sincronizadas)
é "eu" — mesma técnica de sempre pra código compartilhado host/cliente.
Sem terminologia nova: "o outro jogador" é a mesma frase que o banner de
pausa já usa (ver arcane_feint_match.online_paused_by_peer).
```

<a id="bloco-19"></a>
## `bloco-19`

```
JOGO DE CELULAR (REGRA ZERO): o botão de OK tem ~120px. "AGUARDANDO O
OUTRO JOGADOR..." transbordava e saía TORTO no aviso (relato do usuário
2026-09-09, no cliente online). A versão curta cabe, e o contexto — um
aviso de confirmação DUPLA, com o meu lado já esmaecido — já diz de quem
se está esperando. clip_text pra nunca mais vazar torto.
```

<a id="client-dual-confirm-shown"></a>
## `_client_dual_confirm_shown`

```
CLIENTE: dual_confirm_kind chega pelo retrato (net_match._apply_snapshot,
já que dual_confirm_* é autoridade do HOST — quem abre é
_begin_dual_confirm, que só roda lá). Aqui só mostra/esconde o painel
certo — SEM tocar em Engine.time_scale (o cliente não roda simulação
nenhuma pra "congelar", ver net_match.client_process) e SEM chamar
_finish_dual_confirm_if_ready (essa decisão — quem já confirmou, quando
fecha — é do host; o cliente só espelha o resultado no próximo retrato).
Chamado a cada frame por net_match.client_process; a comparação com
`_client_dual_confirm_shown` evita mexer no Panel todo frame à toa.
```

<a id="modal"></a>
## `modal`

```
REAFIRMA a visibilidade todo frame em vez de só no frame em que o tipo
muda. A versão antiga saía cedo quando `kind` era igual ao já mostrado —
o que parece uma otimização inofensiva, mas significa que QUALQUER outra
coisa que esconda o painel (era o caso do próprio
_update_dual_confirm_timer, ver acima) o esconde PRA SEMPRE: o tipo não
mudou, então esta função nunca mais o remostrava. Escrever `visible =
true` num Panel que já está visível não custa nada e fecha essa classe
inteira de bug.
```

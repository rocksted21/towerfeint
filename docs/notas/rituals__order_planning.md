# Notas de `scripts/rituals/order_planning.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
order_planning.gd — bloco de INPUT DO JOGADOR / PLANEJAMENTO DE ORDEM tirado
do arcane_feint_match.gd (2026-08-31, refactor de lógica — bloco 3/4 do
plano em REFACTOR_NOTES.md: efeitos [pendente], reveal [pendente],
input/planejamento [este], layout de mapa [pendente]).

Aqui mora todo o caminho "o jogador humano escolhe uma ação no dock e
depois clica numa célula do tabuleiro pra mirar/selar a ordem seguinte":
_select_action (botões do dock), _unhandled_input (teclado + clique no
mundo, incluindo o desvio pro menu de torre e o caminho do CLIENTE
online), _cancel_targeting (ESC / botão direito), _plan_at (transforma o
clique numa `queued_order` selada) e _is_valid_target_for_selected_action
(usado aqui e pelo renderer pra pintar o alvo válido).

`game` é a referência de volta pro Node2D da partida — mesmo padrão dos
outros delegates (ritual_system, tower_system, ...). Tudo que ficou no
arquivo grande vira `game.<nome>`; as constantes de custo/lane
(WAVE_COST, FEINT_COST, FIELD_LANE, ...) também moram lá e são lidas como
`game.WAVE_COST`.

Nasce em arcane_feint_match.gd (order_planning := OrderPlanning.new(self),
ver _ready()). O match script mantém _select_action/_cancel_targeting/
_plan_at/_is_valid_target_for_selected_action/_unhandled_input como
repasses de 1 linha, porque MatchUI, tower_context_menu, match_renderer,
os testes e a engine (_unhandled_input é callback do Node) chamam por
`game.<nome>`.
```

<a id="bloco-2"></a>
## `bloco-2`

```
FASE DE COMBATE (2026-09-06, ver scripts/match/turn_phase.gd): fora da
janela de decisão o dock inteiro está travado. Antes do som de clique, de
propósito — clicar num botão travado tem que soar como recusa, não como
ação aceita que não fez nada.
FASE DE COMBATE: o dock ainda não vale, mas o clique não se perde — fica
GUARDADO e é aplicado sozinho quando a janela abrir (ver
TurnPhase.buffer / _on_planning_opened). Decisão do usuário 2026-09-06,
depois de continuar clicando no meio da luta mesmo sabendo a regra.
```

<a id="bloco-3"></a>
## `bloco-3`

```
A WAVE sela com UM toque e sem alvo, então ela também encerra a janela
(ver TurnPhase.commit_now). O texto de "clique em outra lane pra
trocar" abaixo é herança do modelo antigo e só continua valendo pro
caso PRÉ-MARCADA logo acima, que não sela de fato.
```

<a id="bloco-4"></a>
## `bloco-4`

```
HINO (2026-09-02, pedido do usuário): só existe UM alvo possível — a
Relíquia (ver HeroAnthemSystem.target_cell) — então, igual WAVE acima, um
toque já sela a ordem sem pedir clique no tabuleiro. Chama _plan_at
direto pra herdar de graça a checagem de "sem espaço ao redor" e o texto
ciente de ouro (pré-marcada vs. preparada) que o resto das ordens já usa.
```

<a id="bloco-5"></a>
## `bloco-5`

```
"interrupt" saiu desta tabela em 2026-09-06: ele nunca mais chega aqui
(é atendido lá em cima por _interrupt_now, de um clique só) e a frase
"escolha um ritual inimigo visível" pedia um segundo clique que não
existe mais.
```

<a id="buffer-out-of-phase"></a>
## `_buffer_out_of_phase`

```
GUARDA um clique de dock que chegou fora da janela de decisão, com o aviso
do que ficou armado. Sem som de erro: não houve erro nenhum, o jogador só
chegou adiantado. O som de confirmação também não toca — quem confirma é a
janela quando abrir.
```

<a id="interrupt-now"></a>
## `_interrupt_now`

```
INTERROMPER DE UM CLIQUE (2026-09-06, pedido do usuário). Antes eram dois
tempos: clicar no botão, depois clicar no ritual inimigo. O segundo clique
nunca foi uma escolha — o rival tem no máximo UM projeto (ver
RitualSystem.interrupt_default_target) —, então era só uma taxa cobrada no
instante mais apertado do jogo, com o relógio da batalha correndo.

Reaproveita `_plan_at` inteiro em vez de duplicar a regra: é lá que moram a
checagem de ouro, o "sem espaço pra encostar" (_find_interrupt_stand_cell) e
o caminho de execução IMEDIATA (o herói sai na hora, sem esperar a virada —
ver o ramo "interrupt" de _plan_at). Aqui só descobrimos o alvo sozinho e
fingimos o clique que o jogador não precisa mais dar.
```

<a id="bloco-8"></a>
## `bloco-8`

```
CLIENTE online não resolve nada localmente: manda a intenção pro host,
igual o clique no tabuleiro fazia (ver net_match.client_send_click /
_translate_intent). O alvo ele descobre sozinho — blue_project/red_project
chegam no retrato, então interrupt_default_target responde certo dos dois
lados sem campo novo no protocolo.
```

<a id="reject-out-of-phase"></a>
## `_reject_out_of_phase`

```
Recusa SILENCIOSA de um clique no TABULEIRO fora da janela. Diferente do
dock: um clique no tabuleiro sem ação armada não tem o que guardar (ele é
uma MIRA, e o tabuleiro daqui a 7 segundos não é o mesmo). Sem buzzer — a
placa de fase já está na tela dizendo COMBATE, e um som de erro a cada
clique de reflexo é exatamente a irritação que o buffer existe pra evitar.
```

<a id="bloco-10"></a>
## `bloco-10`

```
HUD de diagnóstico. F3 no PC — mas no MAC o F3 é do sistema (Mission
Control): sem "usar F1, F2 etc. como teclas de função padrão" ligado nas
Preferências, o jogo NUNCA recebe essa tecla, e no teclado de notebook
ainda é preciso segurar fn. Por isso CMD+D (CTRL+D no PC) faz o mesmo:
atalho que chega ao jogo em qualquer máquina, e dá pra apertar com uma
mão no meio de um playtest.
```

<a id="bloco-11"></a>
## `bloco-11`

```
ESPAÇO/ENTER cortam a FASE DE REVELAÇÃO (ver REVEAL_SECONDS) pra quem já
leu e quer seguir. De propósito NÃO é o clique: a pausa é o momento em
que o jogador planeja a ordem seguinte, e clicar no tabuleiro precisa
continuar sendo "mirar minha ação", nunca "pular o que estou lendo".
```

<a id="bloco-12"></a>
## `bloco-12`

```
LEQUE DE EMOTE (2026-09-02, relato do usuário: "clicar fora com o
esquerdo ou direito o menu deve fechar, isso não tá ocorrendo") —
mesma trava que o flyout de variante de torre tinha (ele saiu em
2026-09-04), só que o botão direito ainda não tinha essa checagem
pro leque de emote.
```

<a id="bloco-13"></a>
## `bloco-13`

```
ARRASTE COM O DEDO APOIADO (2026-09-08, ver scripts/ui/touch_place_aim.gd):
é o "hover" que o toque não tem — a mira acompanha o dedo célula a célula
sem selar nada. InputEventMouseMotion e NÃO InputEventScreenDrag de
propósito: o projeto roda com a emulação de mouse a partir do toque ligada,
então o arraste do dedo já chega aqui como movimento com o botão apertado;
escutar os dois processaria cada arraste duas vezes.
```

<a id="bloco-14"></a>
## `bloco-14`

```
LEQUE DE EMOTE: um clique esquerdo que sobrevive até aqui com o leque
aberto é, por definição, um clique FORA dele — os botões do próprio leque
já teriam consumido o evento antes. Fecha e não processa como ação (mesmo
comportamento do botão direito), pra não plantar torre sem querer no mesmo
clique que só devia fechar o leque.

O flyout de variante de torre tinha a MESMA trava aqui (2026-09-02) e ela
saiu em 2026-09-04 junto com ele — hoje clicar num arquétipo já entra
direto na mira, não há painel pra fechar fora.
```

<a id="bloco-15"></a>
## `bloco-15`

```
TRAVA DE SEGURANÇA durante o zoom dramático de EVENTO ou CANCELAMENTO
(freeze_kind "event"/"cancel", ver ritual_system._begin_dramatic_freeze):
a câmera está se movendo/dando zoom nesses ~1,5s, então um clique aqui
mira uma célula do mundo diferente da que o cursor aparenta apontar — o
usuário plantou torre em lugar errado várias vezes assim (2026-08-30). A
FASE DE REVELAÇÃO ("reveal") NÃO entra: ali a câmera fica parada e clicar
no tabuleiro é justamente mirar a próxima ordem.
"ultimate" (2026-08-31) entra na mesma trava pelo mesmo motivo: a câmera
vai pro herói e dá zoom durante a entrada do golpe (ver
hero_ultimate_stage.gd), então um clique aqui miraria uma célula do mundo
diferente da que o cursor aparenta apontar.
"dash" (2026-09-05, a investida do INTERROMPER) entra na mesma trava por
um motivo um pouco diferente: a câmera não se mexe, mas o mundo está
parado no meio de um gesto que o jogador ACABOU de fazer — um segundo
clique aqui viraria uma ordem em cima da cena que ele nem viu acontecer.
"auction" (2026-09-08, a cena de pagamento do leilão) entra pelo mesmo
motivo de "event": o mundo está parado pros ~4s do rio de moedas e um
clique aqui viraria uma ordem em cima de uma cena que o jogador está só
olhando.
```

<a id="bloco-16"></a>
## `bloco-16`

```
FASE DE COMBATE (2026-09-06, ver scripts/match/turn_phase.gd): o clique no
tabuleiro só vale dentro da janela de decisão. Vem DEPOIS do
_mouse_is_over_ui acima (clique em dock é problema do botão, e
_select_action já tem a mesma trava) e depois da lista de congelamentos
acima, que continua mandando nos casos dela.
Sem exceção pro INTERROMPER aqui: desde que ele virou UM CLIQUE (ver
_interrupt_now) o botão resolve tudo sozinho e `selected_action` já volta
vazio na mesma chamada — não existe mais um "segundo clique" de mira pra
deixar passar.
```

<a id="bloco-17"></a>
## `bloco-17`

```
2026-09-01: por algumas horas clicar no NÚCLEO abria um menu de
contexto com a wave da faixa de virada. A ação mudou de dono no mesmo
dia — quem recebe o clique agora é o PORTAL da faixa (ver
ComebackLaneSystem.portal_cell), que é uma célula normal do tabuleiro
e cai no caminho comum lá embaixo. O núcleo voltou a ser só o alvo de
vitória/derrota, sem clique nenhum: com o mapa afastado apareciam dois
círculos na mesma borda e o usuário não sabia qual era qual.
```

<a id="cell"></a>
## `cell`

```
Clicar em qualquer célula do "corpo" de uma torre grande (ranged/especial)
precisa mirar a própria torre, não uma célula vazia qualquer — exceto
quando estamos plantando uma torre NOVA, onde a célula crua sob o mouse
é o que decide onde o footprint nasce (ver _resolve_tower_anchor).
```

<a id="bloco-19"></a>
## `bloco-19`

```
MIRA DE DUAS ETAPAS DO CELULAR (2026-09-08, ver scripts/ui/touch_place_aim.
gd). Fica ANTES do desvio do CLIENTE e do caminho do host porque a pergunta
é a mesma dos dois lados: este toque é MIRA ou é CONFIRMAÇÃO?

MIRA (o caso comum): o dedo só reposiciona o fantasma e a função acaba
aqui — nada de ordem, nada de ouro, nada de virada. É o conserto do relato
"errei a mira e perdi o slot, o ouro e o turno": no toque o dedo encostando
ERA o clique que selava, porque a engine emula MouseButton no finger-down.

CONFIRMAÇÃO (tocar de novo em cima do fantasma parado, ver seal_on_retap —
o ✓ tem caminho próprio, em TouchPlaceAim._on_confirm): segue exatamente o
fluxo do mouse daqui pra baixo, só que mirando a célula onde o FANTASMA
parou, não a que o dedo tocou. Sem trocar a célula, um toque de confirmação
um pouco fora do centro plantaria a torre deslocada — o mesmo erro por
outro caminho.

Quem larga a mira depois é TouchPlaceAim.tick (ele enxerga order_sealed).
Não largar aqui é de propósito: se _plan_at recusar (sem ouro pro herói,
sem espaço adjacente), o fantasma continua parado onde estava, pronto pra
outra tentativa.
```

<a id="bloco-20"></a>
## `bloco-20`

```
CLIENTE online: não planeja localmente. O menu da torre (evoluir/finta/
interromper/capturar/profanar) e o clique na relíquia abrem IGUAL ao host,
só que da perspectiva do time local (_local_build_team → "red"); escolher
uma opção no menu já vira ordem pro host (ver tower_system.
_queue_tower_menu_action / net_match.client_send_click / _translate_intent).
```

<a id="bloco-21"></a>
## `bloco-21`

```
FEINT armado + célula vazia = ABRIR O MENU DE ARQUÉTIPO, não
mandar ordem (2026-09-06, bug relatado pelo usuário: "clico Feint,
clico na célula e ele já cria qualquer coisa lá"). Este é o
espelho exato do que o host já fazia no clique local desde
2026-08-31 (ver _plan_at, ramo "feint" → empty_buildable) e que
faltava aqui: o clique do cliente ia direto pro host como um
"feint" SEM slot, e _translate_intent montava um blefe de
construção genérico — uma torre que o jogador nunca escolheu.
Agora o menu (fileira de ícones, ver TowerBuildIconRow) é quem
arma o "feint_tower" com o arquétipo escolhido, e AÍ sim o clique
seguinte vira ordem.
```

<a id="bloco-22"></a>
## `bloco-22`

```
Feedback local imediato pra construção/blefe: prende o fantasma na
célula escolhida (senão o clique "não fazia nada" até o retrato do
host chegar, e o jogador clicava de novo). A virada do host é quem
cria a torre; o cast ring do retrato assume assim que o host aceita
(ver _apply_snapshot, que solta o fantasma nesse ponto).
```

<a id="ghost-anchor"></a>
## `ghost_anchor`

```
Construção real e blefe de ARQUÉTIPO: _resolve_tower_anchor
(my_team = vermelho) já GRAMPEIA a âncora pro lado do cliente
(x >= 6), então nem a torre real nem o feint_tower conseguem
nascer do lado do P1 — o bug de LADO relatado 2026-09-05 é só o
ramo "feint" do dock direito (ver net_match._translate_intent).
O que faltava aqui era recusar LOCALMENTE o clique num footprint
ocupado, igual o solo faz (_plan_at, ramo "tower"): antes o
clique inválido era mandado assim mesmo e o host descartava em
silêncio (nenhum retorno pro jogador). Agora: som de erro,
fantasma continua preso ao mouse, ordem NÃO é enviada.
```

<a id="bloco-24"></a>
## `bloco-24`

```
RELÍQUIA (2026-08-26): clicar nela sem nenhuma ação escolhida manda o
herói só ANDAR até lá — ela não tem menu, não tem ritual, não é
"buildable" (fica na coluna 5, fora do cell.x<=4 do azul), então sem
este caso ela caía direto no `else` (fecha menu, não faz nada) e o
jogador não tinha como sequer chegar perto. `_plan_at` já sabe montar
uma ordem de movimento puro pra qualquer célula quando selected_action
está vazio (ver o `else` no fim dela) — só faltava o clique chegar lá.
```

<a id="bloco-25"></a>
## `bloco-25`

```
Janela de reação já fechada pra este time (pedido do usuário
2026-08-31): clicar aqui de novo não pode mais mandar o herói
pra buscar — a virada de graça pra reagir já passou e ninguém
tinha herói a caminho. Vira clique sem efeito, com aviso.
```

<a id="bloco-26"></a>
## `bloco-26`

```
PORTAL da faixa de virada (ver comeback_lane_system.gd): célula normal
do tabuleiro, mas não é torre nem construível — sem este caso ela
cairia no `else` abaixo e o clique não faria nada. OS DOIS portais
abrem menu: o seu explica o que ele faz, o do inimigo oferece
PROFANAR.
```

<a id="foe-hero-click"></a>
## `foe_hero_click`

```
CLIQUE NO HERÓI INIMIGO (2026-09-05, pedido do usuário: "se eu clicar
no Herói apareça lá também a opção de interromper ele"). O caminho
pela AÇÃO já aceitava o herói como alvo desde hoje de manhã (ver
ritual_system.interrupt_target_for_cell), mas o clique CRU nele caía
no `else` aqui embaixo e só fechava o menu — o jogador que não sabe
que existe um botão INTERROMPER no dock nunca descobria a jogada. É
ele quem a mão procura: quem se quer parar é o herói, a obra é só
onde ele está trabalhando.
```

<a id="place-pending-tower-at"></a>
## `place_pending_tower_at`

```
SELA A TORRE/BLEFE NA CÉLULA QUE O MENU JÁ CONHECE (2026-09-06, bug
relatado: "a ação de MENTIR não está sendo feita — eu clico pra criar, não
consome ouro e nem se mexe").

O caminho da fileira de ícones (ver TowerBuildIconRow) pedia DOIS cliques
pra uma decisão que já estava tomada: o jogador clicava na CÉLULA (é ela que
abre o menu), clicava no ARQUÉTIPO, e aí o jogo só grudava um fantasma no
mouse esperando um TERCEIRO clique de confirmação na mesma célula. Quem não
sabia disso lia como "cliquei e não aconteceu nada" — e é a leitura certa:
não sobrou nada pra decidir. Célula e arquétipo já estão escolhidos, e a
fileira só ACENDE o arquétipo que cabe ali (_slot_fits usa o mesmo
_resolve_tower_anchor/_is_tower_footprint_free desta função), então o clique
no ícone É a ordem.

Mesma regra que o resto do jogo já segue desde hoje de manhã (ver
TurnPhase.commit_now, "DECIDIU, ACABOU"): apontar o alvo sela.

Continua passando pelo caminho normal — _plan_at no solo/host (que valida
footprint, espaço pro herói, ouro e chama commit_now) e o envio do cliente
online no online. Nada de ordem montada à mão aqui.
```

<a id="my-team"></a>
## `my_team`

```
CLIENTE ONLINE: mesmo par de checagens do clique no tabuleiro (ver o ramo
"tower"/"feint_tower" em _unhandled_input) — recusa local do footprint
ocupado, fantasma congelado como retorno imediato, e a ordem viaja pro
host, que é quem cria de verdade.
```

<a id="abort-planning-ui-for-event"></a>
## `abort_planning_ui_for_event`

```
CHEGADA DE EVENTO (2026-09-08, pedido do usuário: "menus instanciados e
abertos enquanto um evento é anunciado... feche todos os menus que estão
abertos, clicados, etc"). Chamada por EventStage.begin() (host/solo) e
EventStage.apply_net() (cliente) no instante em que o cartaz acende.

Diferente de _cancel_targeting(): SEM som de "Erro" e SEM texto de status — o
cartaz do evento é quem fala agora, um buzzer por cima dele seria ruído. O
que precisa sumir é o menu de contexto de torre (os botões dele vão DIRETO
pra _plan_at/client_send_click, ver TowerContextMenu._queue_tower_menu_action
— travar can_act() não basta, o menu fica na tela mudo), o fantasma de
construção, a mira por toque e o leque de emote.

Ordem já SELADA é CANCELADA (2026-09-08, correção do usuário: um evento
chegando por cima de uma ordem agendada não pode "roubar" a virada do
jogador — a ordem selada só ficaria pendurada esperando o cartaz/janela do
evento fechar pra então disparar sozinha em commit_orders(), sem o jogador
ter tido chance de escolher pegar o evento em vez dela). Mesmo cancelamento
sem custo do botão "X" (ver scheduled_order_cancel.gd::_on_pressed), só sem
som de erro/texto de status — o cartaz do evento é quem fala agora.
Só é UI local — nada aqui entra no retrato, então roda igual nos dois lados;
no cliente, `queued_order`/`order_sealed` são só a prévia local (ver
net_match._seal_client_preview), por isso o aviso de rede abaixo é quem de
fato solta a ordem também no host (ver net_match.gd, ramo "cancel_queued").
```

<a id="bloco-31"></a>
## `bloco-31`

```
Clique inválido durante a colocação não cancela a torre — só avisa
com som de erro e deixa o fantasma grudado no mouse pra tentar de
novo (decisão 2026-08-20: cancelar por engano custa caro demais no
ritmo de 5s por batida).
```

<a id="bloco-32"></a>
## `bloco-32`

```
A FAIXA DE VIRADA não aceita wave do dock: ela só enche pelo PORTAL,
que é um ritual de herói (ver comeback_lane_system.gd). Sem este
desvio o jogador clicaria na faixa esperando a wave instantânea de
sempre e receberia uma ordem que ele não pediu — ou pior, um erro
genérico de "rota inválida" que não explica onde está a rota.
```

<a id="own-build-here"></a>
## `own_build_here`

```
TORRE PRÓPRIA AINDA EM CONSTRUÇÃO (pedido do usuário 2026-09-01, ver
tower_context_menu.own_active_build_here): ela ainda não está em
game.towers nem tem footprint registrado (só entram em
ritual_system._complete_project), então sem este ramo o "feint" aqui
caía no de baixo (célula vazia construível) e reabria o menu de
arquétipo do zero — o pedido é justamente blefar o upgrade que vem
DEPOIS que ela nascer, igual o blefe de upgrade normal já faz numa
torre pronta.
```

<a id="bloco-34"></a>
## `bloco-34`

```
PORTAL da faixa de virada (pedido do usuário 2026-09-03, ver
tower_context_menu._open_portal_menu): não é torre, não entra em
game.towers, então precisa do próprio ramo — mesmo "feint_profane"
genérico que a torre inimiga já usa (ver ritual_system, todo tipo
que começa com "feint" é reconhecido como blefe sozinho).
```

<a id="bloco-35"></a>
## `bloco-35`

```
Blefe de CONSTRUÇÃO precisa de arquétipo antes de mirar célula —
em vez de só um texto de status pedindo pra ir no dock esquerdo
(2026-08-31, pedido do usuário: "clico e não aparece nada" — o
aviso lá embaixo passava despercebido), abre o MESMO menu de
contexto que a célula vazia já mostra sem ação nenhuma armada
(ver tower_context_menu._open_tower_menu, ramo
"empty_buildable_here" → "feint_build:<slot>"): a lista dos 4
arquétipos aparece direto no clique, cada botão já entra no
fantasma-no-mouse (tower_system._start_tower_feint). Cancela o
"feint" armado antes — dali em diante quem dirige é o menu.
```

<a id="interrupt-order"></a>
## `interrupt_order`

```
O custo em OURO do interromper vem do sistema de CARGAS (ver
scripts/match/interrupt_charges.gd): com carga na mão ele é ZERO, que
é a mudança de 2026-09-06 inteira. O campo `cost` continua existindo
porque o encanamento do interromper carrega ele de ponta a ponta
(ordem -> pending -> cobrança -> reserva da IA), e é ele que a válvula
de ouro vai reusar quando ligar.
```

<a id="bloco-37"></a>
## `bloco-37`

```
Mesma folga de _begin_order: o INTERROMPER resolve de até 2 células "ao
lado" (_find_interrupt_stand_cell), não só do anel ortogonal colado.
Usar o teste estrito aqui recusava o clique com "SEM ESPAÇO" sempre que
a torre alvo encostava na borda do mapa (caso da torre neutra do meio no
mapa de lanes largas, ancorada na fileira 1) e o herói rival ocupava uma
das poucas faces livres durante a captura.
```

<a id="bloco-38"></a>
## `bloco-38`

```
CARGA primeiro, ouro depois: sem carga não existe cancelamento (a
válvula de ouro nasce desligada, ver InterruptChargeTuning), e a
mensagem tem que dizer POR QUE — "ouro insuficiente" num botão que não
cobra mais ouro seria o pior recado possível.
```

<a id="bloco-39"></a>
## `bloco-39`

```
Balanceamento 2026-08-21: Interromper corta a fila de "planeja e
espera a virada" que toda outra ordem usa — o herói sai andando NA
HORA do clique, sem esperar a próxima batida (as outras ordens
continuam esperando normalmente, ver bloco comum de queued_order/
order_sealed mais abaixo). Só cai na fila normal se o herói já
estiver ocupado com outra ordem em andamento.

2026-09-23 — A FILA MORREU. Desde a fase de decisão/combate (09-06) cair na
fila normal quer dizer virar a ordem da PRÓXIMA virada: e na janela seguinte
o auto-avanço (TurnPhase._local_commitment_in_flight) via "herói comprometido"
e passava o turno sozinho, com o herói correndo pra um alvo velho. Ele pegou
isso jogando o baú da ultimate ("meu herói voltou pro local onde eu
interrompi e não tive fase de ritual, passou o turno"). Agora, herói com
ordem andando = clique RECUSADO na hora ("HERÓI OCUPADO — interrompa quando
ele chegar"), aqui, em _interrupt_now, e no host pra intenção do cliente
(NetMatch._on_order_received). Um INTERROMPER selado também deixou de contar
como compromisso no auto-avanço.
```

<a id="bloco-40"></a>
## `bloco-40`

```
TRAVA DE FRONTEIRA DE VIRADA (pedido do usuário 2026-09-04): carimba
em que batida a ordem foi selada. `_consume_blue_queued_order` só
aceita consumir numa batida ESTRITAMENTE posterior a esta — fecha a
janela de clicar rápido demais e a ordem "pegar" ainda na mesma
virada em que foi selada.
```

<a id="base-level"></a>
## `base_level`

```
Nível EFETIVO (pedido do usuário 2026-09-01, ver tower_system.
_tower_upgrade_effective_level): agendar o upgrade SEGUINTE
enquanto esta mesma torre já está evoluindo pra frente do menu de
contexto (ver tower_context_menu._open_tower_menu,
own_active_upgrade_here) usa o nível de QUANDO o upgrade atual
terminar, não o de agora — senão cobraria o preço do upgrade em
andamento de novo, em vez do próximo.
```

<a id="own-build-project"></a>
## `own_build_project`

```
TORRE AINDA EM CONSTRUÇÃO (pedido do usuário 2026-09-01): ela ainda
não está em game.towers (só entra lá em ritual_system.
_complete_project), mas se o projeto "tower" ativo é NOSSO e mira
esta célula, ela já é como se fosse "blue" pra fins de agendar o
primeiro upgrade — mesma exceção que tower_context_menu.
own_active_build_here já faz pro botão aparecer.
```

<a id="bloco-43"></a>
## `bloco-43`

```
Escolher o alvo já confirma a intenção. Sem um segundo clique fácil de
esquecer, a ordem certamente entra na próxima batida.

ORDEM PRÉ-MARCADA (pedido do usuário 2026-08-31): sem ouro suficiente
AGORA, a ordem não é mais descartada — ela fica selada do mesmo jeito
(mesmo tracejado, mesmo CastRing/route marker de qualquer ordem
selada, ver ritual_system._route_marker_target, que já lê só
order_sealed/queued_order e nunca olhou ouro) e dispara sozinha assim
que o saldo cobrir o custo — o guard de custo correspondente
fica em arcane_feint_match._start_beat (`blue_can_afford`), que só
consome queued_order quando dá pra pagar; até lá a ordem permanece
aqui intacta, tentando de novo a cada batida. Escolher qualquer NOVA
ação (dock ou menu de torre) cancela a pré-marcação normalmente —
_select_action/_queue_tower_menu_action já zeram queued_order/
order_sealed antes de chamar _plan_at de novo, sem precisar de nada
extra aqui.
```

<a id="bloco-44"></a>
## `bloco-44`

```
TRAVA DE FRONTEIRA DE VIRADA (pedido do usuário 2026-09-04, ver o mesmo
carimbo no atalho de wave e no ramo "interrupt" acima): sem isto, um
clique que sela a ordem bem em cima do instante em que _start_beat()
roda podia ser consumido pela MESMA virada que estava começando (ex.:
pegar a WAVE EXTRA/prêmio de evento "no início do turno"). Com o
carimbo, _consume_blue_queued_order só aceita numa batida posterior.
```

<a id="bloco-45"></a>
## `bloco-45`

```
DECIDIU, ACABOU (2026-09-06): selar a ordem fecha a janela de decisão
na hora. Ver TurnPhase.commit_now — o ESPAÇO deixou de ser necessário
("eu decidi o que eu quero, ENTÃO PRONTO, PASSA LOGO o turno"). Fica
DEPOIS do fantasma e ANTES do _update_ui: o combate só começa no
quadro seguinte (quem devolve o tempo é ritual_system._update_freeze),
então a HUD ainda desenha o estado selado uma vez.
```

<a id="valid-action-target-cells"></a>
## `_valid_action_target_cells`

```
Toda célula-alvo VÁLIDA da ação armada agora — o renderer acende um retículo
em cada uma (ver targeting_layer.gd / MatchRenderer._draw_targeting_overlay).
Reaproveita _is_valid_target_for_selected_action pra decidir; aqui só monta
a lista de CANDIDATAS a testar (torres do mapa + os alvos extras de cada
ação). Vazio pra ações com prévia própria (tower/feint_tower/wave) ou que
não miram célula.
```

<a id="bloco-47"></a>
## `bloco-47`

```
_is_lane_row, não `in troop_lanes`: numa lane LARGA (campo único)
só a fileira de cima carrega o id da lane, e as outras são a mesma
rota. _plan_at já aceitava todas — este aqui, que pinta o retículo
do alvo válido, aceitava só a primeira e mostrava metade da rota
como inválida. A faixa de virada fica de fora: ela só enche pelo
PORTAL (ver o ramo "wave" de _plan_at).
```

<a id="bloco-48"></a>
## `bloco-48`

```
Inclui a célula do herói inimigo — ver
ritual_system.interrupt_target_for_cell.

`_local_build_team()` e não "blue" fixo: no CLIENTE online quem
joga é o VERMELHO, e esta função decide se o clique vira ordem ou
abre o menu da torre (ver o ramo do cliente em _plan_at). Com
"blue" fixo o cliente perguntava "o VERMELHO tem ritual aqui?" —
ou seja, olhava pro ritual DELE MESMO. No host
_local_build_team() devolve "blue", então nada muda deste lado.
```

<a id="bloco-49"></a>
## `bloco-49`

```
O hino tem UM alvo só, a célula da Relíquia (ver
HeroAnthemSystem.target_cell). Faltava aqui, e caía no `return
false` lá embaixo — no HOST isso não aparecia, porque
_select_action("hero_anthem") sela a ordem na hora e nunca passa
por esta checagem; no CLIENTE aparecia feio: o caminho de rede de
_plan_at usa justamente esta função pra decidir entre "mandar a
ordem" e "abrir o menu da torre desta célula", e a célula da
Relíquia TEM torre (o Altar neutro). Resultado: apertar HINO no
leque de emote fechava o leque e abria o menu da torre do Altar,
sem mandar ordem nenhuma (relatado pelo usuário 2026-09-03,
"o herói fica parado no lugar e não se move").
```

<a id="reta-final"></a>
## RETA FINAL no `_select_action` (2026-09-23)

```
O ramo "interrupt" já recusava pelo TurnPhase.can_interrupt(). A regra da
RETA FINAL entrou lá (ver InterruptFinalStretch), e aqui só muda a FRASE:
sem isto o jogador leria "INTERROMPER só durante a BATALHA" no meio da
batalha. Mesmo padrão do FeintLock.STATUS. O botão já fica apagado, então
esta frase só aparece se o clique chegar no quadro da virada da trava.
```

<a id="espaco-caldeirao"></a>
## `espaco-caldeirao`

2026-09-25: com a base do herói ligada, ESPAÇO/ENTER viraram o atalho do PASSAR —
abrem/fecham o caldeirão (`BoardRing.toggle_base`) em vez de cortar a janela. Sem
base, cortam a janela como antes. Tecla segurada (echo) é ignorada.

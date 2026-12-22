# Notas de `scripts/towers/tower_context_menu.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
tower_context_menu.gd — o menu de contexto do tabuleiro (o painel
game.tower_menu): monta a lista de ações pra uma célula/torre clicada,
desenha o painel e o posiciona sem invadir os docks laterais. Tirado de
tower_system.gd em 2026-08-31 — só reorganização, nenhum comportamento
mudou.

Mesmo padrão de tower_support.gd / tower_variants.gd / tower_ghost.gd:
`core` é a referência de volta pro TowerSystem (a fachada) e `game` é a
referência de volta pro Node2D da partida. Chamadas a algo que ficou no
core (`_tower_level`, `_tower_slot`, `_is_capturable_tower`,
`_tower_upgrade_cost`, `_start_tower_feint`, os repasses de variante…)
levam `core.`; ao módulo de suporte, `core.support.<nome>` (rótulos e as
linhas de badge); funções deste próprio arquivo continuam diretas.

Quem chamava `game.tower_system._open_tower_menu(...)` / `._close_tower_
menu()` de fora (match, map_event_system, ritual_system) continua sem
mudar nada — tower_system.gd guarda um repasse de 1 linha pra cada.
preload em vez do class_name solto: o global_script_class_cache só conhece
um class_name novo depois que o editor varre o projeto, e este menu roda
direto pela partida.
```

<a id="open-tower-menu"></a>
## `_open_tower_menu`

```
`team` = de qual lado é a leitura do menu. "blue" pra todo mundo (AI,
tutorial, host online); "red" só pro CLIENTE online, que joga o lado
direito — sem isso o menu chamava blefe de captura numa torre azul, oferecia
Upgrade em torre inimiga, etc. `foe` é o outro lado.
```

<a id="foe-hero-ritual"></a>
## `foe_hero_ritual`

```
─────────────── CLIQUE NO HERÓI INIMIGO (2026-09-05) ───────────────
Pedido do usuário: "se eu clicar no Herói apareça lá tb a opção de
interromper ele". ritual_system.interrupt_target_for_cell já traduz a
célula do herói pro alvo real (o ritual dele) desde a mesma data — o que
faltava era o menu de contexto aceitar essa leitura. Só entra quando a
célula não tem NADA a dizer por si (sem torre, sem ritual de ninguém):
assim um herói parado em cima da própria obra continua abrindo o menu da
obra, que é a leitura mais rica.

CASO DE BORDA ACEITO DE PROPÓSITO: se o herói inimigo estiver pisando
numa célula VAZIA construível sua, este menu ganha da lista de
construção/blefe que apareceria ali. É o que se quer — ele só está no
seu campo com um ritual aceso porque acabou de fazer alguma coisa contra
você, e a jogada do momento é pará-lo, não erguer torre debaixo do pé
dele. A célula volta a oferecer construção assim que ele sai.
```

<a id="bloco-4"></a>
## `bloco-4`

```
Clicar no próprio blefe não abre menu nenhum (pedido do usuário
2026-08-26): não tem "Desistir" pra oferecer — um blefe não tem
plano por trás pra abandonar, é só o canal fingindo castar. Um
menu vazio (só título) ainda deixaria o jogador clicando em cima
tentando cancelar; melhor não abrir nada.
```

<a id="own-active-project-here"></a>
## `own_active_project_here`

```
UPGRADE/CONSTRUÇÃO PRÓPRIA EM ANDAMENTO (pedido do usuário 2026-09-01):
clicar na torre que já está evoluindo, OU na célula onde ela está sendo
ERGUIDA pela primeira vez, AGORA (não pausada — has_paused_here é outra
coisa, ver mais abaixo) não pode mais cair no menu morto de sempre
("RITUAL EM PAUSA" sem nenhum botão, só a frase "o herói precisa voltar
para concluir") — o pedido é justamente poder AGENDAR o upgrade
SEGUINTE (o primeiro, se ainda nem terminou de nascer), com ouro ou
sem, pra ele sair andando sozinho assim que o atual completar (ver
arcane_feint_match._consume_blue_queued_order).
```

<a id="effective-owner"></a>
## `effective_owner`

```
Dono/nível HIPOTÉTICOS pra torre ainda subindo: ela ainda não está em
game.towers (só entra lá em _complete_project), mas pro menu ela já É
sua e já vai nascer nível 1 — tower_system._tower_upgrade_effective_
level já devolve 1 sozinha aqui (tower_levels.get(cell, 1) tem 1 como
default), então só falta o "dono" pro botão de upgrade aparecer.
```

<a id="tower-slot"></a>
## `tower_slot`

```
TÍTULO DE QUALQUER TORRE = TIPO · NÍVEL (2026-09-08, pedido do usuário:
"tira essa palavra ALIADA e põe o tipo e o nível ali" e depois "faz o
mesmo pra inimiga e a neutra"). O "TORRE ALIADA/INIMIGA/NEUTRA" genérico
não somava nada que o resto do painel (cor da borda, ações, badges) já
não dissesse; o tipo e o nível eram a linha PEQUENA embaixo, que o mesmo
pedido mandou apagar. Torre ainda NASCENDO não está em game.towers — o
slot vem do projeto ativo, e o nível é o de quando ela terminar
(tower_system._tower_upgrade_effective_level).
```

<a id="badge-rows"></a>
## `badge_rows`

```
Regra geral (pedido do usuário 2026-08-26): todo ícone que a torre
mostra na base dela reaparece aqui, o MESMO ícone, com o número e duas
palavras dizendo o que faz — clicar na torre tem que explicar a
iconografia dela, não só listar ações. A lista vem de
TowerSupport._tower_buff_badges, a mesma que o renderer desenha no
tabuleiro; hoje ela devolve escudo/defesa/dano, e qualquer buff novo
que entre lá aparece aqui sozinho.
```

<a id="immunity-left"></a>
## `immunity_left`

```
PROTEÇÃO ANTI-CAPTURA (ver game.capture_immune_towers): torre que acabou
de trocar de dono avisa quantos turnos faltam pra poder ser disputada de
novo — pedido do usuário 2026-08-31 ("qnd clicar nela, eu quero o aviso
Imune por: 2 Turnos").
```

<a id="bloco-10"></a>
## `bloco-10`

```
O botão manual "DESISTIR DO RITUAL" foi removido (2026-08-28,
pedido do usuário: não fazia sentido como ação própria — desistir
só deveria acontecer como consequência de fazer outra coisa). Isso
já acontece sozinho: mandar o herói pra um MOVE ou INTERROMPER em
outro alvo pausa o ritual atual automaticamente (ver
ritual_system._maybe_abandon_departed_project), e uma nova ordem
de ritual (torre/upgrade/captura/...) noutro alvo também empurra o
atual pra vaga de pausa sozinha (ver _execute_arrived_order). O
botão só sobrava redundante em cima disso.
```

<a id="base-level"></a>
## `base_level`

```
Nível EFETIVO (ver tower_system._tower_upgrade_effective_level): se
este upgrade é o que já está em andamento nesta própria torre, o
"nível de partida" pro botão é o de QUANDO ELE TERMINAR, não o
atual — senão o botão ofereceria (e cobraria) o mesmíssimo upgrade
que já está rolando, em vez do seguinte. Uma torre ainda em
CONSTRUÇÃO (own_active_build_here) nasce nível 1 — a própria função
já devolve isso sozinha (tower_levels.get(cell, 1) tem 1 como
default pra uma célula que ainda nem existe em game.towers).
```

<a id="up-slot"></a>
## `up_slot`

```
Preço vira ícone de moeda + número ao lado do botão (pedido do
usuário 2026-08-25), não texto embutido como as outras ações
("CAPTURAR • 30") — só o Upgrade recebe esse tratamento porque é
a única ação cujo preço muda de torre pra torre (as outras são
custo fixo, sempre a mesma leitura). O 3º elemento aqui é lido
pelo loop de botões logo abaixo pra desenhar o ícone.
UM botão de upgrade, sempre. Até 2026-09-04 eram dois quando a
torre tinha variante — "manter a atual" e "virar pra outra",
mesmo preço. O "virar" saiu junto com o flyout de construção:
variante virou decisão de PRÉ-PARTIDA (ver MatchConfig
.player_tower_variants), e poder trocar no meio da partida
desmanchava exatamente o que a decisão comprou — se dá pra virar
depois, a build não é uma escolha, é uma sugestão, e o oponente
não consegue ler você pelo que você constrói.

O rótulo continua dizendo a variante quando ela existe, porque
isso é LEITURA, não escolha: o jogador quer confirmar o que está
evoluindo. Torre ainda em CONSTRUÇÃO não tem variante em
game.tower_variants (ela só entra quando o upgrade completa),
então cur_key sai "" e o rótulo cai no genérico.
```

<a id="bloco-13"></a>
## `bloco-13`

```
2026-09-07: os dois botões de texto viraram uma DUPLA DE ÍCONES
(ver tower_upgrade_icon_row.gd), pelo mesmo motivo que os quatro
de construção viraram fileira um dia antes — o rótulo comprido
("Lvl 2 · MURALHA" espremido em 122px ao lado da moeda) era a
parte defasada do menu. A variante saiu do botão e virou tooltip:
ela já está na linha de informação embaixo do título ("Nv 2 ·
PORRADA · MURALHA"), e o upgrade nunca troca de variante mesmo.
```

<a id="bloco-14"></a>
## `bloco-14`

```
Upgrade Feint TAMBÉM entra aqui (pedido do usuário 2026-09-01,
"esquecemos o Feint no menu de agendamento, é o núcleo do
jogo"): não é um blefe da ordem ATIVA (essa é real e visível,
não tem como esconder) — é um blefe da PRÓXIMA, agendado do
mesmo jeito que o upgrade real acima, esperando a atual
terminar antes de valer (ver arcane_feint_match.
_consume_blue_queued_order, queued_targets_current_project). Ele
é o segundo ícone da dupla montada logo acima.
```

<a id="bloco-15"></a>
## `bloco-15`

```
TORRE DISPUTADA NA CARA (2026-08-26): a única resposta é
INTERROMPER, e NUNCA um blefe — por isso a dupla de ícones
(action_pair, que sempre carrega um botão MENTIR) não entra aqui.
CAPTURAR solta ainda vale numa neutra (correr contra o ritual do
inimigo é jogada legítima).
```

<a id="bloco-16"></a>
## `bloco-16`

```
TORRE NEUTRA (ou neutra já capturada pelo inimigo, fora da
imunidade): CAPTURAR + MENTIR, no molde da dupla de upgrade
(2026-09-08, "padronizar os botões"). Antes: "CAPTURAR • 30" texto
+ "MENTIR" texto.
```

<a id="bloco-17"></a>
## `bloco-17`

```
TORRE INIMIGA construída: PROFANAR + MENTIR, a mesma dupla. Torre
que nasceu neutra não é profanável (só capturável), e enquanto o
inimigo canaliza aqui o `if enemy_project_here` lá em cima já tira
a dupla — PROFANAR é imune ao blefe e, oferecido nessa janela,
viraria a jogada segura que dispensa ler o adversário.
```

<a id="feint-action"></a>
## `_feint_action`

```
PORTAL da faixa de virada (2026-09-01, ver comeback_lane_system.gd): clicar
nele abre o MESMO painel de contexto de uma torre, só que sem nenhuma
leitura de game.towers — o portal não é torre, não tem nível, upgrade nem
captura.

O portal SEU não tem ação: ele já despeja tropa na faixa toda batida, de
graça, sozinho. O painel dele existe só pra dizer isso — clicar numa peça e
não acontecer nada é pior do que clicar e ler o que ela faz.

O portal DELE tem uma: PROFANAR, a ordem de sempre (game.PROFANAR_COST, herói
anda até lá e canaliza, interrompível). É a única alavanca que existe sobre o
fluxo da faixa — ver o bloco "O PORTAL" em comeback_lane_system.gd pra por
que virou ofensiva em vez de pedágio.
Uma entrada de menu de BLEFE, já sabendo se a carteira sustenta a mentira
(ver scripts/towers/feint_affordability.gd). O 3º elemento é 0 — este botão
não desenha preço em ícone, o número já está no rótulo — e o 4º é o que
_render_context_menu lê pra apagar o botão em vez de aceitar um clique que
a virada recusaria depois.
```

<a id="bloco-19"></a>
## `bloco-19`

```
Feint TAMBÉM no portal (pedido do usuário 2026-09-03: "o portal de
spawn da nova lane precisa ter o feint tb") — mesmo par real+blefe
que toda torre inimiga já oferece (ver _open_tower_menu, "Profanar
Feint"). O clique cai em order_planning._plan_at, ramo "feint", que
ganhou o caso do portal junto com este.
```

<a id="render-context-menu"></a>
## `_render_context_menu`

```
Desenha o menu de contexto do tabuleiro (o painel game.tower_menu) e o
posiciona ao lado de `cell` sem invadir os docks laterais. Separado de
_open_tower_menu em 2026-08-30, quando existiu um segundo menu de contexto
(o do herói inimigo, do ROUBAR — mecânica removida no mesmo dia). Ficou
separado porque vale a pena: montar a lista de ações e desenhar o painel
são duas responsabilidades diferentes.
`actions` = [[id, rótulo]] ou [[id, rótulo, preço_em_ícone]]; `badge_rows`
é o que _add_tower_menu_badges desenha entre o título e os botões;
`empty_detail` é a frase que aparece quando não há ação nenhuma.
`action_cell` = a célula que os botões MIRAM, quando ela não é a mesma que
foi clicada. Só o menu do HERÓI INIMIGO usa isso (ver _open_tower_menu): o
painel nasce ao lado do herói, mas o INTERROMPER mira o ritual dele.
```

<a id="menu-width"></a>
## `menu_width`

```
LARGURA DO PAINEL (2026-09-06): 190 continua sendo o menu de sempre, mas
a fileira de ícones de arquétipo dobrou de tamanho e agora PEDE a largura
dela (TowerBuildIconRow.row_width). Os rótulos centralizados abaixo saem
desta variável em vez do 174 fixo, senão o título ficaria colado na
esquerda no menu largo.
```

<a id="info-line"></a>
## `info_line`

```
Linha "Nv 2 · PORRADA · MURALHA" logo abaixo do título — nível, tipo e
variante de qualquer torre, inclusive inimiga (pedido do usuário
2026-08-31). "" quando não é torre de dono; aí não reserva altura.
NO MENU DA TORRE SUA ela some (show_info_line=false, 2026-09-08): tipo e
nível já estão no amarelo grande agora (ver allied_title em
_open_tower_menu), e a variante virou o tooltip do botão EVOLUIR. A linha
continua valendo pra torre INIMIGA/neutra, onde o título é genérico.
```

<a id="bloco-23"></a>
## `bloco-23`

```
A dupla EVOLUIR + MENTIR ocupa o mesmo lugar da fileira de arquétipos (as
duas nunca coexistem: uma é de torre sua, a outra de célula vazia), e
empurra os botões de texto que sobraram — VOLTAR AO RITUAL, por exemplo —
pra baixo dela.
```

<a id="has-icon-price"></a>
## `has_icon_price`

```
Ação com preço em ícone (hoje só "upgrade", ver 3º elemento
acima) encolhe o botão pra abrir espaço pro ícone de moeda +
número à direita, dentro da mesma linha — ver bloco logo
abaixo.
3º elemento = preço em ícone (só quando é > 0, ver _feint_action);
4º = "apagado", hoje só o blefe que a carteira não sustenta.
```

<a id="bloco-25"></a>
## `bloco-25`

```
Fonte um ponto menor + corte de texto SÓ nos botões com preço em
ícone (2026-08-31, mesmo pedido do rótulo encurtado acima): eles têm
48px a menos de largura pro texto que os outros, e sem isso a
variante mais longa ainda vazava por cima da moeda/número.
clip_text sobra como rede de segurança em QUALQUER botão daqui pra
frente — nenhum rótulo, mesmo um futuro, some sob outro elemento de
novo sem pelo menos truncar visivelmente.
```

<a id="bloco-26"></a>
## `bloco-26`

```
Apagado, NÃO removido — mesma leitura da fileira de ícones (ver
TowerBuildIconRow): a ação existe, é a carteira que ainda não
alcança, e o jogador precisa VER que ela volta quando a renda
entrar.
```

<a id="badge-row-height"></a>
## `BADGE_ROW_HEIGHT`

```
Uma fileira de "[ícone] +6 Dano Total" por linha, logo abaixo do título e
acima dos botões — os botões e a altura do menu já descem
BADGE_ROW_HEIGHT por fileira (ver _open_tower_menu). O ícone é o MESMO que
aparece na base da torre no tabuleiro; o que muda é o número (aqui é o
total do exército, lá é o desta torre) e o rótulo por extenso, que no
tabuleiro não caberia. Quais linhas existem quem decide é
TowerSupport._tower_buff_menu_rows.
```

<a id="interrupt-label"></a>
## `_interrupt_label`

```
Rótulo do botão INTERROMPER, nos DOIS lugares em que ele aparece (o menu do
herói inimigo e o menu da torre com ritual em cima). Uma função só de
propósito: os dois rótulos divergiriam no primeiro ajuste, e o jogador leria
preços diferentes pra mesma ação dependendo de onde clicou.

Desde 2026-09-06 interromper custa CARGA, não ouro (ver
scripts/match/interrupt_charges.gd), então o "•  50" saiu: com carga na mão o
botão é só INTERROMPER, e essa AUSÊNCIA de número é a própria mensagem — o
resto do menu cobra ouro, este não. Sem carga, o número que aparece é o que
importa agora: quantas viradas faltam pra próxima.
```

<a id="bloco-29"></a>
## `bloco-29`

```
TRAVA DO LEILÃO (pedido do usuário 2026-09-04: "não é possível mais
abandonar o leilão, seja ele qual for, qualquer um — vai ficar preso lá
até o resultado"). Todo outro jeito de armar uma ordem nova já barra
durante um leilão aberto (_select_action, _start_tower_build,
_start_tower_feint, HeroUltimateSystem._try_ultimate,
OrderPlanning._unhandled_input) — só este menu (aberto ANTES do leilão
começar e ainda visível na tela) não checava, e os botões dele vão direto
pra _plan_at/client_send_click sem passar por nenhum desses gates.
```

<a id="bloco-30"></a>
## `bloco-30`

```
TRAVA DA FASE DE COMBATE (2026-09-06, ver scripts/match/turn_phase.gd) —
pelo mesmo motivo da trava do leilão logo acima: este menu pode ter sido
aberto DENTRO da janela de decisão e continuar na tela depois que ela
fechou, e os botões dele vão direto pra _plan_at/client_send_click sem
passar por _select_action nem por OrderPlanning._unhandled_input, que são
onde a trava mora. Fecha o menu junto: deixá-lo aberto e mudo é pior que
não ter menu.
Nada a GUARDAR aqui, diferente do dock: toda ação deste menu já vem com a
célula alvo grudada, e o tabuleiro daqui a 7 segundos não é o mesmo.
Fecha o menu e avisa, sem buzzer.
```

<a id="bloco-31"></a>
## `bloco-31` — o ramo "build:<slot>" SAIU em 2026-09-22

```
Era o espelho REAL do "feint_build:": a fileira CONSTRUIR do par da célula
vazia chamava _start_tower_build + place_pending_tower_at e selava na
própria célula clicada. O menu de CONSTRUIR no tabuleiro foi removido
(torre nova só nasce pelo dock), então o ramo ficou inalcançável.
Ver #celula-vazia-so-mentir.
```

<a id="bloco-32"></a>
## `bloco-32`

```
"feint_build:<slot>" (ver _open_tower_menu, empty_buildable_here) também
não passa por _plan_at igual as ações normais — ele já sabe o alvo (a
célula clicada) E o arquétipo, então entra direto no fantasma-no-mouse
de _start_tower_feint pra deixar o jogador confirmar/reposicionar, do
jeito que a construção real já funciona. Pedido do usuário 2026-08-28.
```

<a id="bloco-33"></a>
## `bloco-33`

```
E SELA NA MESMA CÉLULA (2026-09-06, ver OrderPlanning.
place_pending_tower_at): o clique no ícone é a ordem, não um pedido
de mais um clique. _start_tower_feint continua sendo quem arma
`selected_action`/`pending_tower_slot` e ergue o fantasma — o
fantasma agora nasce já congelado no lugar, em vez de grudado no
mouse esperando confirmação que não tem o que decidir.
```

<a id="bloco-34"></a>
## `bloco-34`

```
O upgrade HERDA a variante que a torre já tem — ele nunca troca. O ramo
"upgrade_flip:<key>" existia aqui até 2026-09-04 e saiu com a decisão de
variante-no-loadout (ver _open_tower_menu). Continua passando por
pending_tower_variant, e não por leitura direta lá na frente, porque é
esse campo que o cliente online empacota na ordem (ver
net_match._pending_intent).
```

<a id="aim-key-empty-cell"></a>
## prévia da faixa de MIRA na célula vazia — SAIU em 2026-09-22

```
Toda a faixa de MIRA saiu do menu de contexto: a ordem de mira agora se
escolhe só na aba TORRES do loadout (BUILDS) e a torre nasce com ela.
Ver docs/notas/towers__tower_aim.md#a-faixa.
```


<a id="celula-vazia-so-mentir"></a>
## `celula-vazia-so-mentir` (2026-09-22)

```
CÉLULA VAZIA NÃO ABRE MAIS O MENU DE CONSTRUIR.

Pedido do usuário: "to pensando em remover o menu que abre quando clica
direto no terreno, pra não ficar confuso esse menu, deixar apenas a opção
de criar clicando pelas docks". O mesmo botão existia em dois lugares (os
4 arquétipos no dock esquerdo E os 4 no menu da célula), e o menu da
célula era o que a guia da primeira partida NÃO ensina — então ele só
aparecia como surpresa, logo depois de o jogador apertar MENTIR, e era
lido como "o MENTIR abriu o menu de construção".

Agora, com nada armado, clicar no chão vazio não abre nada. O único menu
que uma célula vazia abre é o do MENTIR (feint_only), e ele é todo ciano
(ver docs/notas/towers__feint_card_mark.md).

A trava mora em _open_tower_menu, e não só em quem chama: `empty_buildable
_here and not feint_only` fecha o menu e volta. Assim qualquer caminho
(clique do host, clique do cliente online, guia) cai na mesma regra.

O menu de uma torre DE PÉ não mudou: evoluir, vender, enviar, capturar,
profanar e os blefes deles continuam onde estavam.
```

<a id="verbos-na-dock"></a>
## `verbos-na-dock`

```
OS VERBOS SAÍRAM DO MENU (2026-09-23). EVOLUIR, ENVIAR, CAPTURAR e todas as
MENTIRAS (evoluir, enviar, vender, capturar) passaram pra gramática única do
celular: dock = verbo, toque = alvo, barra do meio = VERDADE ou MENTIRA (ver
scripts/ui/verb_bar.gd e scripts/ui/target_verb_aim.gd). Motivo: o menu
flutuante no meio do tabuleiro, com a mentira EMBAIXO da verdade numa grade
2x2, era o único lugar do jogo com esse desenho; no celular o dedo cobria o
painel e foi nele que aconteceu o erro de apertar VENDER querendo ENVIAR.

O menu virou FICHA: título (TIPO · NV), ícones da torre explicados e o que
não tem dono na dock (VOLTAR AO RITUAL, INTERROMPER no herói/ritual). A
limpeza é UMA só, logo antes do _render_context_menu: upgrade_row e
action_pair esvaziados, ações de texto filtradas. O código que monta os
botões ficou DORMENTE acima dela (o projeto não tem git — voltar atrás é
apagar esse bloco; os originais estão em
backups/barra-verdade-mentira-2026-09-23/). O caminho feint_only (célula
vazia com o MENTIR da dock armado) também ficou dormente: sem o botão, nada
mais arma "feint" sozinho.

Torre SUA que pode evoluir nem abre a ficha: o toque arma o EVOLUIR nela
(TargetVerbAim.try_shortcut). A ficha aparece pro resto (torre inimiga, sua
torre nível 3, neutra imune...).
```

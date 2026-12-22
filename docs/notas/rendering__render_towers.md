# Notas de `scripts/rendering/render_towers.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
render_towers.gd — camada das TORRES (quebra de match_renderer.gd,
2026-09-09). A torre em si e tudo que se pendura nela: marcas de selo,
contagem regressiva da profanação, o X e a barra do APAGÃO, os selos de
buff no pé, a dica da Forja e o selo de "evolução confirmada".
```

<a id="neutral-flag-gray"></a>
## `NEUTRAL_FLAG_GRAY`

```
Cinza da relíquia SEM dono nenhum ainda. A bandeirinha de posse foi removida —
quem sinaliza a torre da relíquia agora é o próprio selo de Capturar
(TowerHintChips.draw_capture_hint). Este cinza continua aqui porque quem tinge
a ARTE da torre neutra ainda o usa (TowerSystem._sync_tower_node).
```

<a id="draw-upgrade-confirmed-badge"></a>
## `_draw_upgrade_confirmed_badge`

```
Anel pulsando na base da torre entre o clique em "Upgrade Lvl N" (que sela a
ordem na hora) e o início de verdade do ritual — até lá nada na TORRE mudava,
só o texto de status embaixo. Some quando blue_project/red_project nasce (a
barra "EVOLUINDO TORRE" assume). NUNCA para "feint_upgrade": mostrar a
confirmação num blefe entregaria o blefe.
```

<a id="bloco-4"></a>
## `bloco-4`

```
Iconografia de buff na BASE da torre. Cada ícone vem com o NÚMERO que vale
(ex.: "+3", "-1"). Quem decide quais selos existem é
TowerSupport._tower_buff_badges — a MESMA lista que o menu da torre desenha,
pra ícone e número nunca discordarem. `tower_pos` já é o centro da célula do
pé da torre. As medidas moram em res://tuning/tower_badge_tuning.tres e o
DESENHO em scripts/rendering/tower_base_badges.gd (variante e buff se
sobrepunham por dividirem a mesma âncora).
```

<a id="bloco-5"></a>
## `bloco-5`

```
Ponto de entrada da camada de selos (tower_badge_layer.gd), desenhando no
CanvasItem DELA (z acima das torres). Some enquanto o MENU DA TORRE está
aberto: o painel nasce colado na torre e cortava os números — e ele já lista
os mesmos ícones por extenso. Torre selada não mostra selo (parou de disparar).
```

<a id="blackout-x-color"></a>
## `BLACKOUT_X_COLOR`

```
"SELADA N" + X dourado nas torres desligadas (Blackout / Profanar) e o anel
pulsante do telegrafe de Surto. Na tower_badge_layer (z 6) pra ficar NA
FRENTE da arte da torre. O Surto está desativado hoje
(tower_system._tick_arcane_events); o desenho fica de reserva.
Cor do X do APAGÃO TOTAL: vermelho apagado, pra ler diferente do X dourado de
torre SELADA (profanação) — são estados diferentes.
```

<a id="blackout-pulse"></a>
## `blackout_pulse`

```
APAGÃO TOTAL em vigor: X sem o rótulo "SELADA N" — o apagão dura 1 turno,
contar turno em cima de cada torre só poluiria. O esmaecimento é feito no
nó da torre (TowerSystem._update_disabled_tower_fx). GERADOR
(blackout_shield.gd): leva X só o lado que NÃO religou o gerador — é o
contraste (metade do mapa com X, metade sem) que mostra quem escapou.
Pulsa junto em TODAS as torres na mesma fase: o tabuleiro inteiro
respirando no mesmo compasso é o que faz ler como um apagão só.
```

<a id="draw-seal-countdown"></a>
## `_draw_seal_countdown`

```
Contador "n/N" da torre PROFANADA/selada, logo abaixo do X. `n` sobe a cada
turno (1/4, 2/4…) e some quando a torre reativa — lê como "quanto já passou
da pena". Sem caixa de fundo: só o número, fonte 7, contorno pra não sumir em
cima da arte.

N (a duração total) vem de game.disabled_tower_span (PROFANAR = 4, Surto = 3).
Sem span registrado, cai pra mostrar só quanto falta.
```

<a id="draw-blackout-marker"></a>
## `_draw_blackout_marker`

```
Marcador do APAGÃO TOTAL (scenes/events/apagao.tscn, célula game.blackout_cell).
NÃO é capturável nem interagível: é o AVISO do evento — arte no chão +
plaquinha + contagem. Só existe dentro da janela de aviso. O número é
desenhado em cima do Area2D "contagem" posicionado dentro da cena
(game.BLACKOUT_COUNTER_NODE), pra mover o contador ser arrastar o nó no
editor. Ao zerar, game.blackout_flash dispara o estouro e
TowerSystem._tick_blackout desliga as torres. Chamado da tower_badge_layer
(z 6) pra o número ficar na frente do ícone (nó em z 2).
```

<a id="warning"></a>
## `warning`

```
Não roda no TUTORIAL, e some fora da janela de aviso (nada de número na
tela na virada 0). O flash mantém o marcador aceso um instante DEPOIS de
zerar, senão ele sumiria justo no frame do estouro.
SÓ NA JANELA DE AVISO (2026-09-07, 2ª passada). Antes o tile continuava
aceso durante o apagão inteiro, com anel, placa e contagem em cima —
"poluição visual, tira todas essas merdas daí... pode tirar o ícone do
evento também". Durante o apagão em vigor o tabuleiro já conta tudo pelas
torres (X + barra de tempo, ver _draw_sealed_tower_marks); o tile só
precisa existir enquanto ele é o GERADOR, ou seja, enquanto dá pra
interagir com ele.
```

<a id="bloco-11"></a>
## `bloco-11`

```
O anel vermelho de onda de choque saiu junto com a placa (2026-09-07): era
ele o "colorect circular" da queixa. Sobrou só o TILE do gerador (que
MapEventSystem._show_marker não cria pro GERADOR — sem esta função a célula
do apagão nunca ficava visível pro jogador).
```

<a id="blackout-bar-width"></a>
## `BLACKOUT_BAR_WIDTH`

```
A BARRA DE APAGÃO DE CADA TORRE (2026-09-07, 2ª passada). Substitui a placa
"TUDO APAGADO — VOLTA EM 14s" que ficava no meio do mapa: o usuário mandou
tirar o texto e a placa e pediu isto no lugar — "pra sinalizar que um lado
está apagado (ou os dois), vamos colocar essa barra regressiva de 14 segundos
em cada torre que está apagada, abaixo do X se estiver no norte, se estiver no
sul coloque acima do X".

POR QUE ABAIXO NO NORTE E ACIMA NO SUL: a barra fica sempre do lado de FORA
do tabuleiro em relação ao dono da torre, então ela nunca cai em cima da torre
seguinte da mesma coluna nem some atrás da arte da torre de trás.

O tempo é o mesmo da placa antiga: as viradas inteiras que faltam mais o resto
da virada atual (game.beat_left), então ela encolhe frame a frame junto com a
TurnBar do rodapé em vez de dar saltos de turno.
```

<a id="draw-tower-buff-badges"></a>
## `_draw_tower_buff_badges`

```
Ponto de entrada da camada de selos (tower_badge_layer.gd). Só decide QUAL
torre está em foco e delega o desenho — quem mede e distribui o espaço do pé
da torre é o TowerBaseBadges. Os selos de BUFF só aparecem na torre em foco; a
IDENTIDADE (variante + nível) fica visível sempre (herdeira do rótulo de hover
deletado — no celular não há outro jeito de saber o nível sem abrir o menu).
Pra voltar ao comportamento antigo: TowerBadgeTuning.identity_always = false.
```

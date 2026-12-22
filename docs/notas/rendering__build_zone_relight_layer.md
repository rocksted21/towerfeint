# Notas de `scripts/rendering/build_zone_relight_layer.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
build_zone_relight_layer.gd — a ZONA DE CONSTRUÇÃO do jogador acendendo em
cascata quando a fase de combate acaba (2026-09-06).

Pedido do usuário, na mesma frase em que pediu a dock religando: "crie tb um
efeito visual usando o nosso HALO nos tiles, religando eles em cascata,
combinando com o efeito da dock, pra mostrar que agora nós podemos
novamente construir ali naquela área".

─── É A MESMA ONDA, NÃO UMA PARECIDA ───
A camada da dock mede onde está o primeiro e o último degrau de botões e
entrega essa FRENTE pro relógio (RelightWave.set_front). Aqui só se
pergunta "quando a frente chega na altura desta célula?" — por isso a conta
converte a célula pra coordenada de TELA
(get_global_transform_with_canvas) em vez de usar o número da fileira: o
dock mede em pixel de tela, e duas réguas diferentes dariam duas ondas
parecidas, que é exatamente o que se lê como bug.

A única diferença é o `tile_col_stagger`: a coluna mais perto da dock
acende primeiro. A energia sai de onde o dedo está e corre pro campo.

─── O QUE APARECE EM CADA CÉLULA ───
  1. ANEL fechando de fora pra dentro (nasce maior que a célula e trava
     nela) — "esta casa voltou a ser sua".
  2. HALO: retângulos concêntricos com alfa caindo. Brilho quadrado sem
     textura e sem shader; num jogo de pixel art um glow borrado destoaria
     de tudo (mesma razão do hero_status_pip desenhar a moeda na mão).
  3. CANTINHOS em L nas quatro pontas — é o que faz ler como CASA DE
     CONSTRUÇÃO e não como mancha de luz.
  4. MOLDURA da célula, a linha inteira em volta. Só aparece no que FICA
     (ver abaixo); durante a onda quem faz esse papel é o anel fechando.

─── O GRID QUE FICA (2026-09-06, 3ª passada) ───
Depois que a onda passa, o desenho não some: ele baixa o volume e RESPIRA
enquanto a janela de decisão está aberta. Pedido do usuário: "no late game
eu me perdi um pouco no posicionamento dos grids de construção de torre...
mantenha aquele grid azul (HALO) no chão da zona de construção". Antes o
que sobrava eram quatro cantinhos a 0.07 de alfa — some no meio de um campo
cheio. Agora fica o MESMO desenho (halo + moldura + cantos) num volume
baixo; ver TUNING.tile_hold_* pros números.

A respiração usa RELÓGIO DE PAREDE, e não `delta` acumulado: a fase de
decisão nasce de um congelamento com Engine.time_scale = 0, onde `delta`
chega ZERO em todo _process (mesma razão do RelightWave — ver o cabeçalho
dele).

─── O MOUSE EM CIMA DE UMA CASA VAZIA (2026-09-08) ───
O realce BRANCO de chão vazio (MatchRenderer._draw_grid_hover) tinha sido
morto em 2026-09-07 por não informar nada; com o grid azul reforçado o
usuário sentiu a falta dele e pediu a troca: "em vez do grid branco, quando
eu passar o mouse em cima de uma célula vazia, reforce ainda mais o grid
AZUL que temos ali — mais claro, parecendo mais aceso; e mantenha o
efeitinho que deixa os vizinhos um pouco mais claros".

Então o hover não é um desenho novo: é VOLUME deste mesmo grid (ver
_hover_gain e TUNING.tile_hover_boost). Uma cor só, dois volumes.

─── SÓ COM O DOCK ARMADO (2026-09-09) ───
O grid parado ficava aceso a janela de decisão INTEIRA, mesmo sem o jogador
ter clicado em nada — usuário: "quero que ele só apareça quando eu clicar
pra fazer alguma torre, ou clicar pra sabotar... alguma interação da dock,
seja qual for. Tá sujando muito a tela". `_showing()` agora também exige
`not match_node.selected_action.is_empty()`: o grid só acende quando existe
uma AÇÃO ARMADA no dock (torre, feint_tower, profane/SABOTAR, capture etc. —
qualquer coisa que ordem_planning grava em `selected_action`). Assim que o
jogador cancela/sela a ordem e `selected_action` volta a `""`, o grid apaga
de novo. A onda de religar pós-combate (`_wave_running`) continua
independente disso — é feedback automático de "a área liberou", não pede
clique.

─── HOVER TAMBÉM ARMA (2026-09-09, 2ª passada) ───
Só com o dock armado ficou curto demais: usuário pediu "ao passar o mouse em
cima da zona de construção também deve mostrar o grid azul" — sem clicar em
nada, só encostar o cursor já devia dar o lembrete de "aqui dá pra construir".
`_hold_armed()` (ver `hold-armed` abaixo) passou a aceitar as DUAS portas:
`selected_action` não-vazio OU o hover em cima de uma casa da própria zona
(`_hover_in_build_zone`, que reusa `_build_cells` — mesma lista que decide
onde a onda acende). Continua só nas casas do PRÓPRIO time: passar o mouse no
campo do inimigo não acende nada, porque lá não é zona de construção sua.

─── FADE DE ENTRADA/SAÍDA (2026-09-09, 2ª passada) ───
Com o grid entrando e saindo toda hora (dock arma/desarma, mouse entra/sai da
zona), o corte seco começou a incomodar: usuário — "o halo tá saindo muito
brusco". Antes `_showing()` era um bool puro lido direto de `_hold_armed()`;
agora existe `_hold_fade` (ver campo no topo do arquivo), um float 0↔1 que
`_advance_hold_fade()` empurra em direção ao alvo (`_hold_armed()` ? 1 : 0) no
ritmo de `TUNING.tile_hold_fade_seconds` (0.25s por padrão). `_hold_amount()`
multiplica o resultado por ele, e `_showing()` passou a testar `_hold_fade >
0.001` em vez do bool bruto — assim a camada continua desenhando (e
redesenhando) enquanto o fade ainda está em trânsito, mesmo depois do pedido
de esconder já ter chegado. RELÓGIO DE PAREDE de novo (`Time.get_ticks_msec`),
pela mesma razão do resto do arquivo: `delta` do `_process` chega zero com
`Engine.time_scale = 0`.

─── POR QUE UMA CAMADA PRÓPRIA ───
Mesma razão das outras (core_gate_layer, tower_badge_layer...): o _draw do
tabuleiro tem z_index -1 e só redesenha quando a partida pede. Esta
animação roda com Engine.time_scale = 0 (a fase de decisão é um
congelamento) e precisa de um _process próprio chamando queue_redraw todo
quadro. z_index 0: em cima do chão, embaixo de tropa/torre — é efeito de
CHÃO, não pode tapar peça.

Nasce em match_bootstrap.
```

<a id="process"></a>
## `_process`

```
Redesenhar tem custo (são 20 células com halo, anel e cantos) e o que está
na tela fica lá até alguém pedir de novo — um CanvasItem guarda os próprios
comandos. Então: enquanto a onda corre, redesenha todo quadro; quando ela
acaba, redesenha UMA vez (pra assentar nos cantinhos apagados) e para.

Sem isso a camada ficava desenhando 7 segundos inteiros de janela de
decisão pra pintar exatamente a mesma coisa quadro após quadro.

A exceção é a RESPIRAÇÃO do grid parado (tile_hold_pulse_hz > 0): aí o
desenho muda de verdade a cada quadro e não há o que economizar. Pôr o
pulso em zero devolve o comportamento antigo — desenha uma vez e para.
```

<a id="cell-hold"></a>
## `cell_hold`

```
O REALCE DO MOUSE é volume do MESMO grid (ver TUNING.tile_hover_boost):
a casa sob o cursor acende, as vizinhas dão um passo à frente. Entra
aqui, no `hold`, e não como um desenho a mais por cima — assim halo,
moldura e cantos sobem juntos e a célula lê como LIGADA, e não como
uma célula normal com uma luz colada em cima.
```

<a id="draw-halo"></a>
## `_draw_halo`

```
HALO: do maior/mais fraco pro menor/mais forte, todos centrados na célula.
Empilhar translúcido é o que faz o quadrado "brilhar" sem blend aditivo —
este canvas é o chão do tabuleiro, com terreno pintado por baixo, e ADD ali
estoura a cor do mapa.
```

<a id="draw-grid"></a>
## `_draw_grid`

```
A MOLDURA da célula — só existe no grid parado. Durante a onda quem cerca a
casa é o anel fechando (_draw_ring), e desenhar os dois juntos daria linha
dupla no momento em que a célula está mais carregada.

`grow(-0.5)` encolhe meio pixel: draw_rect com espessura pinta CENTRADO na
linha, então sem isso a moldura vaza meio pixel pra fora da célula e as
casas vizinhas ficam com uma linha o dobro de grossa entre elas.
```

<a id="hover-cell"></a>
## `_hover_cell`

```
A célula sob o ponteiro, ou {-1,-1} quando não há realce a fazer.

As guardas são as MESMAS do realce de hover do renderer
(MatchRenderer._draw_grid_hover), e pelos mesmos motivos: no TOQUE não
existe hover — só a célula parada da mira de duas etapas (touch_place_aim) —
e o ponteiro em cima de um botão da HUD não pode acender chão nenhum (era
isso que fazia o chão brilhar por baixo do botão de PULAR).
```

<a id="build-cells"></a>
## `_build_cells`

```
As casas onde ESTE jogador pode plantar torre: as fileiras de construção do
mapa (game.tower_rows, que muda com o layout — ver map_layout.gd) na metade
dele (0–4 azul, 6–10 vermelho, o mesmo recorte de
tower_geometry._resolve_tower_anchor). Célula já ocupada por torre fica de
fora: acender "pode construir" em cima de uma torre pronta seria mentira.
```

<a id="convite"></a>
## `convite`

2026-09-25: o convite do anel passou a desenhar a onda que sai do herói e os
alvos que o ouro paga (ver `ui__board_ring__invite__invite_wave.md`). Em
2026-09-28, a cascata normal do grid voltou a usar `RelightWave` quando o beat
muda; o modo padrão de combate contínuo não abre uma janela de decisão. No modo
com janela, a borda de abertura também pode iniciar a onda. No cliente, o beat
vem no retrato do host e cada aparelho anima localmente apenas sua zona. A onda
do convite continua com seus próprios anel e realces de alvo.

Com o anel de construção aberto (2026-09-28), ver [anel-coluna](#anel-coluna).

<a id="anel-coluna"></a>
## `anel-coluna`

2026-09-28. Com o anel de CONSTRUÇÃO aberto (`BoardRing.build_confirmation_cell`):

- a zona tocada (as duas fileiras da torre) fica vermelha;
- só a célula exata tocada permanece azul e recebe o volume cheio do hover
  (`tile_hover_boost`), inclusive no cliente online, cujo grid normal é vermelho;
- as demais zonas mantêm a cor normal do jogador local;
- o hover do mouse some enquanto o anel está aberto (senão o brilho andava
  pela zona e competia com a célula escolhida);
- NO COMBATE o grid parado não tem pedido pra aparecer (`planning_open` falso
  com `combat_only`), então o anel sozinho passou a acender (`_ring_only`) — só
  a zona dele, a outra fica apagada. Antes disso o realce da escolha só existia
  no Turno Zero e na janela. Quando o anel fecha e era só ele, o grid sai junto,
  sem o fade (evita um quarto de segundo do grid inteiro piscando).

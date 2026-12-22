# Notas de `scripts/world_alert_overlay.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
Camada só pros avisos flutuantes ("TORRE NÍVEL 2!", "TORRE CAPTURADA!" etc,
ver _show_floating_alert em arcane_feint_match.gd). Existe porque draw_rect/
draw_string desenham no CanvasItem do NÓ que os chama — como esses avisos
eram desenhados dentro do _draw() do tabuleiro (z_index 0), ficavam atrás
de qualquer torre/tropa recém-colocada (z_index até 5). Este nó só serve
de "bandeja" com z_index acima de tudo; quem manda nos dados continua
sendo match_node.floating_alerts.
```

<a id="orc-cave-taunt-font-size"></a>
## `ORC_CAVE_TAUNT_FONT_SIZE`

```
Fonte da provocação da caverna (ver _draw_world_taunts) — menor que a dos
avisos de torre (WORLD_TAG_FONT_SIZE) porque a mensagem sai de um ponto
apertado (a boca da caverna, não uma célula inteira) e originalmente
herdava HERO_TAUNT_FONT_SIZE (8, pensada pra caber acima de um herói
inteiro) — grande demais ali, pedido do usuário 2026-08-21.
```

<a id="bloco-3"></a>
## `bloco-3`

```
Palavra da ação do ritual em andamento ("Construindo", "Capturando"…).
Mora nesta camada (z 10) porque precisa ficar acima da BANDEIRA da torre
(tower_flag_layer, z 7) — na tower_badge_layer (z 6), onde nasceu, ela
brigava com a bandeira da torre neutra. Desenhada ANTES dos avisos
flutuantes: um "TORRE NÍVEL 2!" continua sendo a coisa mais na frente.
```

<a id="bloco-4"></a>
## `bloco-4`

```
CENA DO CANCELAMENTO (barra condenada tremendo, cacos, "CANCELADO",
moedas do preço) — 2026-09-05. Mora nesta camada pelo MESMO motivo da
palavra logo acima, e com urgência maior: no canvas do tabuleiro (z -1)
ela era desenhada atrás da torre e do herói, e o momento mais importante
do jogo acontecia escondido. Vem DEPOIS da palavra do ritual vivo: quando
os dois existem no mesmo frame (o herói cancela um ritual enquanto
sustenta o dele), quem morre é o assunto.
```

<a id="bloco-5"></a>
## `bloco-5`

```
CENA DE PAGAMENTO DO LEILÃO (2026-09-08): as moedas do lance vencedor
atravessando a tela de uma placa de ouro pra outra durante o congelamento
kind "auction". Antes de _draw_alerts de propósito — o placar flutuante
"AZUL X x Y VERMELHO" continua sendo a coisa mais na frente.
```

<a id="bloco-6"></a>
## `bloco-6`

```
O cronômetro + contador de virada SAÍRAM daqui em 2026-09-05 (pedido do
usuário: tirar a caixa de cima do tabuleiro). Viraram HUD, no topo do dock
direito — ver scripts/ui/match_clock_dock.gd, e o voo do número da virada
em scripts/ui/match_beat_flight.gd. Esta camada não desenha mais tempo
nenhum.
```

<a id="bloco-7"></a>
## `bloco-7`

```
FASE DE REVELAÇÃO (ver game.REVEAL_SECONDS / renderer._draw_order_
reveal): por ÚLTIMO de propósito. O véu escuro dela precisa cobrir
tudo o que já foi desenhado — tabuleiro, torre, tropa, herói e os
avisos acima — e os rótulos dela ficam por cima do próprio véu só
porque saem depois na mesma _draw().
```

<a id="boxless"></a>
## `boxless`

```
boxless (resultado do leilão, pedido do usuário 2026-09-05 — "não faça
mais a caixa de texto"): sem o retângulo escuro nem a moldura colorida;
só a palavra, com um contorno escuro pra continuar legível sobre o
tabuleiro. O empilhamento anti-encavalamento (placed/lift) continua
valendo — só o fundo saiu.
```

<a id="draw-world-taunts"></a>
## `_draw_world_taunts`

```
Fala da caverna (match_node.world_taunts, ver _orc_cave_fire) — só sobe e
desaparece, SEM dançar letra por letra (pedido do usuário 2026-08-28: "não
dava pra ler as palavras"; era bob+tilt por letra, igual _draw_hero_taunts,
e virou ilegível numa mensagem tão pequena/perto quanto a da caverna).
draw_string desenha no CanvasItem do NÓ que o chama, e _draw_outlined_text
mora no match_node (z_index -1) — chamar de lá dali de dentro deste
_draw() ainda desenharia no canvas ERRADO. Por isso a versão com contorno
também está reimplementada aqui embaixo (_draw_outlined_text_here), não
reaproveitada.
```

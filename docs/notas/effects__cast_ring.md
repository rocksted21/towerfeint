# Notas de `scripts/effects/cast_ring.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
Anel + barra que aparece sobre uma torre enquanto um herói sustenta um
ritual (castar torre / capturar / evoluir / profanar / feint). ANTES era
desenho procedural em MatchRenderer._draw_project (game.draw_arc de raio 20
+ dois draw_rect da barra); virou CENA a pedido do usuário 2026-08-27 pra
poder ser editada no editor (scenes/effects/CastRing.tscn).

Instanciada, posicionada e liberada por RitualSystem._sync_cast_rings —
um nó por time (game.cast_ring_blue / game.cast_ring_red). Só o ritual VIVO
usa esta cena; o ritual PAUSADO (raro, esmaecido) continua no desenho
procedural do _draw_project.

Editável no editor: o Line2D "Ring" (cor/espessura/pontos) e os dois
ColorRect "BarBg"/"BarFill" (cor/tamanho/posição). O script só pinta a cor
do time e estica o BarFill conforme o progresso — trocar a arte é seguro
desde que os três nós continuem existindo com esses nomes.

Z-INDEX (2026-08-29, pedido do usuário "suba a barra de progresso, bem
alta"): o nó RAIZ continua no chão (z 0, posto por
ritual_system._sync_cast_ring_team — pedido do mesmo dia pra o anel/partícula
ficarem ABAIXO da torre e do herói). Quem sobe é só a BARRA: BarBg e BarFill
carregam z_index próprio na cena (9 e 10), e como z_as_relative é o padrão
eles somam ao 0 da raiz — ou seja, a barra passa por cima de torre (1),
tropa (2), projétil (3), herói (5), selos (6) e da bandeira da torre (7),
sem arrastar o resto do efeito junto.

A palavra da ação ("Construindo"/"Capturando", ver
MatchRenderer._draw_ritual_action_word) se ancora no TOPO do BarBg lido daqui
em tempo real: mover ou redimensionar a barra no editor move a palavra junto,
sem mexer em código. Desde 2026-09-05 a palavra fica ACIMA da barra (era
abaixo) — palavra e barra viraram um bloco só, sempre nessa ordem, dos dois
lados da torre (ver place_block).
```

<a id="bar-home-y"></a>
## `_bar_home_y`

```
Y AUTORADO da barra na cena (o lado "de cima", padrão). Guardado no _ready
porque place_block precisa poder VOLTAR pra ele depois de ter espelhado o
bloco pro lado de baixo — sem isso o valor da cena se perderia no primeiro
flip e a barra nunca mais subiria pro lugar certo.
```

<a id="bloco-3"></a>
## `bloco-3`

```
2026-09-06, pedido do usuário ("sai esse castring feio"): o rodamoinho de
partículas em volta da TORRE em ritual virou poluição visual — quem cerca
a torre agora é a marcha tracejada (ver
MatchRenderer._draw_ritual_footprint_dashes). Fica calado por padrão;
quem precisa dele de volta (marcação de célula de evento, ver
MapEventSystem._sync_cell_ring) liga explicitamente com
set_particles_active(true).
```

<a id="place-block"></a>
## `place_block`

```
De que LADO da torre o bloco palavra+barra fica (2026-09-05, print do
usuário com o herói ao NORTE de uma torre que ele estava construindo: o
bloco subia por cima da placa de vida dele).

Quem decide é RitualSystem._sync_cast_ring_team, que sabe onde o herói
está; aqui só se aplica. `below_y` vem do tuning (TowerBadgeTuning.
ritual_block_below_y) — o lado de CIMA continua sendo o que estiver
autorado na cena, então mexer na barra pelo editor continua valendo.

Só a BARRA se move: a palavra se ancora no topo dela em tempo real (ver
MatchRenderer._cast_bar_top) e vai junto sozinha, e o anel/partícula ficam
onde estão, centrados na torre.
```

<a id="barra-por-codigo"></a>
## Barra recriada por código (2026-09-26)

O usuário, jogando o SÓ COMBATE: "não tá aparecendo a barra de progresso de
construção". Causa: `scenes/effects/CastRing.tscn` perdeu os nós `BarBg` e
`BarFill` (a cena está com data de 2026-09-13 e só tem as partículas). O script
procurava os nós com `get_node_or_null`, não achava e ficava quieto — sem barra
em construir, evoluir, capturar, vender e enviar.

Correção: sem os dois nós na cena, o `_ready` cria os dois por código
(`fallback_bar_size` 40x7, `fallback_bar_y` -38, z 9/10 como os originais).
Se alguém recolocar BarBg/BarFill na cena, os da cena mandam e o código não
cria nada. Não se editou o .tscn porque o editor fica aberto.

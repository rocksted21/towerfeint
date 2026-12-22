# Notas de `scripts/rendering/terrain_adorno_sair.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
terrain_adorno_sair.gd — a TORRE ESMAGA O ADORNO (2026-09-08, pedido do
usuário).

─── A IDEIA ───
A zona de construção começa BONITA — tumbas, ossos, um esqueleto grande —
pintadas pelo usuário na camada "Adornos_sair" de cada cena de terreno. Ela
fica POR CIMA da zona pelada ("chao escuro_CONSTRUCAO"), que é o chão limpo
onde a torre de fato pousa.

Quando uma torre nasce, os tiles de adorno debaixo dela SOMEM e aparece o
chão pelado de baixo. A zona vai ficando calva conforme a partida anda — a
marca de que aquele campo foi tomado.

Repare que é o INVERSO do que a Torre_Orc_Especial faz (ela CARREGA um
avental de chão próprio, ver tower_system._sync_tower_node): lá a torre traz
terreno; aqui ela tira. Aquela continua sendo o caso especial dela.

─── POR QUE AGRUPA EM PEÇAS, E NÃO APAGA POR CÉLULA ───
Pergunta do usuário: "eu devo fazer 5 nodes de adornos_sair, cada um do
tamanho de 1 grid?" Não precisa — e apagar por retângulo de célula também
não serve: uma tumba desenhada em cima da divisa entre dois grids sairia
cortada ao meio.

Então na largada o módulo varre a camada e junta os tiles VIZINHOS em PEÇAS
(flood fill; a diagonal conta ou não, ver TerrainArenaTuning
.agrupa_na_diagonal). Se qualquer pedaço de uma peça cai debaixo da torre, a
peça INTEIRA sai. O usuário pinta um esqueleto atravessado em 3 grids sem
pensar em grade e ele sai inteiro.

─── O ESMAECER ───
TileMapLayer não tem alpha por tile, então não dá pra apagar "aos poucos" na
própria camada. A peça é MUDADA DE CASA: nasce uma TileMapLayer nova, irmã,
com o mesmo tileset e a mesma transformação, os tiles da peça são pintados
nela e apagados da original — e é essa cópia descartável que esmaece e
afunda antes de morrer. Do lado de fora parece que o pedaço afundou; por
dentro a camada do usuário só perdeu tiles.

QUEM CHAMA. tower_system._sync_tower_node, no ramo que CRIA o corpo da torre
— o único ponto por onde toda torre passa uma vez só, seja construída pelo
jogador, pela IA, herdada do começo da partida ou chegada num retrato de
rede (ver net_match._apply_snapshot).
```

<a id="pieces"></a>
## `_pieces`

```
Peças ainda de pé. Cada uma:
  layer  — a TileMapLayer de origem (a "Adornos_sair" daquele lado)
  cells  — Array[Vector2i] das células DELA (coordenadas de tile, não de grid)
  rect   — Rect2 do contorno da peça no espaço do TABULEIRO (o mesmo em que
           game._cell_to_pos fala), pra a comparação com o footprint da
           torre ser uma conta só.
```

<a id="piece-rect"></a>
## `_piece_rect`

```
Contorno da peça no espaço do TABULEIRO. Passa pelo espaço GLOBAL porque a
camada de adorno do lado vermelho está espelhada (scale.x = -1) dentro de um
nó deslocado — sem converter de verdade, a tumba da direita seria comparada
com um retângulo do lado errado do mapa.
```

<a id="footprint-rect"></a>
## `_footprint_rect`

```
Retângulo do tabuleiro que a torre ocupa. `_tower_footprint_cells` já
devolve a zona de construção INTEIRA (as duas fileiras), que é o espaço que
a torre reserva pra crescer — então o adorno some pelo espaço reservado, não
só pelo pedaço que a arte do nível 1 cobre. É de propósito: a torre que
ainda vai crescer não pode reaparecer em cima de uma tumba na evolução.
```

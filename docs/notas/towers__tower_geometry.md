# Notas de `scripts/towers/tower_geometry.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
tower_geometry.gd — geometria de torre: FOOTPRINT (as células que a torre
reserva), ÂNCORA (onde o pé pousa a partir do clique) e ALCANCE (o quadrado
que o tiro e o tapete laranja leem). Tirado de tower_system.gd em
2026-08-31 (mesma leva de tower_combat/tower_projectile_flight; só
reorganização, nenhum comportamento mudou).

Tudo aqui é cálculo puro sobre `game.*` (tabelas TOWER_FOOTPRINTS/
TOWER_RANGE_CELLS, tower_rows, lanes) — sem estado próprio. As 17 funções
têm chamador de fora (match/renderer/ritual/net/ai_brain + os 4 módulos de
herói), então TODAS ganharam repasse de 1 linha em tower_system.gd.

Ficou em tower_system.gd e é chamado aqui via `core.`: `_tower_slot`,
`_tower_level`. Tudo que é da partida, `game.`.
```

<a id="vampire-cannon-scan-row"></a>
## `_vampire_cannon_scan_row`

```
Quais células do tabuleiro o alcance de uma torre cobre — a lista que o
desenho do chão usa (ver MatchRenderer._draw_tower_range_overlay), pedido
do usuário 2026-08-24: "está difícil de entender o range das torres".

Recebe tudo por parâmetro (âncora, arquétipo, herói, nível) em vez de ler
a torre de game.towers de propósito: o mesmo cálculo precisa valer pra
torre que AINDA NÃO EXISTE, enquanto o jogador está escolhendo onde
plantar. Se um dia o alcance de alguma torre mudar em tower_stats.gd, ele
muda aqui junto sozinho — os números não são copiados, são lidos das
mesmas tabelas que o tiro usa.
Fileira de onde o canhão da Torre_Vampire_MeleeBase mede o alcance: a borda
da zona virada pra lane. Norte = onde o pé da torre já está (fileira 1);
sul = 1 acima do pé (o pé para na 7, a 6 é reserva do nível 3), então a
torre do sul não fica com 1 grid de alcance a menos que a do norte. Fora
das zonas largas (mapa clássico/torre neutra) devolve a fileira da âncora.
FONTE ÚNICA: usado pela mira do tiro (VampireTower._vampire_cannon_fire) E
pelo desenho do range (_tower_range_cells) — os dois têm que bater.
```

<a id="tower-range-rect"></a>
## `_tower_range_rect`

```
---------------------------------------------------------------------------
ALCANCE PADRÃO (2026-08-30, pedido do usuário: "vamos arrumar e padronizar
isso"). Todo alcance de torre é um QUADRADO em grids medido a partir do
FOOTPRINT dela (ver game.TOWER_RANGE_CELLS), não mais um círculo em pixel
a partir da célula-âncora.

Por que do footprint e não da âncora: a âncora é sempre a fileira de CIMA
da zona de construção, mas o pé/arte da torre fica na de baixo. Medindo da
âncora, a torre do NORTE alcançava uma fileira a mais de campo que a do SUL
(queixa do usuário: "acabo dando preferência em construir mais nas lanes ao
norte por ter mais alcance"). O footprint são as DUAS fileiras da zona,
idênticas nos dois lados, então norte e sul viram espelho um do outro.

FONTE ÚNICA: o tiro (_tower_reaches) e o tapete laranja do hover
(_tower_range_cells) leem este mesmo retângulo — mudar TOWER_RANGE_CELLS
move os dois juntos.
```

<a id="half"></a>
## `half`

```
game._cell_to_pos devolve o CENTRO da célula (é roundi em _world_to_cell,
e a grade é desenhada centrada nesse ponto, ver
MatchRenderer._draw_grid_hover) — então a borda do footprint é meia
célula além do centro da célula da ponta. Os retângulos antigos da
caverna do orc/névoa do vampiro tratavam a posição como o CANTO superior
esquerdo e por isso ficavam meia célula inflados pra baixo/direita: parte
do "o range é maior pra baixo" que o usuário notou vinha daqui.
```

<a id="tower-reaches"></a>
## `_tower_reaches`

```
O teste de alcance de TODA torre já construída: o alvo em `point` está
dentro do quadrado dela? Substitui os `origin.distance_to(...) <= range`
espalhados pelas 5 torres de herói — se um dia o formato do alcance mudar,
muda aqui só.

Exceção única: a torre NEUTRA do meio (Altar/Forja) não mora numa zona de
construção, então continua com o círculo de sempre (game.NEUTRAL_TOWER_RANGE).
```

<a id="rect"></a>
## `rect`

```
Todo o resto: o MESMO quadrado que o tiro usa (_tower_reaches), sem
nenhum caso especial por herói — era aqui que moravam os recortes da
caverna do orc, da névoa do vampiro e da elipse do beholder, todos
aposentados pela padronização de 2026-08-30.
Polimento 2026-09-04 (pedido do usuário: "o tapete confunde dentro da
zona de construção, o que interessa é a zona de combate"): pula as
fileiras da PRÓPRIA zona de construção (game.tower_rows) — o alcance real
ali dentro não importa pro jogador, só a torre morta de vizinha vendo o
tapete achava que "cabe mais uma torre aqui" quando na verdade é o
alcance da primeira. O quadrado de colisão do tiro (_tower_reaches)
continua medindo estas fileiras normalmente; só o desenho pula.
```

<a id="tower-reinforcement-lane-pool"></a>
## `_tower_reinforcement_lane_pool`

```
Quais lanes o reforço de uma torre pode usar, em ordem de preferência.

Recebe a LINHA MIRADA (`feeder_row`, ver game.tower_feeder_row), não a
célula/âncora — de propósito, ver TOP/FOOTER_FEEDER_ROW abaixo.

A escolha de lane por LINHA dentro da zona (cima/baixo do quadrante) foi
removida em 2026-08-26 — mecanismo do mapa clássico (cena1) que não é mais
usado; código original em
scripts/towers/_backup/tower_quadrant_row_lane_choice_2026-08-26.gd.txt.
Toda zona agora aponta sempre pra mesma lane central, igual ao
comportamento das lanes largas (cena2).
```

<a id="bloco-8"></a>
## `bloco-8`

```
A zona NORTE alimenta a lane de cima, a SUL a de baixo — a zona inteira
aponta pra lane colada nela, sem linha preferida dentro da zona (as
duas fileiras da zona valem igual).
A OUTRA lane entra como segunda opção do pool, nunca como destino normal:
só a torre especial olha além do primeiro item (ver o teto de 1 especial
vivo por lane em _spawn_tower_reinforcements). É o que dá alcance nas duas
rotas pra única especial que cabe na partida — nasce na lane dela e, com
esse ainda vivo, o próximo vai pra lane de lá.
Campo unico (ver FIELD_LANE): enquanto a faixa de virada está fechada, toda
torre alimenta o campo. Quando ela abre, cada reforço das torres na zona de
construção adjacente continua entrando no campo central e ganha uma cópia na
faixa nova; torres da outra zona seguem alimentando só o campo. Não há
produção independente na faixa. Dentro de cada rota, a linha mirada continua
definindo a altura de entrada (ver tower_band abaixo).
```

<a id="resolve-tower-anchor"></a>
## `_resolve_tower_anchor`

```
Resolve, a partir de qualquer célula mirada (mouse ou clique), a âncora da
torre — a célula onde o "pé" dela fica, centralizada em x sob a célula
mirada e sempre contida no lado azul (x <= 4, ver game._plan_at).

A LINHA da âncora é sempre a linha de baixo da zona mirada (ver
_tower_anchor_row) — a escolha de linha cima/baixo dentro do quadrante foi
removida em 2026-08-26 (mecanismo do mapa clássico que não é mais usado;
original em
scripts/towers/_backup/tower_quadrant_row_lane_choice_2026-08-26.gd.txt).
A reserva das duas linhas continua existindo (ver _tower_footprint_cells).
`team` (2026-08-27, multiplayer online): o jogador AZUL constrói só na
metade esquerda (colunas 0–4), o VERMELHO só na direita (6–10, espelho de
_find_ai_tower_anchor). O cliente do celular controla o vermelho e manda
cliques na direita — sem esse parâmetro a função puxava a torre dele de
volta pra coluna ≤4 e ela nascia no lado do host (ver net_match._translate_intent).
```

<a id="tower-anchor-x-shift"></a>
## `_tower_anchor_x_shift`

```
Quantas células a âncora fica à ESQUERDA da célula mirada, pra largura par
sobrar pra DIREITA em vez de pra esquerda (2026-08-21: o quadrado azul de
prévia da torre de 2 células — alcance — estava nascendo puxado demais pra
esquerda do clique). `int((size-1)/2)`, não `int(size/2)`: pra largura
ímpar (especial, 3) os dois dão o mesmo valor (continua centralizado); só
a largura par muda de lado. _tower_foot_cell soma exatamente este mesmo
valor de volta, então a ARTE da torre sempre volta pra célula que o
jogador mirou, não importa a largura.
```

<a id="slide-anchor-x-to-fit"></a>
## `_slide_anchor_x_to_fit`

```
2026-09-15, relato do usuário: "tenho que sempre clicar no grid da esquerda —
se eu clico num grid vazio da direita diz que não posso criar". A âncora
preferida (acima) faz a alcance (2 de largura) crescer pra DIREITA da célula
clicada e a especial (3) centralizar nela. Clicar a célula da direita de um
vão de 2 livre jogava a reserva pra cima da vizinha ocupada -> vermelho /
"SEM ESPAÇO" / botão apagado no menu de construção.

Agora, se a preferida não cabe, desliza pra outra âncora que AINDA COBRE a
célula clicada (dentro do lado do time, lo..hi), da mais perto pra mais
longe. Nada cabe -> devolve a preferida, então o vermelho de "sem espaço"
continua igual. Como toda pergunta de colocação passa por
_resolve_tower_anchor (fantasma, prévia, menu de ícones, mira de toque,
_plan_at e o _translate_intent do host), o conserto vale nos quatro lugares
e no online sem mexer neles. A arte vai pro pé da âncora deslizada — igual a
ter clicado a célula da esquerda.
```

<a id="tower-anchor-row"></a>
## `_tower_anchor_row`

```
Linha em que o pé da torre para dentro da zona mirada. A arte de toda torre
cresce PRA CIMA do pé (ver _tower_foot_cell), então pra as duas zonas
ficarem simétricas o pé precisa parar na fileira da zona mais PERTO do
centro do mapa:
As duas zonas param o pé na fileira de BAIXO da própria zona (base_row + 1):
- zona NORTE: fileira mais perto do centro do mapa.
- zona SUL: fileira mais LONGE do centro, colada na borda de baixo — pedido
  do usuário (revertido em 2026-08-27; a tentativa de 2026-08-26 de plantar
  a torre sul na fileira de cima só deixava construir uma fileira acima da
  pretendida).
Sem escolha de linha pro jogador (removida em 2026-08-26 — ver
_resolve_tower_anchor).
```

<a id="tower-foot-cell"></a>
## `_tower_foot_cell`

```
Célula onde o "pé" da torre (o nó) fica de fato — pode diferir da âncora
(topo-esquerda do footprint) tanto em x quanto em y:

- x: a arte de cada torre (ver os .tscn) já nasce desenhada centralizada na
  ORIGEM LOCAL do nó, simétrica pros dois lados. A âncora, porém, é a borda
  ESQUERDA do footprint — pra torre de 1 célula de largura (melee) as duas
  coincidem, mas pra especial (3 de largura) isso jogava a arte inteira uma
  célula pra esquerda do quadrado azul, que mostra o footprint corretamente
  centralizado no clique. `anchor.x + int(size.x/2)` desfaz exatamente o
  `cell.x - int(size.x/2)` de _resolve_tower_anchor: volta pra célula que o
  jogador mirou (ou pro centro do footprint já dentro do limite do mapa, se
  o clique foi perto da borda e a âncora precisou ser espremida).
- y: a arte de toda torre é desenhada PRA CIMA do nó. A fileira-pé é a mesma
  que _tower_anchor_row já resolve — fileira de BAIXO da zona nas duas zonas
  — então esta função só reafirma o valor pra o caso de um clique perto da
  borda ter mandado uma fileira intermediária.
```

<a id="tower-footprint-cells"></a>
## `_tower_footprint_cells`

```
O espaço reservado é sempre a zona de construção INTEIRA (as duas linhas),
independente de em qual delas o pé da torre parou — é isso que garante que
o nível 3 tem pra onde crescer sem esbarrar em outra torre, mesmo quando a
torre de nível 1 ainda ocupa visualmente uma célula só (caso das melee).
```

<a id="is-tower-footprint-free"></a>
## `_is_tower_footprint_free`

```
Verdadeiro só se TODAS as células do footprint estiverem livres — nem
ocupadas por outra torre (game.towers/game.tower_footprint_owner), nem fora de uma
zona de construção. Lado-agnóstica de propósito (serve pra azul e
vermelho); quem restringe qual lado pode construir onde é quem chama isso
(ver _resolve_tower_anchor, só usada pelo azul/jogador).
```

## so-a-propria-lane

2026-09-28 — simplificação pedida: torre plantada na zona SUL só ataca a lane
sul, zona NORTE só a lane norte. Vale pra base, elite e alcance (o alcance
perdeu o vertical 4, virou 2 no tuning). A ESPECIAL fica de fora e segue com o
anel dela (vertical 3). No campo largo (cena2) `_nearest_lane` devolve sempre
FIELD_LANE, por isso a divisão é pela linha do meio do campo
(FIELD_LANE + FIELD_SPAN/2). O mesmo `_in_own_lane` corta o tiro
(`_tower_reaches`) e o tapete laranja (`_tower_reaches_for_overlay`).

# Notas de `scripts/match/map_layout.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
map_layout.gd — bloco de LAYOUT DO TABULEIRO + SKINS DE TERRENO tirado do
arcane_feint_match.gd (2026-08-31, refactor de lógica — bloco 4/4 do plano
em REFACTOR_NOTES.md).

Roda uma vez no _ready(), ANTES de qualquer sistema nascer: decide, a
partir de MatchConfig, quais lanes/fileiras de torre o mapa abre
(clássico 1 rota, +rodapé, +topo, ou lanes largas da cena2), reancora as
3 torres de abertura na zona certa quando a fileira 2 vira lane, e
instancia as duas cenas de terreno (uma por herói, a da direita
espelhada).

O ESTADO fica todo no Node2D da partida (`game.troop_lanes`,
`game.tower_rows`, `game.min_active_row`, `game.inactive_row`,
`game.footer_lane_active`, `game.top_lane_active`, `game.starting_tower_row`,
`game.neutral_tower_cell`, `game.towers` & irmãos): renderer, tower_system,
troop_system e o resto leem por `game.<nome>`. As consts de geometria
(`COLS`/`ROWS`/`CELL`/`CENTRAL_LANES`/`TOWER_ROWS`/`WIDE_TOWER_ROWS`/
`FIELD_LANE`/`*_LANE`/`*_FEEDER_ROW`/`NEUTRAL_TOWER_CELL`) também moram lá.

Nasce em arcane_feint_match.gd (map_layout := MapLayout.new(self), ver
_ready()). O match script mantém `_starting_tower_cell` como repasse de 1
linha porque ritual_system chama por `game._starting_tower_cell(5)`.
```

<a id="init"></a>
## `_init`

```
Terreno da partida: MUDOU em 2026-09-08. Eram DUAS cenas de
res://scenes/terrenos/, uma por herói, cada uma na metade do dono — e os
biomas não conversam, então o mapa terminava com uma reta no meio ("parece
que a tela está dividida", relato do usuário com print). Agora o chão é UMA
arena só nos dois lados e só o ADORNO (tumbas, ossos, velas) continua por
herói. Todo o caso, e o modo antigo preservado no Inspector, estão em
scripts/rendering/terrain_arena.gd — este arquivo só chama.
```

<a id="bloco-3"></a>
## `bloco-3`

```
Lanes largas (cena2): continuam DUAS lanes, cada uma com 2 fileiras, e as
zonas de construção vão pras bordas. Não existe flanco aqui — as fileiras
0 e 7 viraram zona de construção, não rota — então o layout fecha antes
de olhar footer/top_lane_active.
```

<a id="move-starting-towers-to-zone"></a>
## `_move_starting_towers_to_zone`

```
As torres de abertura (e a neutra do meio) nascem escritas na fileira 2 —
a linha colada nas rotas no tabuleiro clássico. Com as lanes largas essa
fileira virou LANE, e a linha equivalente da zona norte passou a ser a 1;
sem remapear, as três torres iniciais nascem plantadas fora do grid de
construção. Reescreve a fileira delas mantendo a coluna, pra continuarem
exatamente onde estavam em relação à zona.
```


<a id="footprint-da-forja"></a>
## `footprint-da-forja` (2026-09-22)

```
A Forja central é a única torre que já nasce de pé (ela está escrita em
game.towers desde o boot), então ela nunca passou por
tower_system._register_tower_footprint — o dicionário tower_footprint_owner
não sabia que ela existia.

Consequência: o clique na arte ALTA dela (que sobe pra fileira de cima da
zona) não resolvia pra célula-âncora, e isso foi remendado por anos com um
caso especial dentro de MatchGeometry._resolve_cell — um retângulo de 3
colunas por 4 fileiras que roubava clique das torres vizinhas (bug relatado
no playtest de 2026-09-22).

Aqui o footprint é escrito na mão, sem passar pelo tower_system: este
código roda no layout do mapa, antes de a partida existir, e a Forja é
1 coluna x as 2 fileiras da zona — a mesma reserva que _tower_footprint_
cells daria pro footprint padrão (1,2).

Nada passa a ser bloqueado por isso: a coluna 5 não é zona de construção de
nenhum dos dois lados (azul é x<=4, vermelho x>=6).
```

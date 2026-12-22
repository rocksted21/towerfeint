# Notas de `scripts/data/tower_scenes.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
tower_scenes.gd — sexto pedaço tirado do arcane_feint_match.gd
(2026-08-21, continuação do refactor pra desinchar o arquivo gigante).
Só DADO puro aqui — qual cena de torre cada herói/arquétipo usa, e a
geometria fixa de fileira/lane/rótulo — nenhuma lógica mora aqui, isso
continua todo em arcane_feint_match.gd (_tower_scene_roster_for_team,
_sync_tower_node etc.). O arquivo grande referencia isto com o MESMO
nome de sempre (ex.: `const TOWER_SCENES := TowerScenes.TOWER_SCENES`).
```

<a id="neutral-tower-scene"></a>
## `NEUTRAL_TOWER_SCENE`

```
Torre neutra pré-colocada (ver _sync_tower_node): o Altar do Demônio
(2026-08-22, pedido do usuário) — identidade fixa, não importa quem
capture. O nó nasce uma vez só e nunca é recriado (ver tower_nodes), então
essa arte é definitiva pro resto da partida mesmo depois de capturada — só
o modulate muda de NEUTRAL pra branco. O comportamento ofensivo (sempre
ataca inimigo, nunca vira torre de suporte do dono) é forçado à parte em
_tower_fire_once via game.captured_towers, ver tower_system.gd.
2026-08-29: virou a FORJA ABANDONADA (objetivo neutro dedicado — nenhuma
facção tem essa). Ferreiro autômato: anima `idle` sem dono, `martelando`
quando capturada (o "hit" da martelada é no 5º frame, ver
TowerSystem._update_forge_tower). Estrutura da cena: raiz Node2D ->
`nivel1`/`nivel2`/`nivel3`, cada um com seu `Smith` (AnimatedSprite2D).
Sobe de nível sozinha em turnos fixos (ver _tick_neutral_tower_evolve /
NEUTRAL_TOWER_EVOLVE_BEATS); _sync_tower_node liga só o nó do nível atual
(ver _tower_level_node_at, que aceita o nome minúsculo `nivelN` desta cena).
```

<a id="tower-scenes"></a>
## `TOWER_SCENES`

```
As 4 torres de cada herói — uma por fileira (ver TOWER_ROW_TROOP_SLOT).
Cada uma nasce com o tipo fixo; evoluir (nível 1→3) só escala os stats da
própria torre (TOWER_LEVEL_STATS) e da tropa que ela gera, nunca troca o
tipo da tropa.

Chaveado por ID de herói (igual MatchConfig.HERO_ROSTERS), não por time —
_tower_scene_roster_for_team() resolve time -> herói escolhido (ver
MatchConfig.player_hero/ai_hero). Um herói sem entrada aqui cai no Orc
(ver fallback em _tower_scene_roster_for_team) — não deveria acontecer
mais, os 6 heróis do Rascunho A já têm arquivo de cena (as 4 fileiras
novas nascem vazias, TileMapLayer sem tile pintado, esperando arte).
```

<a id="bloco-4"></a>
## `bloco-4`

```
As identidades foram alinhadas nos nomes dos arquivos em 2026-09-14:
`Torre_Vampire_Especial` é a torre do Beholder e `Torre_Infernal_Especial`
é a torre do Lich. Os arquivos de nível 2/3, a arte recortada e o projétil
da especial Infernal usam a mesma convenção. A lógica de disparo e o tipo
de tropa continuam sendo resolvidos pelo herói + slot (ver
`MatchConfig.HERO_ROSTERS` e `tower_combat.gd`).
```

<a id="roster"></a>
## `roster`

```
Substitui o acesso cru a TOWER_SCENES (2026-09-10, ver
docs/notas/data__lazy_art.md). Carrega SÓ as 4 cenas do herói pedido em vez
de manter as 24 dos 6 heróis presas desde o boot. O fallback pro "orc" é o
mesmo que `_tower_scene_roster_for_team` já fazia na mão.

Devolve um dicionário NOVO a cada chamada (as PackedScene em si vêm do
cache do LazyArt, então o custo é montar 4 entradas). Quem chama —
tower_ghost, tower_nodes, ritual_visuals, via
core.build._tower_scene_roster_for_team — pede uma vez por evento de
interface, não por quadro.
```

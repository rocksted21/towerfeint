# Notas de `scripts/data/lazy_art.gd`

<a id="cabecalho"></a>
## `cabecalho`

```
lazy_art.gd — carregador preguiçoso de arte (2026-09-10).

POR QUE EXISTE. O build web recarregava sozinho no celular, do nada, no
meio (às vezes no começo, às vezes no fim) da partida. Não é rede nem
itch.io: é o navegador matando a aba por memória — no PC nunca deu porque
sobra RAM. A sonda (MemProbe) mostrou 586 MB de textura + 250 MB de heap
já no turno 1, e o iPhone corta perto de 1 GB.

De onde vinha: `const X := preload("...")` prende o recurso do momento em
que o script carrega até fechar a aba. Só a cadeia que sai de
arcane_feint_match.gd prendia 310 MB — as 26 cenas de tropa de TODOS os
heróis (226 MB), as 24 torres dos 6 heróis (79 MB), os spritesheets de
avatar dos 9 aliases. Uma partida usa 2 heróis.

O QUE MUDOU. Os dicionários viraram CAMINHO (String) em vez de PackedScene
/Texture2D, e quem quer a peça chama um resolvedor que faz `load()` na
primeira vez e guarda. Depois disso: 45 MB presos. Nenhuma arte mudou.

Vale notar que `load()` do Godot já tem cache próprio; o dicionário daqui
existe pro caminho quente (o desenho de tropa pergunta a textura por
quadro) não pagar resolução de caminho toda vez.
```

<a id="release"></a>
## `release`

```
Chamado no `_exit_tree` de arcane_feint_match.gd. Sem ele o cache estático
sobreviveria à troca de cena (static var não morre com o nó) e duas
partidas seguidas de heróis diferentes somariam as duas na memória — que é
exatamente o que mata a aba no celular. Soltar aqui devolve a decisão pro
refcount do Godot: o que a próxima cena ainda usar continua carregado, o
resto some.
```

<a id="repasses"></a>
## `repasses`

```
Os repasses em arcane_feint_match.gd (`troop_body_scene`,
`beholder_config_scene`, `tower_scene_roster`, `hero_sheet`) existem porque
os módulos falam com a partida por `game.<nome>` — antes eram const
re-exportadas do mesmo jeito. Quem chamava:

  game.TROOP_TYPE_BODY_SCENES.get(t, game.TROOP_BODY_SCENES.get(alias))
    -> game.troop_body_scene(t)                 troop_spawn, render_troops
  game.BEHOLDER_CONFIG_SCENE                    -> game.beholder_config_scene()
  game.TOWER_SCENES.get(hero, game.TOWER_SCENES["orc"])
    -> game.tower_scene_roster(hero)            tower_build
  game.ORC_WALK / HERO_AVATAR_ART[alias][anim]
    -> game.hero_sheet(alias, anim)             render_primitives

O `match alias:` na mão que existia em `_character_texture` sumiu: a
precedência (tabela do herói primeiro, avatar genérico depois, esqueleto
como último recurso) agora mora em `hero_sheet` + `TroopArt.sheet`.
```

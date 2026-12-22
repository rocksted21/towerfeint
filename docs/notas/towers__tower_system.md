# Notas de `scripts/towers/tower_system.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
tower_system.gd — bloco de TORRES tirado do arcane_feint_match.gd
(2026-08-21, refactor de lógica, ver REFACTOR_NOTES.md). Dividido em 5
arquivos em 2026-08-24 (o mesmo tinha passado de 2200 linhas): este
arquivo é a FACHADA (core — menu/fantasma/footprint/geometria/IA de
construção/tiro genérico) + repasse pros 5 módulos de habilidade/suporte:
  - vampire_tower.gd (VampireTower) — túmulo/névoa/tiro/especial/reviver
  - orc_tower.gd      (OrcTower)     — arma/soco/Caverna
  - infernal_tower.gd (InfernalTower)— altar/olho/ossos amaldiçoados
  - slime_tower.gd    (SlimeTower)   — poça/ácido/catapulta/núcleo
                                       (2026-08-26)
  - tower_support.gd  (TowerSupport) — escudo/buff das torres melee_base/
                                       melee_especial (Bastião/Orc Furioso)
  - tower_variants.gd (TowerVariants)— variantes de torre (MURALHA/GÊMEOS
                                       /…): consulta da variante da torre
                                       (2026-08-31). A ESCOLHA saiu daqui
                                       em 2026-09-04 e virou loadout de
                                       pré-partida — ver MatchConfig
                                       .player_tower_variants.
  - tower_ghost.gd    (TowerGhost)   — a prévia da torre presa ao mouse
                                       durante a mira (2026-08-31)
  - tower_context_menu.gd (TowerContextMenu) — o menu de contexto do
                                       tabuleiro: lista de ações + painel
                                       (2026-08-31)

`game` é a referência de volta pro Node2D da partida — mesmo padrão do
MatchRenderer/TroopSystem. Chamadas pra tropa (dano, posição, grupo)
viram `game.troop_system.<nome>(...)`; chamadas pra um dos 4 módulos
acima viram `vampire.<nome>(...)`/`orc.<nome>(...)`/`slime.<nome>(...)`/etc; tudo mais que
ficou no arquivo grande (consts/vars/funções que não migraram) vira
`game.<nome>`.

Quem já chamava `game.tower_system.<nome>(...)` de fora (arcane_feint_
match.gd, troop_system.gd, ritual_system.gd, match_renderer.gd) continua
funcionando sem mudar uma linha — todo nome que migrou pra um dos 4
módulos ganhou um repasse de 1 linha aqui.
```

<a id="slime-projectile-script"></a>
## `SLIME_PROJECTILE_SCRIPT`

```
Script comum aos 4 projéteis de torre do Slime (ver projectile_slime.gd)
— usado só pra identificar "isso é um projétil do Slime" em
_fire_tower_projectile sem precisar saber o herói/slot ali. Ver o
z_index especial deles (2026-08-30, pedido do usuário).
```

# Notas de `scripts/ui/hero_select/skins/tower_skin_arena_rig.gd`

Texto completo dos comentários que o `.gd` só aponta (`## ver ...#ancora`).

<a id="cabecalho"></a>
## `cabecalho`

```
O que a vitrine precisa saber por herói/arquétipo — os mesmos .tres de
contato que as torres usam em campo (orc_totem_throw, vampire_coffin,
slime_head_throw), o marcador de onde o projétil nasce e o tipo de voo.
Skin com tuning próprio (pote_b/tonel_b do Slime, `tuning` no
TowerSkinCatalog) ganha do tuning do herói.

ATENÇÃO (pendente na PARTIDA, não aqui): tower_nodes.apply_skin não troca o
OrcBruteSwing da torre pelo tuning da skin — em campo o Pote B usa os quadros
de contato do Pote padrão. O README de scenes/torres/skins já pedia isso.
```

# Notas de `scripts/troop_hp_bar_layer.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
Camada só das barras de vida das tropas (ver
MatchRenderer._draw_all_troop_health_bars / _draw_troop_health_bar).
Mesmo motivo das outras camadas do projeto (tower_badge_layer.gd,
hero_layer.gd): draw_rect desenha no CanvasItem do NÓ que chama, e o _draw()
do tabuleiro tem z_index -1 — a barra saía atrás da arte da torre (z_index 1)
e do corpo da tropa (z_index 2). Na tropa elite, cujo corpo é grande e a
barra fica logo acima dele, a barra inteira sumia atrás do sprite e só a
moldura dourada no topo escapava. Pedido do usuário: "aumente 1 z index, a
barra tá atrás das torres".

z_index definido no _ready de arcane_feint_match.gd (8): acima de torre (1),
tropa (2), projétil (3), herói (4/5), badge (6) e bandeira (7); abaixo dos
avisos flutuantes (world_alert_overlay, 10).
```

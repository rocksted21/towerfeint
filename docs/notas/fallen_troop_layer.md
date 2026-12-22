# Notas de `scripts/fallen_troop_layer.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
Camada só pra animação de morte das tropas (ver z_index no _ready de
arcane_feint_match.gd) — mesmo truque do hero_layer.gd/world_alert_overlay.gd:
um CanvasItem à parte com z_index mais alto, porque a tropa que já morreu
não tem mais nó de corpo de verdade (removido, ver troop_movement.gd/
_queue_troop_death) — sem esta camada, o desenho caía em game._draw(),
preso ao z_index do tabuleiro (-1), embaixo de qualquer tropa viva (2) e
de efeitos no chão como o impacto do Altar do Demônio (0). Pedido do
usuário 2026-08-24: "o sprite da animação de DEATH está ficando embaixo
do projétil".
```

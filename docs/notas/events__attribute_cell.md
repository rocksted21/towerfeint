# Notas de `scripts/events/attribute_cell.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
AttributeCell.tscn — objeto da célula de atributo no mapa (GAME_DESIGN.md
§9.2.1, 2026-08-28). O resto da cena é pura arte editável no editor (o
usuário troca os tiles/instâncias de cada nó Icon* livremente); este
script só cuida de UMA coisa: tocar em loop a animação de corrida do
Swordsman1a3 que foi colocado dentro de "IconVelocidade" — sem isso ele
nasce parado na pose "idle_down_lvl1" (autoplay padrão da cena dele),
nunca correndo, mesmo com "run_side_lvl1" já marcada como loop na própria
animação.
```

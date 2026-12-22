# Notas de `scripts/core_gate_layer.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
Camada do NÚCLEO dos dois times (ver scripts/rendering/core_gate.gd, que faz
o trabalho de verdade).

Existe pelo mesmo motivo das outras camadas do projeto (tower_badge_layer.gd,
tower_flag_layer.gd, fallen_troop_layer.gd): draw_circle/draw_string desenham
no CanvasItem do NÓ que os chamam, e o _draw() do tabuleiro tem z_index -1 —
o halo e o "-N" nasceriam atrás de qualquer torre ou tropa.

z_index definido no _ready de arcane_feint_match.gd: 6, ACIMA da tropa (2) e
do herói (5). É o "-N" que manda nesse número: o golpe no núcleo é a coisa
mais importante que acontece na partida, e escondê-lo atrás do pelotão que
acabou de bater seria repetir o problema que este arquivo veio consertar.

A ARTE do núcleo (NucleoP1/NucleoP2) nem mora aqui: desde 2026-09-06 ela é
filha de game.troop_body_layer, a camada Y-ORDENADA compartilhada com as
torres, pra tropa ao SUL do núcleo passar na frente e tropa ao NORTE passar atrás — ver
CoreGate._art_host. Esta camada, hoje, só desenha a barra de vida e o golpe.
```

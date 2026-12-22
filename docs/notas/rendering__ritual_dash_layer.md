# Notas de `scripts/rendering/ritual_dash_layer.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
ritual_dash_layer.gd — a MARCHA TRACEJADA em volta da torre em ritual
("Construindo"/"Evoluindo"), numa camada só dela, DEBAIXO das torres.

Pedido do usuário 2026-09-07, com print: "quando vamos criar ou progredir
uma torre fica uma linha tracejada em volta... eu quero que essa linha fique
um z-index abaixo das torres".

O desenho nasceu dentro da tower_badge_layer (z 4) porque ele substituiu o
CastRing e entrou junto com o carimbo de ordem agendada, que é selo de
LEITURA e precisa mesmo ficar na frente de tudo. Só que o tracejado não é
selo: é a marcação do CHÃO que a torre ocupa. Em z 4 ele passava por cima do
sprite da própria torre (z 1) e por cima de qualquer tropa/herói que
cruzasse o footprint — a linha cortava as peças ao meio.

z_index 0 é a régua que este projeto já usa pra "efeito de chão": em cima do
tabuleiro (-1) e embaixo de torre (1), tropa (2), projétil (3) e herói (4).
Mesma casa da BuildZoneRelightLayer, que é exatamente a mesma família de
desenho (marcação de célula no piso).

O desenho em si continua sendo do MatchRenderer
(_draw_ritual_footprint_dashes) — esta camada é só o CanvasItem na altura
certa. Nasce no MatchBootstrap e é redesenhada por _redraw_world.
```

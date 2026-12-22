# Tabuleiro de 13 colunas (2026-09-24)

Pedido dele com print: a Forja (torre neutra do meio) estava espremida entre as
duas zonas de construção. Com a tela de 1080 e a base do herói, sobrou espaço:
"jogar a construção das torres 1 grid recuada". Pensou em meio grid e decidiu
o grid inteiro (meio grid tiraria as zonas da grade única).

- `COLS` 11 → 13, `ZONE_COLS` = 5: azul 0..4, MEIO 5..7 (Forja no 6),
  vermelho 8..12.
- `ORIGIN` (16,-16) → (-16,-16): o tabuleiro continua centrado na câmera (x 176).
- Coluna de zona NUNCA mais em número solto: `game.blue_zone_max_x()`,
  `game.red_zone_min_x()`, `game.in_build_zone_x(x, time)`. Trocados: âncora da
  torre (tower_geometry), IA (tower_ai_placement, ritual_ai), fantasma, mira de
  toque, anel, menu da torre, dica de faixa, grid azul, blefe, host online.
- Forja (5,2) → (6,2) em todo lugar (dicts iniciais, `NEUTRAL_TOWER_CELL`).
- Núcleo: `CORE_POS_BLUE` -36 → -64 (vermelho 388 → 416), dentro da base.
- Base do herói volta a 2 colunas (x -2/-1).
- TERRENO: as duas metades recuaram 1 grid pra fora (`TerrainArena.MIDDLE_PUSH`).
  O vão de 2 grids no centro é tapado PROVISORIAMENTE com a costura do próprio
  terreno espelhada (`_spawn_middle`, duas faixas recortadas). O certo é
  repintar as cenas de terreno com o meio largo; aí `MIDDLE_PUSH` pode continuar
  e `_spawn_middle` sai.

Voltar: backup em `Arcane Feint/backups/tabuleiro-13-colunas-2026-09-24/`.

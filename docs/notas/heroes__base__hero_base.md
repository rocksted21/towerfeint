# A base do herói (2026-09-24)

## cabecalho

Com o anel no tabuleiro a dock sumiu e sobraram **2 colunas de cada lado** do
grid (x -2/-1 no azul, COLS/COLS+1 no vermelho) — exatamente o que a dock
cobria (câmera 2x, viewport 960: mundo -64..0 e 352..416). Ele pensou em
aumentar a zona de construção e decidiu o contrário: "se a gente tirar a lane
adicional do turno 15 e não estender a zona de construção, podemos fazer esses
dois novos grids realmente a BASE do herói, onde ele pode preparar coisas lá".

Na base moram o núcleo (já estava ali), o herói e o caldeirão do PREPARAR.

- **Chave:** `tuning/hero_base_tuning.tres` → `enabled`. Só liga com o anel
  ligado (`BoardRingMode.on()`): com a dock na tela a base fica embaixo dela,
  então o TUTORIAL (que continua na dock) usa a casa antiga.
- **Casa do herói:** `HeroMotion.home_cell()` devolve `HeroBase.home_cell()`.
  TODO retorno passa por ali (fim de ação, recuo da janela, depois do
  INTERROMPER, do ultimate, do baú, nascimento no bootstrap), então mudar a
  casa foi um ponto só. As células da base ficam FORA do grid (`_valid_cell`
  diz não): caminho, desenho e clique aceitam coluna negativa sem problema, e
  nenhum sistema indexa array pela célula do herói.
- **Lugares:** `home_cell` (-1, 5) e `cauldron_cell` (-2, 5), do azul; o
  vermelho espelha (x → COLS-1-x). Números de primeira, sem ver rodando —
  ajustar olhando o jogo.
- **Herói alinhado com a panela (2026-09-25):** o herói é desenhado 20px
  acima do centro da célula (lift -8 + sprite -12) e o caldeirão só 4px
  (`cauldron_offset`) — em casa ele ficava 16px mais alto que a panela, nos
  dois lados. `home_draw_drop` (16) desce o DESENHO só na casa, dentro de
  `HeroMotion.draw_pos`, então sprite, placa, brilho e anel descem juntos.
  Célula lógica intocada. `cell_ground_pos` (instantâneo da revelação) não
  soma a descida.
- **Não é célula de construção:** nada de torre na base. O toque na base abre
  o anel do PREPARAR (ver heroes__base__hero_prepare.md).

A faixa de virada (3ª lane da virada 15) saiu junto: ver
match__comeback_lane_tuning.md#enabled.

## casa-no-meio

2026-09-29: sem a Forja, os DOIS heróis moram no vão dela (`center_home_cell`,
lado a lado por `center_draw_offset`: azul pra esquerda, vermelho pra direita).
Motivo: liberar as colunas das bordas pras cartas (3 por lado). Todo retorno pra
casa passa por `home_cell`, então muda tudo junto. `home_in_center = false` volta a
casa pra borda. Efeito de balanço: o herói sai do meio, então anda menos até as
torres (de ataque e de obra) do que saía da borda.

# ui/board_ring/invite/ground_desaturate.gd

## cabecalho

Pedido dele (2026-09-25): na fase do jogador, "o resto com menos saturação". Só o
CHÃO perde cor — torre, herói e núcleo do RIVAL seguem coloridos, porque é na
janela que se lê o blefe dele.

Como: o shader dos adornos (`shaders/adorno_desatura.gdshader`) pendurado nas
`TileMapLayer` de terreno (`TurnZeroLaneDim.TERRAIN_NODES`) só enquanto a janela
está aberta. Camada sem material ganha o material deste módulo (e volta a `null`
quando o fade termina — nada de shader à toa no combate); camada de adorno já tem o
material dela (compartilhado pelos dois lados), então os valores de fábrica são
multiplicados e devolvidos no fim.

Por que não o P&B do evento (`event_spotlight`): aquele lê a TELA inteira
(`hint_screen_texture`), uma passada extra por quadro — no LG a janela toda, toda
virada, pesaria. Este não soma passada: é o mesmo desenho das camadas com uma conta
a mais por pixel.

Convive com o `BuildFocus` (que escurece a lane por `modulate`): o shader lê COLOR,
que já vem com o modulate.

Números: `ground_saturation` (0,4), `ground_brightness` (0,92), fades, em
`tuning/invite_tuning.tres`. Capturado de novo a cada janela (o terreno pode mudar).

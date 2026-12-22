# ui/board_ring/invite/invite_layer.gd

## cabecalho

O desenho do convite (ver `ui__board_ring__invite__invite_wave.md`). Nó de mundo,
`z_index` 1 absoluto — o mesmo degrau do grid azul: acima da frente do penhasco
(z 0), embaixo das torres e dos selos. O brilho fica NO CHÃO da peça (halo +
cantinhos em volta do footprint), não por cima do sprite: por cima leria como a
moldura de "selecionada" que o anel já usa.

Redesenho: por quadro só enquanto a onda passa; o brilho que fica respira a 20 Hz
(`UiRefresh`), regra 2 do CLAUDE.md.

`_input` zera o relógio do ocioso em qualquer toque/clique/tecla — `_input`, e não
`_unhandled_input`, porque o toque num botão do HUD também é o jogador mexendo.

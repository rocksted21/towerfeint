# ui/board_ring/invite/invite_tuning.gd

## cabecalho

Números do convite da janela (ver `ui__board_ring__invite__invite_wave.md`), em
`tuning/invite_tuning.tres`. Sem `class_name` de propósito (arquivo novo fora do
cache de classes do editor, mesmo cuidado do MatchUI); todo mundo chega nele por
`preload`.

Pontos de partida tirados do mockup aprovado em 2026-09-25: onda a 360 px de
mundo/s (≈730 px de tela), ocioso de 3 s, repetição a cada 2,8 s, brilho dourado
respirando a 1,1 Hz, pulinho de 3 px, chão com 40% da cor.

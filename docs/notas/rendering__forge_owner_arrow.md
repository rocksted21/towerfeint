# rendering/forge_owner_arrow.gd

## cabecalho

A SETA DE POSSE DA FORJA (2026-09-13, pedido do usuário: "essa seta que você
criou agora, vamos usar ela na torre neutra, no meio dela, ficando por baixo do
ícone da torre que já tem"). É a MESMA seta da guia da primeira partida
(`core_arrow_marker`): cabeça triangular + cabo, com contorno preto por baixo.

Mora no MEIO da célula da relíquia (`game._cell_to_pos(cell)` + offset) e aponta
pro lado de QUEM A CAPTUROU, na cor dele — `direction` -1 azul (mora à
esquerda), +1 vermelho (à direita), 0 (sem dono) não desenha nada. Quem chama é
`tower_hint_chips._draw_forge_marker`, ANTES do selo, então a seta fica por
baixo do ícone que já estava lá.

Relógio de PAREDE (Time.get_ticks_msec): a revelação congela o
`animation_clock` e a seta pararia no meio do pulso.

Todos os knobs são do Inspector, em `tuning/tower_badge_tuning.tres`
(`forge_arrow_*`): offset, alcance, avanço do pulso, tamanho, cabo, contorno,
alfa mínimo e frequência. `forge_arrow_enabled` desliga.

Fotografar: `res://tools/CoachShot.tscn -- etapa=forja` — três fotos, dona azul,
dona vermelha e sem dono.

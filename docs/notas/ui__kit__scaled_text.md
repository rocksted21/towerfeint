# Notas de `scripts/ui/kit/scaled_text.gd`

<a id="cabecalho"></a>
## `cabecalho`

```
scaled_text.gd — texto que MUDA DE TAMANHO sem rasterizar uma fonte nova
a cada quadro (2026-09-11).
```

─── O PROBLEMA QUE ELE RESOLVE ───
Em GDScript, `draw_string(..., font_size)` com um `font_size` diferente é
uma FONTE DIFERENTE pro motor. O TextServer guarda um cache por corpo
(`FontFile.get_size_cache_list()`), e cada corpo abre pelo menos uma página
de atlas de glifos: `MAX(corpo × oversampling × 8, 256)` arredondado pra
potência de dois, com teto de 1024. Essa página existe DUAS vezes — uma
cópia em RAM (entra no `static` da MemProbe) e uma na VRAM (entra no `tex`)
— e nunca é devolvida enquanto a FontFile viver.

Ou seja: animar o corpo da fonte é alocar memória permanente por quadro.
Um voo de 0,75 s indo de 59 a 17 custava ~43 páginas, ~50–60 MB. Foi
exatamente o degrau que apareceu na abertura da partida (ver
docs/notas/ui__match_beat_flight.md#poster-px).

─── A RECEITA ───
Rasterize num corpo SÓ e deixe o tamanho virar `draw_set_transform`. O
resultado na tela é o mesmo — melhor, até: o zoom é contínuo, enquanto o
corpo inteiro andava aos pulos de um pixel.

```gdscript
ScaledText.draw(self, "03", base_px, at, zoom, cor, contorno_px)
var w := ScaledText.width("03", base_px, zoom)
```

`push`/`pop` existem pra quem precisa desenhar VÁRIAS coisas no mesmo
bloco escalado (texto + caixa + régua). Fechar sempre: a transformada vale
pro resto do `_draw` daquele nó, não só pra chamada seguinte.

─── O CONTORNO VAI EM PIXEL DE TELA ───
`ring_px` é dividido pelo zoom lá dentro. Sem isso o contorno encolheria
junto com a letra e o número pousaria no dock sem borda nenhuma — que é
justamente onde o fundo é mais sujo e ele mais precisa dela.

─── QUEM USA ───
`scripts/ui/match_beat_flight.gd` (o número da virada voando) e
`scripts/rituals/cancel_scene.gd` (o tranco de entrada do rótulo CANCELADO,
14 → 10, na fonte de FALLBACK do motor). O segundo custava bem menos — 5
corpos contra ~40 — e foi corrigido junto, no mesmo dia, por ser o mesmo
padrão.

Atenção no cancel_scene: `_draw_outlined` é chamado TAMBÉM pela risada de
blefe, que já monta a transformada dela. Por isso o `push`/`pop` de lá só
entra quando `zoom != 1.0` — um `pop` incondicional apagaria a dança das
letras.

─
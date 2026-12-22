# ui/first_match/coach_chrome.gd

## cabecalho

A **moldura** das placas da guia: halo concêntrico + miolo + borda + Ls de
canto, mais o passe de texto com contorno. Estava dentro de
`build_call_plaque.gd`; virou arquivo próprio em 2026-09-09, quando a aula do
combate e a janelinha do filminho passaram a desenhar a mesma casca.

Sem blend aditivo de propósito (aditivo estoura a cor do que está atrás) — a
mesma regra do grid azul em `build_zone_relight_layer`.

`BuildCallPlaque._draw_plaque/_draw_corners` continuam existindo como repasse
de 1 linha porque o `_draw` dele e o `CombatCallPlaque` chamam por lá.

## veu e quebra de linha (2026-09-13)

Duas coisas novas, as duas vindas do mesmo playtest (print do amigo jogando no
celular: a frase do INTERROMPER saiu PELA DIREITA da tela):

- `draw_dim(ci, tela, a, furos)` — véu preto com FURO, força em `call_dim_alpha`
  (0 desliga). Quem desenha é o `CoachDimVeil` (o nó mais fundo da aula), não a
  placa — ver `ui__first_match__coach_dim_veil.md`. A placa da preparação NÃO
  escurece: ali a pessoa precisa enxergar e clicar a zona de construção.
- `wrap_lines(linhas, px, max_w)` — pica a frase em PALAVRAS inteiras até caber
  em `max_w`, EQUILIBRADO: conta quantas linhas o guloso precisa e faz uma busca
  binária pela MENOR largura que ainda cabe nesse número, pra as linhas saírem
  do mesmo tamanho. O guloso puro enchia a 1ª linha e largava uma palavra órfã
  na última ("...no núcleo / inimigo"), que lê torto. Palavra sozinha maior que a
  caixa passa reta: aí o conserto é encurtar o texto (REGRA ZERO), não encolher
  a fonte.

O `max_w` quem calcula é a placa, porque depende do cronômetro do lado (ver
`ui__first_match__combat_call_plaque.md`).

### torto dentro da moldura (2026-09-13, 2ª rodada)

O texto é desenhado centrado em `anchor`, e a caixa desliza duas vezes depois de
medida (centragem do grupo placa+cronômetro, e o clamp de borda). Faltava somar
o PRIMEIRO deslize no `anchor` — a moldura ia pra um lado e a frase ficava pro
outro, sobrando por cima do cronômetro. Hoje é `anchor += Vector2(x0, y0) -
box.position`, um repasse só pros dois deslizes.

# Notas de `scripts/ui/hero_select/loadout_hero_backdrop.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
loadout_hero_backdrop.gd — o herói GRANDE no alto da janela de BUILDS,
desenhado como parte do FUNDO e não como mais um quadro de UI (2026-09-08,
pedido do usuário com print da faixa vazia do cabeçalho: "ache um jeito de
colocar o portrait de cada herói na tela de builds, no topo... pensei em pôr
no meio aí... mas de um jeito que pareça que está nesse fundo").

─── COMO ELE "PARECE ESTAR NO FUNDO" ───
Três coisas juntas, nenhuma delas sozinha resolve:
  1. HALO RADIAL na cor do herói por trás dele. É o que faz a arte parecer
     ILUMINADA pelo painel em vez de colada por cima dele — sem o halo, um
     sprite recortado no meio do vazio lê como figurinha.
  2. DISSOLVE PRA BAIXO: um degradê que vai do transparente até a cor exata
     do painel (`bg`, passada por quem monta), cobrindo a metade de baixo.
     Os pés do herói não terminam — eles somem dentro do fundo, e o fio que
     separa o cabeçalho do conteúdo passa POR CIMA dele.
  3. ALFA BAIXO no conjunto (BACKDROP_ALPHA). Ele é decoração: tem que
     perder pro nome do herói e pros cartões toda vez que disputar o olho.

─── POR QUE FORA DO FLUXO ───
Ele entra ANCORADO no painel, atrás do VBox de conteúdo, e não como mais uma
linha do cabeçalho. Assim a arte pode ser MAIOR que a faixa em que aparece
(ela atravessa o fio e morre no fundo) sem roubar um pixel de altura do
conteúdo — que é o que faltava na janela, não o que sobrava.

A arte é a MESMA do card de escolha de herói: HeroSpritePreview em idle, em
loop (ver hero_card.build_preview). O herói respira no alto da janela dele.
```

<a id="box"></a>
## `BOX`

```
Lado do quadro do sprite. O desenho é sempre um QUADRADO centralizado neste
Control (ver HeroSpritePreview._draw), e o personagem ocupa uns 70% do
quadro — 150 dá uma figura de ~105px, bem maior que o retrato de 72 do
cabeçalho, sem encostar na borda de cima do painel.
```

<a id="glow-pad"></a>
## `GLOW_PAD`

```
O halo em volta: quanto ele passa do quadro do sprite, e a força da cor.
O halo cresceu e ficou bem mais forte depois do primeiro teste: com 46/0.20
ele sumia (0.20 x a opacidade do conjunto dá 0.07 sobre um painel quase
preto — nada). Sem halo visível não existe o "está iluminado pelo painel",
e o herói volta a parecer recortado.
```

<a id="fade-from"></a>
## `FADE_FROM`

```
Onde o dissolve começa, em fração da altura do quadro. 0.42 -> 0.34 no
primeiro teste: com 0.42 as pernas ainda apareciam na altura do título da
coluna e o corte ficava lá embaixo, disputando com o texto. Começando na
cintura, o herói já morreu no fundo quando o fio do cabeçalho passa.
```

<a id="backdrop-tint"></a>
## `BACKDROP_TINT`

```
O tom pra onde a arte é puxada. O sprite é do MAPA — cores saturadas, feitas
pra ler sobre grama e pedra. Puxado pro violeta do painel ele para de
parecer um recorte de outra tela e vira ambiente desta (é o mesmo motivo de
toda peça do kit passar pelo shader de tinta, ver UIKit._neon_material).
```

<a id="bloco-6"></a>
## `bloco-6`

```
A RAIZ é uma faixa do painel inteiro, recortada (`clip_contents`), e não
o quadro do sprite: o halo é maior que o quadro e vazava PRA FORA do
painel, acendendo um pedaço da tela escurecida acima da borda de cima
(medido no segundo teste). Recortando na faixa, o corte cai exatamente em
cima da borda do painel e não se vê.
set_anchors_AND_OFFSETS_preset, nunca só o de âncoras: a variante sem
offsets recalcula os recuos pra PRESERVAR o retângulo atual, e o retângulo
atual de um Control recém-criado é 0×0 — a faixa inteira nascia com
tamanho zero e o herói simplesmente não aparecia (custou uma rodada de
teste aqui, e é o MESMO tropeço que já está documentado em
LoadoutModal._ready).
```

<a id="bloco-7"></a>
## `bloco-7`

```
A ARTE (halo + sprite) mora num nó próprio, e é ELE que leva o tom e a
opacidade de fundo — não a raiz.

Bug do primeiro teste, visível no print: com o `modulate` na raiz, o
DISSOLVE também era multiplicado por ele. Em vez de terminar na cor exata
do painel, o degradê virava um véu violeta translúcido — ou seja, um
retângulo mais claro desenhado sobre o painel, com as bordas retas
aparecendo. O dissolve tem que ficar de fora da tinta pra pintar a cor do
painel e nada mais.
```

<a id="fade"></a>
## `fade`

```
O dissolve vai POR CIMA da arte (é ele que apaga os pés) e FORA do nó
tingido (ver acima), mas ainda ATRÁS de todo o conteúdo da janela — este
Control inteiro é o primeiro filho depois da moldura do painel.

Ele cobre o quadro do sprite MAIS o halo, e não só o sprite: no segundo
teste ele cobria só o quadro, e o que sobrava do halo em volta desenhava
um retângulo aceso com o miolo apagado — a borda do próprio dissolve
virando desenho. Cobrindo os dois, o que morre no fundo é o conjunto.
```

<a id="center-box"></a>
## `_center_box`

```
Centraliza `node` na largura do painel, na altura do quadro do sprite, com
`pad` de folga pros quatro lados. O centro do painel cai dentro do vão do
cabeçalho (entre o nome, à esquerda, e o chip, à direita) pra qualquer nome
de herói — "GORLAS" e "LUMALI" não mudam onde o meio está.
```

<a id="span"></a>
## `span`

```
O retângulo do dissolve é maior que o quadro do sprite (GLOW_PAD de
folga), então as posições do degradê são medidas EM PIXEL e convertidas —
usar a fração direto faria o fim do degradê cair bem abaixo dos pés, e o
herói voltaria a terminar num corte.
```

<a id="glow-texture"></a>
## `_glow_texture`

```
Halo RADIAL na cor do herói. Mesma ideia da sombra colorida das pílulas do
kit (ver UIKit.pill_style): a luz vaza pra fora da peça e amarra ela ao
fundo. Aqui em textura, e não em StyleBoxFlat, porque precisa ser redondo e
morrer suave nas bordas — sombra de stylebox acompanha o retângulo.
```

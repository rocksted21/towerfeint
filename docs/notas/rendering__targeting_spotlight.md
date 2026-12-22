# rendering__targeting_spotlight.gd — a torre acesa no meio do escuro

Criado em 2026-09-18, junto com o modo VENDER.

## cabecalho

Pedido do usuário, no mesmo fôlego: *"aumenta essa tela escura pra tela
inteira... tira esse quadrante amarelo veio tb! coloca as torres z index acima
dessa tela escura pra ela não escurecer... só isso já dá pra saber que é pra
vender. Se o cara não entender isso ele nem merece jogar o jogo"*.

As três coisas são uma só ideia: **com uma ação de mira armada, o mundo apaga e
o que pode ser clicado é a única coisa acesa.** Não precisa de retículo, de
seta nem de texto.

- O véu (desenhado por `RenderField._draw_targeting_overlay`, na
  `TargetingLayer`, z 9) passou a cobrir `visible_world_rect()` — a tela toda,
  com folga de uma célula pro arredondamento das três câmeras — em vez de parar
  na borda do campo ativo.
- Os quadrados dourados pulsantes saíram de onde há torre.
- Este módulo sobe o `z_index` do corpo de cada torre-alvo para **10** (um
  degrau acima do véu, o mesmo do `WorldAlertOverlay`) e guarda o valor
  antigo — `z_as_relative` incluído, senão a torre voltaria no z errado.

## onde o retículo sobreviveu

Em alvo que não tem corpo pra acender: ritual de construção numa célula vazia e
o herói inimigo do INTERROMPER. `RenderField` pula a célula quando
`game.tower_nodes` tem um nó ali, e desenha o retículo quando não tem.

## ritmo

`TargetingLayer._tick_spotlight` reaplica a lista a cada **0,5 s** (e na hora
em que a ação é armada), nunca por quadro. Desarmou, `clear()` devolve todos os
z de uma vez.

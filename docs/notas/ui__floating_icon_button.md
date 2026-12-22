# ui__floating_icon_button.gd — os botões que flutuam fora do dock

Criado em 2026-09-18, junto com o botão de VENDER.

## cabecalho

São dois, espelhados no topo do tabuleiro: **SPEED2X** à direita (ao lado da
RightDock) e **VENDER** à esquerda (ao lado da LeftDock). Eles não moram dentro
de nenhum dock, então não usam moldura, nem tarja, nem rótulo — só o ícone com
uma sombra preta atrás.

## escala 1.0 é regra dura

Relato do usuário: *"de uma olhada tb nesse ícone de Speed2x, veja que escala
ele foi colocado ali no jogo... tá sem definição... eu não quero ícones
redimensionados!! eu quero eles na nossa resolução!!! em escala 1.0"*.

Ele estava certo, e a conta é esta: os ícones da família
`ui/icones/botoes_ui/acao_*.png` são **64×64**. O molde do dock
(`MatchUIDock._style_dock_button`) dá ao ícone a caixa do botão menos 3px de
cada lado — num botão de 100×62 sobra **94×56**, e com
`STRETCH_KEEP_ASPECT_CENTERED` a arte era reamostrada por **56/64 = 0,875**.
Escala fracionária em pixel art = pixel borrado, sempre.

Aqui o ícone usa `EXPAND_KEEP_SIZE` + `STRETCH_KEEP_CENTERED`: desenhado no
tamanho nativo, centralizado, sem reamostragem nenhuma. Para isso o botão
**precisa ser maior que a arte** — daí `BUTTON_H = 70` (64 + 3 de folga em cima
e embaixo). A regra de ordem importa: *mudou a arte, muda o botão*; nunca
encolher o ícone pra caber num botão.

Os dois nós do `MatchHUD.tscn` foram de 100×62 para 100×70 por causa disso.

## o resto do dock ainda estica

`_style_dock_button` continua com `KEEP_ASPECT_CENTERED`, então todos os botões
de dock (arquétipos, ações, JUNTAR) desenham a mesma arte de 64 em 56 — 0,875,
igual ao que o usuário viu no SPEED2X. Consertar aquilo significa subir a
altura dos botões do dock para 70 e remexer `Frame_Top`/`Frame_Bottom` e a
posição dos quatro slots; não foi feito junto porque mexe no layout inteiro dos
dois docks.

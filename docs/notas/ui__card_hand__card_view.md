# card_view.gd — uma carta

## cabecalho

2026-09-29: carta INTEIRA de 1 toque (54×36 px de arte × 2). Button `flat`.
Nome em PressStart2P 16 centrado no pergaminho (encolhe até 13; se nem assim,
`ultimate_name`). Embaixo: ícone num quadrinho à esquerda e o custo à direita —
pips de mana acesos até a mana atual, a recarga da skill, ou "1/1" do ULTIMATE.
O brilho é um filho atrás (`show_behind_parent`), pulsado por modulate.
Versões anteriores (aba que crescia, carta alta com texto) ficaram só no histórico.

## carta-alta

2026-09-29 (rascunho dele, 3ª rodada): carta ALTA 60×52 px de arte × 2 (era 60×38).
`cost_below_art` = true: a janela da arte ocupa a largura (arte centrada) e o custo
desce pra fileira de baixo — pips, "1/1" do ULTIMATE ou a recarga com "s" ("26s",
`count_suffix`). A largura ficou 60 (o rascunho tinha ~54) porque é o mínimo pro
ULTIMATE caber no pergaminho sem fonte menor que 13. `cost_below_art` = false volta
o custo pro lado (use com a carta baixa).

## apagada-cinza

Mesmo rascunho: carta que não dá pra usar fica CINZA — moldura `dim_tint`, pergaminho
`dim_parchment`, arte em tons de cinza (`grey()`, feita uma vez por carta) — e os
pips de mana SEGUEM acesos, então dá pra ler a mana até na carta apagada. A mão chama
`set_dim`; `dim_grey` = false volta o escurecido antigo (`dim_color` no modulate).
`frame()` virou estático pra barra do ROMPER usar a mesma moldura.

## Degrau da skill — 2026-10-01

`set_skill_progress` atualiza só quando nível/skill mudam: selo compartilhado
(font 18), alcance ATÉ1/2/3 e benefício do nv4. Tooltip dá a regra completa,
que também aparece na seleção de lane para celular.

## Carta simples — 2026-10-01, após screenshot do jogador

Removidos o selo de nível e os textos ATÉ1/2/3/benefício da SKILL. Ícone
volta grande e centralizado; carta mostra nome, ícone e custo em mana.
`set_skill_tooltip` só atualiza a descrição, sem desenhar nível ou alcance.
A progressão real das skills continua no sistema do herói.

## `gratis` — 2026-10-01

ULT GRÁTIS do nv4 (`free_ult`, vindo de `card_rules` "free"): escreve `ultimate_free_text`
(GRÁTIS → GRATIS, sem acento na fonte pixel) no lugar dos pips, corpo 16 como o ARMADA, na cor
`ultimate_free_color`. Ver `heroes__hero_ultimate_gift.md`.

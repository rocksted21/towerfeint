# crystal_icon.gd — o cristal da moeda

<a id="cabecalho"></a>
## `cabecalho`

```
Feito em 2026-09-21. Pedido dele, olhando a janela SKINS: "esse símbolo de
cristal tá sem graça... deixar ele pulsando, maior também... não tá parecendo
cristal mesmo".

Duas coisas o deixavam feio, e nenhuma era o desenho:

1. ele saía TINGIDO de dourado (`UIKit.tint_material` no `price_tag`). O
   neon_tint multiplica, então o sombreado quente da arte virava um bloco
   chapado de dourado — um losango, não um cristal. Agora vai com a cor da
   própria arte.
2. era pequeno demais: `font_size + 8`. Passou pra `font_size + 14`, mais um
   halo (cópia da arte, 1.45x, alpha 0.20) atrás, que é o brilho que ele
   queria.

A ARTE é a mesma de sempre:
`ui/mobile-ui/Textures/Buttons/Icons/Medium/Crystal.png`. Os cristais do pack
Glowing Cave (`tilesets/glowing-cave-.../Blue_crystal*.png`) foram mostrados
lado a lado e ele escolheu ficar com o do mobile-ui — são moitas largas e
azuis, viram borrão em tamanho de ícone e brigam com o dourado da moeda.
```

<a id="pulsar"></a>
## `pulsar`

```
`CrystalIcon.build(box, pulse)`. O pulso é UM tween em laço por instância
(halo acende + cristal incha 8%), e por isso só entra onde o cristal é o
ASSUNTO da tela:

- carteira da janela SKINS (skins_modal._refresh_wallet);
- "+N" da tela de fim de partida (progression_result_panel).

NÃO entra em preço de cartão: a grade de skins mostra dezenas ao mesmo tempo,
e seriam dezenas de tweens num celular velho (ver REGRA DE OURO do CLAUDE.md,
item 9). `price_tag` nasce com `pulse = false`.

O crescimento é discreto (1.08) de propósito: o cristal fica ao lado de um
número, e número que balança fica ilegível.
```

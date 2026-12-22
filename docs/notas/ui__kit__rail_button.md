# Notas de `scripts/ui/kit/rail_button.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
rail_button.gd — o botão de NAVEGAÇÃO do kit: ícone à esquerda, rótulo à
direita, dentro de um bloco de canto suave (2026-09-08).

─── POR QUE ELE EXISTE ───
A janela de loadout era uma pilha de cinco PÍLULAS iguais e, ao entrar numa
delas, virava outra pilha de pílulas iguais (print do usuário 2026-09-08:
"clico em tropas e troca instantaneamente pro menu das tropas que é quase
igual à tela anterior... às vezes eu até acho que não mudou de tela").

O problema não era a pílula em si — é que NAVEGAÇÃO e CONTEÚDO estavam
desenhados com a MESMA peça. A pílula muito redonda, larga e alta é o
cartão de conteúdo do jogo (MetaCard); usar a mesma forma pra "onde eu
estou" apaga a diferença entre o menu e o que ele abre.

Daí esta peça: mesma FAMÍLIA de cores e de estados da pílula (as cores vêm
todas de UIKit.pill_style, nada é inventado aqui), mas forma diferente —
canto 14 em vez de metade da altura, e um ícone fixo à esquerda. Lado a
lado com um MetaCard ela lê na hora como "aba", não como "item".

Usada nos dois níveis da janela de loadout, em dois tamanhos: a trilha
vertical de categorias (loadout_rail.gd) e a fita horizontal de arquétipos
dentro de TROPAS (tower_loadout_row.gd).
```

<a id="bloco-2"></a>
## `bloco-2`

```
Canto do bloco: o mesmo do cartão de conteúdo (ver UIKit.BLOCK_CORNER).
Era um valor próprio até 2026-09-08, quando o usuário mandou o CARTÃO adotar
este canto também — "seguir o padrão dos outros botões da tela". Uma
constante só, no kit, pra os dois não voltarem a divergir.
```

<a id="build"></a>
## `build`

```
`data` é o contrato de um botão de navegação — mesmo formato de
MetaCard.build, pelo mesmo motivo: são muitos ajustes por chamada, e uma
lista de oito argumentos posicionais vira adivinhação na hora de ler.
  text       String  rótulo
  icon_path  String  PNG à esquerda; "" = sem ícone
  tint       Color   cor da família (borda, miolo aceso, halo)
  size       Vector2 tamanho mínimo
  font_size  int
  icon_box   float   lado do ícone
  pad_h      float   recuo do conteúdo até a borda
  tint_icon  bool    passar o ícone pelo shader de neon do kit — verdadeiro
                     pros ícones de LINHA do pack de UI (todos laranja, que
                     precisam virar a cor da tela), falso pra pixel-art
                     pintada (os ícones de torre do dock, que já têm cor
                     própria e viram borrão colorido se forem repintados)
  strong     bool    o escolhido leva BORDA BRANCA além do miolo aceso.
                     Verdadeiro só no nível de cima: com branco nos dois
                     níveis mais no cartão equipado, a tela fica com três
                     aros brancos e nenhum deles diz mais nada.
```

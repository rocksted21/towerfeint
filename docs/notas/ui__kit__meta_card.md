# Notas de `scripts/ui/kit/meta_card.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
meta_card.gd — a PEÇA ÚNICA de "coisa que dá pra conquistar": variante de
torre, ultimate, hino, provocação. O Codex e a janela de LOADOUT desenham
exatamente o mesmo cartão (pedido do usuário 2026-09-03: "as duas sessões
devem manter o mesmo padrão") — quem aprende a ler o cartão numa tela já
sabe ler na outra.

Antes disto existiam TRÊS cópias quase iguais do mesmo desenho
(codex_entry_card.build, ultimate_loadout_row._slot_shell e
anthem_loadout_row._slot_shell), e foi por isso que as telas divergiram:
o Codex desenhava o travado como Panel e o loadout como Button desabilitado
— e Button desabilitado não tinha stylebox própria (ver UIKit.wire_pill),
então o cartão travado do loadout virava um retângulo chapado sem borda
ao lado de um irmão em pílula. Uma peça só, um defeito a menos.

─────────────────────────── O DESENHO ───────────────────────────
  [ícone 40]  TÍTULO ....................... SELO
              corpo em até 2 linhas, com reticências

ALTURA FIXA (CARD_H) pros dois estados, e não altura que segue o conteúdo:
é o que faz duas colunas de cartões ficarem alinhadas linha a linha em vez
de cada uma terminar numa altura (a bagunça que o usuário apontou no print
de 2026-09-03). Altura fixa também é o que mantém a pílula redonda de
verdade — o raio de wire_pill é metade da altura, então altura elástica
deixaria cada cartão com um arredondamento diferente.

LARGURA ELÁSTICA (SIZE_EXPAND_FILL sobre CARD_MIN_W), e não largura fixa:
a versão antiga fixava 418px no Codex e 300px no loadout, sobrava faixa
vazia à direita numa tela e apertava na outra. Elástico dentro de um
GridContainer dá colunas de larguras iguais em qualquer tela, de graça.
2026-09-04: cartão e fontes cresceram (78->96, 260->300, ícone 40->46, e os
corpos de fonte logo abaixo). Pedido do usuário olhando a janela de loadout
num print: "sem letras pequenas, o jogo é pra celular". Vale pro Codex
também, de propósito — é a MESMA peça, e o motivo (dedo, não cursor) é o
mesmo nas duas telas.
```

<a id="title-font-size"></a>
## `TITLE_FONT_SIZE`

```
Corpos de fonte do cartão, num lugar só pra não voltarem a divergir entre
título, selo e descrição.
2026-09-08, terceira cobrança do usuário sobre o mesmo assunto ("ESSE JOGO
É PRA CELULAR!! NÃO PODE TER ESSAS LETRAS MIUDINHAS!!"): 20/16/15 -> 22/18/17.
Ver a REGRA ZERO do CLAUDE.md, que agora guarda os pisos — o corpo do cartão
e o selo eram os dois últimos textos abaixo de 18 nesta tela. O que não cabe
no corpo novo tem que ser RESUMIDO na fonte do dado (foi o que se fez com as
descrições de variante em tower_stats.gd), nunca encolhido de volta.
```

<a id="pad-h"></a>
## `PAD_H`

```
Recuo do conteúdo até a borda. Caiu de 20 pra 16 em 2026-09-08, junto com a
troca da pílula pelo canto suave: sem as duas curvas grandes nas pontas,
sobra largura de texto de graça — é parte do "espaço morto" que o usuário
apontou no cartão em pílula.
```

<a id="build"></a>
## `build`

```
`data` é o contrato de um cartão:
  title      String   nome, ou "???" quando travado
  body       String   descrição (liberado) ou a meta (travado)
  icon_path  String   PNG do item; "" = sem ícone (o texto ocupa a linha)
  icon_tint  Color    pinta o ícone; ausente = ícone na cor natural
  unlocked   bool
  have/need  int      progresso; vira o selo "2 / 5" quando travado
  tint       Color    cor da moldura
  badge      String   selo curto ("EQUIPADO", "EM USO"); "" oculta
  selected   bool     moldura branca grossa = é o escolhido agora
  on_pressed Callable vazio = cartão só de leitura
```

<a id="shell"></a>
## `_shell`

```
A casca: Button quando dá pra tocar, Panel quando é só leitura.

Cartão de leitura não vira Button de propósito — ele pegaria som de clique
e destaque de toque sem nunca fazer nada, que é pior que ser inerte.
```

<a id="chosen"></a>
## `chosen`

```
ACESO, não só de borda branca (2026-09-04, pedido do usuário olhando o
print: "o que eu me referi de deixar aceso é essa parte, da skill
mesmo"). A borda branca sozinha é uma linha de 3px — ao lado de três
irmãos do mesmo tamanho e do mesmo miolo escuro, ela dizia "este" sem
nunca puxar o olho.

PILL_SELECTED é o mesmo estado de repouso aceso que o cabeçalho da
sanfona usa (ver UIKit.pill_style): miolo na cor do item e halo em
volta. A BORDA continua branca por cima dele — o halo diz "ligado" e
o branco diz "é este aqui", e as duas coisas juntas é o que o card de
herói já fazia com o aro branco mais a luz da cor do herói.
```

<a id="block-style"></a>
## `_block_style`

```
A MESMA moldura da pílula, com o canto do kit (ver UIKit.BLOCK_CORNER).

O cartão era uma pílula de raio = metade da altura: 48px de curva de cada
lado num bloco de 96 de altura. O usuário apontou isso no print de
2026-09-08 — "esse botão grande super arredondado não sei não, hein... acho
melhor seguir o padrão dos outros botões da tela, tá ocupando muito espaço
morto". Ele tem razão em cheio: a curva come a largura onde caberia texto
logo na altura em que o texto está, e desde a trilha/abas do loadout
(RailButton) o "padrão dos outros botões" é justamente este canto de 14.

Só o RAIO muda — cor, borda, miolo aceso e halo continuam vindo de
UIKit.pill_style, senão o cartão sairia de outra família que o resto.
```

<a id="square-off"></a>
## `_square_off`

```
O mesmo, pros quatro estados que `UIKit.wire_pill` acabou de escrever num
Button. Reescreve por cima em vez de duplicar o wire_pill inteiro aqui: se
um estado novo nascer no kit, ele chega aqui de graça e só perde o canto —
que é o único ajuste que este cartão quer.
```

<a id="icon"></a>
## `_icon`

```
Ícone à esquerda. Devolve `null` quando não há o que mostrar — o cadeado só
entra no cartão TRAVADO.

Liberado e sem arte própria (é o caso das provocações: o texto É a arte,
montado glifo a glifo, ver PixelWordFont) fica SEM ícone e o nome ocupa a
linha inteira. A versão antiga caía no cadeado nesse caso e desenhava
provocação liberada com cadeado ao lado do selo "EQUIPADA" — bug visível
no print do usuário de 2026-09-03.
```

<a id="header"></a>
## `header`

```
─────────────────────── AS PEÇAS EM VOLTA ───────────────────────
Cabeçalho de seção ("PORRADA · 118 construções", "ULTIMATE · toque para
equipar"). Mora aqui junto do cartão pelo mesmo motivo que o cartão existe:
o Codex e o loadout têm que abrir a mesma seção do mesmo jeito.
```

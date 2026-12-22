# Notas de `scripts/ui/feint_tally_row.gd`

<a id="cabecalho"></a>
## `cabecalho`

```
feint_tally_row.gd — a FICHA DO RIVAL na dock (2026-09-23).

    [máscara] 2  |  [máscara] 1
      (você)          (ele)

HISTÓRIA: nasceu como selo colado na faixa de ouro do herói, com VERDADE e
MENTIRA. Reprovado no mesmo dia: "o placar no herói não ficou bom... tá
poluindo muito". Ele escolheu a dock, junto do relógio, e só as mentiras
("as torres reais já estão no campo").

LEITURA: seu lado à ESQUERDA, o dele à DIREITA — a mesma regra do
HeroBuffRow (dock esquerda = você, direita = inimigo). O número sai na COR DO
TIME (VisualTheme.BLUE/RED), então no cliente online (que joga de vermelho) o
lado esquerdo é vermelho, e continua certo.

REGRA ZERO: ícone + número, corpo 17 (piso de contador). A máscara é a
acao_feint.png, a mesma da barra do meio — "a repetição ensina".

O EFEITO (mesmo dia, 3ª passada): "tá muito pequeno, precisa de um efeito
forte". A máscara voa do blefe até aqui (feint_tally_fx.gd) e o número PULSA
— ver #pulso.

CUSTO: desenhada dentro do _draw da caixa do relógio, que já redesenha todo
quadro pelo cronômetro (ver match_clock_dock.gd). São 2 texturas + 2 números
curtos a mais. Nenhum _process novo.

Números em const, no mesmo estilo da caixa do relógio: são encaixe de layout
(a caixa tem 100x46 e a linha tem 20 de altura), não gosto.
```

<a id="pulso"></a>
## O pulso (`_draw_cell`)

```
k = (1 - t) * (0,5 + 0,5 * cos(t * 2π * batidas)): começa em 1 no pouso, bate
`pulse_blinks` vezes e morre até o fim. O k manda em tudo junto:
  - zoom do número até `pulse_zoom` (2,6x), crescendo do CENTRO dele;
  - cor do número indo pro branco (pisca);
  - contorno preto aparecendo (o número passa por cima do fundo ciano);
  - fundo ciano atrás da metade do time;
  - a máscara cresce 40% do que o número cresce.
O tamanho é ZOOM (ScaledText), nunca corpo de fonte animado — cada corpo novo
abre um atlas de glifo que nunca mais é devolvido.
O número mostrado é `fx.shown(team)`: fica no valor antigo enquanto a
máscara está no ar e sobe no pouso.
```

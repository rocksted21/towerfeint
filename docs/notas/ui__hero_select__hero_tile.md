# Notas de `scripts/ui/hero_select/hero_tile.gd`

<a id="cabecalho"></a>
## `cabecalho`

```
hero_tile.gd — UM retrato da fileira (2026-09-22), ver
ui__hero_select.md#palco-e-fileira. É o card antigo (hero_card.gd) sem
tag e sem botões: moldura na cor do herói, medalhão com o idle animado,
nome em pixel 16, aro + luz no escolhido.

  - TILE_SIZE 160×144: 3 por linha + 2 vãos de 12 = 504, que somado ao palco
    (340) e ao vão (20) dá 864 nos 960 da tela.
  - PORTRAIT_BOX 100 -> ~72px de sprite no buraco do medalhão (o card
    antigo dava 95). Menos que isso o herói vira ícone.
  - TRANCADO CONTINUA TOCÁVEL (o card antigo era disabled): o toque leva a
    silhueta pro palco, que é onde a META cabe. Aqui só silhueta + "???" e
    repouso mais fundo (HeroCardLock.REST).
  - set_new: o pontinho dourado (NewDot) no canto do retrato, pra guiar até
    o herói que tem novidade no BUILDS mesmo sem ele estar no palco.
```

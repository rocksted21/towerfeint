# Notas de `scripts/ui/hero_select/roster_pager.gd`

<a id="cabecalho"></a>
## `cabecalho`

```
roster_pager.gd — setas < > + pontinhos da fileira (2026-09-22).

  - Seta desenhada em _draw() (classe interna Glyph), nunca "<"/">" na fonte
    pixel — ver feedback_no_unicode_symbols_in_pixel_font. Botão de 56×48 e
    moldura iguais às setas de rolagem do BUILDS (ScrollKit._arrow_button),
    pra ler como a mesma peça.
  - Pontinhos (classe interna Dots): um círculo por página, o cheio é a
    aberta. Sem texto "1/2" — REGRA DE OURO do texto curto.
  - As setas DÃO A VOLTA (posmod): nunca há seta apagada, que no celular
    parece botão quebrado.
  - setup(pages) esconde o pager inteiro com uma página só.
```

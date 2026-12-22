# Notas de `scripts/ui/kit/scroll_kit.gd`

<a id="cabecalho"></a>
## `cabecalho`

```
Pedido do usuário 2026-09-11, testando a escolha de herói no próprio
celular: "o scroll não funciona lá e nem arrastando". O ScrollContainer da
cena (Center, em HeroSelect.tscn) depende de arrasto/rodinha, e nenhum dos
dois chegou a funcionar no aparelho — os cards por cima (HeroSelectCard,
BaseButton grande cobrindo quase o card inteiro) provavelmente engolem o
gesto de arrasto antes dele virar scroll. Isso é um problema de gesto, não
de fonte — a solução aqui não tenta consertar o arrasto, dá um jeito de
rolar que não depende de gesto nenhum: dois botões PRA CIMA/PRA BAIXO.

Perguntado se dava pra gerar a seta no PixelLab: dava, mas pra um triângulo
simples desenhar em `_draw()` (ver scroll_arrow_glyph.gd) fica nítido em
qualquer escala e não depende de importar/ajustar textura nenhuma — mais
rápido e mais leve. Se um dia quiser um ícone com mais estilo (chevron
ornamentado, por exemplo), aí sim vale gerar no PixelLab e trocar só o
conteúdo do botão.
```

<a id="glyph"></a>
## `glyph`

```
scroll_arrow_glyph.gd — Control com _draw() próprio, sem fonte nenhuma
(nem PressStart2P, nem tema): desenhar em vez de usar caractere "▲/▼"
evita o problema de unicode virando tofu na fonte pixel (ver
feedback_no_unicode_symbols_in_pixel_font na memória do usuário).
```

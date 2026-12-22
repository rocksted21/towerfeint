# Notas de `scripts/ui/kit/game_logo.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
game_logo.gd — a marca do jogo ("Sigilo Pixel", 2026-09-02). Saiu de dentro
de title_screen.gd pra não inchar aquele arquivo e pra poder nascer em
qualquer outra tela que precisar dela (splash, loading) sem repetir código.

De onde veio: o usuário pediu 3 direções de logo pra escolher (ver
conversa), reagiu à opção "SIGILO PIXEL" — ícone de torre desenhado no
MESMO pixel-art dos heróis (não uma ilustração "limpa" por cima de sprite
cru, que ia parecer colada) — e à fonte usada no cabeçalho do mockup
(Press Start 2P, pixel de verdade, baixada do repo oficial do Google
Fonts — licença SIL Open Font License em ui/fonts/PressStart2P-LICENSE.txt).

Ícone: ui/logo/tower_feint_icon_16.png, 16×16, pintado à mão nas MESMAS
cores de VisualTheme (roxo c9a8ff / ciano 54c9ff) que já aparecem em toda
a UI do jogo — não é arte nova solta, é a paleta de sempre virando ícone.
```

<a id="pixel-font"></a>
## `pixel_font`

```
Pública (2026-09-02): outras telas (hero_select, codex) também usam essa
fonte nos TÍTULOS de tela — não em botão/chip/corpo de texto, que são
pequenos e apertados demais pro traço largo do Press Start 2P (medido:
"PROVOCAÇÕES" sozinho já passa de 150px a 14pt). Um cache só, aqui,
evita recarregar o TTF do disco em toda tela que abre.
```

<a id="build"></a>
## `build`

```
Monta a marca inteira: ícone (nearest-neighbor, sem borrar pixel) + as
duas palavras empilhadas, cada uma na cor do próprio time (TOWER roxo,
FEINT ciano — o mesmo par que já divide as torres no jogo). `icon_box` e
`font_size` existem pra caber tanto no título grande quanto numa versão
menor (ex.: cabeçalho de outra tela), sem duas funções quase iguais.
```

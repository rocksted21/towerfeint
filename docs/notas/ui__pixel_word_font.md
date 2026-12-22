# Notas de `scripts/ui/pixel_word_font.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
pixel_word_font.gd — compõe QUALQUER palavra a partir dos glifos soltos
do pack res://ui/craftpix-net-610822-cyberpunk-pixel-art-font-effects/
"1 Font/" (A-Z, 0-9, alguns sinais — pretos/silhueta, 50x50 cada, largura
fixa/monoespaçada). Existe porque a pasta "2 Examples" DAQUELE MESMO pack
(palavras prontas em INGLÊS: Good/Amazing/Wasted/Finish-him...) era só
referência de estilo pro que dava pra montar com a fonte — não pra usar
direto no jogo (pedido do usuário 2026-08-31, ver scripts/ui/
emote_system.gd, único lugar que chama isto).

Os glifos são PRETO PURO (silhueta) — `modulate` sozinho não tinge preto
(preto × qualquer cor continua preto), então cada glifo ganha um
ShaderMaterial mínimo que troca o RGB pela cor pedida e mantém só o ALFA
original (a forma da letra).
```

<a id="accent-fold"></a>
## `ACCENT_FOLD`

```
O pack não tem glifo acentuado nenhum, e caractere sem entrada em
GLYPH_FILES é PULADO (ver build) — "ERUPÇÃO ÁCIDA" sairia escrito
"ERUPO CIDA". Aqui a acentuação é rebaixada pro glifo base antes da
montagem: a palavra perde o acento (o pack é de silhueta pixelada, ninguém
sente falta), mas nenhuma letra some. Necessário desde que a faixa do
ULTIMATE de herói passou a compor nomes vindos de HeroUltimates.LOADOUT
(2026-08-31).
```

<a id="measure-width"></a>
## `measure_width`

```
Largura que `build(word, _, glyph_height)` vai ocupar, SEM montar nenhum
glifo de verdade — mesma conta de `build` (monoespaçado, espaço = meio
avanço, caractere sem glifo = zero). Usado por `fit_height` abaixo pra
descobrir o tamanho ANTES de desenhar, e por quem precisa medir sem
desenhar (ex.: EmoteSystem encolhendo o texto pra caber no botão).
```

<a id="fit-height"></a>
## `fit_height`

```
Maior `glyph_height` (até `max_height`) que ainda cabe `word` dentro de
`max_width` de largura. Bug corrigido 2026-09-02 (relato do usuário: texto
do leque de emote — "TOMA ESSA!", "MANDA VER!"... — estourava pra fora do
botão): antes o leque sempre montava com uma altura FIXA, sem olhar pro
tamanho de cada frase; frase comprida simplesmente vazava a borda do
botão. Como a fonte é monoespaçada, largura = unidades * glyph_height, daí
dá pra resolver a altura direto sem tentativa-e-erro.
```

<a id="layout"></a>
## `layout`

```
────────────────────────── LAYOUT SEM NÓ ──────────────────────────
A conta de posição/tamanho de cada glifo, SEM criar Control nenhum: cada
item é {"texture": Texture2D, "offset": Vector2, "extent": Vector2}, com a
origem no canto superior esquerdo da palavra. (Os nomes fogem de "size"/
"position" de propósito: `dicionario.size` em GDScript resolve pro MÉTODO
Dictionary.size, não pra chave.) `build` (abaixo) é só isto
virado em TextureRects; quem desenha na mão — a placa de nome do herói, que
remonta a palavra a cada frame dentro de um _draw() de Node2D (ver
scripts/heroes/hero_nameplate_layer.gd) — usa este layout direto e não paga
uma árvore de nós por frame. As duas saídas nascem da MESMA conta, então
nunca divergem de espaçamento.
```

<a id="build"></a>
## `build`

```
Monta `word` (maiúsculo automaticamente; espaço = respiro sem glifo) como
um Control pronto pra `add_child`, com `glyph_height` de altura
(proporcional ao GLYPH_SIZE original — a largura sai sozinha, monoespaçada).
Caractere sem entrada em GLYPH_FILES é simplesmente pulado.
```

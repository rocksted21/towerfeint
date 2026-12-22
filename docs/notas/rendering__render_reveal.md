# Notas de `scripts/rendering/render_reveal.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
render_reveal.gd — camada da REVELAÇÃO (quebra de match_renderer.gd,
2026-09-09). O véu P&B da janela de revelação, os buracos que ele abre nas
células que importam, o tracejado que liga herói e alvo, e a placa que diz
o que cada lado mandou fazer.
```

<a id="reveal-veil-alpha"></a>
## `REVEAL_VEIL_ALPHA`

```
─── FASE DE REVELAÇÃO ─────────────────────────────────────────────────────
Desenhada na world_alert_overlay (z 10), NÃO no canvas do tabuleiro (z -1): o
véu escuro precisa cobrir torre, tropa e herói, e os rótulos precisam ficar
por cima do véu — as duas coisas na mesma _draw(), na ordem de chamada. Tudo
aqui conta tempo REAL (Time.get_ticks_msec): durante a pausa Engine.time_scale
é 0 e o animation_clock não anda.
```

<a id="bloco-3"></a>
## `bloco-3`

```
O ANÚNCIO tem vida PRÓPRIA, mais curta que a janela
(TurnPhaseTuning.announce_seconds): ele dá o recado e sai, e o resto da fase
de decisão acontece com o tabuleiro limpo. Cortar no `duration` (e não
apagando reveal_entries) deixa o fade_out abaixo fazer o véu e as placas
SAÍREM. announce_seconds == 0 desliga o anúncio inteiro.
```

<a id="reveal-hole-keep"></a>
## `REVEAL_HOLE_KEEP`

```
O véu escuro, com BURACOS. As células que interessam nesta virada — o alvo de
cada ordem e os dois heróis — recebem só uma fração do escurecimento, pra a
arte embaixo (a torre crescendo do cast, por exemplo) continuar legível. Com o
buraco, a pausa vira de fato um holofote.
```

<a id="reveal-hole-cells"></a>
## `_reveal_hole_cells`

```
Células que ficam acesas: o alvo inteiro de cada ordem e a área do herói. O
herói pega a célula dele MAIS a de cima porque o sprite é alto (64x64
desenhado com -12 de offset) e sobe pra fileira vizinha. A arte da torre
cresce pra cima a partir do pé dela — daí a fileira de cima do alvo também.
```

<a id="draw-reveal-dashes"></a>
## `_draw_reveal_dashes`

```
Caminha a polilinha emitindo tracinhos, com o padrão MARCHANDO na direção do
alvo (o deslocamento vem do relógio real). Um tracejado parado lê como "linha
decorativa"; marchando lê como "ele está indo pra lá". `progress` (0-1) é o
quanto da linha já existe.
```

<a id="draw-reveal-label"></a>
## `_draw_reveal_label`

```
A placa com o nome da ação. Três linhas de texto e NENHUMA moldura fechada:
barra de cor só na esquerda, fio de luz em cima e um sublinhado que se
preenche da esquerda pra direita. Um fio fino liga a placa ao anel do herói,
pra não sobrar dúvida de quem é a ordem quando os dois heróis estão perto.
```

<a id="blink-delta"></a>
## `blink_delta`

```
O TIPO da torre é leitura rápida: fonte quase do tamanho do verbo e
sombra dura de 1px. PISCADA DE ATENÇÃO: meio segundo depois da placa
aparecer, o texto clareia rápido e volta — um pulso triangular
centrado em REVEAL_SUB_BLINK_AT.
```

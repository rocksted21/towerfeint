# Notas de `scripts/rendering/render_primitives.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
render_primitives.gd — DESENHO CRU compartilhado (quebra de
match_renderer.gd, 2026-09-09). Texto com contorno, linha de ícone+número,
retângulo girado e o recorte de um quadro de spritesheet (textura, linha da
direção, se a animação repete). Nenhuma regra de jogo mora aqui — só as
primitivas que as outras camadas reusam.
```

<a id="draw-outlined-text"></a>
## `_draw_outlined_text`

```
Texto com contorno preto (8 cópias deslocadas + a cor de cima) — molde único
pra qualquer número solto atrás da unidade: leve pra não poluir, ainda legível
sobre qualquer cor de terreno/sprite. `canvas`: draw_string desenha no
CanvasItem de quem chama, e o selo de buff da torre mora numa camada própria
acima das torres.
```

<a id="draw-icon-count"></a>
## `_draw_icon_count`

```
Ícone + número com contorno (ver _draw_outlined_text), sem fundo/moldura. O
ícone fica SEMPRE centralizado em `icon_center_x` (não no meio do bloco
ícone+texto) — assim o ícone de tropas e o de escudo ficam alinhados na
vertical mesmo quando um número tem 1 dígito e o outro 2. Retorna o tamanho
ocupado (útil pra alinhar o próximo elemento à direita).
```

<a id="direction-row"></a>
## `_direction_row`

```
A maioria dos packs segue a ordem de linha padrão (down/up/side). O pack do
Espadachim (game.SWORDSMAN_ART_TYPES) vem numa ordem diferente —
down/lado/lado-espelhado/up — senão o personagem anda de costas ao virar pra
cima. A mesma correção já está baked nas cenas de tropa Swordsman.
```

# Notas de `scripts/hero_layer.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
Camada só pros dois heróis (ver z_index no _ready de arcane_feint_match.gd)
— pedido do usuário 2026-08-22: o herói nascia sempre no mesmo z_index do
tabuleiro (0), então qualquer torre no caminho (z_index 1, ghost de
colocação 5, projétil 3) desenhava POR CIMA dele. Mesmo truque do
world_alert_overlay.gd: um CanvasItem à parte com z_index mais alto, que só
redesenha os dois heróis (game.renderer._draw_hero já aceita um `canvas`
opcional pra isso, ver match_renderer.gd) por cima de tudo isso.

2026-08-28: o herói próprio se perdia no meio de monte de tropa na tela —
tentamos aura de partícula (scenes/Auras/HeroAuras/, ficaram guardadas
pra outro uso) e ficou "nada a ver"/poluído. O que sobrou foi contorno
colorido no PRÓPRIO sprite (ver shaders/hero_outline.gdshader). Um
ShaderMaterial só tem UMA cor por CanvasItem, e os dois heróis têm cores
de time diferentes, então o desenho de cada um migrou pra um filho
próprio (hero_outline_layer.gd) — esta camada, daqui pra frente, só
instancia os dois filhos e propaga queue_redraw().
```

<a id="nameplate-shader"></a>
## `NAMEPLATE_SHADER`

```
PLACA DE NOME (2026-09-03, ver scripts/heroes/hero_nameplate_layer.gd): mais
dois filhos, um por time, desenhando o nome do herói acima da cabeça. Ficam
em nós próprios pelo mesmo motivo do contorno — material próprio, cor
própria — e com z_index relativo 1 pra passar por cima do sprite dos DOIS
heróis (irmãos de z 0 dentro desta camada), não só do seu.
```

<a id="make-skip-button"></a>
## `_make_skip_button`

```
O botão não tem material próprio (nada de shader: é moldura e uma palavra) e
fica DEPOIS das placas na árvore de propósito — _unhandled_input desce dos
últimos filhos pra cima, e é ele quem precisa comer o clique antes que
order_planning o entenda como "mirar minha ação".
```

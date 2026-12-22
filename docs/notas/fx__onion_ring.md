# Notas de `scripts/fx/onion_ring.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
onion_ring.gd — as CASCAS: retângulos de cantos arredondados desenhados
concêntricos, cada um um pouco maior e mais fraco que o anterior.

É o "efeito de cebola" que o usuário pediu pro religamento
(2026-09-06). Mora fora dos dois arquivos que o usam — a dock
(dock_relight_layer.gd) e o chão (build_zone_relight_layer.gd) — porque a
MESMA casca em dois canvas diferentes é o que faz os dois efeitos lerem
como um só. Duas cópias da mesma matemática divergiriam no primeiro ajuste.

Sem textura e sem shader: draw_polyline num caminho fechado. Num jogo de
pixel art, brilho por textura borra; casca desenhada mantém a borda dura.
```

<a id="draw-burst"></a>
## `draw_burst`

```
As cascas de uma vez. `amount` (0..1) manda em TUDO: quanto elas já
afastaram e quanto ainda estão visíveis — assim a coisa nasce colada no
objeto e morre longe dele, que é o movimento de "energia saindo".
`spread` é a distância entre uma casca e a seguinte no auge.
```

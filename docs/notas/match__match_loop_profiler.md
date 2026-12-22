# Notas de `scripts/match/match_loop_profiler.gd`

<a id="cabecalho"></a>
## `cabecalho`

```
2026-09-10. Playtest no iPhone (Safari, build web do itch.io): 12 fps a
partida inteira, 9 no fim. A sonda de memória (MemProbe) e a de luz
(LightLoadProbe) mostraram que NÃO era acúmulo — nós, luzes e partículas
ficam estáveis. No Mac, com o renderizador compat (o que o browser usa),
trocar resolução, apagar luz ou apagar sombra não mexe no fps: o custo é
~9-10 ms de _process por frame na CPU com o campo VAZIO. Em WASM isso
vira 60-80 ms. Este profiler existe pra dizer QUAL passo do laço come o
tempo.

COMO USAR
  "$G" --path . res://tools/PerfProbe.tscn -- orc vampire 20 0 ts=1 prof=1
  Imprime "PROF ... ms/frame" com os trechos do maior pro menor, a cada
  amostra da bancada. As marcas ficam em match_loop.process (`lap`) e no
  `_draw` das camadas que redesenham todo frame (`now`/`add`).

`active` é static e nasce falso: com ele desligado cada lap() custa um if.
```

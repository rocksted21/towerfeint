# Notas de `scripts/tower_flag_layer.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
Camada da MARCA DE POSSE da relíquia neutra/capturada — hoje o selo
redondo de TowerHintChips.draw_capture_hint. A bandeirinha que dava nome a
esta camada (mastro + pano) foi removida em 2026-09-05 e virou esse selo. Mesmo motivo das
outras camadas do projeto (tower_badge_layer.gd, hero_layer.gd,
world_alert_overlay.gd): draw_line/draw_colored_polygon desenham no
CanvasItem do NÓ que os chama, e o _draw() do tabuleiro tem z_index -1 —
a bandeira ficava atrás do anel do ritual (CastRing, z_index 0) e da
própria torre (z_index 1). Pedido do usuário 2026-08-28: "deixe a
bandeirinha em um z_index acima da barra de status".

z_index definido no _ready de arcane_feint_match.gd.
```

<a id="flag-min-alpha"></a>
## `FLAG_MIN_ALPHA`

```
SAI DA FRENTE DA CENA DO INTERROMPER (2026-09-05). Nos prints do usuário, a
bandeira da Forja e o "CAPTURÁVEL" dela cortavam bem o meio do cancelamento
— mastro atravessando o rótulo, palavra por cima da barra condenada. Ele
chegou a perguntar se não valia SUMIR COM A FORJA no meio do processo; a
torre em si fica (cancelar um ritual em cima de uma torre invisível não se
entende), mas o enfeite dela sai de cena e volta sozinho depois.
Não some por completo: sobra um fiapo (FLAG_MIN_ALPHA) porque a bandeira é
quem diz de quem é a torre, e essa informação importa justamente numa
captura sendo cancelada.
```

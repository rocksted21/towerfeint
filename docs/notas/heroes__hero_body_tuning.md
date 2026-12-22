# Notas de `scripts/heroes/hero_body_tuning.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
hero_body_tuning.gd — O HERÓI COMO CORPO: o tamanho dele em campo e a força
com que ele mexe com as tropas que estão no caminho. Resource editável pelo
Inspector (regra da casa), instância padrão em
res://tuning/hero_body_tuning.tres.

─────────────── POR QUE ISTO EXISTE (2026-09-07) ───────────────
Pedido do usuário: "eu queria que nosso herói tivesse um corpo de verdade —
quando ele andasse de um lugar pro outro, empurrar um pouco as tropas que
estão no meio do caminho; e quando ele estiver construindo, parado, as
tropas desviarem dele. Enxergar o herói como um corpo de verdade."

─────────────── A REGRA QUE MANTÉM ISTO SEGURO ───────────────
O herói só mexe com a tropa NO EIXO VERTICAL (o wide_offset da lane larga,
o mesmo eixo em que as tropas já se desviam entre si — ver
TroopMovement._apply_wide_separation). Ele NUNCA empurra ninguém pra frente
nem pra trás em x.

Isso não é economia de trabalho, é balanceamento: empurrar em x seria negar
terreno de graça — o jogador levaria o herói pro meio do campo e seguraria a
marcha inimiga com o corpo, sem gastar ouro, carga nem ritual. No vertical o
efeito é 100% de presença: as tropas abrem, contornam e seguem no mesmo
ritmo. Ninguém ganha nem perde grid.
```

<a id="radius-cells"></a>
## `radius_cells`

```
─────────────────────── O TAMANHO DO CORPO ───────────────────────
Meia-largura do corpo dele em CÉLULAS (eixo da marcha). 0.75 é um pouco mais
que o vão que as tropas já guardam entre si (TroopMovement.ALLY_FOLLOW_GAP,
0.7): ele ocupa mais espaço que uma tropa, como convém a um herói.
```

<a id="shove-speed-rows"></a>
## `shove_speed_rows`

```
─────────────────────── A FORÇA ───────────────────────
Herói ANDANDO: fileiras por segundo que ele empurra quem está encavalado
nele. Mais forte que o empurrão entre tropas (SEPARATION_SPEED_ROWS, 1.1) —
ele atravessa o aglomerado, não negocia com ele. Como ele cruza uma célula
em ~0.11s, na prática isso dá um tranco de meia fileira por passagem.
```

<a id="shove-reaches-fighters"></a>
## `shove_reaches_fighters`

```
O empurrão do herói ANDANDO alcança também quem está em combate. Ligado: um
corpo passando por cima de dois lutando afasta os dois (é o que "corpo de
verdade" quer dizer). A tropa PARADA brigando nunca contorna o herói parado
— quem está trocando golpe não larga a briga pra dar passagem.
```

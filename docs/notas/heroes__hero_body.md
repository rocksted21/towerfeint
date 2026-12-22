# Notas de `scripts/heroes/hero_body.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
hero_body.gd — O HERÓI OCUPA ESPAÇO. Quem está no caminho dele sai do
caminho: andando ele EMPURRA, parado as tropas CONTORNAM.

─────────────── POR QUE ISTO EXISTE (2026-09-07) ───────────────
Pedido do usuário: "eu queria que nosso herói tivesse um corpo de verdade
(...) enxergar o herói como um corpo de verdade". Até aqui ele era um
fantasma: o exército marchava por dentro dele, e ele plantado no meio de um
ritual não fazia diferença nenhuma pra quem passava por cima.

─────────────── COMO, SEM FÍSICA ───────────────
Nada aqui é colisão de verdade — tropa neste jogo não tem corpo físico, o x
dela é avançado na mão e a altura é o `wide_offset` da lane larga. O que
existe é STEERING, e ele JÁ ESTÁ PRONTO: as tropas se desviam entre si por
esse mesmo eixo desde 2026-08-26 (TroopMovement._apply_wide_separation e
_sidestep_around). Este arquivo só coloca o herói na conta como mais um
corpo — a mesma matemática, com raio e força próprios (HeroBodyTuning).

─────────────── SÓ NO VERTICAL (isto é regra, não atalho) ───────────────
Ver a nota longa em hero_body_tuning.gd: empurrar em x seria segurar a
marcha inimiga de graça, com o corpo, sem gastar nada. No vertical o efeito
é presença pura — as tropas abrem e seguem no mesmo ritmo.

─────────────── ONDE ISTO É CHAMADO ───────────────
Uma linha em TroopMovement._drift_inside_wide_lane, ANTES das travas de
flanco/combate (é de lá que sai a ordem de prioridade das forças verticais).
A rede vem de graça: x e wide_offset das tropas já são autoridade do host e
já viajam interpolados no retrato (net_match._smooth_troop_positions).
```

<a id="hero-at"></a>
## `_hero_at`

```
O corpo do herói de `team` em coordenadas de TABULEIRO (coluna, fileira
contínuas) — as mesmas unidades de troop.x e ts._troop_row.

Sai da posição DESENHADA (HeroMotion.draw_pos), não da célula lógica: é o
corpo que o jogador vê que tem que empurrar, e entre duas células o herói
passa metade do tempo no meio do caminho. `_cell_to_pos` é `ORIGIN + cell *
CELL`, então desfazer isso devolve a célula contínua.
```

<a id="shove"></a>
## `shove`

```
HERÓI ANDANDO: ele passa e o corpo sai voando pro lado. Devolve true se
empurrou — quem chama para por aqui, pra nenhuma outra força vertical
desmanchar o tranco no mesmo frame.

Vale mesmo pra tropa EM COMBATE (ver shove_reaches_fighters): é a diferença
entre um herói e um fantasma. Ela não larga a briga, só é afastada.
```

<a id="step-around"></a>
## `step_around`

```
HERÓI PARADO (construindo, castando, esperando a virada): quem vem marchando
contorna. Devolve true se desviou.

Só pra quem NÃO está brigando — a decisão é do próprio chamador
(_drift_inside_wide_lane só chega aqui depois da trava de combate): tropa em
luta tem altura congelada de propósito, senão o confronto escorrega pelo
campo (bug de 2026-08-29).
```

<a id="heroi-em-campo"></a>
## herói em campo (2026-09-18)

`shove` e `step_around` PULAM o time cujo herói está de tropa na faixa (ver
`heroes__hero_lane_unit.md`).

Enquanto ele é uma tropa, quem cuida do espaço dele é a separação de tropas
(`separation_radius_px`, 18px em vez dos 12 do esqueleto). Se o empurrão de
herói continuasse valendo, ele jogaria pra fora justamente o inimigo com quem
está duelando — e a vaga de briga nunca fecharia.

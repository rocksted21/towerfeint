# Notas de `scripts/troops/troop_neighbors.gd`

<a id="cabecalho"></a>
## `cabecalho` — ÍNDICE DE VIZINHOS (2026-09-17)

─── O PEDIDO ───
*"jogo pixel art nao pode ficar abaixo de 60 fps"* — e a informação que mudou o
alvo: **no MacBook está bom; cai no celular e no Windows.**

─── O QUE ELE FAZ ───
`game.troops` agrupada por `time:lane` (e uma coluna `*` com todo mundo) e
ORDENADA por x, uma vez por quadro. Cada pergunta "quem está perto de mim"
lê só a faixa, por busca binária, em vez de visitar as 80 tropas.
Mesmo padrão da tabela da escolta (`TroopEscort._build_table`).

**NÃO decide nada.** Devolve candidatos; todo filtro da regra antiga
(`_group_count`, `_direct_troop_combat_allowed`, distância) fica no chamador.
Por isso a resposta é a MESMA da varredura inteira.

`pad_cols` (1 célula) é a folga: o índice nasce no começo do quadro e as tropas
andam DEPOIS. Tropa anda no máximo `troop_speed` (1,0) × 3 (velocidade 3x) ×
delta, então 1 célula cobre com sobra — e como o chamador ainda mede a
distância de verdade, a folga só custa um ou dois candidatos a mais, nunca uma
resposta diferente.

<a id="quem-le"></a>
## Quem lê daqui

- `TroopSeparation._scan` — **o maior ganho.** O filtro dela é
  `|dx| >= diameter`: meia célula. Varria 80 pra empurrar 2.
  132 µs → 45 µs por chamada; o bloco `move:drift` caiu de 11,2 → 4,5 ms.
  Também matou uma varredura O(n) que existia só pra achar o próprio índice.
- `TroopReach._is_engaged`, `_is_engaged_raw`, `_troop_is_blocked`,
  `_is_blocked_by_ranged_enemy`, `_is_in_combat_zone` e
  `TroopPathing._has_open_combat_slot` — laços puros de "inimigo no alcance".
  Ganho pequeno: o custo delas é a `_slot_taken` que chamam dentro, não o laço.
- `TroopBandDodge._enemy_ahead` — 34 → 17 µs.
- `index_of` — o desempate do `_slot_taken` varria a lista só pra descobrir a
  própria posição. Agora lê o carimbo do quadro.

<a id="vaga"></a>
## Por que `_slot_taken` NÃO é janelada

Tentado e **revertido**: os ramos de TRAVA (`combat_target_lock`,
`attack_locked_enemy` com golpe pendente, vaga de costas) contam `taken += 1`
**antes** da peneira de x. Um aliado travado neste inimigo ocupa a vaga mesmo
de longe. Cortar ele da janela virava **2x1**, não 1x1 — bug de regra, não de
velocidade. Fica o laço inteiro.

Tentada também uma **memória da vaga por quadro** (a mesma pergunta memoizada
pros vários chamadores): **acertava 7%** e o quadro não mudou (44,9 vs 45,2 ms,
ruído). Removida. A lição: os chamadores perguntam por inimigos DIFERENTES, e
os caches por tropa (`_engaged_cache`, `_movement_blocked_*`) já cortam a
repetição. Não refazer.

<a id="numeros"></a>
## Números (MicroBench, n=80, espalhamento 11 colunas, M4)

| | desligado | ligado |
|---|---|---|
| `_apply_wide_separation` | 135,7 µs | **45,3 µs** |
| `_enemy_ahead` | 30,5 µs | **16,9 µs** |
| `_move_troops` caches vencidos | 55,3 ms | **48,1 ms** |
| `_move_troops` caches válidos | 4,33 ms | 4,31 ms |
| `_build` (1x por quadro) | — | 0,20 ms |

**Isto é -15% no quadro PIOR. Não é 60 FPS.** O que sobrou do quadro caro:
`fight:targeting` 18,7 ms e ~13 ms espalhados no corpo da marcha (nenhum
ajudante dela passa de 3 µs medido um a um — está diluído).

E o quadro TÍPICO (caches válidos) já era 4,3 ms no M4. Ou seja: **a conta do
celular não fecha só com CPU de tropa.** O próximo suspeito é o RENDER —
~4.300 draws no retrato do celular contra os ~3.300 que a auditoria de 16/09
deixou. Ver a régua de leitura em HANDOFF_2026-09-16_FPS.md §1.

─── COMPARAR / REVERTER ───
`tuning/troop_neighbors_tuning.tres` → `enabled = false`: todo chamador volta a
varrer `game.troops`. Conferido: com ela desligada a bancada reproduz o
baseline (135,7 vs 137,6 µs; 55,3 vs 56,3 ms).

<a id="bancada"></a>
## Duas armadilhas de BANCADA consertadas no caminho

1. **`tools/SmokeRun.gd` congelava pra sempre.** A faixa de virada fica em
   `PHASE_ANNOUNCE` reafirmando `Engine.time_scale = 0` TODO quadro até alguém
   confirmar o modal. A bancada só escondia o modal → `delta = 0`, `t=0s`
   eterno, nenhuma linha PERF. Parecia "travou depois de semear as torres".
   Agora ela chama `on_intro_confirmed()`/`_finish_reveal()`. **Toda medição de
   FieldStress/PerfProbe a partir da virada ~22 estava impossível.**
2. **`tools/MicroBench.gd` nascia com as 80 tropas em x 3..8** — 5 das 11
   colunas. Nessa densidade uma janela de vizinhos não filtra NADA e a bancada
   mede um caso que a partida não tem. Agora aceita a largura:
   `res://tools/MicroBench.tscn -- 80 11`. Medir sempre com 11.

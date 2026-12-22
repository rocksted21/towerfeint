# Notas de `scripts/ui/touch_place_aim.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
touch_place_aim.gd — A MIRA DE DUAS ETAPAS DO CELULAR (2026-09-08, relato do
usuário: "ao clicar pra criar torre, caso eu erre a mira eu perco o slot,
gold, turno... tentei arrastar o dedo pra simular o hover do mouse, mas não
tem isso").

─── O QUE ESTAVA QUEBRADO ────────────────────────────────────────────────
No toque o dedo ENCOSTANDO já é o clique: o Godot emula
InputEventMouseButton(pressed) no finger-DOWN, e order_planning._plan_at sela
a ordem na hora (ver o carimbo "DECIDIU, ACABOU" lá no fim dela +
TurnPhase.commit_now). Ou seja: no celular a etapa de MIRAR nunca existiu.
O fantasma preso ao mouse (tower_ghost.gd) e o realce de footprint
(match_renderer._draw_tower_footprint_preview) são os dois construídos em
cima do HOVER, que é justamente o que um dedo não tem. Arrastar não ajudava
porque quando o arraste começa a ordem já foi.

─── O QUE ELE FAZ ────────────────────────────────────────────────────────
  dedo encosta  → o fantasma PARA na célula (deslocada pra cima do dedo, ver
                  TouchAimTuning.finger_offset) — nada é selado
  arrasta       → o fantasma acompanha, com o footprint em ciano (cabe) ou
                  vermelho (não cabe)
  solta         → o fantasma FICA parado ali; nascem ✓ e ✗ ao lado dele
  toca no ✓     → AGORA sim sela (o mesmo caminho de sempre:
                  order_planning.place_pending_tower_at)

Um toque errado vira só uma mira errada — custo zero, dá pra arrastar de novo
ou desistir no ✗.

─── POR QUE ISSO NÃO BRIGA COM "DECIDIU, ACABOU" ─────────────────────────
Porque o que a regra diz é "quando você DECIDIR, o turno passa" — ela nunca
disse que encostar o dedo é decidir. No mouse, decidir é o clique (que vem
depois do hover); no dedo, decidir é o ✓ (que vem depois do arraste). O ✓ cai
em place_pending_tower_at → _plan_at → commit_now igualzinho, e a virada passa
na mesma hora. O que mudou de lugar foi só ONDE fica o instante da decisão,
não o que ele faz. [[feedback_clique_extra_e_bug]] continua valendo: quando
não há mais nada a decidir (célula + arquétipo escolhidos), o ✓ é o clique que
sela — não um passo a mais.

─── ONDE ELE SE ENCAIXA ──────────────────────────────────────────────────
Nasce em MatchBootstrap (game.touch_place_aim), constrói os botões em
MatchUI._make_ui e é atualizado uma vez por quadro em MatchUI._update_ui —
mesmo trio do ScheduledOrderCancel, e os botões moram na mesma CanvasLayer
ancorados em pixel de tela.

Quem PERGUNTA a mira pra desenhar (fantasma, realce de grade, prévia de
footprint) não fala com este arquivo: chama game._pointer_cell(), que devolve
a célula do dedo quando a mira está no ar e a do mouse no resto do tempo.

Números no Inspector: tuning/touch_aim_tuning.tres.
```

<a id="on-board-press"></a>
## `on_board_press`

```
O DEDO ENCOSTOU NO TABULEIRO. Devolve true quando o toque foi consumido como
MIRA (quem chamou tem que sair sem selar nada) e false quando ele é a
confirmação — aí o fluxo normal segue, mas mirando `aim_cell`, não a célula
crua onde o dedo caiu.
```

<a id="anchor-for"></a>
## `_anchor_for`

```
Sem _update_ui() aqui de propósito: um arraste rápido cruza várias células
no MESMO quadro, e MatchLoop já reescreve a HUD inteira uma vez por quadro
(ver o _update_ui no fim de match_loop._process) — chamar por célula
cruzada era refazer o dock dezenas de vezes por segundo no celular, que é
exatamente a máquina que não tem esse fôlego.
```

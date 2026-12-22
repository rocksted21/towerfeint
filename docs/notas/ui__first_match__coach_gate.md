# ui/first_match/coach_gate.gd

## cabecalho

A **trava dos botões** da guia (2026-09-09). Mesma técnica do
`TutorialSystem.apply_gate`: roda em `match_ui_hud._update_ui` **depois** dos
laços que reescrevem `.disabled/.modulate` de todo botão a cada quadro — antes
deles a trava sumiria no mesmo frame.

Quem decide o que está liberado é o coach (`gate_active` / `allowed_slots` /
`allowed_actions`); aqui só se apaga o resto (alfa 0.28, o mesmo do tutorial
antigo).

**O que cada momento libera:**

| momento | torres | dock |
|---|---|---|
| preparação (turno zero) | só `melee_base` + `melee_especial` | nada |
| etapa `evolve` | nada | nada (a jogada é tocar na torre) |
| etapa `interrupt` | nada | só INTERROMPER |
| etapa `feint` | as duas baratas (o blefe finge uma construção) | só MENTIR |

**Preparação com só duas torres** (pedido do usuário): com DISTÂNCIA (40) ou
ESPECIAL (50) a conta do ouro não fecha e a lição da AÇÃO AGENDADA — que
depende de mandar evoluir sem ter os 25 — nunca acontece.

**A PORTA DOS FUNDOS (2026-09-09):** travar só os botões do dock não bastava —
o menu de contexto da célula vazia oferece os QUATRO arquétipos, e o usuário
ergueu a DISTÂNCIA por ali na preparação. `TowerBuildIconRow._row` agora
pergunta `game.coach_slot_locked(slot)` (repasse pra `FirstMatchCoach.
slot_locked`, a MESMA lista do dock) e apaga o botão com "não é pra agora".

**O MENTIR escondido continua escondido:** a HUD zera o alfa dele
(`feint_suppressed`) e travar aqui o traria de volta a 28% — por isso o gate
pula esse botão enquanto ele está suprimido.

## a trava vale na 1a janela de decisao tambem (2026-09-13)

`_prep_gate()` olhava só a fase "prep" do Turno Zero. Quem chegava na FASE DE
CONSTRUÇÃO sem ter erguido nada via as QUATRO torres acesas — relato do
usuário: "é pra deixar apenas a torre porrada pro ele erguer no começo, as
outras deixa apagada". Hoje `_prep_gate()` devolve `build_call_active()`: é a
própria placa "ERGA SUA TORRE" que define a trava, e ela morre sozinha no
quadro em que a torre sobe (`_built`). Junto com os arquétipos, CAPTURAR,
SABOTAR e o ULTIMATE também ficam apagados enquanto a placa pede a 1ª torre.

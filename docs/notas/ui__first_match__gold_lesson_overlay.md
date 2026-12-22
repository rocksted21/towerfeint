# Notas de `scripts/ui/first_match/gold_lesson_overlay.gd`

<a id="cabecalho"></a>
## `cabecalho`

```
gold_lesson_overlay.gd — a AULA DO OURO da guia da primeira partida (2026-09-09).

Dispara UMA vez, quando o ouro do jogador CAI pela 1ª compra de torre
(FirstMatchCoach._update_gold_lesson: `_built` + queda de `_gold_seen`). O
coach chama `game.cue_gold_reel(team)` (o tilintar) e marca a hora.

─── CARTÃO CENTRADO (2026-09-09, 3ª passada) ───
Era um RECORTE em volta da plaquinha do herói. Duas vezes o usuário reclamou
("fora o foco", "o herói tá torto, na posição antiga"): a plaquinha SEGUE o
herói, e no instante em que a aula dispara o herói está saindo pra canalizar a
torre — o recorte caía em cima do sprite e do nome.

Agora: escurece a tela TODA (uniforme, `lesson_dim_alpha`) e desenha um CARTÃO
no centro (`CoachChrome` — halo + moldura + Ls, cor ouro) com "SEU OURO" + a
moeda (`ui/icones/moeda.png`) + o NÚMERO grande girando `gold_lesson_from() ->
gold_lesson_to()` (cofre um quadro antes da queda -> depois; cubic-out em
~0.9s, casa com GoldReel.SPIN_SECONDS). Não depende da posição de ninguém. O
herói congelado atrás some no preto.

`lesson_plate_offset_y` / `lesson_hole_w` / `lesson_hole_h` do .tres ficaram
sem uso (o cartão se mede sozinho).

Envelope sin(ratio*PI): entra, segura, sai. Relógio de parede
(coach.lesson_ratio).

─── TILINTAR ENQUANTO CAI (2026-09-09) ───
`_tick_coin_sfx()` re-toca `gold_sfx_event` (MoedaPerda, o rolo de perda de
sempre) a cada `gold_sfx_interval` (~0.4s) ENQUANTO `_roll() < 1.0` — o número
ainda descendo. O evento já dura ~1s, então as chamadas se sobrepõem e viram
um tilintar contínuo pela ~0.9s do rolo, não um "clink" solto. Relógio de
parede (mundo congelado). O `cue_gold_reel` do coach continua (gira o número
na plaquinha do herói lá atrás), mas o som garantido é este.

─── CONGELA O MUNDO (2026-09-09, 2ª passada) ───
O usuário testou e reclamou: "não to conseguindo ver que gastou o gold —
parece que quando dá o foco ali, o gold já foi gasto". Duas mudanças:
  1. AGORA PARA O MUNDO — mas pelo caminho SEGURO: FirstMatchCoach.holding_
     time() passa a devolver true enquanto lesson_active(), e o match_loop
     segura a simulação igual ao turno zero (sem Engine.time_scale cru, que
     na 1ª versão fazia o herói recém-saído com a ordem andar pro canto
     errado). Ver o checklist do ONLINE no CLAUDE.md — a partida guiada é
     solo, mas a branch já chama host_stream por garantia.
  2. NÚMERO GRANDE girando `gold_lesson_from() -> gold_lesson_to()` (o cofre
     um quadro ANTES da queda -> depois), com a moeda dourada antes, ACIMA do
     recorte. O recorte embaixo ainda mostra a plaquinha de verdade girando o
     MESMO valor (gold_reel.gd, relógio de parede) — é o que liga os dois.
Rolo em ~0.9s (casa com GoldReel.SPIN_SECONDS) e segura o resto da aula.

Enquanto a aula está no ar, build_call_active() e combat_call_active() do
coach devolvem false — a tela é só dela, nada de placa por cima.

Tudo em first_match_coach_tuning.tres, grupo "Aula do ouro".
```

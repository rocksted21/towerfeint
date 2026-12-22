# ARRANCADA — quem sai vivo do 1x1 dispara (2026-10-01)

<a id="cabecalho"></a>

─── DE ONDE VEIO ───
As partidas acabavam na virada 20 por pontos, sem K.O. (ex.: 19/30 x 15/30).
Leitura dele: "o jogo mistura TD com TFT — as tropas param pra brigar, e no TD
normal elas só andam". Ele propôs: quem vence a briga ganha escudo OU corre.
Ficou CORRER: escudo é vida a mais (o mesmo que subir a vida); correr corta o
tempo embaixo das torres, que é o que estava matando quem passava. A briga é o
momento TFT; quem vence volta a ser TD.

─── A REGRA ───
Quando uma tropa MORRE (qualquer matador: golpe, torre, queimadura) e tinha par
vivo e mútuo no pareamento, o par dispara:
- anda `speed_mult` (1,5x) por `seconds` (4 s ≈ cruzar as torres correndo);
- enquanto corre (`no_new_fights`), não entra em par novo, toda vaga de briga é
  "de outro" (passa ao lado, igual quem desvia — e o desvio ainda soma 1,2x) e
  não mira ninguém;
- acabou o prazo, volta a brigar normal. Por isso a COROA do Herói de Guerra
  (2 vitórias) continua possível — a pergunta dele foi exatamente essa.

Fora da regra: o herói do ULT (segura 1 por vez de propósito) e o atirador
(escolta o melee, não tem 1x1 de verdade).

─── ONDE MORA ───
- `scripts/troops/troop_win_rush.gd` (preload, sem class_name) e
  `tuning/troop_win_rush_tuning.tres` (tudo no Inspector; `enabled` desliga).
- Ganchos de 1-3 linhas: `TroopSpawn._queue_troop_death` (dá a corrida, ANTES
  de o par ser desfeito), `TroopMovement` (velocidade, ao lado do TAMBOR),
  `TroopPairing._eligible`, `TroopBandDodge._slot_taken`,
  `TroopTargeting._attack_target_index`.
- Online: `win_rush` (bool) viaja no retrato pro rastro do cliente;
  `win_rush_until` (relógio do host) fica fora (`net_match._SKIP_KEYS`). O prazo
  vencido vira `false` dentro de `rushing()`, chamado pela marcha a cada quadro.

<a id="rastro"></a>

─── O RASTRO ───
`scripts/rendering/win_rush_trail_layer.gd` (z 1, debaixo dos corpos, igual à
linha de duelo): 3 risquinhos brancos atrás de quem corre, cada um esticando no
próprio compasso, e um anel que abre no instante do disparo. Relê quem corre a
10 Hz; por quadro só anda posição/brilho, e só com alguém correndo. Grupo
"Rastro" no mesmo .tres.

─── LIGA/DESLIGA DO GM ───
Opções → GM → ARRANCADA (só a conta GM, qualquer build): desligada, `on_death`
não dá a corrida. Ver ui__debug__match_debug.md#regras-do-gm.

─── ESTADO ───
Ele testou e venceu na virada 11 (10-01). Junto no mesmo dia: `dodge_speed_mult` 0,8 → 1,2 e
`target_marching_first` desligado (ver troops__troop_band_dodge.md).

─── DADA DE FORA (2026-10-04) ───
`grant(game, troop, seconds)`: a mesma marca, com prazo próprio, dada pelo BERRO do Gorlas na
entrada do ULT (ver docs/notas/heroes__hero_ult_entry.md#berro). Não passa pelo
`MatchDebug.rush_off` (aquilo desliga a regra do 1x1, não o golpe do herói).

# Notas de `scripts/match/match_speed_clock.gd`

<a id="cabecalho"></a>
## `cabecalho`

**Revertido em 2026-09-18.** O usuário pediu de volta: "o tempo sempre conta
normal", mesmo com Speed 2x/3x ligado. `bonus_ms()` agora é sempre 0 — a
classe ficou só de fachada pra não quebrar `game.speed_clock` e os
chamadores (`match_loop.gd`, `match_bootstrap.gd`, `turn_zero_system.gd`,
`net_match.gd`).

**Histórico (2026-09-13 a 2026-09-18): o que ele consertava.** O botão 1x/3x
da HUD acelerava o MUNDO (Engine.time_scale) e não o CRONÔMETRO. Duas
consequências:

* testar a faixa de virada custava 4 minutos de relógio de pulso, mesmo no 3x;
* no 3x a partida cabia ~3x mais viradas dentro do teto de 7 minutos, então o
  "fim por tempo" chegava num ponto de jogo completamente diferente.

Isso deixou de importar por causa da mudança de 2026-09-16
([[project_fluxo_da_virada_2026_09_16]]): a partida não termina mais por
relógio, e sim por vida do núcleo na virada 20 ([[project_turno_sem_tempo]]).
Sem "fim por tempo" pra proteger, o extra de velocidade só ficava atrapalhando
quem queria ler o relógio da HUD como tempo real de partida.

Pausa de menu continua descontada pelo [[MatchPauseClock]]; pausa dramática
(interromper, revelação, ultimate, leilão) continua CONTANDO, que é o
comportamento de sempre.

**Cliente online.** O relógio é do host: ele viaja no retrato (`match_elapsed`)
e `NetMatch._apply_match_elapsed` reancora `match_started_ms` a partir dele.
Por isso o cliente zera pause_clock e speed_clock nesse mesmo ponto — senão
somaria os descontos/extras dele POR CIMA do número que já veio pronto.

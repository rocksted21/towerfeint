# Notas de `scripts/match/match_time_limit.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
match_time_limit.gd — TETO DE TEMPO da partida (2026-09-01, pedido do
usuário depois de testar a faixa de virada: "só vamos colocar uma trava no
turno do minuto 15:00 — quem tiver mais pontos vence, ou dá empate se
estiver com o mesmo número de vida no núcleo").

É a segunda metade do remédio pro "jogo sem fim". A primeira é a FAIXA DE
VIRADA (ver comeback_lane_system.gd), que aos 8min abre uma via nova de
pressão pra DESTRAVAR o empate; esta aqui é a garantia de que a partida
termina mesmo quando aquilo não basta. Por isso os dois números moram na
MESMA Resource (res://tuning/comeback_lane_tuning.tres) — ajustar um sem
olhar o outro é como se erra a dose.

CRITÉRIO: vence quem tem MAIS vida de núcleo (game.blue_core/red_core), que
é o placar de verdade do jogo — cada corpo que cruza a linha do inimigo tira
vida dele (ver troop_movement._score_goal_x). Vidas iguais = EMPATE, que até
hoje não existia como resultado: a partida só acabava com um núcleo zerado
(ver troop_movement._move_troops).

Relógio de PAREDE (game._match_elapsed_seconds), o mesmo da faixa de virada
— não conta viradas: pausa dramática, revelação e leilão fazem uma virada
durar bem mais que BEAT_LENGTH, e o que o jogador sente como "esta partida
está longa demais" é o relógio, não o número do turno.
```

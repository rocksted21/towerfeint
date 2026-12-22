# net_turn_gate.gd

## cabecalho

TRAVA DA VIRADA (2026-09-24, pedido depois de playtest iPhone-navegador × A7).

Sintoma: no fim do combate o aparelho rápido já abria a fase de decisão e o
lento (iPhone no navegador, ou qualquer linha ruim) ainda via tropa andando,
"esperando alguma informação".

Como funciona: o cliente já manda ACK de cada retrato (NetStreamPacer). Quando
o combate fecha (`beat_left <= 0` no MatchLoop), o host marca o seq do
PRÓXIMO retrato (que leva o fim do combate) e não chama `start_beat()` até o
ACK dele voltar. Enquanto segura, `beat_left` fica em 0 — a virada nova não
perde tempo.

Teto: `NetMatchTuning.turn_gate_max_seconds` (3s). Passou disso, solta mesmo
sem ACK — linha morta não trava a partida. 0 desliga a trava.

Vale pra toda partida online (APK, EXE e web), não só o navegador.
Contadores `holds`/`timeouts` em `stats()` pra depuração.

Não testado ao vivo.

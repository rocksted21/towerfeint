# Notas de `scripts/match/match_pause_clock.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
match_pause_clock.gd — desconta do relógio de PAREDE da partida o tempo que
ela passou PARADA num menu (2026-09-05, bug do usuário: "pauso, volto uns
7min depois e a partida acabou — o teto de tempo estourou e a faixa de
virada abriu sozinha no primeiro frame de volta").

O relógio da partida (game._match_elapsed_seconds) é tempo REAL puro
(Time.get_ticks_msec - match_started_ms), de propósito: o 3x e o
congelamento dramático têm que contar igual (ver o comentário em
game.match_started_ms). Só que o menu de opções (options_screen.gd) também
é tempo real correndo — e ESSE não pode contar: enquanto ele está aberto o
jogo inteiro está congelado (get_tree().paused no solo/cliente,
online_local_menu_open no host, online_paused_by_peer no outro lado), e
somar esses minutos ao relógio da partida faz o teto de tempo
(match_time_limit.gd) e o gatilho da faixa de virada (comeback_lane_system.
_should_trigger) dispararem no instante em que o jogador fecha o menu.

Como funciona: game._process reafirma set_paused() todo frame com o mesmo
gate de menu que já existe lá (_online_menu_gate), e o options_screen faz o
PARÊNTESE explícito (_ready/_exit_tree) pro caso do solo/cliente, onde
get_tree().paused mata o _process e ele não teria como amostrar a borda de
subida. As duas fontes são idempotentes (set_paused ignora chamada com o
mesmo estado), então podem se sobrepor sem contar em dobro.

total_paused_ms() já INCLUI a pausa em curso — assim o relógio na tela
(match_clock_dock.gd) congela junto enquanto o menu está aberto, em vez de
dar um salto na volta.
```

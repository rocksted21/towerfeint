extends RefCounted
class_name MatchPauseClock
## match_pause_clock.gd — desconta do relógio de PAREDE da partida o tempo que
## ela passou PARADA num menu (2026-09-05, bug do usuário: "pauso, volto uns
## 7min depois e a partida acabou — o teto de tempo estourou e a faixa de
## virada abriu sozinha no primeiro frame de volta").
## ver docs/notas/match__match_pause_clock.md#cabecalho

## Soma de todas as pausas JÁ FECHADAS, em ms de parede.
var _accum_ms := 0
## Está pausado agora? (borda detectada em set_paused)
var _paused := false
## Time.get_ticks_msec() do começo da pausa em curso — só vale com _paused.
var _since_ms := 0


## Liga/desliga a pausa. Idempotente: chamar com o estado atual não faz nada,
## então game._process pode reafirmar todo frame e o options_screen pode
## bracketear por cima sem risco de contar duas vezes.
func set_paused(active: bool) -> void:
	if active == _paused:
		return
	_paused = active
	if active:
		_since_ms = Time.get_ticks_msec()
	else:
		_accum_ms += Time.get_ticks_msec() - _since_ms


## Tempo total parado em menu, incluindo a pausa em curso. É isto que
## game._match_elapsed_seconds subtrai do tempo de parede.
func total_paused_ms() -> int:
	if _paused:
		return _accum_ms + (Time.get_ticks_msec() - _since_ms)
	return _accum_ms


## Zera tudo — chamado junto de cada `match_started_ms = ...` (game._ready,
## TurnZeroSystem, atalho de debug), pra uma pausa aberta ANTES do relógio da
## partida começar não entrar na conta da partida.
func reset() -> void:
	_accum_ms = 0
	_paused = false
	_since_ms = 0

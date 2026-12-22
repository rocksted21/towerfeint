extends RefCounted
class_name MatchSpeedClock
## match_speed_clock.gd — o relógio da partida é de PAREDE puro e IGNORA o
## botão de velocidade (revertido em 2026-09-18: o usuário pediu que o tempo
## sempre conte normal, mesmo em Speed 2x/3x). Mantido como classe pra não
## quebrar `game.speed_clock` e os chamadores existentes; `bonus_ms()` sempre
## devolve 0.
## Histórico do extra que existiu entre 2026-09-13 e 2026-09-18:
## ver docs/notas/match__match_speed_clock.md#cabecalho

var _bonus_ms := 0.0
## Time.get_ticks_msec() do último tick. 0 = ainda não houve nenhum.
var _last_ms := 0


## Uma chamada por quadro, do topo do laço da partida. `counts` false = mede o
## tempo de parede mas NÃO acumula (cliente online, que recebe o relógio pronto
## do host; e partida já encerrada).
func tick(counts: bool) -> void:
	var now: int = Time.get_ticks_msec()
	if _last_ms == 0:
		_last_ms = now
		return
	_last_ms = now
	# Sem extra: o relógio da partida sempre conta tempo de parede normal,
	# independente de Engine.time_scale (Speed 2x/3x/congelamento).


## Quanto tempo de partida a velocidade rendeu além do relógio de parede.
func bonus_ms() -> int:
	return int(_bonus_ms)


## Zera — chamado junto de cada `match_started_ms = ...`, pelo mesmo motivo do
## MatchPauseClock.reset(), e a cada retrato no cliente online.
func reset() -> void:
	_bonus_ms = 0.0
	_last_ms = 0

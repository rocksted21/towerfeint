extends RefCounted
class_name UiRefresh
## ui_refresh.gd — PORTÃO DE CADÊNCIA do HUD (2026-09-17). Cada camada que
## redesenhava todo quadro (placa do herói, placa da aula, dock) pergunta
## `due()` e só redesenha `hz` vezes por segundo; a lógica dela continua
## por quadro. Relógio de PAREDE, porque com time_scale 0 o delta é zero.
## ver docs/notas/ui__ui_refresh.md#cabecalho

const TUNING: UiRefreshTuning = preload("res://tuning/ui_refresh_tuning.tres")

var _next_ms: int = 0


## true = está na hora de redesenhar (a primeira chamada sempre é).
func due() -> bool:
	if TUNING.hz <= 0.0:
		return true
	var now: int = Time.get_ticks_msec()
	if now < _next_ms:
		return false
	_next_ms = now + int(1000.0 / TUNING.hz)
	return true

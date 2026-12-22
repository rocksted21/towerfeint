extends RefCounted
class_name RelightWave
## relight_wave.gd — o RELÓGIO ÚNICO do religamento em cascata (2026-09-06).
## ver docs/notas/fx__relight_wave.md#cabecalho

const TUNING: RelightTuning = preload("res://tuning/relight_tuning.tres")

## Instante em que a onda atual começou. -1 = nunca começou.
var _start_ms := -1
## A FRENTE: a linha que desce a tela acendendo o que encontra.
## ver docs/notas/fx__relight_wave.md#front-top
var _front_top := 0.0
var _front_bottom := 1.0
var _front_span := 0.8
## Estado do quadro anterior, só pra achar a borda.
var _was_open := false
## O modo padrão é COMBATE CONTÍNUO e não abre planning/reveal. A virada do beat
## também dispara a onda no host e no cliente (via retrato).
var _last_beat := -1
var _started_beat := -1
## Guarda de reentrância: as duas camadas chamam tick() no mesmo quadro (e a ordem…
## ver docs/notas/fx__relight_wave.md#last-frame
var _last_frame := -1


## UMA vez por quadro, de qualquer uma das camadas. Idempotente de propósito
## (ver _last_frame).
func tick(game: Node2D) -> void:
	var frame := int(Engine.get_process_frames())
	if frame == _last_frame:
		return
	_last_frame = frame
	var beat: int = int(game.beat)
	if _last_beat < 0:
		_last_beat = beat
	elif beat != _last_beat:
		start()
		_last_beat = beat
		_started_beat = beat
	var open: bool = game.turn_phase != null and game.turn_phase.planning_open()
	# Mantém o fluxo configurável com janela; não repete se o beat já disparou.
	if open and not _was_open and _started_beat != beat:
		start()
		_started_beat = beat
	_was_open = open


func start() -> void:
	_start_ms = Time.get_ticks_msec()


## Chamada pela camada da dock quando ela (re)mede os degraus.
func set_front(top_y: float, bottom_y: float, span: float) -> void:
	_front_top = top_y
	_front_bottom = maxf(bottom_y, top_y + 1.0)
	_front_span = maxf(span, 0.0)


## Quando a frente chega numa altura de tela. Fora das pontas ela não
## extrapola: o que está acima do primeiro degrau acende com ele, o que está
## abaixo do último acende com o último.
func delay_for_y(screen_y: float) -> float:
	var t: float = (screen_y - _front_top) / (_front_bottom - _front_top)
	return clampf(t, 0.0, 1.0) * _front_span


## Quanto tempo a frente leva do primeiro ao último degrau. O chão usa pra
## saber quando a onda dele acabou.
func front_span() -> float:
	return _front_span


## Segundos desde o começo da onda, ou -1 se nunca houve uma.
func elapsed() -> float:
	if _start_ms < 0:
		return -1.0
	return float(Time.get_ticks_msec() - _start_ms) / 1000.0


## Ainda há alguma coisa se mexendo?
## ver docs/notas/fx__relight_wave.md#active
func active(longest_delay: float, span: float) -> bool:
	var t := elapsed()
	return t >= 0.0 and t <= longest_delay + span


## Quanto o elemento de atraso `delay` já ACENDEU: 0 antes da onda chegar
## nele, subindo até 1 e FICANDO em 1 (é o "religado", não pisca de volta).
## Curva ease-out — o religamento salta e assenta, não sobe linear.
func lit(delay: float) -> float:
	var t := elapsed() - delay
	if t <= 0.0:
		return 0.0
	if TUNING.rise_seconds <= 0.0:
		return 1.0
	var raw: float = clampf(t / TUNING.rise_seconds, 0.0, 1.0)
	return 1.0 - pow(1.0 - raw, 3.0)


## O ESTOURO do elemento: 0 -> 1 -> 0 dentro de `span` segundos a partir do
## atraso dele. É o que move escala, anéis e clarão.
func burst(delay: float, span: float) -> float:
	if span <= 0.0:
		return 0.0
	var t := elapsed() - delay
	if t <= 0.0 or t >= span:
		return 0.0
	# sin(pi*x) sobe e desce simétrico; a potência < 1 alarga o topo, pra o
	# auge durar um instante em vez de ser um pico agulha.
	return pow(sin(PI * (t / span)), 0.7)

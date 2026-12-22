extends RefCounted
class_name NetFreezePulse
## net_freeze_pulse.gd — O PULSO QUE MANTÉM A FUSION VIVA DENTRO DA JANELA
## PARADA (2026-09-06, playtest: "no segundo turno tudo fica muito travado...
## esperei uns 10 segundos, o host destravou e andou, mas o cliente ficou
## travado").
## ver docs/notas/net__net_freeze_pulse.md#cabecalho

const TUNING: NetMatchTuning = preload("res://tuning/net_match_tuning.tres")

var game: Node2D

## Quadros de tempo normal ainda a entregar neste pulso.
var _frames_left := 0
## Quando o último pulso começou (relógio de PAREDE — com o tempo em 0 não
## existe delta pra acumular, ver [[feedback_frozen_block_wall_clock]]).
var _last_pulse_ms := -1
## Relógio de parede do quadro anterior. É dele que sai quanto tempo REAL este
## quadro durou — a conta que transforma "um quadro de pulso" em "tanto de
## tempo entregue" (ver _pulse_scale).
var _last_frame_ms := -1
## Este quadro é de pulso? Lido por MatchLoop pra manter o MUNDO parado mesmo
## com o time_scale destravado.
var _pulsing := false


func _init(match_node: Node2D) -> void:
	game = match_node


## Quanto vale o Engine.time_scale AGORA, no fundo do congelamento. Chamada no
## lugar do `Engine.time_scale = 0.0` de ritual_system._update_freeze.
func frozen_time_scale() -> float:
	_pulsing = false
	if not _should_pulse():
		_last_frame_ms = -1
		return 0.0
	var now := Time.get_ticks_msec()
	var frame_ms := 16 if _last_frame_ms < 0 else maxi(1, now - _last_frame_ms)
	_last_frame_ms = now
	if _frames_left > 0:
		_frames_left -= 1
		_pulsing = true
		return _live_scale()
	var gap_ms := int(TUNING.freeze_pulse_seconds * 1000.0)
	if _last_pulse_ms >= 0 and now - _last_pulse_ms < gap_ms:
		return 0.0
	var since_pulse := gap_ms if _last_pulse_ms < 0 else now - _last_pulse_ms
	_last_pulse_ms = now
	_frames_left = maxi(0, TUNING.freeze_pulse_frames - 1)
	_pulsing = true
	return _pulse_scale(frame_ms, since_pulse)


## Quanto de tempo o quadro de pulso ENTREGA — e por que isso não é 1.0.
## ver docs/notas/net__net_freeze_pulse.md#pulse-scale
func _pulse_scale(frame_ms: int, since_pulse_ms: int) -> float:
	var fraction := clampf(TUNING.freeze_pulse_time_fraction, 0.0, 1.0)
	if fraction <= 0.0:
		return _live_scale()
	# Pulso a CADA QUADRO (freeze_pulse_seconds = 0, o padrão desde a 5ª rodada de…
	# ver docs/notas/net__net_freeze_pulse.md#bloco-3
	if since_pulse_ms <= 0:
		return maxf(0.05, fraction * _live_scale())
	var wanted_ms := float(since_pulse_ms) * fraction
	# Teto pra um quadro engasgado (aba trocada, disco) não entregar meio
	# segundo de uma vez.
	return clampf(wanted_ms / float(frame_ms), 0.1, 40.0)


## O mundo continua PARADO neste quadro? true durante um pulso — o tempo
## destravou só pra rede respirar.
func pulsing() -> bool:
	return _pulsing and game.freeze_until_ms > 0


## Chamada por ritual_system._thaw: cada janela começa com o pulso limpo, e
## nenhum `_pulsing` velho sobrevive pro quadro em que o mundo volta a andar.
func reset() -> void:
	_frames_left = 0
	_last_pulse_ms = -1
	_last_frame_ms = -1
	_pulsing = false


## Só no ONLINE, e só na JANELA DE DECISÃO.
## ver docs/notas/net__net_freeze_pulse.md#should-pulse
func _should_pulse() -> bool:
	if not TUNING.freeze_pulse_enabled:
		return false
	if game.net_match == null or not game.net_match.active():
		return false
	return game.freeze_kind == "reveal"


func _live_scale() -> float:
	return maxf(0.1, float(game.speed_multiplier))


## O host está numa janela em que a rede só respira por PULSO?
## ver docs/notas/net__net_freeze_pulse.md#window-active
func window_active() -> bool:
	return game.freeze_until_ms > 0 and _should_pulse()

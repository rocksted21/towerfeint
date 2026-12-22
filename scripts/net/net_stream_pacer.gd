extends RefCounted
## (sem class_name de propósito, mesma regra de net_pause_guard.gd: quem usa
## faz preload. class_name depende do cache de classes globais do editor ter
## varrido o arquivo, e um arquivo NOVO só entra nesse cache depois de uma
## varredura — até lá o parser acusa "Could not find type" em quem o usa como
## anotação de tipo, e uma EXPORTAÇÃO feita antes dessa varredura sai quebrada.)
## ver docs/notas/net__net_stream_pacer.md#cabecalho

## Piso de quantos retratos podem estar no ar sem confirmação (o teto vem de
## _window_max — ver effective_window).
var _window: int
var _window_max: int
## Sem NENHUM ACK por esse tempo, destrava na marra e recomeça por um keyframe.
## ver docs/notas/net__net_stream_pacer.md#ack-timeout-ms
var _ack_timeout_ms: int

var _history: Dictionary = {}   # seq -> {"seq": int, "full": Dictionary, "troops": Dictionary}
var _next_seq: int = 1
var _last_sent_seq: int = 0
var _acked_seq: int = 0
var _last_ack_ms: int = -1
var _last_send_ms: int = -1

## ─── só diagnóstico (HUD/log) ───
var skipped: int = 0        ## envios pulados por janela cheia
var recoveries: int = 0     ## sondas soltas por timeout (linha ruim / cliente mudo)
var hard_resets: int = 0    ## recomeços de verdade (mandam keyframe) — ver may_send
var acks: int = 0
var last_rtt_ms: int = 0    ## ida-e-volta MEDIDA aqui: envio -> ACK daquele seq


func _init(window: int = 3, ack_timeout_ms: int = 1200, window_max: int = 8) -> void:
	_window = maxi(1, window)
	_window_max = maxi(_window, window_max)
	_ack_timeout_ms = maxi(100, ack_timeout_ms)


## Janela DE VERDADE deste instante, medida pela linha em vez de fixa.
## ver docs/notas/net__net_stream_pacer.md#effective-window
func effective_window(interval_ms: int) -> int:
	if last_rtt_ms <= 0 or interval_ms <= 0:
		return _window
	var needed := int(ceil(float(last_rtt_ms) / float(interval_ms))) + 1
	return clampi(needed, _window, _window_max)


## Quantos retratos estão no ar (mandados e ainda não confirmados).
func in_flight() -> int:
	return maxi(0, _last_sent_seq - _acked_seq)


## Pode mandar um retrato agora? Chamada por net_match.host_stream DEPOIS do
## teto de ritmo (snapshots_per_second) e ANTES de montar o retrato — montar
## custa ~1,2ms e não faz sentido pagar isso por um pacote que não vai sair.
func may_send(now_ms: int, interval_ms: int = 0) -> bool:
	if in_flight() < effective_window(interval_ms):
		return true
	var since_ack := now_ms - (_last_ack_ms if _last_ack_ms >= 0 else _last_send_ms)
	if since_ack >= _ack_timeout_ms:
		# ─── SONDA, NÃO RECOMEÇO (corrigido 2026-09-06, 4º playtest) ─── A 1ª versão jogava…
		# ver docs/notas/net__net_stream_pacer.md#bloco-4
		_last_ack_ms = now_ms
		recoveries += 1
		# ESCAPE: se as sondas não resolveram e o voo já passou do teto com folga, o cliente…
		# ver docs/notas/net__net_stream_pacer.md#bloco-5
		if in_flight() >= _window_max + 4:
			_history.clear()
			_acked_seq = _last_sent_seq
			hard_resets += 1
		return true
	skipped += 1
	return false


func take_seq() -> int:
	var seq := _next_seq
	_next_seq += 1
	return seq


## Base do diferencial: o último retrato que o CLIENTE CONFIRMOU. `{}` = não
## tem base confirmada, o pacote tem que ser keyframe.
func baseline() -> Dictionary:
	var entry: Variant = _history.get(_acked_seq)
	return entry if typeof(entry) == TYPE_DICTIONARY else {}


func note_sent(seq: int, full: Dictionary, troops: Dictionary, now_ms: int) -> void:
	_history[seq] = {"seq": seq, "full": full, "troops": troops, "ms": now_ms}
	_last_sent_seq = seq
	_last_send_ms = now_ms
	# A história só precisa do que ainda pode virar base: o confirmado e os que
	# estão no ar. Sem esta poda ela guardaria a partida inteira (cada entrada
	# é um tabuleiro).
	if _history.size() <= _window + 2:
		return
	var keys: Array = _history.keys()
	keys.sort()
	for key in keys:
		if _history.size() <= _window + 2:
			break
		if int(key) >= _acked_seq:
			break
		_history.erase(key)


func note_ack(seq: int, now_ms: int) -> void:
	acks += 1
	if seq <= _acked_seq:
		# ACK REPETIDO: o cliente recusou um pacote e está reafirmando onde parou.
		# ver docs/notas/net__net_stream_pacer.md#bloco-6
		return
	_last_ack_ms = now_ms
	var entry: Variant = _history.get(seq)
	if typeof(entry) == TYPE_DICTIONARY:
		last_rtt_ms = now_ms - int((entry as Dictionary).get("ms", now_ms))
	_acked_seq = seq
	for key in _history.keys():
		if int(key) < _acked_seq:
			_history.erase(key)


func stats(interval_ms: int = 0) -> String:
	return "voo=%d/%d ack=%d pulo=%d sonda=%d zera=%d rtt=%dms" % [
		in_flight(), effective_window(interval_ms), _acked_seq, skipped,
		recoveries, hard_resets, last_rtt_ms,
	]

## Último seq enviado / último confirmado pelo cliente (ver NetTurnGate).
func last_sent_seq() -> int:
	return _last_sent_seq

func acked_seq() -> int:
	return _acked_seq

extends RefCounted
## net_spectator_stream.gd — o retrato da PLATEIA do lado de quem SIMULA
## (2026-09-25). Pega carona no retrato que já foi montado pro convidado
## (net_match._stream_once), tira os segredos (net_spectator_redact.gd) e
## manda num ritmo menor, com numeração própria: cada pacote é o diferencial
## em cima do ANTERIOR da plateia. O canal é TCP pelo relay (chega tudo, em
## ordem), então não tem ack; quem entra no meio pede o tabuleiro inteiro.
## Sem plateia, não custa nada. Sem class_name (regra em net_stream_pacer.gd).
## ver docs/notas/net__net_spectator_stream.md#cabecalho

const Redact = preload("res://scripts/net/net_spectator_redact.gd")

var _tuning: NetMatchTuning
var _delta := NetSnapshotDelta.new(0)
var _seq := 0
## Último retrato da plateia: {"seq", "full", "troops"} — a base do próximo.
var _base: Dictionary = {}
var _last_send_ms := -1
var _last_keyframe_ms := -100000
## Efeitos dos retratos do convidado que caíram entre dois da plateia.
var _vfx: Array = []
var _sfx: Array = []
var _over_noted := false

func _init(tuning: NetMatchTuning) -> void:
	_tuning = tuning

## Chamada a cada retrato montado pro convidado. `full` não é alterado.
func note(full: Dictionary, now: int) -> void:
	if not NetManager.has_watchers():
		# Sem plateia: esquece tudo; quem chegar começa por tabuleiro inteiro.
		_base = {}
		_vfx.clear()
		_sfx.clear()
		return
	_collect(_vfx, full.get("vfx", []), _tuning.max_vfx_per_snapshot)
	_collect(_sfx, full.get("sfx", []), _tuning.max_sfx_per_snapshot)
	if bool(full.get("game_over", false)) and not _over_noted:
		_over_noted = true
		NetManager.note_match_over()
	var keyframe := _base.is_empty() or (NetManager.watch_keyframe_pending() \
		and now - _last_keyframe_ms >= int(_tuning.watch_keyframe_min_seconds * 1000.0))
	var interval := int(1000.0 / maxf(0.5, _tuning.watch_snapshots_per_second))
	if not keyframe and _last_send_ms >= 0 and now - _last_send_ms < interval:
		return
	_last_send_ms = now
	var spec := Redact.neutral(full)
	spec["vfx"] = _vfx
	spec["sfx"] = _sfx
	_vfx = []
	_sfx = []
	_seq += 1
	var packet := _delta.build_packet(spec, _seq, {} if keyframe else _base)
	if keyframe:
		_last_keyframe_ms = now
		NetManager.clear_watch_keyframe()
	_base = {"seq": _seq, "full": spec, "troops": NetSnapshotDelta.troops_map(spec)}
	NetManager.send_watch_snapshot(packet)

## Junta efeitos na fila, com o mesmo teto que o cliente usa (3 retratos).
func _collect(queue: Array, list: Variant, per_snapshot: int) -> void:
	if typeof(list) != TYPE_ARRAY:
		return
	queue.append_array(list)
	var cap: int = maxi(1, per_snapshot) * 3
	if queue.size() > cap:
		queue.assign(queue.slice(queue.size() - cap))

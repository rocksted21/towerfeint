extends Node2D
## win_rush_trail_layer.gd — o RASTRO da ARRANCADA (ver troops/troop_win_rush.gd):
## risquinhos de velocidade atrás de quem saiu vivo do 1x1 e está correndo, mais
## um anel rápido no instante do disparo. QUEM está correndo é relido a cada
## `rescan_seconds`; só posição e brilho andam por quadro, e só com alguém correndo.
## ver docs/notas/troops__troop_win_rush.md#rastro

const TUNING = preload("res://tuning/troop_win_rush_tuning.tres")
const KEY := "win_rush"
## Chave de desenho por corpo offline (só local, fora do retrato).
const TRAIL_KEY := "_rush_trail_key"

var match_node: Node2D = null
## chave -> {troop, alpha, born, alive, pos}
var _entries: Dictionary = {}
var _next_scan_at := 0.0
var _serial := 0
var _clock := 0.0
var _drawn := false


func _process(delta: float) -> void:
	if match_node == null:
		return
	if not (TUNING.enabled and TUNING.trail_enabled):
		_entries.clear()
		_flush()
		return
	_clock += delta
	_next_scan_at -= delta
	if _next_scan_at <= 0.0:
		_next_scan_at = TUNING.rescan_seconds
		_rescan()
	if _entries.is_empty():
		_flush()
		return
	_advance(delta)
	_drawn = true
	queue_redraw()


## Um último redesenho vazio quando o rastro acaba, pra não sobrar risco na tela.
func _flush() -> void:
	if _drawn:
		_drawn = false
		queue_redraw()


## Relê quem está correndo: O(n), uma passada, a 10 Hz.
func _rescan() -> void:
	for entry in _entries.values():
		entry["alive"] = false
	var ts = match_node.troop_system
	for troop in match_node.troops:
		if not bool(troop.get(KEY, false)) or ts._group_count(troop) <= 0:
			continue
		var key := _key_of(troop)
		if _entries.has(key):
			_entries[key]["alive"] = true
			# Cliente: o retrato pode trocar o Dictionary da tropa.
			_entries[key]["troop"] = troop
			continue
		_entries[key] = {"troop": troop, "alpha": 0.0, "born": _clock, "alive": true,
			"pos": ts._troop_world_position(troop) + Vector2(0.0, -TUNING.trail_lift)}


## Online vale o `net_id` (igual nos dois lados); offline, um número local.
func _key_of(troop: Dictionary) -> int:
	var net_id: int = int(troop.get("net_id", 0))
	if net_id > 0:
		return net_id
	if not troop.has(TRAIL_KEY):
		_serial += 1
		troop[TRAIL_KEY] = -_serial
	return int(troop[TRAIL_KEY])


func _advance(delta: float) -> void:
	var ts = match_node.troop_system
	var rise: float = delta / 0.08
	var fall: float = delta / maxf(TUNING.trail_fade_seconds, 0.01)
	var lift := Vector2(0.0, -TUNING.trail_lift)
	var gone: Array = []
	for key in _entries:
		var entry: Dictionary = _entries[key]
		var troop: Dictionary = entry.troop
		var on: bool = bool(entry.alive) and bool(troop.get(KEY, false)) and ts._group_count(troop) > 0
		if on:
			entry["pos"] = ts._troop_world_position(troop) + lift
		var alpha: float = move_toward(float(entry.alpha), 1.0 if on else 0.0, rise if on else fall)
		entry["alpha"] = alpha
		if alpha <= 0.001 and not on:
			gone.append(key)
	for key in gone:
		_entries.erase(key)


func _draw() -> void:
	if match_node == null:
		return
	var color: Color = TUNING.trail_color
	var count: int = maxi(TUNING.trail_lines, 1)
	var middle: int = int(float(count - 1) * 0.5)
	var width: float = TUNING.trail_width
	for entry in _entries.values():
		var alpha: float = float(entry.alpha)
		if alpha <= 0.01:
			continue
		var troop: Dictionary = entry.troop
		var pos: Vector2 = entry.pos
		var tint := Color(color.r, color.g, color.b, color.a * alpha)
		# Corre pro núcleo do outro: o risco fica ATRÁS dela.
		var back := -1.0 if str(troop.get("team", "")) == "blue" else 1.0
		for i in count:
			var y: float = (float(i) - float(count - 1) * 0.5) * TUNING.trail_spacing
			# Cada risco estica no próprio compasso: lê como vento, não como desenho parado.
			var beat: float = fposmod(_clock * TUNING.trail_flicker_hz + float(i) * 0.37, 1.0)
			var length: float = TUNING.trail_length * (0.55 + 0.45 * beat) * (1.0 if i == middle else 0.75)
			var start := pos + Vector2(back * TUNING.trail_gap, y)
			draw_line(start, start + Vector2(back * length, 0.0), tint, width)
		# ANEL do disparo: abre e some nos primeiros instantes da corrida.
		var age: float = _clock - float(entry.born)
		if TUNING.burst_seconds > 0.0 and age < TUNING.burst_seconds:
			var t: float = age / TUNING.burst_seconds
			var ring := Color(color.r, color.g, color.b, color.a * (1.0 - t))
			draw_arc(pos, lerpf(4.0, TUNING.burst_radius, t), 0.0, TAU, 20, ring, width)

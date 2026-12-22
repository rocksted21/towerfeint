extends Node2D
## duel_line_layer.gd — a LINHA DE DUELO (2026-09-17): um tracejado ligando os
## dois corpos de cada PAR (ver TroopPairing) enquanto eles se aproximam. Nasce
## aparecendo, esmaece conforme chegam perto e já sumiu antes do contato; par
## desfeito antes da briga também some esmaecendo. Nada aparece ou some de estalo.
## QUAIS pares existem é relido a cada `line_rescan_seconds`; só a posição e a
## transparência andam por quadro.
## ver docs/notas/rendering__duel_line_layer.md#cabecalho

const TUNING = preload("res://tuning/troop_pairing_tuning.tres")
const REF_KEY := "duel_ref"
const ID_KEY := "duel_id"
## Chave de desenho por corpo (só local, fora do retrato).
const LINE_KEY := "_duel_line_key"

var match_node: Node2D = null
## chave do par -> {a, b, alpha, min_d, alive, pos_a, pos_b}
var _lines: Dictionary = {}
var _next_scan_at := 0.0
var _serial := 0


func _process(delta: float) -> void:
	if match_node == null:
		return
	if not _enabled():
		if not _lines.is_empty():
			_lines.clear()
			queue_redraw()
		return
	_next_scan_at -= delta
	if _next_scan_at <= 0.0:
		_next_scan_at = TUNING.line_rescan_seconds
		_rescan()
	if _lines.is_empty():
		return
	_advance(delta)
	queue_redraw()


func _enabled() -> bool:
	return TUNING.enabled and TUNING.show_lines and not MatchDebug.duel_lines_off


## Relê os pares da lista de tropas: O(n), uma passada, a 10 Hz.
func _rescan() -> void:
	for entry in _lines.values():
		entry["alive"] = false
	var troops: Array = match_node.troops
	var by_net_id: Dictionary = {}
	# O cliente não tem a referência viva (fica fora do retrato): só o `duel_id`.
	var net = match_node.get("net_match")
	var client_side: bool = net != null and str(net.role) == "client"
	if client_side:
		for troop in troops:
			var net_id: int = int(troop.get("net_id", 0))
			if net_id > 0:
				by_net_id[net_id] = troop
	var ts = match_node.troop_system
	for troop in troops:
		if str(troop.get("team", "")) != "blue":
			continue
		var mate: Dictionary = _mate_of(troop, by_net_id)
		if mate.is_empty() or ts._group_count(troop) <= 0 or ts._group_count(mate) <= 0:
			continue
		var key := _pair_key(troop, mate)
		if _lines.has(key):
			_lines[key]["alive"] = true
			continue
		_lines[key] = {"a": troop, "b": mate, "alpha": 0.0, "min_d": INF, "alive": true,
			"pos_a": ts._troop_world_position(troop), "pos_b": ts._troop_world_position(mate)}


func _mate_of(troop: Dictionary, by_net_id: Dictionary) -> Dictionary:
	var ref: Variant = troop.get(REF_KEY, null)
	if by_net_id.is_empty():
		if not (ref is Dictionary):
			return {}
		# Mútuo, senão é resto de par desfeito que ainda não foi limpo.
		return ref if is_same((ref as Dictionary).get(REF_KEY, null), troop) else {}
	var mate_id: int = int(troop.get(ID_KEY, 0))
	if mate_id <= 0 or not by_net_id.has(mate_id):
		return {}
	var mate: Dictionary = by_net_id[mate_id]
	return mate if int(mate.get(ID_KEY, 0)) == int(troop.get("net_id", -1)) else {}


func _pair_key(first: Dictionary, second: Dictionary) -> int:
	return _body_key(first) * 1000003 + _body_key(second)


func _body_key(troop: Dictionary) -> int:
	if not troop.has(LINE_KEY):
		_serial += 1
		troop[LINE_KEY] = _serial
	return int(troop[LINE_KEY])


## Posição e transparência de cada linha neste quadro.
func _advance(delta: float) -> void:
	var ts = match_node.troop_system
	var lift := Vector2(0.0, -TUNING.line_lift_pixels)
	var rise: float = delta / maxf(TUNING.fade_in_seconds, 0.01)
	var fall: float = delta / maxf(TUNING.fade_out_seconds, 0.01)
	var gone: Array = []
	for key in _lines:
		var entry: Dictionary = _lines[key]
		var target := 0.0
		if bool(entry.alive):
			entry["pos_a"] = ts._troop_world_position(entry.a) + lift
			entry["pos_b"] = ts._troop_world_position(entry.b) + lift
			# A MENOR distância já vista: empurrão separando os dois depois do
			# encontro não acende a linha de novo.
			entry["min_d"] = minf(float(entry.min_d), ts._combat_distance(entry.a, entry.b))
			target = smoothstep(TUNING.fade_end_cols, TUNING.fade_start_cols, float(entry.min_d))
		var alpha: float = float(entry.alpha)
		alpha = move_toward(alpha, target, rise if target > alpha else fall)
		entry["alpha"] = alpha
		if alpha <= 0.001 and not bool(entry.alive):
			gone.append(key)
	for key in gone:
		_lines.erase(key)


func _draw() -> void:
	if match_node == null:
		return
	var width: float = TUNING.line_width_pixels
	var dash: float = TUNING.line_dash_pixels
	for entry in _lines.values():
		var alpha: float = float(entry.alpha) * TUNING.line_max_alpha
		if alpha <= 0.01:
			continue
		var from: Vector2 = entry.pos_a
		var to: Vector2 = entry.pos_b
		var middle := from.lerp(to, 0.5)
		# Cada metade na cor do dono dela: lê "este meu contra aquele dele".
		draw_dashed_line(from, middle, _team_color(entry.a, alpha), width, dash)
		draw_dashed_line(middle, to, _team_color(entry.b, alpha), width, dash)


func _team_color(troop: Dictionary, alpha: float) -> Color:
	var base: Color = match_node.BLUE if str(troop.get("team", "")) == "blue" else match_node.RED
	return Color(base.r, base.g, base.b, alpha)

extends Node2D
## escort_line_layer.gd — a LINHA DE ESCOLTA (2026-09-17): tracejado ligando a
## tropa de ALCANCE ao aliado que ela guarda (ver TroopEscort.plan_for), a
## versão aliada da linha de duelo (duel_line_layer.gd). Mesma língua:
## tracejado = intenção; nasce e some esmaecendo, nada de estalo. QUEM guarda
## QUEM é relido a cada `line_rescan_seconds`; só posição e transparência
## andam por quadro.
## ver docs/notas/rendering__escort_line_layer.md#cabecalho

const TUNING: TroopEscortTuning = preload("res://tuning/troop_escort_tuning.tres")
const PAIR_TUNING = preload("res://tuning/troop_pairing_tuning.tres")
## O aliado guardado viaja pro cliente como id (ver NetMatch.build_snapshot).
const WARD_ID_KEY := "escort_id"
## Chave de desenho por corpo (só local, fora do retrato).
const LINE_KEY := "_escort_line_key"

var match_node: Node2D = null
## chave do par -> {a (alcance), b (guardado), alpha, alive, pos_a, pos_b}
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
		_next_scan_at = PAIR_TUNING.line_rescan_seconds
		_rescan()
	if _lines.is_empty():
		return
	_advance(delta)
	queue_redraw()


## Mesma chave da linha de duelo (Opções → DEBUG → LINHA DE DUELO): as duas
## são a mesma leitura, "quem vai com quem".
func _enabled() -> bool:
	return TUNING.enabled and TUNING.show_lines and not MatchDebug.duel_lines_off


## Relê quem guarda quem: O(n), uma passada, a 10 Hz.
func _rescan() -> void:
	for entry in _lines.values():
		entry["alive"] = false
	var troops: Array = match_node.troops
	var ts = match_node.troop_system
	var net = match_node.get("net_match")
	var client_side: bool = net != null and str(net.role) == "client"
	var by_net_id: Dictionary = {}
	if client_side:
		for troop in troops:
			var net_id: int = int(troop.get("net_id", 0))
			if net_id > 0:
				by_net_id[net_id] = troop
	for troop in troops:
		var ward: Dictionary = _ward_of(troop, ts, client_side, by_net_id)
		if ward.is_empty() or ts._group_count(troop) <= 0 or ts._group_count(ward) <= 0:
			continue
		var key := _pair_key(troop, ward)
		if _lines.has(key):
			_lines[key]["alive"] = true
			continue
		_lines[key] = {"a": troop, "b": ward, "alpha": 0.0, "alive": true,
			"pos_a": ts._troop_world_position(troop), "pos_b": ts._troop_world_position(ward)}


## Host/solo pergunta ao plano da escolta (sem estado, ver TroopEscort);
## o cliente casa `escort_id` com `net_id`.
func _ward_of(troop: Dictionary, ts, client_side: bool, by_net_id: Dictionary) -> Dictionary:
	if client_side:
		var ward_id: int = int(troop.get(WARD_ID_KEY, 0))
		return by_net_id.get(ward_id, {}) if ward_id > 0 else {}
	if not TroopEscort.active(match_node, ts, troop):
		return {}
	return TroopEscort.plan_for(match_node, ts, troop).get("ward", {})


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
	var lift := Vector2(0.0, -PAIR_TUNING.line_lift_pixels)
	var rise: float = delta / maxf(PAIR_TUNING.fade_in_seconds, 0.01)
	var fall: float = delta / maxf(PAIR_TUNING.fade_out_seconds, 0.01)
	var gone: Array = []
	for key in _lines:
		var entry: Dictionary = _lines[key]
		var target := 0.0
		if bool(entry.alive):
			entry["pos_a"] = ts._troop_world_position(entry.a) + lift
			entry["pos_b"] = ts._troop_world_position(entry.b) + lift
			# Encostados não precisam de linha: o apoio se lê no corpo.
			var d: float = ts._combat_distance(entry.a, entry.b)
			target = smoothstep(TUNING.line_fade_end_cols, TUNING.line_fade_start_cols, d)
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
	var dash: float = PAIR_TUNING.line_dash_pixels
	for entry in _lines.values():
		var alpha: float = float(entry.alpha) * TUNING.line_max_alpha
		if alpha <= 0.01:
			continue
		# Linha inteira na cor do time: é apoio, não briga.
		draw_dashed_line(entry.pos_a, entry.pos_b, _team_color(entry.a, alpha), width, dash)


func _team_color(troop: Dictionary, alpha: float) -> Color:
	var base: Color = match_node.BLUE if str(troop.get("team", "")) == "blue" else match_node.RED
	return Color(base.r, base.g, base.b, alpha)

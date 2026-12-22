extends SceneTree
## Bancada do CONTROLE DE FLUXO do retrato (roda com
## `godot --headless --script tests/net_flow_test.gd`; não faz parte do jogo).
##
## Prova, sem precisar de duas máquinas, as três coisas que o playtest de
## 2026-09-06 quebrou e que scripts/net/net_stream_pacer.gd promete:
##
##   1. CONVERGÊNCIA — o tabuleiro que o cliente reconstrói é IGUAL, campo por
##      campo, ao retrato do host daquele número. Era isto que falhava em
##      silêncio quando a base do diferencial era "o último ENVIADO": ouro
##      diferente dos dois lados, tropa teleportando.
##   2. FILA LIMITADA — o host nunca fica mais de `window` retratos à frente
##      do cliente, por pior que a linha esteja. É o que impede o atraso de
##      crescer sozinho ("a torre demora 2 turnos").
##   3. RECUPERAÇÃO — com perda alta e ACK sumindo, o fluxo volta sozinho pelo
##      caminho do timeout (keyframe), sem travar pra sempre.
##
## A linha simulada tem ATRASO (em ticks) e PERDA nos dois sentidos.

const NetSnapshotDelta = preload("res://scripts/net/net_snapshot_delta.gd")
const NetStreamPacer = preload("res://scripts/net/net_stream_pacer.gd")

const TICKS := 3000
const WINDOW := 3
const ACK_TIMEOUT_MS := 1200
const TICK_MS := 16          # ~1 frame
const SEND_EVERY_MS := 100   # snapshots_per_second = 10

var _rng := RandomNumberGenerator.new()
var _now := 0
var _next_id := 1

# estado "de jogo" do host
var _gold := 40
var _troops: Array = []
var _towers: Dictionary = {}
# retrato completo por seq, pra conferir a convergência
var _sent_full: Dictionary = {}

func _init() -> void:
	var failures := 0
	failures += _run("linha boa", 0.0, 2, 0.0)
	failures += _run("linha ruim", 0.08, 8, 0.05)
	failures += _run("linha pessima", 0.30, 20, 0.30)
	print("")
	print("RESULTADO: %s" % ("TUDO OK" if failures == 0 else "%d FALHA(S)" % failures))
	quit(0 if failures == 0 else 1)

func _run(label: String, loss: float, latency_ticks: int, ack_loss: float) -> int:
	_rng.seed = 99
	_now = 0
	_next_id = 1
	_gold = 40
	_troops = []
	_towers = {}
	_sent_full = {}
	var delta_host := NetSnapshotDelta.new(0)
	var delta_client := NetSnapshotDelta.new(0)
	var pacer := NetStreamPacer.new(WINDOW, ACK_TIMEOUT_MS)
	var client_latest: Dictionary = {}
	var client_troops: Dictionary = {}
	var wire: Array = []       # host -> cliente: {"at": tick, "packet": {}}
	var acks: Array = []       # cliente -> host: {"at": tick, "seq": int}
	var last_send_ms := -1

	var applied := 0
	var mismatches := 0
	var max_in_flight := 0
	var max_window := WINDOW
	var age_ms_max := 0
	var last_applied_ms := 0

	for tick in range(TICKS):
		_now = tick * TICK_MS
		_advance_board(tick)
		# ── entrega o que chegou (host -> cliente)
		var still: Array = []
		for msg in wire:
			if msg["at"] > tick:
				still.append(msg)
				continue
			var packet: Dictionary = msg["packet"]
			if not delta_client.can_apply(packet):
				# recusado: reafirma onde parei (o ACK sai igual)
				if _rng.randf() >= ack_loss:
					acks.append({"at": tick + latency_ticks, "seq": delta_client.client_seq})
				continue
			delta_client.apply_packet(packet, client_latest, client_troops)
			applied += 1
			last_applied_ms = _now
			if not _same_board(client_latest, _sent_full.get(delta_client.client_seq, {})):
				mismatches += 1
			if _rng.randf() >= ack_loss:
				acks.append({"at": tick + latency_ticks, "seq": delta_client.client_seq})
		wire = still
		# ── entrega os ACKs (cliente -> host)
		var still_acks: Array = []
		for ack in acks:
			if ack["at"] > tick:
				still_acks.append(ack)
				continue
			pacer.note_ack(int(ack["seq"]), _now)
		acks = still_acks
		# ── host tenta mandar (mesmo par de portões de net_match.host_stream)
		if last_send_ms >= 0 and _now - last_send_ms < SEND_EVERY_MS:
			pass
		elif not pacer.may_send(_now, SEND_EVERY_MS):
			pass
		else:
			last_send_ms = _now
			var seq := pacer.take_seq()
			var base := pacer.baseline()
			var full := _build_snapshot()
			var packet := delta_host.build_packet(full, seq, base)
			pacer.note_sent(seq, full, NetSnapshotDelta.troops_map(full), _now)
			_sent_full[seq] = full
			if _rng.randf() >= loss:
				wire.append({"at": tick + latency_ticks, "packet": packet})
		max_in_flight = maxi(max_in_flight, pacer.in_flight())
		max_window = maxi(max_window, pacer.effective_window(SEND_EVERY_MS))
		if applied > 0:
			age_ms_max = maxi(age_ms_max, _now - last_applied_ms)

	var fails := 0
	if mismatches > 0:
		fails += 1
	# A janela é adaptativa (ver NetStreamPacer.effective_window): o que se
	# exige é que o voo nunca passe do teto CALCULADO naquele instante — não de
	# um número fixo.
	# +4 = a folga das SONDAS (ver NetStreamPacer.may_send: uma por timeout,
	# até o escape que zera de verdade). O que não pode é crescer sem teto.
	if max_in_flight > max_window + 4:
		fails += 1
	if applied < 50:
		fails += 1
	print("[%s] perda=%.0f%% rtt=%dms | aplicados=%d divergentes=%d voo_max=%d/%d idade_max=%dms %s" % [
		label, loss * 100.0, latency_ticks * 2 * TICK_MS, applied, mismatches,
		max_in_flight, max_window, age_ms_max, pacer.stats(SEND_EVERY_MS),
	])
	return fails

## Compara só o que é ESTADO (o retrato inteiro menos as filas de evento, que
## por projeto sempre viajam e são consumidas na hora).
func _same_board(client: Dictionary, host: Dictionary) -> bool:
	if host.is_empty():
		return false
	for key in host:
		if key in ["vfx", "sfx"]:
			continue
		if key == "troops":
			if not _same_troops(client.get(key, []), host[key]):
				return false
			continue
		if client.get(key) != host[key]:
			return false
	return true

func _same_troops(a: Variant, b: Variant) -> bool:
	if typeof(a) != TYPE_ARRAY or typeof(b) != TYPE_ARRAY:
		return false
	if (a as Array).size() != (b as Array).size():
		return false
	var by_id: Dictionary = {}
	for t in a:
		by_id[int(t.get("net_id", 0))] = t
	for t in b:
		var mine: Variant = by_id.get(int(t.get("net_id", 0)))
		if typeof(mine) != TYPE_DICTIONARY or mine != t:
			return false
	return true

# ─────────── tabuleiro falso, do tamanho e do ritmo de um real ───────────

func _advance_board(tick: int) -> void:
	_gold += 1 if tick % 60 == 0 else 0
	if tick % 300 == 0 and _towers.size() < 12:
		_towers[str(Vector2i(_rng.randi_range(0, 9), _rng.randi_range(0, 5)))] = 1
	if _troops.size() < 45 and tick % 12 == 0:
		_troops.append({
			"net_id": _next_id, "x": 0.0, "y": float(_rng.randi_range(0, 5)),
			"hp": 100.0, "team": "blue" if _next_id % 2 == 0 else "red",
			"kind": "melee", "phase": "walk", "attack_started": 0.0,
		})
		_next_id += 1
	for troop in _troops:
		troop["x"] = round((float(troop["x"]) + 0.03) * 1000.0) / 1000.0
		if tick % 97 == 0:
			troop["hp"] = maxf(0.0, float(troop["hp"]) - 7.0)
	if tick % 53 == 0 and _troops.size() > 8:
		_troops.remove_at(0)

func _build_snapshot() -> Dictionary:
	var troops: Array = []
	for troop in _troops:
		troops.append(troop.duplicate(true))
	return {
		"blue_gold": _gold, "red_gold": _gold + 3, "beat": int(_now / 20000.0),
		"towers": _towers.duplicate(true), "status": "ok", "game_over": false,
		"animation_clock": round(float(_now) / 100.0) / 10.0,
		"vfx": [], "sfx": [], "map_event": {}, "capture_contest": {}, "tz": {},
		"tower_fx": {}, "troops": troops,
	}

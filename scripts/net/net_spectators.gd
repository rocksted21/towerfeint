extends Node
## net_spectators.gd — a PLATEIA da sala de amigo (2026-09-25). Filho do
## NetManager, igual ao RelayConnection: quem assiste, a LISTA DA SALA que o
## dono espalha (nomes, heróis, plateia, partida no ar) e, do lado de quem
## assiste, a fila que segura cada retrato `watch_delay_seconds` antes de
## entregar pra partida. Sem class_name de propósito (regra em net_stream_pacer.gd).
## ver docs/notas/net__net_spectators.md#cabecalho

const TUNING: NetMatchTuning = preload("res://tuning/net_match_tuning.tres")
const RelayConnection = preload("res://scripts/net_relay/relay_connection.gd")

## Espera entre dois pedidos de tabuleiro inteiro (lado de quem assiste).
const KEYFRAME_ASK_MS := 1500
## Fila de atraso passou disso = algo travou: joga fora e pede tabuleiro inteiro.
const FEED_CAP := 240
## REAÇÕES DA TORCIDA (2026-09-25): id -> palavra no balão (curta: cabe na
## faixa de ~100px ao lado do nome). ver docs/notas/net__net_spectators.md#torcida
const REACTIONS := {"kkk": "KKKK", "uau": "UAU!", "boa": "BOA!"}

## DONO: nomes da plateia ACEITA (senha conferida), por id do relay.
var names: Dictionary = {}
## DONO: pra quem cada um torce ("p1" = dono da sala, "p2" = convidado, "" = ninguém).
var sides: Dictionary = {}
## A lista da sala. Dono monta; o resto recebe. Chaves: p1/p2 (nomes), h1/h2
## (heróis), w ([[id, nome, lado], ...]), m (payload da partida no ar, {} = nenhuma).
var roster: Dictionary = {}
## PLATEIA: o lado que EU escolhi torcer (o tick na sala).
var my_side := ""
## Virada da partida deste aparelho (net_match liga): o teto de reação é por virada.
var beat_source: Callable = Callable()
## DONO: payload da partida que está rolando agora ({} = nenhuma).
var live_payload: Dictionary = {}
## QUEM SIMULA: alguém da plateia pediu o tabuleiro inteiro.
var keyframe_wanted := false

var _net: Node
var _send: Callable
var _roster_queued := false
## PLATEIA: retratos segurando o atraso — [[hora_de_entregar_ms, pacote], ...].
var _feed: Array = []
var _last_ask_ms := -KEYFRAME_ASK_MS
## DONO: reações de cada espectador na virada — id -> [virada, quantas].
var _reacts: Dictionary = {}

func setup(net: Node, send: Callable) -> void:
	_net = net
	_send = send
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_process(false)

func reset() -> void:
	names.clear()
	sides.clear()
	_reacts.clear()
	my_side = ""
	roster = {}
	live_payload = {}
	keyframe_wanted = false
	_roster_queued = false
	_feed.clear()
	_last_ask_ms = -KEYFRAME_ASK_MS
	set_process(false)

# ─────────────────────────────── DONO ───────────────────────────────

## Espectador se apresentou. Senha certa = entra na lista (devolve true).
func accept(id: int, password_fp: String, player_name: String, room_password_fp: String) -> bool:
	if password_fp != room_password_fp:
		return false
	var clean := player_name.strip_edges().substr(0, PlayerProfile.NAME_MAX_LENGTH)
	names[id] = clean if not clean.is_empty() else "???"
	queue_roster()
	return true

func forget(id: int) -> void:
	sides.erase(id)
	_reacts.erase(id)
	if names.erase(id):
		queue_roster()

## TORCIDA: o espectador escolheu (ou largou) um lado na sala.
func set_cheer(id: int, side: String) -> void:
	if not names.has(id) or side not in ["", "p1", "p2"]:
		return
	sides[id] = side
	queue_roster()

## REAÇÃO: vale se o id é da plateia, a reação existe e ele ainda não gastou
## as `watch_reacts_per_beat` desta virada. Quem conta é o dono (ninguém burla).
func try_react(id: int, reaction: String) -> bool:
	if not names.has(id) or not REACTIONS.has(reaction):
		return false
	var beat := int(beat_source.call()) if beat_source.is_valid() else -1
	var used: Array = _reacts.get(id, [beat, 0])
	if int(used[0]) != beat:
		used = [beat, 0]
	if int(used[1]) >= TUNING.watch_reacts_per_beat:
		return false
	_reacts[id] = [beat, int(used[1]) + 1]
	return true

## A torcida de cada TIME: {"blue": [[id, nome], ...], "red": [...]}. Quem não
## escolheu vai pro lado mais vazio, na ordem da lista — a mesma conta em todo
## aparelho. `host_team` = time do dono da sala nesta partida.
static func fans(value: Dictionary, host_team: String) -> Dictionary:
	var guest_team := "red" if host_team == "blue" else "blue"
	var out := {"blue": [], "red": []}
	var loose: Array = []
	for entry in value.get("w", []):
		if not entry is Array or entry.size() < 2:
			continue
		var side := str(entry[2]) if entry.size() >= 3 else ""
		var fan := [int(entry[0]), str(entry[1])]
		if side == "p1":
			out[host_team].append(fan)
		elif side == "p2":
			out[guest_team].append(fan)
		else:
			loose.append(fan)
	for fan in loose:
		var team := "red" if (out["red"] as Array).size() < (out["blue"] as Array).size() else "blue"
		out[team].append(fan)
	return out

## Partida começou (payload) ou acabou ({}): a plateia que chegar agora sabe.
func set_live(payload: Dictionary) -> void:
	live_payload = payload.duplicate(true)
	queue_roster()

## Junta várias mudanças do mesmo quadro num envio só.
func queue_roster() -> void:
	if _roster_queued:
		return
	_roster_queued = true
	_broadcast_roster.call_deferred()

func _broadcast_roster() -> void:
	_roster_queued = false
	if not _net.is_host or not _net.in_room():
		return
	roster = _build_roster()
	_on_roster_changed()
	_send.call(_net.MSG_ROSTER, [roster], RelayConnection.TARGET_OTHERS)

func _build_roster() -> Dictionary:
	var watchers: Array = []
	for id in names:
		watchers.append([int(id), str(names[id]), str(sides.get(id, ""))])
	var has_guest: bool = _net.has_remote_peer()
	return {
		"p1": PlayerProfile.player_name,
		"p2": str(_net.remote_player_name) if has_guest else "",
		"h1": str(MatchConfig.player_hero),
		"h2": str(_net.post_match_peer_hero_id) if has_guest else "",
		"w": watchers,
		"m": live_payload,
	}

# ─────────────────────────── CONVIDADO / PLATEIA ───────────────────────────

func on_roster(value: Dictionary) -> void:
	roster = value
	_on_roster_changed()

func _on_roster_changed() -> void:
	_net.roster_changed.emit(roster)

## PLATEIA: o dono já me aceitou? (meu id está na lista)
func accepted(my_id: int) -> bool:
	for pair in roster.get("w", []):
		if pair is Array and pair.size() >= 2 and int(pair[0]) == my_id:
			return true
	return false

# ─────────────────────────── ATRASO DA PLATEIA ───────────────────────────

## Chegou um retrato da plateia: segura `watch_delay_seconds` antes de entregar.
func push_snapshot(packet: Dictionary) -> void:
	if _feed.size() >= FEED_CAP:
		_feed.clear()
		ask_keyframe(true)
	var delay_ms := int(maxf(0.0, TUNING.watch_delay_seconds) * 1000.0)
	_feed.append([Time.get_ticks_msec() + delay_ms, packet])
	set_process(true)

func _process(_delta: float) -> void:
	var now := Time.get_ticks_msec()
	while not _feed.is_empty() and int(_feed[0][0]) <= now:
		var packet: Dictionary = _feed.pop_front()[1]
		_net.snapshot_received.emit(packet)
	if _feed.is_empty():
		set_process(false)

## PLATEIA: partida nova começou — o que sobrou da anterior na fila não vale.
func clear_feed() -> void:
	_feed.clear()
	set_process(false)

## PLATEIA: pede o tabuleiro inteiro ao dono (entrou agora ou perdeu o fio).
func ask_keyframe(force: bool = false) -> void:
	var now := Time.get_ticks_msec()
	if not force and now - _last_ask_ms < KEYFRAME_ASK_MS:
		return
	_last_ask_ms = now
	_send.call(_net.MSG_WATCH_KEYFRAME, [], RelayConnection.TARGET_MASTER)

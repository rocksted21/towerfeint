extends RefCounted
class_name NetSnapshotDelta
## net_snapshot_delta.gd — comprime o retrato do tabuleiro (ver
## net_match.gd/build_snapshot) num DELTA antes de mandar pela rede.
## ver docs/notas/net__net_snapshot_delta.md#cabecalho

const _TROOPS_KEY := "troops"
const _NET_ID_KEY := "net_id"
## Numeração do pacote: "sq" = este envio, "bs" = em cima de qual retrato CONFIRMADO…
## ver docs/notas/net__net_snapshot_delta.md#seq-key
const _SEQ_KEY := "sq"
const _BASE_KEY := "bs"

## "vfx"/"sfx" (ver net_match.gd/record_projectile, record_sfx) NÃO são estado — são…
## ver docs/notas/net__net_snapshot_delta.md#always-send-keys
const _ALWAYS_SEND_KEYS := ["vfx", "sfx", "map_event", "capture_contest", "tz", "auction_payout"]

## Chaves cujo valor é um DICIONÁRIO GRANDE, indexado por célula, em que a cada envio…
## ver docs/notas/net__net_snapshot_delta.md#subdiff-keys
const _SUBDIFF_KEYS := ["tower_fx"]

# ─────────────────────────────── HOST ───────────────────────────────

## ─── A BASE DO DIFERENCIAL MUDOU (2026-09-06) ─── Até aqui a diferença era montada…
## ver docs/notas/net__net_snapshot_delta.md#bloco-5

## Teto de segurança: keyframe a cada N envios mesmo com base confirmada. 0 =
## desligado, que é o padrão agora — com base confirmada + validação no
## cliente, keyframe periódico é só um pacote gordo à toa.
var _keyframe_stride: int
var _ticks_since_keyframe: int = 0

func _init(keyframe_stride: int = 0, history_depth: int = _CLIENT_HISTORY_DEPTH) -> void:
	_keyframe_stride = maxi(0, keyframe_stride)
	_history_depth = maxi(_CLIENT_HISTORY_DEPTH, history_depth)

## net_id -> tropa, do jeito que build_packet e o pacer precisam guardar.
static func troops_map(full: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	for troop in full.get(_TROOPS_KEY, []):
		if typeof(troop) == TYPE_DICTIONARY:
			out[int(troop.get(_NET_ID_KEY, 0))] = troop
	return out

## HOST: `full` é o retrato inteiro de agora (build_snapshot()); `seq` é o número…
## ver docs/notas/net__net_snapshot_delta.md#build-packet
func build_packet(full: Dictionary, seq: int = 0, base: Dictionary = {}) -> Dictionary:
	_ticks_since_keyframe += 1
	var troops: Array = full.get(_TROOPS_KEY, [])
	var last_sent: Dictionary = base.get("full", {})
	var last_sent_troops: Dictionary = base.get("troops", {})
	var periodic: bool = _keyframe_stride > 0 and _ticks_since_keyframe >= _keyframe_stride
	if last_sent.is_empty() or periodic:
		_ticks_since_keyframe = 0
		var packet: Dictionary = full.duplicate(false)
		packet["is_keyframe"] = true
		packet[_SEQ_KEY] = seq
		packet[_BASE_KEY] = 0
		return packet
	var changed: Dictionary = {}
	var sub_changed: Dictionary = {}
	for key in full:
		if key == _TROOPS_KEY:
			continue
		if key in _SUBDIFF_KEYS:
			var sub := _build_sub_diff(full[key], last_sent.get(key))
			if not sub.is_empty():
				sub_changed[key] = sub
			continue
		if key in _ALWAYS_SEND_KEYS or full[key] != last_sent.get(key):
			changed[key] = full[key]
	var troops_changed: Array = []
	var seen_ids: Dictionary = {}
	for troop in troops:
		var id: int = int(troop.get(_NET_ID_KEY, 0))
		seen_ids[id] = true
		var prev: Variant = last_sent_troops.get(id)
		if typeof(prev) != TYPE_DICTIONARY:
			troops_changed.append(troop)  # tropa nova pro cliente — manda inteira
			continue
		var diff: Dictionary = {}
		for field in troop:
			if field == _NET_ID_KEY:
				continue
			if troop[field] != prev.get(field):
				diff[field] = troop[field]
		if not diff.is_empty():
			diff[_NET_ID_KEY] = id
			troops_changed.append(diff)
	var troops_removed: Array = []
	for id in last_sent_troops:
		if not seen_ids.has(id):
			troops_removed.append(id)
	return {
		"is_keyframe": false,
		_SEQ_KEY: seq,
		_BASE_KEY: int(base.get("seq", 0)),
		"changed": changed,
		"sub": sub_changed,
		"troops_changed": troops_changed,
		"troops_removed": troops_removed,
	}

## Diff por sub-chave de um dos _SUBDIFF_KEYS. "c" = sub-chaves que mudaram
## (valor novo inteiro), "r" = sub-chaves que sumiram (torre destruída).
## Dicionário vazio = nada mudou, o campo não entra no pacote.
func _build_sub_diff(now_value: Variant, prev_value: Variant) -> Dictionary:
	if typeof(now_value) != TYPE_DICTIONARY:
		return {}
	var now_dict: Dictionary = now_value
	var prev_dict: Dictionary = prev_value if typeof(prev_value) == TYPE_DICTIONARY else {}
	var sub_c: Dictionary = {}
	for sub_key in now_dict:
		if now_dict[sub_key] != prev_dict.get(sub_key):
			sub_c[sub_key] = now_dict[sub_key]
	var sub_r: Array = []
	for sub_key in prev_dict:
		if not now_dict.has(sub_key):
			sub_r.append(sub_key)
	if sub_c.is_empty() and sub_r.is_empty():
		return {}
	return {"c": sub_c, "r": sub_r}

# ─────────────────────────────── CLIENTE ───────────────────────────────

## CLIENTE: quais sub-chaves dos _SUBDIFF_KEYS chegaram DIFERENTES desde a última vez…
## ver docs/notas/net__net_snapshot_delta.md#dirty-sub
var dirty_sub: Dictionary = {}

## Devolve o que está sujo pra essa chave e ZERA o registro. `true` = tudo.
func take_dirty_sub(key: String) -> Variant:
	var out: Variant = dirty_sub.get(key, {})
	dirty_sub.erase(key)
	return out

func _mark_dirty_sub(key: String, sub_keys: Variant) -> void:
	# typeof em vez de `== true`: quando um delta já marcou sub-chaves, o valor guardado…
	# ver docs/notas/net__net_snapshot_delta.md#current
	var current: Variant = dirty_sub.get(key)
	if typeof(current) == TYPE_BOOL and bool(current):
		return
	if typeof(sub_keys) != TYPE_ARRAY and typeof(sub_keys) != TYPE_DICTIONARY:
		dirty_sub[key] = true
		return
	var bucket: Variant = dirty_sub.get(key, {})
	if typeof(bucket) != TYPE_DICTIONARY:
		bucket = {}
	for sub_key in sub_keys:
		bucket[sub_key] = true
	dirty_sub[key] = bucket

## CLIENTE: aplica `packet` (keyframe ou delta) em cima de `latest` — o último retrato…
## ver docs/notas/net__net_snapshot_delta.md#client-seq
var client_seq: int = 0

## CLIENTE: cópias do tabuleiro reconstruído nos últimos seqs aplicados.
## ver docs/notas/net__net_snapshot_delta.md#client-history
var _client_history: Dictionary = {}
## Fundo padrão; net_match passa stream_window_max + 6 (a história tem que cobrir a janela).
const _CLIENT_HISTORY_DEPTH := 12
var _history_depth: int = _CLIENT_HISTORY_DEPTH

## CLIENTE: este pacote pode ser aplicado em cima de algo que eu tenho?
## ver docs/notas/net__net_snapshot_delta.md#can-apply
func can_apply(packet: Dictionary) -> bool:
	if bool(packet.get("is_keyframe", false)):
		return true
	# Pacote sem numeração = host de build ANTIGA. Comportamento de antes
	# (aplica cegamente) em vez de recusar o retrato inteiro e travar a tela.
	if not packet.has(_SEQ_KEY):
		return true
	# Atrasado: já estou na frente dele. Aplicar seria andar pra trás.
	if int(packet.get(_SEQ_KEY, 0)) <= client_seq:
		return false
	var base_seq := int(packet.get(_BASE_KEY, 0))
	return base_seq == client_seq or _client_history.has(base_seq)

## Volta o estado reconstruído pra uma base guardada. Escreve NOS MESMOS
## dicionários (latest/latest_troops são referências que net_match.gd segura)
## em vez de trocá-los por outros.
func _rewind_to(base_seq: int, latest: Dictionary, latest_troops: Dictionary) -> void:
	var entry: Variant = _client_history.get(base_seq)
	if typeof(entry) != TYPE_DICTIONARY:
		return
	var saved: Dictionary = entry
	var saved_full: Dictionary = saved.get("full", {})
	var saved_troops: Dictionary = saved.get("troops", {})
	# CÓPIA PROFUNDA, não referência (bug meu, corrigido 2026-09-06): aplicar o…
	# ver docs/notas/net__net_snapshot_delta.md#bloco-12
	latest.clear()
	for key in saved_full:
		var value: Variant = saved_full[key]
		latest[key] = value.duplicate(true) if value is Dictionary or value is Array else value
	latest_troops.clear()
	for id in saved_troops:
		var troop: Variant = saved_troops[id]
		latest_troops[id] = troop.duplicate(true) if troop is Dictionary else troop

func _remember_client_state(latest: Dictionary, latest_troops: Dictionary) -> void:
	_client_history[client_seq] = {
		"full": latest.duplicate(true),
		"troops": latest_troops.duplicate(true),
	}
	if _client_history.size() <= _history_depth:
		return
	var keys: Array = _client_history.keys()
	keys.sort()
	for i in range(keys.size() - _history_depth):
		_client_history.erase(keys[i])

func apply_packet(packet: Dictionary, latest: Dictionary, latest_troops: Dictionary) -> Dictionary:
	# Diferencial montado em cima de uma base que já ficou pra trás: volta o
	# estado pra ela ANTES de aplicar (ver _client_history).
	var base_seq := int(packet.get(_BASE_KEY, 0))
	if base_seq > 0 and base_seq != client_seq:
		_rewind_to(base_seq, latest, latest_troops)
	client_seq = int(packet.get(_SEQ_KEY, client_seq))
	if bool(packet.get("is_keyframe", false)):
		latest.clear()
		for key in packet:
			if key == "is_keyframe":
				continue
			latest[key] = packet[key]
		latest_troops.clear()
		for troop in latest.get(_TROOPS_KEY, []):
			if typeof(troop) == TYPE_DICTIONARY:
				latest_troops[int(troop.get(_NET_ID_KEY, 0))] = troop
		# Keyframe reescreve o tabuleiro inteiro — tudo sujo.
		for key in _SUBDIFF_KEYS:
			_mark_dirty_sub(key, true)
		_client_history.clear()
		_remember_client_state(latest, latest_troops)
		return latest
	var changed: Dictionary = packet.get("changed", {})
	for key in changed:
		latest[key] = changed[key]
	# Campos que viajam por sub-chave (ver _SUBDIFF_KEYS / _build_sub_diff):
	# funde por cima do que já estava em `latest`, em vez de substituir o
	# campo inteiro.
	var sub: Dictionary = packet.get("sub", {})
	for key in sub:
		var entry: Dictionary = sub[key]
		var target: Variant = latest.get(key)
		if typeof(target) != TYPE_DICTIONARY:
			target = {}
		for sub_key in entry.get("c", {}):
			target[sub_key] = entry["c"][sub_key]
		for sub_key in entry.get("r", []):
			target.erase(sub_key)
		latest[key] = target
		_mark_dirty_sub(str(key), entry.get("c", {}))
	for entry in packet.get("troops_changed", []):
		if typeof(entry) != TYPE_DICTIONARY:
			continue
		var id: int = int(entry.get(_NET_ID_KEY, 0))
		var local: Dictionary = latest_troops.get(id, {})
		for field in entry:
			local[field] = entry[field]
		local[_NET_ID_KEY] = id
		latest_troops[id] = local
	for id in packet.get("troops_removed", []):
		latest_troops.erase(int(id))
	latest[_TROOPS_KEY] = latest_troops.values()
	_remember_client_state(latest, latest_troops)
	return latest

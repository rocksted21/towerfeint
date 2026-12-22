extends SceneTree
## Benchmark isolado (não faz parte do jogo, roda com `godot --headless --script`)
## pra testar SÓ UMA hipótese: será que NetSnapshotDelta.build_packet() ou o
## NetManager._encode() (var_to_str + gzip + base64) ficam mais lentos por
## chamada conforme o NÚMERO DE ENVIOS cresce (sinal de algum estado interno
## crescendo sem limite), mesmo com o tamanho do tabuleiro (torres/tropas)
## se mantendo dentro de uma faixa realista e ESTÁVEL turno a turno?
##
## Se o custo por chamada ficar achatado (não crescer com o nº de envios),
## a causa do lag progressivo relatado pelo usuário NÃO está neste pipeline
## de serialização — está em outro lugar (rede/Fusion de verdade, ou motor
## Godot em geral: nós/tweens/audio não liberados).
##
## ATUALIZAÇÃO 2026-09-03 — o ponto cego desta bancada: a primeira versão
## mandava "tower_fx": {} (VAZIO), e tower_fx é justamente o campo mais gordo
## do retrato de verdade — um registro por CanvasItem DE CADA TORRE, ou seja,
## um campo que CRESCE A CADA TORRE CONSTRUÍDA (ver
## net_match._capture_tower_fx). Era por isso que a bancada dava "tudo
## achatado" enquanto a partida real piorava turno a turno: ela media um
## tabuleiro que nunca engordava. Agora o tabuleiro falso monta um tower_fx
## do mesmo formato e do mesmo tamanho do real, e o TAMANHO do pacote (não só
## o tempo) é o número principal a olhar aqui.

const NetSnapshotDelta = preload("res://scripts/net/net_snapshot_delta.gd")

const TOTAL_SNAPSHOTS := 900       # ~90s a 10/s, ou ~30 "viradas" de 3s cada
const KEYFRAME_STRIDE := 30
const MAX_TOWERS := 28
## Quantos nós visuais cada torre registra em tower_fx. As cenas reais
## (scenes/torres/*.tscn) têm de 19 a 42 nós; depois do filtro de colisão
## (ver net_match._FX_SKIP_CLASSES) sobram ~2/3 deles.
const FX_NODES_PER_TOWER := 25
const TROOP_FLOOR := 6
const TROOP_CEIL := 45

var _rng := RandomNumberGenerator.new()
var _next_net_id := 1
var _troops: Array = []          # tropas "vivas" simuladas agora
var _towers: Dictionary = {}     # cell -> nivel, cresce até MAX_TOWERS e para

func _init() -> void:
	_rng.seed = 1234

	var delta := NetSnapshotDelta.new(KEYFRAME_STRIDE)
	# baseline pro cliente reconstruir (mesma coisa que net_match faz do lado dele)
	var client_latest: Dictionary = {}
	var client_latest_troops: Dictionary = {}

	var build_times_us: PackedInt64Array = []
	var encode_times_us: PackedInt64Array = []
	var decode_times_us: PackedInt64Array = []
	var compressed_sizes: PackedInt64Array = []
	var raw_sizes: PackedInt64Array = []
	var mismatches := 0

	print("tick,is_keyframe,troops,towers,build_us,encode_us,decode_us,raw_bytes,compressed_bytes")

	for tick in range(TOTAL_SNAPSHOTS):
		_advance_fake_board(tick)
		var full := _fake_build_snapshot(tick)

		var t0 := Time.get_ticks_usec()
		var packet := delta.build_packet(full)
		var t1 := Time.get_ticks_usec()

		var raw := var_to_str(packet).to_utf8_buffer()
		var compressed := raw.compress(FileAccess.COMPRESSION_GZIP)
		var b64 := Marshalls.raw_to_base64(compressed)
		var t2 := Time.get_ticks_usec()

		# lado cliente: decodifica + reconstrói o retrato inteiro, igual net_match faz
		var back := Marshalls.base64_to_raw(b64)
		var decompressed := back.decompress_dynamic(-1, FileAccess.COMPRESSION_GZIP)
		var parsed: Variant = str_to_var(decompressed.get_string_from_utf8())
		client_latest = delta.apply_packet(parsed, client_latest, client_latest_troops)
		var t3 := Time.get_ticks_usec()

		# CORREÇÃO, não só velocidade: o retrato que o cliente reconstruiu
		# tem que ser IDÊNTICO ao que o host montou. Vale em dobro desde o
		# diff por sub-chave (ver NetSnapshotDelta._SUBDIFF_KEYS): um campo
		# que viaja em pedaços é justamente o tipo de coisa que pode ficar
		# faltando pedaço sem ninguém perceber até a torre errada aparecer no
		# cliente. Compara o tabuleiro inteiro, tick a tick.
		if not _snapshot_matches(full, client_latest):
			mismatches += 1
			if mismatches <= 3:
				print("DIVERGENCIA host x cliente no tick %d" % tick)
		build_times_us.append(t1 - t0)
		encode_times_us.append(t2 - t1)
		decode_times_us.append(t3 - t2)
		raw_sizes.append(raw.size())
		compressed_sizes.append(compressed.size())

		if tick % 15 == 0:
			print("%d,%s,%d,%d,%d,%d,%d,%d,%d" % [
				tick, str(bool(packet.get("is_keyframe", false))),
				_troops.size(), _towers.size(),
				t1 - t0, t2 - t1, t3 - t2, raw.size(), compressed.size(),
			])

	_report("build_packet (us)", build_times_us)
	_report("encode var_to_str+gzip+base64 (us)", encode_times_us)
	_report("decode+apply no cliente (us)", decode_times_us)
	_report("raw bytes (var_to_str, antes do gzip)", raw_sizes)
	_report("compressed bytes (pós gzip+base64)", compressed_sizes)
	print("\n== correção ==\n  retratos divergentes host x cliente: %d de %d" % [mismatches, TOTAL_SNAPSHOTS])

	quit()

## O retrato reconstruído no cliente bate com o do host? "troops" é comparado
## por net_id (a ordem da lista não importa — o cliente remonta a partir de um
## dicionário), o resto campo a campo.
##
## Float é comparado com TOLERÂNCIA de propósito: var_to_str/str_to_var (ver
## NetManager._encode) escreve float com ~7 dígitos significativos, então
## 9.03281497955322 no host chega como 9.032815 no cliente. É perda de
## precisão do FORMATO, não erro do diff — e é bem menor que um pixel na tela
## (ver também NetMatchTuning.float_quantum, que arredonda de propósito).
const _FLOAT_TOLERANCE := 0.0005

func _snapshot_matches(full: Dictionary, client: Dictionary) -> bool:
	for key in full:
		if key == "troops":
			continue
		if not _value_matches(full[key], client.get(key)):
			return false
	var host_by_id: Dictionary = {}
	for troop in full.get("troops", []):
		host_by_id[int(troop.get("net_id", 0))] = troop
	var client_by_id: Dictionary = {}
	for troop in client.get("troops", []):
		client_by_id[int(troop.get("net_id", 0))] = troop
	return _value_matches(host_by_id, client_by_id)

func _value_matches(a: Variant, b: Variant) -> bool:
	var ta := typeof(a)
	if ta != typeof(b):
		return false
	if ta == TYPE_FLOAT:
		return absf(float(a) - float(b)) <= _FLOAT_TOLERANCE
	if ta == TYPE_VECTOR2:
		return (Vector2(a) - Vector2(b)).length() <= _FLOAT_TOLERANCE
	if ta == TYPE_ARRAY:
		var arr_a: Array = a
		var arr_b: Array = b
		if arr_a.size() != arr_b.size():
			return false
		for i in arr_a.size():
			if not _value_matches(arr_a[i], arr_b[i]):
				return false
		return true
	if ta == TYPE_DICTIONARY:
		var dict_a: Dictionary = a
		var dict_b: Dictionary = b
		if dict_a.size() != dict_b.size():
			return false
		for key in dict_a:
			if not dict_b.has(key) or not _value_matches(dict_a[key], dict_b[key]):
				return false
		return true
	return a == b

## Compara a média dos primeiros 20% dos envios com a média dos últimos 20% —
## é isso que decide "cresceu com o tempo" ou "ficou parado".
func _report(label: String, samples: PackedInt64Array) -> void:
	var n := samples.size()
	var slice := maxi(1, n / 5)
	var head_sum := 0.0
	var tail_sum := 0.0
	for i in range(slice):
		head_sum += samples[i]
	for i in range(n - slice, n):
		tail_sum += samples[i]
	var head_avg := head_sum / float(slice)
	var tail_avg := tail_sum / float(slice)
	var ratio := (tail_avg / head_avg) if head_avg > 0.0 else 0.0
	print("\n== %s ==" % label)
	print("  primeiros %d envios: média %.1f" % [slice, head_avg])
	print("  últimos   %d envios: média %.1f" % [slice, tail_avg])
	print("  razão fim/início: %.2fx%s" % [ratio, "  <-- CRESCEU" if ratio > 1.3 else ""])

## Simula o tabuleiro se movendo: torres sobem até MAX_TOWERS e param (igual
## um tabuleiro real, que enche e fica cheio); tropas nascem/morrem/marcham
## continuamente dentro de uma faixa 6..45 vivas ao mesmo tempo — não cresce
## sem limite, exatamente como um jogo real em que troop_movement._set_troops
## poda quem morre a cada frame.
func _advance_fake_board(tick: int) -> void:
	if _towers.size() < MAX_TOWERS and tick % 4 == 0:
		_towers[Vector2i(_towers.size() % 12, _towers.size() / 12)] = 1 + (tick % 3)
	# tropas mudam de posição/hp todo tick (igual marcha real)
	for troop in _troops:
		troop["x"] = float(troop["x"]) + _rng.randf_range(0.1, 0.4)
		if _rng.randf() < 0.05:
			troop["members"][0] = maxi(1, int(troop["members"][0]) - 1)
	# poda quem "morreu" (10% de chance por tick por tropa com hp baixo)
	_troops = _troops.filter(func(t): return not (int(t["members"][0]) <= 1 and _rng.randf() < 0.3))
	# repõe até a faixa realista
	while _troops.size() < TROOP_FLOOR:
		_troops.append(_make_fake_troop())
	if _troops.size() < TROOP_CEIL and _rng.randf() < 0.4:
		_troops.append(_make_fake_troop())

func _make_fake_troop() -> Dictionary:
	var id := _next_net_id
	_next_net_id += 1
	return {
		"net_id": id, "team": "blue" if id % 2 == 0 else "red", "lane": id % 6,
		"wide_offset": _rng.randf(), "x": _rng.randf_range(0.0, 20.0), "type": "skeleton",
		"members": [3], "attack_clock": 0.0, "recovery_scale": 1.0, "move_speed_scale": 1.0,
		"converge_jitter": 0.0, "attack_started": -1.0, "attack_impact_at": -1.0,
		"attack_facing": "side", "walk_started": 0.0,
		"visual_offset": Vector2(_rng.randf(), _rng.randf()), "visual_phase": 0,
		"visual_level": 1, "forge_troop": false, "buffs": [], "entered_board": true,
	}

## Mesmo FORMATO do net_match._capture_tower_fx: célula -> (caminho relativo
## do nó -> {v, e, a}). A cada tick UMA torre troca a animação de UM nó — o
## caso comum de verdade (o cultista de uma torre rezando, o caixão de outra
## abrindo), e exatamente o caso em que o diff antigo, tudo-ou-nada por chave
## de topo, remandava o estado de TODAS as torres.
func _fake_tower_fx(tick: int) -> Dictionary:
	var out: Dictionary = {}
	var cells: Array = _towers.keys()
	for i in cells.size():
		var entry: Dictionary = {}
		for n in FX_NODES_PER_TOWER:
			var path := "torre1/Nivel%d/parte%d/Sprite2D" % [1 + (n % 3), n]
			entry[path] = {"v": true, "a": "idle" if (i != tick % maxi(1, cells.size()) or n != tick % FX_NODES_PER_TOWER) else "attack"}
		out[cells[i]] = entry
	return out

func _fake_build_snapshot(tick: int) -> Dictionary:
	return {
		"freeze_seconds_left": 0.0, "freeze_total_seconds": 0.0, "freeze_kind": "",
		"freeze_focus": Vector2.ZERO, "beat": tick / 30, "beat_left": 3.0,
		"reveal_seconds_left": 0.0, "reveal_entries": [],
		"sfx": [], "animation_clock": float(tick) * 0.1, "map_event": {},
		"map_event_next_beat": {}, "capture_contest": {}, "blue_contest_bid": 0,
		"red_contest_bid": 0, "contest_bid_pulse_left": 0.0, "dual_confirm_kind": "",
		"dual_confirm_blue_ok": false, "dual_confirm_red_ok": false,
		"dual_confirm_seconds_left": 0.0, "floating_alerts": [], "hero_taunts": [],
		"world_taunts": [], "vfx": [], "blue_gold": 100 + tick, "red_gold": 100 + tick,
		"blue_core": 20, "red_core": 20, "blue_cell": Vector2i(4, 2), "red_cell": Vector2i(4, 5),
		"blue_path": [], "red_path": [], "status": "playing", "game_over": false,
		"hero_animation": {}, "hero_buff": {}, "blue_active": {}, "red_active": {},
		"blue_project": {}, "red_project": {}, "blue_paused_project": {}, "red_paused_project": {},
		"towers": _towers.duplicate(), "tower_levels": _towers.duplicate(),
		"tower_archetypes": {}, "tower_variants": {}, "captured_towers": {},
		"disabled_towers": {}, "capture_immune_towers": {}, "tower_footprint_owner": {},
		"tower_fx": _fake_tower_fx(tick), "troops": _troops.duplicate(true),
	}

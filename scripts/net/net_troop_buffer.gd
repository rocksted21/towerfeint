extends RefCounted
## (sem class_name de propósito, mesma regra de net_stream_pacer.gd: quem usa
## faz preload.)
## net_troop_buffer.gd — jitter buffer das tropas no CLIENTE, estampado no
## relógio do HOST (hora em que o retrato foi montado), não na chegada.
## ver docs/notas/net__net_troop_buffer.md#cabecalho

const TUNING: NetMatchTuning = preload("res://tuning/net_match_tuning.tres")

## Amostras guardadas por tropa. Na janela parada (6 retratos/s) o desenho não
## poda, então o teto é que segura o tamanho.
const _MAX_SAMPLES := 32

## Intervalo acima de N x o nominal = host parado de propósito ou engasgado
## além do que o buffer cobre. Não conta pro pico. ver docs/notas/net__net_troop_buffer.md#pico
const _GAP_OUTLIER := 3.0

## Amostra = [hora_host, x, wide_offset, charge_row, route_row, fileira, fileira_livre];
## NAN = sem o campo. ver docs/notas/net__net_troop_buffer.md#fileira-livre
var _tracks: Dictionary = {}
## Fileira de desenho de uma tropa CRUA do retrato (net_match liga em game._troop_visual_row).
## Sem ela o buffer não suaviza a fileira livre e tudo fica como antes.
var row_fn: Callable = Callable()
## Chegadas recentes (hora local) e o desvio chegada - hora_host de cada uma.
var _arrival_ms := PackedFloat64Array()
var _arrival_offset := PackedFloat64Array()
var _offset_min := 0.0
var _last_host_ms := -1.0
var _need_peak: float = TUNING.interp_delay_ms
var _peak_ms := -1
## Quanto o desenho está atrás do relógio LOCAL agora (desvio + atraso). Desliza.
var _behind := -1.0
var _last_advance_ms := -1

## Retratos por segundo que este buffer espera (a PLATEIA recebe menos que o
## convidado — ver net_match.setup e watch_snapshots_per_second).
var nominal_rate: float = TUNING.snapshots_per_second

## ─── só diagnóstico (HUD) ───
var gap_ms := 0.0
var late_ms := 0.0


## Um retrato APLICADO: vira uma amostra por tropa. `host_ms` < 0 = host de
## build antiga, sem estampa — cai na hora da chegada.
## ver docs/notas/net__net_troop_buffer.md#note-packet
func note_packet(host_ms: int, troops: Dictionary, now_ms: int) -> void:
	var t: float = float(host_ms) if host_ms >= 0 else float(now_ms)
	var offset: float = float(now_ms) - t
	_arrival_ms.append(float(now_ms))
	_arrival_offset.append(offset)
	var window: float = maxf(500.0, TUNING.interp_offset_window_ms)
	while _arrival_ms.size() > 1 and float(now_ms) - _arrival_ms[0] > window:
		_arrival_ms.remove_at(0)
		_arrival_offset.remove_at(0)
	_offset_min = offset
	for value in _arrival_offset:
		_offset_min = minf(_offset_min, value)
	late_ms = offset - _offset_min
	var nominal: float = 1000.0 / maxf(1.0, nominal_rate)
	var gap: float = t - _last_host_ms if _last_host_ms >= 0.0 else nominal
	_last_host_ms = t
	gap_ms = gap
	if gap <= 0.0 or gap > nominal * _GAP_OUTLIER:
		gap = nominal
	_decay_peak(now_ms)
	_need_peak = maxf(_need_peak, gap + late_ms)
	for id in troops:
		var src: Variant = troops[id]
		if typeof(src) != TYPE_DICTIONARY:
			continue
		var troop: Dictionary = src
		var sample := PackedFloat64Array([
			t,
			float(troop.get("x", 0.0)),
			float(troop.get("wide_offset", 0.5)),
			float(troop["charge_row"]) if troop.has("charge_row") else NAN,
			float(troop[TroopRunnerRoute.ROW]) if troop.has(TroopRunnerRoute.ROW) else NAN,
			float(row_fn.call(troop)) if row_fn.is_valid() else NAN,
			1.0 if row_fn.is_valid() and free_lane(troop) else 0.0,
		])
		var track: Array = _tracks.get(id, [])
		if track.is_empty():
			_tracks[id] = track
		else:
			var last: PackedFloat64Array = track.back()
			if last[0] > t:
				track.clear()  # relógio do host voltou (reconexão): recomeça a trilha
		track.append(sample)
		if track.size() > _MAX_SAMPLES:
			track.remove_at(0)
	for id in _tracks.keys():
		if not troops.has(id):
			_tracks.erase(id)


## Hora (no relógio do HOST) que o cliente desenha neste quadro. Chamar uma
## vez por quadro, antes de apply().
## ver docs/notas/net__net_troop_buffer.md#advance
func advance(now_ms: int) -> float:
	var target: float = _offset_min + target_delay_ms()
	if _behind < 0.0 or absf(target - _behind) > TUNING.interp_resync_ms:
		_behind = target
	elif _last_advance_ms >= 0:
		var step: float = float(now_ms - _last_advance_ms) * TUNING.interp_delay_slew
		_behind = move_toward(_behind, target, step)
	_last_advance_ms = now_ms
	return float(now_ms) - _behind


## Escreve na tropa a posição dela na hora `render_ms`. false = ainda sem trilha.
func apply(troop: Dictionary, id: int, render_ms: float) -> bool:
	var track: Array = _tracks.get(id, [])
	if track.is_empty():
		return false
	while track.size() > 2:
		var next: PackedFloat64Array = track[1]
		if next[0] > render_ms:
			break
		track.remove_at(0)
	var a: PackedFloat64Array = track[0]
	var b: PackedFloat64Array = a
	var alpha := 0.0
	if track.size() >= 2 and render_ms > a[0]:
		b = track[1]
		var span: float = b[0] - a[0]
		alpha = clampf((render_ms - a[0]) / span, 0.0, 1.0) if span > 0.0 else 1.0
	troop["x"] = lerpf(a[1], b[1], alpha)
	troop["wide_offset"] = lerpf(a[2], b[2], alpha)
	if not is_nan(b[3]):
		troop["charge_row"] = lerpf(b[3] if is_nan(a[3]) else a[3], b[3], alpha)
	elif not is_nan(b[4]):
		troop[TroopRunnerRoute.ROW] = lerpf(b[4] if is_nan(a[4]) else a[4], b[4], alpha)
	# FILEIRA LIVRE: descendo do platô, voltando pra casa ou entrando na caverna, `lane`
	# chegava crua a cada retrato (degrau de 15/s) e ADIANTADA em relação ao x desta
	# hora atrasada. A fileira de desenho das duas pontas vai pra `_net_row`, que
	# match_geometry._troop_visual_row lê primeiro. ver docs/notas/net__net_troop_buffer.md#fileira-livre
	# A tropa local (estado cru, ADIANTADO) também conta: entrou na volta antes de a
	# hora desenhada chegar lá, e sem isto a `lane` crua da volta vazava por 1-2 quadros.
	if a[6] > 0.5 or b[6] > 0.5 or (not is_nan(b[5]) and free_lane(troop)):
		troop["_net_row"] = lerpf(b[5] if is_nan(a[5]) else a[5], b[5], alpha)
	elif troop.has("_net_row"):
		troop.erase("_net_row")
	return true


## `lane` é fileira ABSOLUTA que anda sozinha nestes estados (a mesma lista de
## match_geometry._troop_visual_row + a volta da skill do herói).
static func free_lane(troop: Dictionary) -> bool:
	var intro := str(troop.get("intro", ""))
	if intro == "walking_in" or intro == "reviving":
		return true
	if str(troop.get("outro", "")) == "entering_cave":
		return true
	# = HeroSkills.KEY_RETURNING (string direta: hero_skills puxa meio jogo no preload).
	return bool(troop.get("hero_skill_returning", false))


## Atraso que o buffer QUER agora: o pior caso recente (intervalo + atraso
## da chegada) mais a folga, preso entre piso e teto.
func target_delay_ms() -> float:
	return clampf(
		_need_peak + TUNING.interp_margin_ms,
		TUNING.interp_delay_min_ms,
		TUNING.interp_delay_max_ms,
	)


## Atraso que o desenho está usando DE FATO (desliza até o alvo).
func delay_ms() -> float:
	return target_delay_ms() if _behind < 0.0 else _behind - _offset_min


func _decay_peak(now_ms: int) -> void:
	if _peak_ms >= 0:
		var fall: float = TUNING.interp_peak_decay_ms_per_second * float(now_ms - _peak_ms) / 1000.0
		_need_peak = maxf(0.0, _need_peak - fall)
	_peak_ms = now_ms

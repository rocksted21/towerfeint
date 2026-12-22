extends RefCounted
class_name MatchLoopProfiler
## match_loop_profiler.gd — cronômetro por passo do laço da partida (2026-09-10),
## pra achar quem come o frame no celular. Dormente por padrão: `active`
## falso faz `lap()` voltar na primeira linha. Liga pela bancada
## tools/PerfProbe.tscn (arg `prof=1`) ou pelo HUD de depuração.
## ver docs/notas/match__match_loop_profiler.md#cabecalho

static var active := false
const RECENT_FRAME_CAPACITY := 180

var _mark := 0
## Instante do `begin()` do quadro corrente — o total do laço é `_mark`
## (última marca) menos isto.
var _frame_start := 0
var _acc := {}
var _frames := 0
var _frame_acc: Dictionary = {}
var _current_frame_id := -1
var _recent_frame_samples: Array[Dictionary] = []

## Chamar no começo do passo que se quer medir.
func begin() -> void:
	if not active:
		return
	_finish_current_frame()
	_current_frame_id = Engine.get_process_frames()
	_mark = Time.get_ticks_usec()
	_frame_start = _mark
	_frames += 1

## Fecha o trecho desde a última marca e credita em `name`.
func lap(name: String) -> void:
	if not active:
		return
	var now := Time.get_ticks_usec()
	_record(name, now - _mark)
	_mark = now

## Pra trechos fora da sequência (o `_draw` roda quando o motor quer):
## `var t := prof.now()` ... `prof.add("draw:x", t)`.
func now() -> int:
	return Time.get_ticks_usec() if active else 0

func add(name: String, since: int) -> void:
	if not active:
		return
	_record(name, Time.get_ticks_usec() - since)


func _record(name: String, elapsed_usec: int) -> void:
	_acc[name] = int(_acc.get(name, 0)) + elapsed_usec
	_frame_acc[name] = int(_frame_acc.get(name, 0)) + elapsed_usec


func _finish_current_frame() -> void:
	if _current_frame_id < 0:
		return
	_recent_frame_samples.append({
		"frame_id": _current_frame_id,
		"timings_usec": _frame_acc.duplicate(),
		# LAÇO INTEIRO do quadro (begin -> última lap). É o número que se
		# compara com `quadro` na placa: o que sobra é custo FORA do laço.
		"total_usec": _mark - _frame_start,
	})
	if _recent_frame_samples.size() > RECENT_FRAME_CAPACITY:
		_recent_frame_samples.pop_front()
	_frame_acc.clear()
	_current_frame_id = -1


func reset_recent() -> void:
	_recent_frame_samples.clear()
	_frame_acc.clear()
	_current_frame_id = -1


## Mediana do laço inteiro (ms) na janela recente — 0 sem frames completos.
func median_total_ms(frame_count: int = RECENT_FRAME_CAPACITY) -> float:
	var count: int = mini(maxi(frame_count, 0), _recent_frame_samples.size())
	if count == 0:
		return 0.0
	var totals: Array[int] = []
	for index in range(_recent_frame_samples.size() - count, _recent_frame_samples.size()):
		totals.append(int(_recent_frame_samples[index].get("total_usec", 0)))
	totals.sort()
	return float(totals[totals.size() / 2]) / 1000.0


## Retorna o perfil dos mesmos IDs de frame usados pela janela recente da MemProbe.
## Os blocos detalhados podem se sobrepor aos blocos maiores (ex.: targeting
## acontece dentro de troops:move); portanto os valores não devem ser somados.
func snapshot_recent(frame_count: int = RECENT_FRAME_CAPACITY, top: int = 16) -> Dictionary:
	var count: int = mini(maxi(frame_count, 0), _recent_frame_samples.size())
	var first: int = _recent_frame_samples.size() - count
	var totals: Dictionary = {}
	var frame_ids: Array[int] = []
	for index in range(first, _recent_frame_samples.size()):
		var sample: Dictionary = _recent_frame_samples[index]
		frame_ids.append(int(sample.get("frame_id", -1)))
		var timings: Dictionary = sample.get("timings_usec", {})
		for key in timings:
			totals[key] = int(totals.get(key, 0)) + int(timings[key])
	if count == 0:
		return {"text": "PROF janela sem frames completos", "frame_ids": frame_ids}
	var rows: Array = []
	for key in totals:
		rows.append([str(key), int(totals[key])])
	rows.sort_custom(func(a, b): return a[1] > b[1])
	var text := "PROF janela=%d frames completos, ms/frame por bloco (blocos podem se sobrepor):" % count
	for index in mini(maxi(top, 0), rows.size()):
		text += "\n   %6.2f ms  %s" % [float(rows[index][1]) / count / 1000.0, rows[index][0]]
	return {"text": text, "frame_ids": frame_ids}

## Média por frame de cada trecho, do maior pro menor. Zera depois.
func report(top: int = 12) -> String:
	if _frames == 0:
		return "PROF sem frames"
	var rows := []
	var total := 0
	for k in _acc:
		rows.append([k, int(_acc[k])])
		total += int(_acc[k])
	rows.sort_custom(func(a, b): return a[1] > b[1])
	var text := "PROF %d frames, %.2f ms/frame medidos:" % [_frames, float(total) / _frames / 1000.0]
	for i in mini(top, rows.size()):
		text += "\n   %6.2f ms  %s" % [float(rows[i][1]) / _frames / 1000.0, rows[i][0]]
	_acc.clear()
	_frames = 0
	return text

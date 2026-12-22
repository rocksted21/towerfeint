extends Node
## damage_probe.gd — SONDA DE DANO da reta final da partida (2026-09-14, pedido
## do usuário: "debug de dano de tropas e torres, todo dano vai ficar no output,
## mas só começa quando falta 3 minutos pra acabar a partida — é nessa hora que
## o jogo não avança, tudo morre"). Só MEDE: não muda regra nenhuma, igual à
## MemProbe. Nunca liga no jogo exportado.
## ver docs/notas/ui__debug__damage_probe.md#cabecalho
const TUNING: ComebackLaneTuning = preload("res://tuning/comeback_lane_tuning.tres")
const Report := preload("res://scripts/ui/debug/damage_probe_report.gd")

## A torneira abre quando faltar ISTO pro teto de tempo da partida.
const WINDOW_SECONDS := 180.0
## De quantos em quantos segundos sai a linha de resumo.
const SUMMARY_INTERVAL := 10.0
## Freio: um print por golpe numa debandada de 60 tropas afoga o output e mexe
## no fps — justamente o quadro que a sonda foi feita pra observar. O que passar
## disso num segundo é contado e aparece no resumo como "linhas engolidas".
const MAX_LINES_PER_SECOND := 120
## Resposta de before() com a sonda dormindo: Dictionary const é read-only e
## compartilhado, então não aloca nada no caminho quente.
const IDLE := {}

var _enabled := false
## Janela aberta (faltam <= WINDOW_SECONDS e a partida está correndo).
var _armed := false
var _elapsed := 0.0
var _remaining := 0.0
var _summary_accum := 0.0
var _second_ms := 0
var _lines_this_second := 0
var _dropped := 0
## fonte -> dano aplicado no acumulado da janela.
var _totals: Dictionary = {}
var _kills: Dictionary = {"blue": 0, "red": 0}
## Carimbo que TowerDamage deixa no frame: dá o nome bonito da torre sem
## depender da pilha de chamadas.
var _tower_stamp: Dictionary = {}
var _game: Node2D = null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	# Mesma regra do MatchDebug/MemProbe: em release a sonda não existe.
	_enabled = OS.is_debug_build()


func armed() -> bool:
	return _armed


## Uma chamada por frame, do match_loop, junto do tick do teto de tempo (mesmo
## relógio, mesmo motivo: é ele que decide a hora).
func tick(game: Node2D) -> void:
	if not _enabled:
		return
	_game = game
	_elapsed = game._match_elapsed_seconds()
	var remaining: float = maxf(TUNING.match_time_limit_seconds - _elapsed, 0.0)
	# Relógio andou pra trás = partida nova (ou atalho de debug de batida):
	# fecha a janela e zera os acumulados.
	if remaining > _remaining + 5.0:
		_reset()
	_remaining = remaining
	if game.game_over:
		if _armed:
			_flush_summary()
			print("[DMG] janela fechada — partida encerrada.")
			_armed = false
		return
	if not _armed:
		if remaining > WINDOW_SECONDS:
			return
		_open()
	_summary_accum += get_process_delta_time()
	if _summary_accum >= SUMMARY_INTERVAL:
		_summary_accum = 0.0
		_flush_summary()


func _open() -> void:
	_armed = true
	_summary_accum = 0.0
	print("[DMG] janela ABERTA: faltam %s pro fim. Todo dano de tropa e torre sai daqui pra baixo." % Report.mmss(_remaining))


func _reset() -> void:
	_armed = false
	_totals.clear()
	_kills = {"blue": 0, "red": 0}
	_dropped = 0
	_summary_accum = 0.0


## TowerDamage chama no fim de _tower_damage: o próximo golpe deste frame é
## desta torre. Vale só pro frame — um carimbo velho nunca é usado.
func note_tower_source(hero: String, slot: String, level: int, cell: Vector2i, team: String) -> void:
	if not _armed:
		return
	_tower_stamp = {
		"frame": Engine.get_process_frames(),
		"label": Report.tower_label(hero, slot, level, cell, team),
	}


## Foto do grupo ANTES do golpe. Com a sonda dormindo devolve IDLE e o funil de
## dano não paga nada além de uma chamada.
func before(troop: Dictionary) -> Dictionary:
	if not _armed:
		return IDLE
	return {"hp": _group_hp(troop), "alive": _alive(troop)}


## O golpe entrou. `requested` é o que o atacante pediu; o que ENTROU sai da
## diferença de HP, então overkill não vira número inflado (mesma conta do
## número que sobe da cabeça).
func note_troop_hit(troop: Dictionary, requested: int, snapshot: Dictionary, kind: String) -> void:
	if not _armed or snapshot.is_empty():
		return
	var hp_before := int(snapshot.get("hp", 0))
	var alive_before := int(snapshot.get("alive", 0))
	var hp_after := _group_hp(troop)
	var alive_after := _alive(troop)
	var applied := maxi(hp_before - hp_after, 0)
	var source := _source_label()
	var bucket := _bucket(source)
	_totals[bucket] = int(_totals.get(bucket, 0)) + applied
	var dead := alive_before - alive_after
	if dead > 0:
		var team := str(troop.get("team", ""))
		_kills[team] = int(_kills.get(team, 0)) + dead
	_emit(Report.hit_line(_clock(), source, troop, requested, applied,
		hp_before, hp_after, alive_before, alive_after, kind))


## Golpe que a defesa (escudo, armadura, célula do herói) engoliu inteiro.
func note_absorbed(troop: Dictionary, requested: float) -> void:
	if not _armed:
		return
	_emit(Report.absorbed_line(_clock(), _source_label(), troop, _alive(troop), requested))


## Grupo encostou no núcleo inimigo.
func note_core_hit(team: String, amount: int, left: int) -> void:
	if not _armed:
		return
	_totals["núcleo"] = int(_totals.get("núcleo", 0)) + amount
	_emit(Report.core_line(_clock(), team, amount, left))


func _clock() -> String:
	return Report.clock(_elapsed, _remaining)


## Quem bateu: o carimbo da torre ou, sem ele, o arquivo:função de quem chamou
## o funil (get_stack só responde rodando pelo editor; sem depurador a linha
## sai como "?" e o resto do log continua valendo).
##
## O carimbo é de UM golpe só (2026-09-14): valendo o frame inteiro, ele
## grudava em todo dano que entrasse depois no mesmo quadro e o log acusava
## torre batendo na tropa do PRÓPRIO time (era o veneno, o melee da tropa ou o
## estouro de morte usando o carimbo alheio). Consumido aqui, some.
func _source_label() -> String:
	if int(_tower_stamp.get("frame", -1)) == Engine.get_process_frames():
		var label := str(_tower_stamp.get("label", "TORRE"))
		_tower_stamp.clear()
		return label
	for frame in get_stack():
		var file := str(frame.get("source", "")).get_file()
		var function := str(frame.get("function", ""))
		if file == "damage_probe.gd" or function.begins_with("_damage_group") or function == "note_troop_hit":
			continue
		return "%s:%s:%d" % [file.get_basename(), function, int(frame.get("line", 0))]
	return "?"


## Gaveta do resumo: agrupa o ruído de arquivo:linha em TORRE / TROPA / ULT.
func _bucket(source: String) -> String:
	if source.begins_with("TORRE"):
		return "torre"
	if source.contains("ultimate"):
		return "ultimate"
	if source.contains("tower"):
		return "torre"
	if source.contains("troop") or source.contains("slime") or source.contains("orc"):
		return "tropa"
	return "outro"


func _emit(line: String) -> void:
	var now: int = Time.get_ticks_msec()
	if now - _second_ms >= 1000:
		_second_ms = now
		_lines_this_second = 0
	_lines_this_second += 1
	if _lines_this_second > MAX_LINES_PER_SECOND:
		_dropped += 1
		return
	print(line)


func _flush_summary() -> void:
	if _game == null:
		return
	var alive := {"blue_groups": 0, "blue_bodies": 0, "red_groups": 0, "red_bodies": 0}
	for troop in _game.troops:
		var count := _alive(troop)
		if count <= 0:
			continue
		var prefix := "blue" if str(troop.get("team", "")) == "blue" else "red"
		alive["%s_groups" % prefix] = int(alive["%s_groups" % prefix]) + 1
		alive["%s_bodies" % prefix] = int(alive["%s_bodies" % prefix]) + count
	print(Report.summary_line(_clock(), _totals, _kills, alive,
		int(_game.blue_core), int(_game.red_core), _dropped))
	_dropped = 0


## HP da tropa, na escala interna de dano (x10, ver DAMAGE_SCALE em
## TroopCombatDamage) — é o mesmo número que sobe da cabeça da tropa.
func _group_hp(troop: Dictionary) -> int:
	return maxi(int(troop.get("hp", 0)), 0)


func _alive(troop: Dictionary) -> int:
	return 1 if int(troop.get("hp", 0)) > 0 else 0

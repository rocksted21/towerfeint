extends RefCounted
## hero_home_task_open.gd — SEM DEFESA (2026-10-03): quanto tempo AINDA dá pra sair agora contra
## cada torre de quem medita preso e o golpe chegar antes de ele poder DEFENDER. É a janela do
## +MANA menos o tempo do golpe (aviso + caminho + carga, até o último toque de DEFESA). 4 Hz.
## ver docs/notas/heroes__base__hero_home_task.md#sem-defesa
const Exposure = preload("res://scripts/rituals/hero_ai/hero_ai_exposure.gd")
const REFRESH_MS := 250

var game: Node2D
var _exposure = null
## time -> {torre: segundos do toque até o último instante de DEFESA, se o rival sair agora}.
var _deadline := {"blue": {}, "red": {}}
var _next_ms := {"blue": 0, "red": 0}


func _init(match_node: Node2D) -> void:
	game = match_node
	_exposure = Exposure.new(match_node)


## Segundos que ainda dá pra sair e pegar `cell` de `team` (meditando) sem defesa; <= 0 = já não dá.
func left(team: String, cell: Vector2i) -> float:
	var window: float = _exposure.window_seconds(team)
	if window <= 0.0:
		return 0.0
	_refresh(team)
	var deadline: Variant = _deadline[team].get(cell)
	return 0.0 if deadline == null else window - float(deadline)


## Alguma torre de `team` ainda pega sem defesa? (a carta ATAQUE/SABOTAR do rival pulsa só aí)
func any(team: String) -> bool:
	if _exposure.window_seconds(team) <= 0.0:
		return false
	_refresh(team)
	for cell in _deadline[team]:
		if left(team, cell) > 0.0:
			return true
	return false


## Relê o tempo do golpe por torre (caminho do herói rival até ela + carga), no máximo a 4 Hz.
func _refresh(team: String) -> void:
	var now: int = Time.get_ticks_msec()
	if now < int(_next_ms[team]):
		return
	_next_ms[team] = now + REFRESH_MS
	var foe := "red" if team == "blue" else "blue"
	var out := {}
	for cell in game.towers:
		if str(game.towers[cell]) != team:
			continue
		var timing: Dictionary = _exposure.estimate(cell, foe)
		if not timing.is_empty():
			out[cell] = float(timing.defense_deadline_seconds)
	_deadline[team] = out

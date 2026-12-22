extends RefCounted
## match_start_call.gd — A ABERTURA DE TODA PARTIDA (2026-09-28): o filminho da
## tropa derrubando o núcleo + a setona numa casa livre da zona de construção,
## junto da placa da 1ª torre. NÃO para o mundo; some quando os DOIS lados
## ergueram a 1ª torre. Quem desenha é CombatDemoFilm / CoreArrowMarker.
## ver docs/notas/ui__first_match__match_start_call.md#cabecalho

const TUNING: FirstMatchCoachTuning = preload("res://tuning/first_match_coach_tuning.tres")
const LazyArt = preload("res://scripts/data/lazy_art.gd")
## "Os dois já ergueram?" varre game.towers: a cada meio segundo, nunca por quadro.
const SCAN_MS := 500

var coach = null
var _both_built := false
var _next_scan_ms := 0
## Primeiro quadro com o tabuleiro aberto (0 = ainda na entrada).
var _ready_ms := 0


func _init(owner) -> void:
	coach = owner
	# A tropa do filme carrega no boot da partida, não no 1º quadro do aviso.
	if enabled() and TUNING.start_film_window:
		LazyArt.scene(CombatDemoFilm.TROOP_SCENE_PATH)


## Liga nesta partida? A aula tem o filminho dela (etapa "spawn"), e o
## veterano da partida de ensino nem vê a camada.
func enabled() -> bool:
	return TUNING.enabled and TUNING.film_enabled and TUNING.start_film_enabled \
		and not MatchConfig.first_match_coached and not MatchConfig.teaching_as_veteran()


## Todo quadro, via FirstMatchCoach.tick (host e cliente).
func tick() -> void:
	if _both_built or not enabled():
		return
	var game = coach.game
	if game == null or game.game_over:
		return
	var now := Time.get_ticks_msec()
	if _ready_ms == 0 and _board_open(game):
		_ready_ms = now
	if now < _next_scan_ms:
		return
	_next_scan_ms = now + SCAN_MS
	var mine: String = game._local_build_team()
	var foe: String = "red" if mine == "blue" else "blue"
	if _has_tower(game, mine) and _has_tower(game, foe):
		_both_built = true


## A abertura está no ar? Escolhendo casa/torre ela sai da frente e volta depois.
func opening_active() -> bool:
	return _live() and not _choosing(coach.game)


## A janelinha preta do filme — desligada desde 09-29 (start_film_window).
func film_active() -> bool:
	return TUNING.start_film_window and opening_active()


## A setona na casa livre: só enquanto a placa ainda pede a 1ª torre, com o anel fechado.
func marker_active() -> bool:
	if not TUNING.start_marker_enabled or not _live() or not coach.build_call_active():
		return false
	var game = coach.game
	return game.board_ring != null and game.board_ring.active() and not game.board_ring.is_open() \
		and game.selected_action.is_empty()


func _live() -> bool:
	if _both_built or _ready_ms == 0 or not enabled():
		return false
	var game = coach.game
	if game == null or game.game_over:
		return false
	var since: float = float(Time.get_ticks_msec() - _ready_ms) / 1000.0
	if since < TUNING.start_film_delay:
		return false
	return TUNING.start_film_max_seconds <= 0.0 or since - TUNING.start_film_delay < TUNING.start_film_max_seconds


## A entrada (VS/baú do Turno Zero) já saiu da frente?
func _board_open(game) -> bool:
	var tz = game.turn_zero_system
	if tz == null or tz.phase in ["done", "off"]:
		return true
	return tz.phase == "prep" and tz.opening_cleared()


## O jogador está escolhendo onde/o quê (anel, menu, mira)?
func _choosing(game) -> bool:
	if game.board_ring != null and game.board_ring.is_open():
		return true
	if game.tower_menu != null and game.tower_menu.visible:
		return true
	return (game.touch_place_aim != null and game.touch_place_aim.armed()) \
		or (game.target_verb_aim != null and game.target_verb_aim.armed())


## `team` já tem torre ERGUIDA? (a Forja neutra/capturada não conta)
func _has_tower(game, team: String) -> bool:
	for cell in game.towers:
		if str(game.towers[cell]) == team and cell != game.neutral_tower_cell \
				and not game.captured_towers.has(cell):
			return true
	return false

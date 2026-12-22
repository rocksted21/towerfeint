extends RefCounted
## hero_skill_martyr.gd — a SKILL do VOSSAN, o MÁRTIR (2026-09-30): ele desce até a tropa ALIADA
## mais forte, para atrás dela e unge; ela ganha uma AURÉOLA e, quando morrer, levanta UMA vez
## ali mesmo com metade da vida (a volta mora em scripts/troops/martyr_rise.gd).
## Quem faz ele descer é hero_skills.gd. Preload, não class_name.
## ver docs/notas/heroes__hero_skill_martyr.md#cabecalho
const TUNING = preload("res://tuning/hero_skill_tuning.tres")
const MarksScript = preload("res://scripts/heroes/hero_martyr_marks.gd")
## Na tropa ungida: time de quem ungiu. Viaja no retrato; martyr_rise.gd lê na morte.
const KEY_BLESSED := "martyr_team"
## Na tropa que JÁ levantou: nunca mais é ungida (uma volta por corpo).
const KEY_RISEN := "martyr_risen"
## Na tropa-herói: net_id do alvo (o cliente desenha o fio por ele).
const KEY_TARGET := "martyr_target_id"

var game: Node2D
var hub
var fail := ""
## time -> a tropa aliada que ele vai ungir (referência de game.troops).
var _target := {"blue": {}, "red": {}}
## time -> "" / "approach" (andando até ela) / "cast" (ungindo no lugar).
var _phase := {"blue": "", "red": ""}
var _deadline := {"blue": 0.0, "red": 0.0}
var _cast_until := {"blue": 0.0, "red": 0.0}
var _scan_left := 0.0
var _marks: Node2D = null


func _init(match_node: Node2D, skills) -> void:
	game = match_node
	hub = skills


static func is_blessed(troop: Dictionary) -> bool:
	return troop.has(KEY_BLESSED)


## HOST: escolhe a aliada mais forte e manda o Vossan até as costas dela.
func use(team: String) -> bool:
	fail = ""
	var target := _strongest_ally(team, -1)
	if target.is_empty():
		fail = "Sem tropa aliada pra ungir."
		return false
	var band := TroopBandLock.home(target)
	var troop: Dictionary = hub.send(team, band, _meet_x(team, target, band), "martyr")
	if troop.is_empty():
		return false
	_target[team] = target
	_phase[team] = "approach"
	_deadline[team] = float(game.animation_clock) + float(TUNING.martyr_approach_max_seconds)
	troop[KEY_TARGET] = int(target.get("net_id", 0))
	game.status = "%s vai ungir uma tropa!" % game._team_name(team)
	return true


## Onde ele para: `martyr_reach_cells` atrás da aliada, do lado de casa.
func _stand_x(team: String, target: Dictionary) -> float:
	var reach := float(TUNING.martyr_reach_cells)
	var x := float(target.get("x", 0.0))
	return clampf(x - reach if team == "blue" else x + reach, 0.0, float(game.COLS))


## Onde parar DESCENDO: ela anda pra frente enquanto ele desce (mesma conta do _meet_x do tambor).
func _meet_x(team: String, target: Dictionary, band: float) -> float:
	var ts = game.troop_system
	var speed := 0.0
	if not ts._is_engaged(target) and not ts._troop_is_attacking(target):
		speed = float(ts._troop_stats(target).get("move_speed", game.TROOP_SPEED)) * float(target.get("move_speed_scale", 1.0))
	var ahead := 1.0 if team == "blue" else -1.0
	var stand := _stand_x(team, target)
	for i in 2:
		stand = _stand_x(team, target) + ahead * speed * hub.walk_seconds(team, band, stand)
	return clampf(stand, 0.0, float(game.COLS))


## Até onde ele pode avançar (via hub, todo quadro): até as costas da aliada; ungindo, fica.
func follow_limit(troop: Dictionary) -> float:
	var team := str(troop.get("team", ""))
	var target: Dictionary = _target.get(team, {})
	if target.is_empty() or bool(troop.get("hero_skill_cast", false)) or game.troop_system._group_count(target) <= 0:
		return float(troop.get("x", 0.0))
	return _stand_x(team, target)


## Todo quadro (host e cliente). Chegada é O(1) por time; a lista de auréolas renova a 0,5 s.
func tick(delta: float) -> void:
	var client: bool = game.net_match != null and game.net_match.is_client()
	var now := float(game.animation_clock)
	for team in ["blue", "red"]:
		var hero: Dictionary = game.hero_lane_unit.unit(team)
		var active: bool = not hero.is_empty() and str(hero.get("hero_skill", "")) == "martyr" \
				and int(hero.get("hp", 0)) > 0 and not bool(hero.get("hero_skill_returning", false))
		if not active:
			_target[team] = {}
			_phase[team] = ""
			continue
		if client:
			_target[team] = game.net_match._client_troops_by_id.get(int(hero.get(KEY_TARGET, 0)), {})
			continue
		_step(team, hero, now)
	_scan_left -= delta
	if _scan_left > 0.0:
		return
	_scan_left = float(TUNING.drum_scan_seconds)
	_sync_marks()


## HOST: a máquina de um Vossan em campo (andando -> ungindo -> volta).
func _step(team: String, hero: Dictionary, now: float) -> void:
	match str(_phase[team]):
		"approach":
			var target: Dictionary = _target[team]
			if target.is_empty() or not _blessable(target, team):
				target = _strongest_ally(team, MarchBand.band_index_for(TroopBandLock.home(hero)))
				_target[team] = target
			if target.is_empty() or now > float(_deadline[team]):
				_end(team, hero)
				return
			hero[KEY_TARGET] = int(target.get("net_id", 0))
			var gap := absf(float(hero.get("x", 0.0)) - float(target.get("x", 0.0)))
			if hub.arrived(hero) and gap <= float(TUNING.martyr_reach_cells) + 0.35:
				target[KEY_BLESSED] = team
				target["martyr_hp_ratio"] = hub.PROGRESSION.martyr_hp_ratio(hub.used_level(team), float(TUNING.martyr_rise_hp_ratio))
				game.status = "%s ungiu um mártir!" % game._team_name(team)
				_phase[team] = "cast"
				_cast_until[team] = now + float(TUNING.martyr_cast_seconds)
				hero["hero_skill_cast"] = true
		"cast":
			if now >= float(_cast_until[team]):
				_end(team, hero)
		_:
			_end(team, hero)


func _end(team: String, hero: Dictionary) -> void:
	_phase[team] = ""
	_target[team] = {}
	# O fio não fica grudado nele na volta (mesma limpeza do tambor/chamado).
	hero.erase(KEY_TARGET)
	hub.finish(team)


## Dá pra ungir: aliada viva no tabuleiro, não herói/torre marchando/encantada, e nunca ungida
## nem já levantada.
func _blessable(troop: Dictionary, team: String) -> bool:
	if not hub.eligible(team, troop) or not hub.in_chosen_lane(team, troop):
		return false
	if str(troop.get("team", "")) != team or troop.has("hero_lane_team") or troop.has("tower_march_cell"):
		return false
	if troop.has("charm_from") or troop.has(KEY_BLESSED) or bool(troop.get(KEY_RISEN, false)):
		return false
	if game.troop_system._group_count(troop) <= 0:
		return false
	if str(troop.get("intro", "")) != "" or str(troop.get("outro", "")) != "":
		return false
	var x := float(troop.get("x", -1.0))
	return x >= 0.0 and x <= float(game.COLS)


## A ALIADA MAIS FORTE: maior nível; empate = mais vida agora; depois a mais avançada.
## `band` >= 0 restringe à faixa (troca de alvo no caminho).
func _strongest_ally(team: String, band: int) -> Dictionary:
	var best: Dictionary = {}
	var best_key := Vector3(-INF, -INF, -INF)
	for troop in game.troops:
		if not _blessable(troop, team):
			continue
		if band >= 0 and game.wide_central_lane and MarchBand.band_index_for(TroopBandLock.home(troop)) != band:
			continue
		var x := float(troop.get("x", 0.0))
		var progress := x if team == "blue" else float(game.COLS) - x
		var key := Vector3(float(troop.get("visual_level", 1)), float(troop.get("hp", 0)), progress)
		if key > best_key:
			best_key = key
			best = troop
	return best


## HOST, chamado por martyr_rise.gd na hora da morte: a coluna de luz desce no corpo (o cliente
## vê a mesma coluna quando a tropa levantada chega no retrato, ver _sync_marks).
func announce_rise(world_pos: Vector2) -> void:
	_ensure_marks()
	_marks.pillar_at(world_pos)


## A camada (fio até o alvo, auréola nas ungidas, coluna de luz em quem levanta). Host e
## cliente leem as mesmas chaves da tropa, que viajam no retrato.
func _sync_marks() -> void:
	var client: bool = game.net_match != null and game.net_match.is_client()
	var blessed: Array = []
	var rising: Array = []
	for troop in game.troops:
		if troop.has(KEY_BLESSED) and game.troop_system._group_count(troop) > 0:
			blessed.append(troop)
		elif client and bool(troop.get(KEY_RISEN, false)) and str(troop.get("intro", "")) == "reanim":
			rising.append(troop)
	var aims: Array = []
	for team in ["blue", "red"]:
		var target: Dictionary = _target[team]
		if not target.is_empty() and not game.hero_lane_unit.unit(team).is_empty():
			aims.append({"team": team, "target": target})
	var idle: bool = _marks == null or not is_instance_valid(_marks) or not _marks.busy()
	if blessed.is_empty() and rising.is_empty() and aims.is_empty() and idle:
		if _marks != null and is_instance_valid(_marks):
			_marks.queue_free()
		_marks = null
		return
	_ensure_marks()
	_marks.blessed = blessed
	_marks.aims = aims
	for troop in rising:
		_marks.pillar_on(troop)


func _ensure_marks() -> void:
	if _marks == null or not is_instance_valid(_marks):
		_marks = MarksScript.new()
		_marks.setup(game)
		game.add_child(_marks)

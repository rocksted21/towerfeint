extends RefCounted
## hero_skill_bark.gd — a SKILL da NATUREZA, a CASCA (2026-10-02): a Guardiã desce até a aliada
## mais avançada, priorizando combate, para atrás dela e veste a CASCA; todo ataque que
## ela LEVA devolve `bark_reflect` de dano a quem bateu (o reflexo mora em bark_thorns.gd).
## Molde do MÁRTIR. Quem faz ela descer é hero_skills.gd. Preload, não class_name.
## ver docs/notas/heroes__hero_skill_bark.md#cabecalho
const TUNING = preload("res://tuning/hero_skill_tuning.tres")
const MarksScript = preload("res://scripts/heroes/hero_bark_marks.gd")
const Thorns = preload("res://scripts/troops/bark_thorns.gd")
## Na tropa-herói: net_id do alvo (o cliente desenha o fio por ele).
const KEY_TARGET := "bark_target_id"

var game: Node2D
var hub
var fail := ""
## time -> a tropa aliada que ela vai encascar (referência de game.troops).
var _target := {"blue": {}, "red": {}}
## time -> "" / "approach" (andando até ela) / "cast" (vestindo no lugar).
var _phase := {"blue": "", "red": ""}
var _deadline := {"blue": 0.0, "red": 0.0}
var _cast_until := {"blue": 0.0, "red": 0.0}
var _scan_left := 0.0
var _retarget_at := {"blue": 0.0, "red": 0.0}
var _marks: Node2D = null


func _init(match_node: Node2D, skills) -> void:
	game = match_node
	hub = skills


## HOST: escolhe a aliada da frente, priorizando combate, e manda a Guardiã até as costas dela.
func use(team: String) -> bool:
	fail = ""
	var target := _priority_ally(team, -1)
	if target.is_empty():
		fail = "Sem tropa aliada pra encascar."
		return false
	var band := TroopBandLock.home(target)
	var troop: Dictionary = hub.send(team, band, _meet_x(team, target, band), "bark")
	if troop.is_empty():
		return false
	_target[team] = target
	_phase[team] = "approach"
	_retarget_at[team] = float(game.animation_clock)
	_deadline[team] = float(game.animation_clock) + float(TUNING.bark_approach_max_seconds)
	troop[KEY_TARGET] = int(target.get("net_id", 0))
	game.status = "%s vai vestir a casca!" % game._team_name(team)
	return true


## Onde ela para: `bark_reach_cells` atrás da aliada, do lado de casa.
func _stand_x(team: String, target: Dictionary) -> float:
	var reach := float(TUNING.bark_reach_cells)
	var x := float(target.get("x", 0.0))
	return clampf(x - reach if team == "blue" else x + reach, 0.0, float(game.COLS))


## Onde parar DESCENDO: a aliada anda enquanto ela desce (mesma conta do MÁRTIR).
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


## Até onde ela pode avançar (via hub, todo quadro): até as costas da aliada; vestindo, fica.
func follow_limit(troop: Dictionary) -> float:
	var team := str(troop.get("team", ""))
	var target: Dictionary = _target.get(team, {})
	if target.is_empty() or bool(troop.get("hero_skill_cast", false)) or game.troop_system._group_count(target) <= 0:
		return float(troop.get("x", 0.0))
	return _stand_x(team, target)


## Todo quadro (host e cliente). Chegada é O(1) por time; casca vencida e camada a 0,5 s.
func tick(delta: float) -> void:
	var client: bool = game.net_match != null and game.net_match.is_client()
	var now := float(game.animation_clock)
	for team in ["blue", "red"]:
		var hero: Dictionary = game.hero_lane_unit.unit(team)
		var active: bool = not hero.is_empty() and str(hero.get("hero_skill", "")) == "bark" \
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
	_sync_marks(client, now)


## HOST: a máquina de uma Guardiã em campo (andando -> vestindo -> volta).
func _step(team: String, hero: Dictionary, now: float) -> void:
	match str(_phase[team]):
		"approach":
			var target: Dictionary = _target[team]
			if target.is_empty() or not _barkable(target, team) or now >= float(_retarget_at[team]):
				target = _priority_ally(team, MarchBand.band_index_for(TroopBandLock.home(hero)))
				_target[team] = target
				_retarget_at[team] = now + float(TUNING.drum_scan_seconds)
			if target.is_empty() or now > float(_deadline[team]):
				_end(team, hero)
				return
			hero[KEY_TARGET] = int(target.get("net_id", 0))
			var gap := absf(float(hero.get("x", 0.0)) - float(target.get("x", 0.0)))
			if hub.arrived(hero) and gap <= float(TUNING.bark_reach_cells) + 0.35:
				Thorns.wear(target, team, now + float(TUNING.bark_seconds), int(TUNING.bark_reflect), roundi(game.troop_system._group_max_hp(target) * float(TUNING.bark_shield_pct) / 100.0))
				game.status = "%s vestiu a casca!" % game._team_name(team)
				_phase[team] = "cast"
				_cast_until[team] = now + float(TUNING.bark_cast_seconds)
				hero["hero_skill_cast"] = true
		"cast":
			if now >= float(_cast_until[team]):
				_end(team, hero)
		_:
			_end(team, hero)


func _end(team: String, hero: Dictionary) -> void:
	_phase[team] = ""
	_target[team] = {}
	# O fio não fica grudado nela na volta (mesma limpeza do MÁRTIR).
	hero.erase(KEY_TARGET)
	hub.finish(team)


## Dá pra encascar: aliada viva no tabuleiro, no nível que a skill alcança, sem casca agora.
func _barkable(troop: Dictionary, team: String) -> bool:
	if not hub.eligible(team, troop) or not hub.in_chosen_lane(team, troop):
		return false
	if str(troop.get("team", "")) != team or troop.has("hero_lane_team") or troop.has("tower_march_cell"):
		return false
	if troop.has("charm_from") or Thorns.wearing(troop, float(game.animation_clock)):
		return false
	if game.troop_system._group_count(troop) <= 0:
		return false
	if str(troop.get("intro", "")) != "" or str(troop.get("outro", "")) != "":
		return false
	var x := float(troop.get("x", -1.0))
	return x >= 0.0 and x <= float(game.COLS)


## Combate primeiro; depois maior avanço, com vida atual como desempate.
## `band` >= 0 restringe à faixa (troca de alvo no caminho).
func _priority_ally(team: String, band: int) -> Dictionary:
	var best: Dictionary = {}
	var best_key := Vector3(-INF, -INF, -INF)
	for troop in game.troops:
		if not _barkable(troop, team):
			continue
		if band >= 0 and game.wide_central_lane and MarchBand.band_index_for(TroopBandLock.home(troop)) != band:
			continue
		var x := float(troop.get("x", 0.0))
		var progress := x if team == "blue" else float(game.COLS) - x
		var fighting: bool = game.troop_system._troop_is_attacking(troop) or game.troop_system._is_engaged(troop)
		var key := Vector3(1.0 if fighting else 0.0, progress, float(troop.get("hp", 0)))
		if key > best_key:
			best_key = key
			best = troop
	return best


## A camada (fio até o alvo, casca nas vestidas). Host e cliente leem as mesmas chaves da tropa,
## que viajam no retrato. O host também tira a casca vencida aqui (a 0,5 s, nunca por quadro).
func _sync_marks(client: bool, now: float) -> void:
	var wearing: Array = []
	for troop in game.troops:
		if not troop.has(Thorns.KEY_TEAM):
			continue
		if not Thorns.wearing(troop, now):
			if not client:
				Thorns.strip(troop)
			continue
		if game.troop_system._group_count(troop) > 0:
			wearing.append(troop)
	var aims: Array = []
	for team in ["blue", "red"]:
		var target: Dictionary = _target[team]
		if not target.is_empty() and not game.hero_lane_unit.unit(team).is_empty():
			aims.append({"team": team, "target": target})
	if wearing.is_empty() and aims.is_empty():
		if _marks != null and is_instance_valid(_marks):
			_marks.queue_free()
		_marks = null
		return
	if _marks == null or not is_instance_valid(_marks):
		_marks = MarksScript.new()
		_marks.setup(game)
		game.add_child(_marks)
	_marks.wearing = wearing
	_marks.aims = aims

extends RefCounted
## hero_skill_royal_shield.gd — a SKILL do REINO HUMANO, o ESCUDO REAL (2026-10-02): o herói
## desce até a aliada mais forte e protege nv1 / nv2+1 / nv3+2+1 / nv3+2+1+1
## conforme o nível do herói. Por `royal_seconds`, cada alvo ganha um escudo com `royal_shield_pct`% da vida máxima, que bebe o dano antes da vida (a
## conta mora em royal_shield.gd). Molde da CASCA. Preload, não class_name.
## ver docs/notas/heroes__hero_skill_royal_shield.md#cabecalho
const TUNING = preload("res://tuning/hero_skill_tuning.tres")
const MarksScript = preload("res://scripts/heroes/hero_royal_shield_marks.gd")
const Shield = preload("res://scripts/troops/royal_shield.gd")
## Na tropa-herói: net_id do alvo (o cliente desenha o fio por ele).
const KEY_TARGET := "royal_target_id"

var game: Node2D
var hub
var fail := ""
## time -> a tropa aliada que vai ganhar o escudo (referência de game.troops).
var _target := {"blue": {}, "red": {}}
## time -> "" / "approach" (andando até ela) / "cast" (erguendo no lugar).
var _phase := {"blue": "", "red": ""}
var _deadline := {"blue": 0.0, "red": 0.0}
var _cast_until := {"blue": 0.0, "red": 0.0}
var _scan_left := 0.0
var _marks: Node2D = null


func _init(match_node: Node2D, skills) -> void:
	game = match_node
	hub = skills


## HOST: escolhe a aliada mais forte e manda o herói até as costas dela.
func use(team: String) -> bool:
	fail = ""
	var target := _strongest_ally(team, -1)
	if target.is_empty():
		fail = "Sem tropa aliada pro escudo."
		return false
	var band := TroopBandLock.home(target)
	var troop: Dictionary = hub.send(team, band, _meet_x(team, target, band), "royal")
	if troop.is_empty():
		return false
	_target[team] = target
	_phase[team] = "approach"
	_deadline[team] = float(game.animation_clock) + float(TUNING.royal_approach_max_seconds)
	troop[KEY_TARGET] = int(target.get("net_id", 0))
	game.status = "%s vai erguer o escudo!" % game._team_name(team)
	return true


## Onde ele para: `royal_reach_cells` atrás da aliada, do lado de casa.
func _stand_x(team: String, target: Dictionary) -> float:
	var reach := float(TUNING.royal_reach_cells)
	var x := float(target.get("x", 0.0))
	return clampf(x - reach if team == "blue" else x + reach, 0.0, float(game.COLS))


## Onde parar DESCENDO: a aliada anda enquanto ele desce (mesma conta da CASCA).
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


## Até onde ele pode avançar (via hub, todo quadro): até as costas da aliada; erguendo, fica.
func follow_limit(troop: Dictionary) -> float:
	var team := str(troop.get("team", ""))
	var target: Dictionary = _target.get(team, {})
	if target.is_empty() or bool(troop.get("hero_skill_cast", false)) or game.troop_system._group_count(target) <= 0:
		return float(troop.get("x", 0.0))
	return _stand_x(team, target)


## Todo quadro (host e cliente). Chegada é O(1) por time; escudo vencido e camada a 0,5 s.
func tick(delta: float) -> void:
	var client: bool = game.net_match != null and game.net_match.is_client()
	var now := float(game.animation_clock)
	for team in ["blue", "red"]:
		var hero: Dictionary = game.hero_lane_unit.unit(team)
		var active: bool = not hero.is_empty() and str(hero.get("hero_skill", "")) == "royal" \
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


## HOST: a máquina de um herói em campo (andando -> erguendo -> volta).
func _step(team: String, hero: Dictionary, now: float) -> void:
	match str(_phase[team]):
		"approach":
			var target: Dictionary = _target[team]
			if target.is_empty() or not _shieldable(target, team):
				target = _strongest_ally(team, MarchBand.band_index_for(TroopBandLock.home(hero)))
				_target[team] = target
			if target.is_empty() or now > float(_deadline[team]):
				_end(team, hero)
				return
			hero[KEY_TARGET] = int(target.get("net_id", 0))
			var gap := absf(float(hero.get("x", 0.0)) - float(target.get("x", 0.0)))
			if hub.arrived(hero) and gap <= float(TUNING.royal_reach_cells) + 0.35:
				var band := MarchBand.band_index_for(TroopBandLock.home(hero))
				for ally in _shield_targets(team, band, target):
					Shield.wear(ally, team, now + float(TUNING.royal_seconds), _shield_hp(ally))
				game.status = "%s ergueu o escudo real!" % game._team_name(team)
				_phase[team] = "cast"
				_cast_until[team] = now + float(TUNING.royal_cast_seconds)
				hero["hero_skill_cast"] = true
		"cast":
			if now >= float(_cast_until[team]):
				_end(team, hero)
		_:
			_end(team, hero)


## Vida do escudo: fatia da vida máxima da aliada, na escala interna (mesma conta da bolha do Orc).
func _shield_hp(target: Dictionary) -> int:
	var full := float(game.troop_system._group_max_hp(target))
	return maxi(roundi(full * float(TUNING.royal_shield_pct) / 100.0), 1)


func _end(team: String, hero: Dictionary) -> void:
	_phase[team] = ""
	_target[team] = {}
	# O fio não fica grudado nela na volta (mesma limpeza da CASCA).
	hero.erase(KEY_TARGET)
	hub.finish(team)


## Dá pra proteger: aliada viva no tabuleiro, no nível que a skill alcança, sem escudo agora.
func _shieldable(troop: Dictionary, team: String) -> bool:
	if not hub.eligible(team, troop) or not hub.in_chosen_lane(team, troop):
		return false
	if hub._special_types.has(str(troop.get("type", ""))):
		return false
	if str(troop.get("team", "")) != team or troop.has("hero_lane_team") or troop.has("tower_march_cell"):
		return false
	if troop.has("charm_from") or Shield.wearing(troop, float(game.animation_clock)):
		return false
	if game.troop_system._group_count(troop) <= 0:
		return false
	if str(troop.get("intro", "")) != "" or str(troop.get("outro", "")) != "":
		return false
	var x := float(troop.get("x", -1.0))
	return x >= 0.0 and x <= float(game.COLS)


## A ALIADA MAIS FORTE: maior nível; empate = mais vida agora; depois a mais avançada.
## `band` >= 0 restringe à faixa (troca de alvo no caminho).
func _strongest_ally(team: String, band: int, level: int = -1, excluded: Array = []) -> Dictionary:
	var best: Dictionary = {}
	var best_key := Vector3(-INF, -INF, -INF)
	for troop in game.troops:
		if not _shieldable(troop, team):
			continue
		if level >= 0 and int(troop.get("visual_level", 1)) != level:
			continue
		var already_chosen := false
		for chosen in excluded:
			if is_same(troop, chosen):
				already_chosen = true
				break
		if already_chosen:
			continue
		var home := float(troop.get("home_band", troop.get("wide_offset", 0.5)))
		if band >= 0 and game.wide_central_lane and MarchBand.band_index_for(home) != band:
			continue
		var x := float(troop.get("x", 0.0))
		var progress := x if team == "blue" else float(game.COLS) - x
		var key := Vector3(float(troop.get("visual_level", 1)), float(troop.get("hp", 0)), progress)
		if key > best_key:
			best_key = key
			best = troop
	return best


## Na chegada, completa as cotas por nível na mesma lane, sem repetir uma tropa.
## Cota sem candidata fica vazia: não vira outro escudo num nível diferente.
func _shield_targets(team: String, band: int, primary: Dictionary) -> Array:
	var quotas: Array[int] = hub.PROGRESSION.royal_targets(hub.used_level(team))
	var targets: Array = [primary]
	quotas[int(primary.get("visual_level", 1)) - 1] -= 1
	for level in range(3, 0, -1):
		for slot in maxi(quotas[level - 1], 0):
			var ally := _strongest_ally(team, band, level, targets)
			if ally.is_empty():
				break
			targets.append(ally)
	return targets


## A camada (fio até o alvo, escudo nas protegidas). Host e cliente leem as mesmas chaves da
## tropa, que viajam no retrato. O host também tira o escudo vencido aqui (a 0,5 s; o
## quebrado espera o prazo, ver royal_shield.gd#absorb).
func _sync_marks(client: bool, now: float) -> void:
	var wearing: Array = []
	for troop in game.troops:
		if not troop.has(Shield.KEY_TEAM):
			continue
		if not Shield.wearing(troop, now):
			if not client and Shield.expired(troop, now):
				Shield.strip(troop)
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

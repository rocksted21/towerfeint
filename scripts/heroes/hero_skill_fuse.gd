extends RefCounted
## Fusão da Lumali por nível: promove uma slime, retoma a busca se perder o alvo.
## ver docs/notas/heroes__hero_skill_fuse.md#progressao
const TUNING = preload("res://tuning/hero_skill_tuning.tres")
const FUSION_TUNING = preload("res://tuning/slime_fusion_tuning.tres")
## A gosma da fusão das slimes. load() na hora, não preload: a cena cita DamageNumbers e fecharia
## ciclo de dependência com troop_movement (ver heroes__hero_skills.md, armadilha).
const BLOB_PATH := "res://scenes/effects/SlimeFusionBlob.tscn"
const MarksScript = preload("res://scripts/heroes/hero_fuse_marks.gd")
## Na tropa-herói: net_id da única slime-alvo (o cliente mostra o anel nela).
const KEY_IDS := "fuse_ids"
## Mesma chave de SlimeFusion.SCALE_KEY (escrita à mão: citar a classe fecha ciclo de preload).
const SCALE_KEY := "fusion_scale"
const TARGET_LANE_KEY := "fuse_target_lane"
const TARGET_BAND_KEY := "fuse_target_band"
## Referências temporárias entre tropas podem formar ciclos (ex.: dois duelistas
## mirando um ao outro). Nunca copiar profundamente esses vínculos para a barriga.
const _BELLY_REFERENCE_KEYS := [
	"visual_nodes", "duel_ref", "blood_bond_ally", "flank_target_ref", "flank_back_ref",
	"dobra_briga_target_ref", "charge_target", "attack_locked_enemy", "casting_locked_enemy",
	"combat_target_lock", "combat_target_lock_index", "_target_decision_enemy",
	"_target_decision_index", "_target_decision_ranged_priority", "_target_decision_next_scan_at",
	"_dodge_decision_blocker", "_dodge_decision_blocked", "_dodge_decision_next_scan_at",
	"_escort_plan",
]

var game: Node2D
var hub
var fail := ""
## time -> "" / "approach_source" / "cast".
var _phase := {"blue": "", "red": ""}
## Só uma slime é engolida; a cópia fica na barriga para restaurar se a skill for interrompida.
var _eaten := {"blue": [], "red": []}
var _target_level := {"blue": 0, "red": 0}
var _deadline := {"blue": 0.0, "red": 0.0}
var _cast_until := {"blue": 0.0, "red": 0.0}
var _next_search := {"blue": 0.0, "red": 0.0}
var _missing_until := {"blue": 0.0, "red": 0.0}
## time -> cópia restaurável da slime engolida, esperando o cuspe.
var _belly := {"blue": {}, "red": {}}
## HOST: crescimentos esperando a gosma chegar ({troop, scale, at}) — a gosma põe o próprio
## +0,12 com teto 1,4 na chegada; o tamanho da skill entra DEPOIS dela.
var _grow: Array = []
var _marks := {}


func _init(match_node: Node2D, skills) -> void:
	game = match_node
	hub = skills


## HOST: escolhe uma slime global e manda a Lumali até ela.
func use(team: String) -> bool:
	fail = ""
	var target := _pick_target(team)
	if target.is_empty():
		fail = "Sem slime até nv%d na lane escolhida." % hub.PROGRESSION.max_troop_level(hub.used_level(team))
		return false
	var level := int(target.get("visual_level", 1))
	var band := _target_band(target)
	var troop: Dictionary = hub.send(team, band, _stand_x(team, target), "fuse", int(target.get("lane", game.FIELD_LANE)))
	if troop.is_empty():
		fail = "Lumali não conseguiu entrar no campo para fundir."
		return false
	_eaten[team] = [target]
	_target_level[team] = level
	_phase[team] = "approach_source"
	_belly[team] = {"saved": []}
	_deadline[team] = float(game.animation_clock) + float(TUNING.fuse_travel_timeout_seconds)
	_next_search[team] = float(game.animation_clock) + float(hub.PROGRESSION.target_scan_seconds)
	_missing_until[team] = 0.0
	_set_destination(troop, target)
	_write_ids(team, troop)
	game.status = "%s está procurando uma slime nível %d!" % [game._team_name(team), level]
	return true


## Ela para logo atrás da slime-alvo, do lado de casa.
func _stand_x(team: String, target: Dictionary) -> float:
	var x := float(target.get("x", 0.0))
	return clampf(x - 0.6 if team == "blue" else x + 0.6, 0.0, float(game.COLS))


## Alvo único em andamento: a slime que será engolida.
func _current_target(team: String) -> Dictionary:
	if str(_phase[team]) == "approach_source" and not _eaten[team].is_empty():
		return _eaten[team][0]
	return {}


## Até onde ela avança (via hub, todo quadro): acompanha o alvo atual; conjurando, fica.
func follow_limit(troop: Dictionary) -> float:
	var team := str(troop.get("team", ""))
	var target := _current_target(team)
	if target.is_empty() or bool(troop.get("hero_skill_cast", false)):
		return float(troop.get("x", 0.0))
	return _stand_x(team, target)


func _target_band(troop: Dictionary) -> float:
	return clampf(float(troop.get("wide_offset", TroopBandLock.home(troop))), 0.0, 1.0)


func _set_destination(hero: Dictionary, target: Dictionary) -> void:
	if hero.is_empty() or target.is_empty():
		return
	hero[TARGET_LANE_KEY] = float(game.FIELD_LANE) if game.wide_central_lane else float(target.get("lane", game.FIELD_LANE))
	hero[TARGET_BAND_KEY] = _target_band(target)


## Slime viva na lane escolhida e dentro do degrau da skill; especial só no nv4.
func _fusable(troop: Dictionary, team: String) -> bool:
	if not hub.eligible(team, troop) or not hub.in_chosen_lane(team, troop):
		return false
	if str(troop.get("team", "")) != team or troop.has("hero_lane_team") or troop.has("tower_march_cell"):
		return false
	if not bool(game.troop_system._troop_stats(troop).get("slime_fusion", false)):
		return false
	if troop.has("charm_from") or game.troop_system._group_count(troop) <= 0:
		return false
	if str(troop.get("intro", "")) != "" or str(troop.get("outro", "")) != "":
		return false
	var x := float(troop.get("x", -1.0))
	if x < 0.0 or x > float(game.COLS):
		return false
	var enemy_core_x: float = game.troop_system.movement._score_goal_x(troop, team == "blue")
	return absf(x - enemy_core_x) > float(TUNING.fuse_core_exclusion_cells)


## Prioridade global: procura nível 1, depois 2, por fim 3. Em cada nível escolhe a mais perto.
func _pick_target(team: String, from: Vector2 = Vector2(-1.0, -1.0)) -> Dictionary:
	if from.x < 0.0:
		var cell: Vector2i = game._hero_cell(team)
		from = game.ORIGIN + Vector2(cell) * float(game.CELL)
	for level in [1, 2, 3]:
		var target := _pick_single(team, int(level), from)
		if not target.is_empty():
			return target
	return {}


func _pick_single(team: String, level: int, from: Vector2) -> Dictionary:
	var best: Dictionary = {}
	var best_dist := INF
	for troop in game.troops:
		if not _fusable(troop, team) or int(troop.get("visual_level", 1)) != level:
			continue
		var dist: float = from.distance_to(game.troop_system._troop_world_position(troop))
		if dist < best_dist:
			best_dist = dist
			best = troop
	return best


## Todo quadro (host e cliente): a máquina da Lumali (host), crescimentos pendentes e marcas.
func tick(_delta: float) -> void:
	var client: bool = game.net_match != null and game.net_match.is_client()
	var now := float(game.animation_clock)
	for team in ["blue", "red"]:
		var hero: Dictionary = game.hero_lane_unit.unit(team)
		var active: bool = not hero.is_empty() and str(hero.get("hero_skill", "")) == "fuse" and int(hero.get("hp", 0)) > 0
		_sync_marks(team, hero if active else {}, client)
		if client:
			continue
		if not active:
			_reset(team, true)
			continue
		_step(team, hero, now, _delta)
	if client:
		return
	for grow in _grow.duplicate():
		if now < float(grow.at):
			continue
		_grow.erase(grow)
		var troop: Dictionary = grow.troop
		if game.troop_system._group_count(troop) > 0:
			troop[SCALE_KEY] = maxf(float(troop.get(SCALE_KEY, 1.0)), float(grow.scale))


func _step(team: String, hero: Dictionary, now: float, delta: float) -> void:
	match str(_phase[team]):
		"approach_source":
			_approach_source(team, hero, now, delta)
		"cast":
			if now >= float(_cast_until[team]):
				if _spit(team, hero):
					_end(team, true)
				else:
					_end(team)
		_:
			_end(team)


## Alvo perdido: busca a cada 0,5 s e espera até 3 s; o limite total não reinicia.
## ver docs/notas/heroes__hero_skill_fuse.md#retarget
func _approach_source(team: String, hero: Dictionary, now: float, delta: float) -> void:
	if now > float(_deadline[team]):
		_end(team)
		return
	var source := _current_target(team)
	var valid := _eligible_level(source, team, int(_target_level[team]))
	var scan_due := now >= float(_next_search[team])
	if valid and scan_due:
		valid = _in_field(source)
	if not valid:
		_eaten[team] = []
		_write_ids(team, hero)
		if float(_missing_until[team]) <= 0.0:
			_missing_until[team] = now + float(hub.PROGRESSION.fuse_retarget_wait)
		if now >= float(_missing_until[team]):
			_end(team)
			return
		if not scan_due:
			return
		source = _pick_target(team, game.troop_system._troop_world_position(hero))
		_next_search[team] = now + float(hub.PROGRESSION.target_scan_seconds)
		if source.is_empty():
			return
		_target_level[team] = int(source.get("visual_level", 1))
		_eaten[team] = [source]
		_missing_until[team] = 0.0
		_redirect_entry(hero, source, now)
	elif scan_due:
		_next_search[team] = now + float(hub.PROGRESSION.target_scan_seconds)
	_set_destination(hero, source)
	_write_ids(team, hero)
	_update_lane(hero, source, delta)
	if _at_target(hero, source):
		if not _in_field(source):
			_eaten[team] = []
			_write_ids(team, hero)
			_next_search[team] = now
			return
		_swallow(team, hero)
		_phase[team] = "cast"
		_cast_until[team] = now + float(TUNING.fuse_cast_seconds)
		hero["hero_skill_cast"] = true


func _in_field(source: Dictionary) -> bool:
	for troop in game.troops:
		if is_same(troop, source):
			return true
	return false


## Troca também o destino da descida, partindo da posição atual sem teleporte.
func _redirect_entry(hero: Dictionary, source: Dictionary, now: float) -> void:
	if hub.arrived(hero):
		return
	var band := _target_band(source)
	var row: float = HeroUltimateBand.row_of(game, band) if game.wide_central_lane else float(source.get("lane", game.FIELD_LANE))
	var x := _stand_x(str(hero.get("team", "")), source)
	var from := Vector2(float(hero.get("x", 0.0)), float(hero.get("lane", 0.0)))
	var speed := maxf(float(game.TROOP_SPEED) * float(hero.get("move_speed_scale", 1.0)), 0.01)
	hero["intro_walk_from_x"] = from.x
	hero["intro_walk_from_lane"] = from.y
	hero["intro_walk_target_x"] = x
	hero["intro_target_lane"] = int(game.FIELD_LANE) if game.wide_central_lane else int(source.get("lane", game.FIELD_LANE))
	hero["intro_target_wide_offset"] = band
	hero["intro_walk_started"] = now
	hero["intro_walk_duration"] = clampf(from.distance_to(Vector2(x, row)) / speed, 0.25, float(TUNING.skill_walk_in_max_seconds))


func _eligible_level(troop: Dictionary, team: String, level: int) -> bool:
	return not troop.is_empty() and _fusable(troop, team) and int(troop.get("visual_level", 1)) == level


func _update_lane(hero: Dictionary, target: Dictionary, delta: float) -> void:
	if hero.is_empty() or target.is_empty() or not hub.arrived(hero):
		return
	var stats: Dictionary = game.troop_system._troop_stats(hero)
	var speed := maxf(float(stats.get("move_speed", game.TROOP_SPEED)) * float(hero.get("move_speed_scale", 1.0)), 0.01)
	# A marcha comum só avança; alvo substituto atrás da Lumali exige o passo de volta.
	var target_x := _stand_x(str(hero.get("team", "")), target)
	var x := float(hero.get("x", 0.0))
	var behind := target_x < x if str(hero.get("team", "")) == "blue" else target_x > x
	if behind:
		hero["x"] = move_toward(x, target_x, speed * delta)
	if game.wide_central_lane:
		var span := maxf(float(game.FIELD_SPAN), 1.0)
		var band := _target_band(target)
		hero["wide_offset"] = move_toward(float(hero.get("wide_offset", band)), band, speed * delta / span)
		_set_destination(hero, target)
	else:
		var lane := float(target.get("lane", game.FIELD_LANE))
		hero["lane"] = move_toward(float(hero.get("lane", lane)), lane, speed * delta)
		_set_destination(hero, target)


func _at_target(hero: Dictionary, target: Dictionary) -> bool:
	if not hub.arrived(hero) or target.is_empty():
		return false
	if absf(float(hero.get("x", 0.0)) - _stand_x(str(hero.get("team", "")), target)) > 0.4:
		return false
	if game.wide_central_lane:
		return absf(float(hero.get("wide_offset", 0.5)) - _target_band(target)) * float(game.FIELD_SPAN) <= 0.12
	return absf(float(hero.get("lane", game.FIELD_LANE)) - float(target.get("lane", game.FIELD_LANE))) <= 0.12


## ENGOLE: a slime sai do campo SEM morrer (sem corpo, sem ouro pro rival) e vira gosma
## voando pra dentro da Lumali. Ela fica guardada até o cuspe.
func _swallow(team: String, hero: Dictionary) -> void:
	var ts = game.troop_system
	var belly: Dictionary = _belly.get(team, {"saved": []})
	for troop in _eaten[team]:
		# Primeiro desfaz o elo mútuo; depois guarda um snapshot raso sem caches
		# que apontam para outras tropas. duplicate(true) aqui pode recursar sem
		# fim em referências circulares e travar a thread principal.
		ts.pairing.on_removed(troop)
		var saved: Dictionary = troop.duplicate(false)
		for key in _BELLY_REFERENCE_KEYS:
			saved.erase(key)
		belly.saved.append(saved)
		_blob(ts._troop_world_position(troop), hero, 0)
		ts._free_troop_visual(troop)
		troop["visual_nodes"] = []
		troop["hp"] = 0
		var index := -1
		for i in game.troops.size():
			if is_same(game.troops[i], troop):
				index = i
				break
		if index >= 0:
			game.troops.remove_at(index)
	ts.combat.targeting.invalidate()
	_belly[team] = belly
	_eaten[team] = []


## CUSPE: a única slime volta um nível acima; uma slime nível 3 volta cheia.
func _spit(team: String, hero: Dictionary) -> bool:
	var ts = game.troop_system
	var belly: Dictionary = _belly[team]
	var saved_slimes: Array = belly.get("saved", [])
	if saved_slimes.is_empty():
		return false
	var old_level := int(_target_level[team])
	var new_level := mini(old_level + 1, 3)
	var old_hp := int(saved_slimes[0].get("hp", 0))
	var hp_ratio: float = hub.PROGRESSION.fuse_hp_ratio(hub.used_level(team), old_level)
	var returned := _restore_belly(team, new_level, hp_ratio >= 1.0)
	if returned.is_empty():
		return false
	if hp_ratio < 1.0:
		var spit_hp := maxi(roundi(float(ts._troop_max_hp(returned)) * hp_ratio), 1)
		returned["hp"] = spit_hp
	var healed := maxi(int(returned.get("hp", 0)) - old_hp, 0)
	ts.combat.targeting.invalidate()
	_blob(ts._troop_world_position(hero), returned, healed)
	var scale := minf(float(returned.get(SCALE_KEY, 1.0)) + float(TUNING.fuse_scale_per_troop), float(TUNING.fuse_max_scale))
	_grow.append({"troop": returned, "scale": scale, "at": float(game.animation_clock) + float(FUSION_TUNING.blob_seconds) + 0.05})
	game.status = "%s cuspiu uma slime nível %d%s!" % [game._team_name(team), new_level, " com vida cheia" if hp_ratio >= 1.0 else ""]
	_belly[team] = {}
	_next_search[team] = 0.0
	_missing_until[team] = 0.0
	return true


## A gosma da fusão (a mesma das slimes); online vai como viagem de efeito, igual lá.
func _blob(from: Vector2, target: Dictionary, healed: int) -> void:
	var scene := load(BLOB_PATH) as PackedScene
	var blob := scene.instantiate() as Node2D if scene != null else null
	if blob == null:
		return
	blob.call("launch", game, game.troop_system, target, from, healed)
	game.add_child(blob)
	if game.net_match != null:
		game.net_match.record_ultimate_travel(BLOB_PATH, from, game.troop_system._troop_world_position(target), FUSION_TUNING.blob_seconds, 1)


func _write_ids(team: String, hero: Dictionary) -> void:
	var ids: Array = []
	for troop in _eaten[team]:
		ids.append(int(troop.get("net_id", 0)))
	if hero.get(KEY_IDS, []) != ids:
		hero[KEY_IDS] = ids


func _end(team: String, completed: bool = false) -> void:
	_reset(team, not completed)
	hub.finish(team)


func _reset(team: String, restore: bool = false) -> void:
	if restore:
		_restore_belly(team)
	_phase[team] = ""
	_eaten[team] = []
	_target_level[team] = 0
	_belly[team] = {}
	_next_search[team] = 0.0
	_missing_until[team] = 0.0


func _restore_belly(team: String, new_level: int = 0, full_heal: bool = false) -> Dictionary:
	var belly: Dictionary = _belly.get(team, {})
	var returned: Dictionary = {}
	for saved in belly.get("saved", []):
		var duplicate_id := false
		var net_id := int(saved.get("net_id", 0))
		if net_id > 0:
			for troop in game.troops:
				if int(troop.get("net_id", 0)) == net_id:
					duplicate_id = true
					break
		if duplicate_id:
			continue
		var troop_type := str(saved.get("type", "slime_padrao"))
		var level := new_level if new_level > 0 else int(saved.get("visual_level", 1))
		var restored: Dictionary = game.troop_system.movement._make_troop(
			team,
			int(saved.get("lane", game.FIELD_LANE)),
			float(saved.get("x", 0.0)),
			troop_type,
			level,
			float(saved.get("wide_offset", -1.0)),
			bool(saved.get("forge_troop", false))
		)
		for key in saved:
			restored[key] = saved[key]
		restored["visual_level"] = level
		if full_heal:
			restored["hp"] = game.troop_system._troop_max_hp(restored)
		game.troops.append(restored)
		returned = restored
	if not belly.get("saved", []).is_empty():
		game.troop_system.combat.targeting.invalidate()
	return returned


## Anel verde sob a slime escolhida enquanto a Lumali vai. Host: da referência;
## cliente: dos net_ids que vieram na tropa-herói.
func _sync_marks(team: String, hero: Dictionary, client: bool) -> void:
	var group: Array = []
	if not hero.is_empty() and not bool(hero.get("hero_skill_cast", false)):
		if client:
			for id in hero.get(KEY_IDS, []):
				var troop: Dictionary = game.net_match._client_troops_by_id.get(int(id), {})
				if not troop.is_empty():
					group.append(troop)
		elif not _eaten[team].is_empty():
			group.append_array(_eaten[team])
	var node: Node2D = _marks.get(team, null)
	if group.is_empty():
		if node != null and is_instance_valid(node):
			node.queue_free()
		_marks.erase(team)
		return
	if node == null or not is_instance_valid(node):
		node = MarksScript.new()
		node.setup(game)
		game.add_child(node)
		_marks[team] = node
	node.group = group

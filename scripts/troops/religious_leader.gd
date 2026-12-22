extends RefCounted
class_name ReligiousLeader
## Duas skills alternadas; simulação só no host, FX replicados e marca no retrato.
## Ver docs/notas/troops__religious_leader.md.

const TUNING: ReligiousLeaderTuning = preload("res://tuning/religious_leader_tuning.tres")
const FX = preload("res://scenes/effects/religious_skill_fx.gd")
var game: Node2D
var ts: TroopSystem
var _casts: Array[Dictionary] = []
var _waves: Array[Dictionary] = []
var _flights: Array[Dictionary] = []
var _next_hit_id := 1

func _init(match_node: Node2D, troop_system: TroopSystem) -> void:
	game = match_node
	ts = troop_system

func handles(troop: Dictionary) -> bool:
	return TUNING.enabled and str(troop.get("type", "")) == "lider_religioso"

func begin(troop: Dictionary, echo_source: Dictionary = {}) -> void:
	if game.animation_clock < float(troop.get("religious_cast_until", 0.0)):
		return
	var delay := ts.combat._troop_attack_impact_delay(troop)
	var ally := _choose_ally(troop) if bool(troop.get("religious_next_consecration", false)) and not _under_pressure(troop) else {}
	var skill := "decree" if ally.is_empty() else "blessing"
	if not ally.is_empty():
		ally["religious_blessing_reserved_until"] = game.animation_clock + delay + TUNING.blessing_travel_seconds + 0.1
	troop["religious_skill"] = skill
	troop["religious_cast_until"] = game.animation_clock + delay
	_casts.append({"troop": troop, "ally": ally, "skill": skill, "at": game.animation_clock + delay, "echo_source": echo_source})
	FX.emit_fx(game, {"kind": "cast_" + skill, "at": _source(troop), "duration": maxf(delay, 0.15)})
	AudioManager.play_troop_attack(str(troop.type), str(troop.team))

func tick() -> void:
	if _casts.is_empty() and _waves.is_empty() and _flights.is_empty():
		return
	var now: float = game.animation_clock
	for i in range(_casts.size() - 1, -1, -1):
		var cast: Dictionary = _casts[i]
		if now < float(cast.at):
			continue
		_casts.remove_at(i)
		var troop: Dictionary = cast.troop
		var echo_source: Dictionary = cast.get("echo_source", {})
		if not _alive(troop) or (not echo_source.is_empty() and not _alive(echo_source)):
			_release_reservation(cast.ally)
			continue
		var ally: Dictionary = cast.ally
		_release_reservation(ally)
		if str(cast.skill) == "blessing" and not _under_pressure(troop):
			if not _eligible(troop, ally):
				ally = _choose_ally(troop)
			if not ally.is_empty():
				_bless(troop, ally)
				continue
		_decree(troop)
	for i in range(_flights.size() - 1, -1, -1):
		var flight: Dictionary = _flights[i]
		if now < float(flight.at):
			continue
		_flights.remove_at(i)
		var ally: Dictionary = flight.target
		if str(flight.kind) == "blessing":
			_release_reservation(ally)
			if _alive(ally) and str(ally.team) == str(flight.team) and not bool(ally.get("religious_consecrated", false)):
				MonkPenance.consecrate(ally, ts._troop_stats(ally), TUNING.consecrated_strike_mult)
				FX.emit_fx(game, {"kind": "blessed", "at": _source(ally), "duration": 0.5})
		elif _alive(ally) and str(ally.team) != str(flight.team):
			FX.emit_fx(game, {"kind": "impact", "at": _source(ally), "duration": 0.4})
			var on_hit: Callable = flight.on_hit
			on_hit.call()
	_tick_waves(now)

func _alive(troop: Dictionary) -> bool:
	return not troop.is_empty() and ts._group_count(troop) > 0 and str(troop.get("outro", "")) == ""

func _source(troop: Dictionary) -> Vector2:
	return ts._troop_world_position(troop) + Vector2(0.0, -14.0)

## Se o inimigo chegou ao corpo do Líder, ele se defende com Decreto.
## Mede na grade do combate (não na posição visual, que tem deslocamento de formação).
## Só consulta ao começar/soltar a skill, nunca por quadro.
func _under_pressure(leader: Dictionary) -> bool:
	for enemy in game.troops:
		if _alive(enemy) and str(enemy.team) != str(leader.team) and int(enemy.lane) == int(leader.lane):
			if ts.combat.reach._combat_distance(leader, enemy) <= TUNING.attack_pressure_grids:
				return true
	return false

func _eligible(leader: Dictionary, ally: Dictionary) -> bool:
	if not _alive(ally) or str(ally.get("intro", "")) != "" or str(ally.team) != str(leader.team):
		return false
	if int(ally.lane) != int(leader.lane) or str(ally.type) not in ["monge", "padre"]:
		return false
	if bool(ally.get("religious_consecrated", false)) or float(ally.get("religious_blessing_reserved_until", 0.0)) > game.animation_clock:
		return false
	return ts._troop_world_position(leader).distance_to(ts._troop_world_position(ally)) <= TUNING.consecration_range_grids * game.CELL

## Uma busca por conjuração, priorizando o aliado mais avançado da lane.
func _choose_ally(leader: Dictionary) -> Dictionary:
	var best: Dictionary = {}
	var advance := -INF
	var direction := 1.0 if str(leader.team) == "blue" else -1.0
	for ally in game.troops:
		if _eligible(leader, ally) and float(ally.x) * direction > advance:
			best = ally
			advance = float(ally.x) * direction
	return best

func _release_reservation(ally: Dictionary) -> void:
	ally.erase("religious_blessing_reserved_until")

func _bless(leader: Dictionary, ally: Dictionary) -> void:
	leader["religious_next_consecration"] = false
	ally["religious_blessing_reserved_until"] = game.animation_clock + TUNING.blessing_travel_seconds + 0.1
	_launch(leader, ally, "blessing", TUNING.blessing_travel_seconds)

func _launch(source: Dictionary, target: Dictionary, kind: String, duration: float, on_hit: Callable = Callable()) -> void:
	_flights.append({"kind": kind, "target": target, "team": source.team, "at": game.animation_clock + duration, "on_hit": on_hit})
	var target_id := int(target.get("net_id", 0))
	if game.net_match != null and game.net_match.is_host():
		target_id = game.net_match.ensure_troop_id(target)
	var props := {"kind": kind, "at": _source(source), "to": _source(target), "duration": duration, "target_id": target_id}
	var visual = FX.emit_fx(game, props)
	visual.follow_troop = target

func empowered_shot(source: Dictionary, target: Dictionary, on_hit: Callable) -> void:
	_launch(source, target, "empowered", TUNING.empowered_shot_seconds, on_hit)

func empowered_melee(target: Dictionary) -> void:
	FX.emit_fx(game, {"kind": "impact", "at": _source(target), "duration": 0.45})

func _decree(troop: Dictionary) -> void:
	troop["religious_next_consecration"] = true
	var origin := _source(troop)
	var direction := 1.0 if str(troop.team) == "blue" else -1.0
	var edge: float = game.ORIGIN.x + (float(game.COLS) if direction > 0.0 else 0.0) * game.CELL
	var distance := maxf((edge - origin.x) * direction, 1.0)
	var duration: float = distance / (TUNING.decree_speed_grids * game.CELL)
	_waves.append({"troop": troop, "origin": origin, "direction": direction, "length": distance, "start": game.animation_clock, "duration": duration, "previous": 0.0, "next_scan": 0.0, "scan_frame": -100, "hit": {}})
	FX.emit_fx(game, {"kind": "decree", "at": origin, "to": Vector2(edge, origin.y), "duration": duration, "half_width": TUNING.decree_half_width_grids * game.CELL})

## Varredura só durante a viagem, a 20 Hz e com piso de quadros; alvo revisto no contato.
func _tick_waves(now: float) -> void:
	for i in range(_waves.size() - 1, -1, -1):
		var wave: Dictionary = _waves[i]
		var finished := now >= float(wave.start) + float(wave.duration)
		if not finished and (now < float(wave.next_scan) or Engine.get_process_frames() - int(wave.scan_frame) < TUNING.min_frames_between_scans):
			continue
		wave.next_scan = now + TUNING.hit_scan_interval
		wave.scan_frame = Engine.get_process_frames()
		var front := minf((now - float(wave.start)) * TUNING.decree_speed_grids * game.CELL, float(wave.length))
		var source: Dictionary = wave.troop
		for enemy in game.troops.duplicate():
			if not _alive(enemy) or str(enemy.team) == str(source.team) or int(enemy.lane) != int(source.lane):
				continue
			var p := _source(enemy)
			var along := (p.x - float(wave.origin.x)) * float(wave.direction)
			if along < float(wave.previous) - 5.0 or along > front + 5.0 or absf(p.y - float(wave.origin.y)) > TUNING.decree_half_width_grids * game.CELL:
				continue
			if not enemy.has("religious_wave_id"):
				enemy["religious_wave_id"] = _next_hit_id
				_next_hit_id += 1
			var hit_id := int(enemy.religious_wave_id)
			if wave.hit.has(hit_id):
				continue
			wave.hit[hit_id] = true
			var damage := ts._troop_damage_roll(source, enemy) * TUNING.decree_damage_mult
			ts._damage_group(enemy, damage, true, DamageNumbers.KIND_HIT, source)
			FX.emit_fx(game, {"kind": "impact", "at": p, "duration": 0.32})
		wave.previous = front
		if finished:
			_waves.remove_at(i)

func has_pending() -> bool:
	return not _casts.is_empty() or not _waves.is_empty() or not _flights.is_empty()

func discard() -> void:
	for cast in _casts:
		_release_reservation(cast.ally)
	for flight in _flights:
		_release_reservation(flight.target)
	_casts.clear()
	_waves.clear()
	_flights.clear()

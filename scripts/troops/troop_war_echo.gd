extends RefCounted
class_name TroopWarEcho
## Ataque descartável do Eco de Guerra, com a mesma origem e habilidades do corpo holográfico.
## Ver docs/notas/troops__troop_war_echo.md.

var game: Node2D
var ts: TroopSystem

func _init(match_node: Node2D, troop_system: TroopSystem) -> void:
	game = match_node
	ts = troop_system

func start(source: Dictionary) -> void:
	if not bool(game.wide_central_lane) or ts._group_count(source) <= 0:
		return
	var bands: Array = MarchBand.all_bands()
	if bands.size() < 2:
		return
	var own_grid := TroopBandLock.grid_index(game, source, ts)
	var echo_grid := 1 - own_grid if bands.size() == 2 else (own_grid + 1) % bands.size()
	var echo := source.duplicate()
	for key in echo.keys():
		if str(key).begins_with("_") or str(key) in ["net_id", "combat_debug_id", "combat_target_lock", "combat_target_lock_index", "attack_locked_enemy", "casting_locked_enemy", "blood_bond_ally", "blood_bond_line", "dodge_band", "wide_route", "hitstop_until", "hurt_started", "hit_hop_started", "hit_hop_shove", "knockback_started", "religious_cast_until", "ranged_fire_at", "attack_impact_at", "lich_fire_at", "lich_busy_until"]:
			echo.erase(key)
	echo["buffs"] = source.get("buffs", []).duplicate(true)
	echo["visual_nodes"] = []
	echo["home_band"] = float(bands[echo_grid])
	echo["wide_offset"] = float(bands[echo_grid])
	echo["variant_eco_guerra"] = false
	echo["war_echo_damage_mult"] = float(source.get("variant_echo_damage_mult", 0.55))
	echo["intro"] = ""
	echo["outro"] = ""
	echo["casting"] = false
	echo["imp_flying"] = false
	echo["marching"] = false
	echo["blocked_visual"] = false
	echo["attack_started"] = -1.0
	var stats := ts._troop_stats(echo)
	var cast_delay := float(stats.get("cast_duration", 0.0))
	var hold_after_attack := 0.0
	if cast_delay > 0.0 and _lich_skill(echo) == "missile":
		hold_after_attack = float(TroopLich.LICH_MISSILE_SHOT_COUNT - 1) * TroopLich.LICH_MISSILE_SHOT_STAGGER
	ts.combat.vfx._spawn_eco_guerra_hologram(echo, _present.bind(source, echo, cast_delay), cast_delay, hold_after_attack)

func _target_index(echo: Dictionary) -> int:
	var best := -1
	var best_distance := INF
	var attack_reach := ts._troop_attack_reach(echo)
	for index in game.troops.size():
		var enemy: Dictionary = game.troops[index]
		if enemy.team == echo.team or ts._group_count(enemy) <= 0 or int(enemy.lane) != int(echo.lane) or str(enemy.get("outro", "")) != "":
			continue
		if not TroopBandLock.same_grid(game, echo, enemy, ts):
			continue
		var distance := ts._combat_distance(echo, enemy)
		if distance <= attack_reach and distance < best_distance:
			best_distance = distance
			best = index
	return best

func _present(source: Dictionary, echo: Dictionary, cast_delay: float) -> void:
	if ts._group_count(source) <= 0 or str(source.get("outro", "")) != "":
		return
	var enemy_index := _target_index(echo)
	if enemy_index < 0:
		return
	var enemy: Dictionary = game.troops[enemy_index]
	echo["attack_locked_enemy"] = enemy
	echo["attack_facing"] = ts._troop_attack_facing(echo, enemy)
	if ts.abilities.religious_leader.handles(echo):
		ts.abilities.religious_leader.begin(echo, source)
		return
	if cast_delay > 0.0:
		echo["casting"] = true
		ts.combat.vfx._spawn_lich_cast_gather(echo, cast_delay)
	var attack := game.create_tween()
	attack.tween_interval(maxf(cast_delay + ts._troop_attack_impact_delay(echo), 0.001))
	attack.tween_callback(_fire.bind(source, echo, enemy))

func _lich_skill(echo: Dictionary) -> String:
	var rotation: Array = TroopCombat.LICH_SKILL_ROTATION
	return str(rotation[int(echo.get("lich_skill_turn", 0)) % rotation.size()])

func _fire(source: Dictionary, echo: Dictionary, enemy: Dictionary) -> void:
	if ts._group_count(source) <= 0 or str(source.get("outro", "")) != "":
		return
	var enemy_index := -1
	for index in game.troops.size():
		if is_same(game.troops[index], enemy):
			enemy_index = index
			break
	var stats := ts._troop_stats(echo)
	if float(stats.get("cast_duration", 0.0)) > 0.0:
		var skill := _lich_skill(echo)
		if int(echo.get("visual_level", 1)) >= int(stats.get("pyre_level", 99)):
			ts.abilities.lich._plant_lich_pyre(ts._troop_world_position(enemy), str(echo.team), float(stats.get("pyre_duration", 2.0)), int(echo.get("visual_level", 1)))
		if skill == "fire_pillar":
			AudioManager.play_lich_fire_pillar()
			ts._fire_lich_fire_pillar(echo, enemy, enemy_index)
		else:
			AudioManager.play_lich_missile()
			ts.abilities.lich._spawn_lich_missile_ring(echo)
			ts._fire_lich_missile(echo, enemy, enemy_index)
	elif bool(stats.get("boulder_throw", false)):
		if int(echo.get("gnoll_skill_turn", 0)) % 2 == 0:
			ts._resolve_boulder_throw_impact(-1, echo)
		else:
			ts._resolve_splash_impact(-1, echo)
	elif str(echo.get("type", "")) == "beholder_vampire":
		AudioManager.play_troop_attack(str(echo.type), str(echo.team))
		if int(echo.get("beholder_vampire_skill_turn", 0)) % 2 == 0:
			var damage := ts._troop_damage_roll(echo, enemy)
			ts._fire_beholder_kamehameha(echo, enemy, ts.combat._resolve_ranged_impact.bind(echo, enemy, enemy_index, damage))
		elif enemy_index >= 0:
			ts._fire_beholder_eye_burst(echo, enemy_index)
	elif ts._is_ranged_troop(echo):
		if enemy_index >= 0 and ts._group_count(enemy) > 0:
			ts.combat.ranged_fire._fire_ranged_shot(echo, enemy, enemy_index)
	else:
		if enemy_index >= 0 and ts._group_count(enemy) > 0:
			ts.combat.ranged_fire._resolve_ranged_impact(echo, enemy, enemy_index, ts._troop_damage_roll(echo, enemy))

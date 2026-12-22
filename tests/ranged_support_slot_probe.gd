extends Node

const MATCH_SCRIPT = preload("res://scripts/arcane_feint_match.gd")
const NET_MATCH_SCRIPT = preload("res://scripts/net/net_match.gd")


func _probe_melee_ranged_retaliation() -> bool:
	var game := MATCH_SCRIPT.new() as Node2D
	add_child(game)
	game.reveal_enabled = false
	var archer: Dictionary = game.troop_system._make_troop("blue", game.TOP_LANE, 2.0, "orc_hunter")
	var closer_enemy: Dictionary = game.troop_system._make_troop("blue", game.TOP_LANE, 2.28, "skeleton")
	var defender: Dictionary = game.troop_system._make_troop("red", game.TOP_LANE, 2.2, "orc_grunt")
	var retaliation_troops: Array[Dictionary] = [archer, closer_enemy, defender]
	game.troops = retaliation_troops
	game.troop_system.combat.targeting.begin_frame()
	var archer_target: int = game.troop_system.combat.targeting._attack_target_index(0)
	var defender_target: int = game.troop_system.combat.targeting._attack_target_index(2)
	var defender_stops: bool = game.troop_system._troop_is_blocked(defender)
	archer.erase("combat_target_lock")
	archer.erase("combat_target_lock_index")
	game.troop_system.combat.targeting.begin_frame()
	var fallback_target: int = game.troop_system.combat.targeting._attack_target_index(2)
	var passed := archer_target == 2 and defender_target == 0 and defender_stops and fallback_target == 1
	print("Melee retaliation probe: archer_target=%d melee_target=%d stops=%s normal_fallback=%d" % [
		archer_target, defender_target, str(defender_stops), fallback_target,
	])
	game.get_parent().remove_child(game)
	game.free()
	return passed


func _profile_ranged_targeting() -> String:
	var game := MATCH_SCRIPT.new() as Node2D
	add_child(game)
	game.reveal_enabled = false
	var troops: Array[Dictionary] = []
	for index in 12:
		var blue: Dictionary = game.troop_system._make_troop("blue", game.TOP_LANE, 3.0 + float(index) * 0.04, "orc_hunter")
		var red: Dictionary = game.troop_system._make_troop("red", game.TOP_LANE, 3.5 + float(index) * 0.04, "vampire")
		blue["attack_clock"] = -100.0
		red["attack_clock"] = -100.0
		troops.append(blue)
		troops.append(red)
	game.troops = troops
	MatchLoopProfiler.active = true
	for _frame in 60:
		game.animation_clock += 0.001
		game.match_loop.prof.begin()
		game.troop_system.combat._troops_fight(0.001)
	var report: String = game.match_loop.prof.report(12)
	MatchLoopProfiler.active = false
	game.get_parent().remove_child(game)
	game.free()
	return report


func _ready() -> void:
	var melee_retaliation_passed := _probe_melee_ranged_retaliation()
	var game := MATCH_SCRIPT.new() as Node2D
	add_child(game)
	game.reveal_enabled = false

	# North/classic lane: one hunter claims the target, then its follower moves
	# ahead. The support slot must stay with the unit that already engaged.
	var first: Dictionary = game.troop_system._make_troop("blue", game.TOP_LANE, 3.7, "orc_hunter")
	var second: Dictionary = game.troop_system._make_troop("blue", game.TOP_LANE, 3.2, "vampire")
	var enemy: Dictionary = game.troop_system._make_troop("red", game.TOP_LANE, 4.0, "orc_grunt")
	var test_troops: Array[Dictionary] = [first, second, enemy]
	game.troops = test_troops
	game.troop_system.combat.targeting.begin_frame()

	var first_target: int = game.troop_system.combat.targeting._attack_target_index(0)
	var farther_enemy: Dictionary = game.troop_system._make_troop("red", game.TOP_LANE, 8.0, "orc_grunt")
	game.troops.insert(0, farther_enemy)
	second["x"] = 3.9
	game.troop_system.combat.targeting.begin_frame()
	var first_target_after_overtake: int = game.troop_system.combat.targeting._attack_target_index(1)
	var second_target: int = game.troop_system.combat.targeting._attack_target_index(2)
	var follower_before := float(second.x)
	game.troop_system._move_troops(0.1)
	var follower_advanced: bool = float(second.x) > follower_before
	enemy["members"].clear()
	game.troop_system.combat.targeting.begin_frame()
	var released_after_death: int = game.troop_system.combat.targeting._attack_target_index(1)
	var lock_released: bool = not first.has("combat_target_lock") and not first.has("combat_target_lock_index")
	var network_snapshot: Dictionary = NET_MATCH_SCRIPT.new(game)._sanitize({
		"combat_target_lock": enemy,
		"combat_target_lock_index": 2,
		"x": 1.25,
	})
	var snapshot_excludes_local_lock: bool = not network_snapshot.has("combat_target_lock") and not network_snapshot.has("combat_target_lock_index")
	print("Ranged support slot probe: initial=%d after_list_shift=%d second=%d advance=%s release=%d lock_clear=%s net_skip=%s" % [
		first_target, first_target_after_overtake, second_target, str(follower_advanced), released_after_death,
		str(lock_released), str(snapshot_excludes_local_lock),
	])
	var passed: bool = melee_retaliation_passed and first_target == 2 and first_target_after_overtake == 3 and second_target == -1 \
		and follower_advanced and released_after_death == -1 and lock_released and snapshot_excludes_local_lock
	game.get_parent().remove_child(game)
	game.free()

	var vampire_game := MATCH_SCRIPT.new() as Node2D
	add_child(vampire_game)
	vampire_game.reveal_enabled = false
	var vampire: Dictionary = vampire_game.troop_system._make_troop("red", vampire_game.TOP_LANE, 4.3, "vampire")
	var vampire_follower: Dictionary = vampire_game.troop_system._make_troop("red", vampire_game.TOP_LANE, 7.2, "vampire")
	var blue_enemy: Dictionary = vampire_game.troop_system._make_troop("blue", vampire_game.TOP_LANE, 4.0, "orc_grunt")
	var vampire_troops: Array[Dictionary] = [vampire, vampire_follower, blue_enemy]
	vampire_game.troops = vampire_troops
	vampire_game.troop_system.combat.targeting.begin_frame()
	var vampire_target: int = vampire_game.troop_system.combat.targeting._attack_target_index(0)
	vampire_follower["x"] = 4.1
	vampire_game.troop_system.combat.targeting.begin_frame()
	var vampire_target_kept: int = vampire_game.troop_system.combat.targeting._attack_target_index(0)
	var vampire_follower_target: int = vampire_game.troop_system.combat.targeting._attack_target_index(1)
	var vampire_passed: bool = vampire_target == 2 and vampire_target_kept == 2 and vampire_follower_target == -1
	vampire_game.get_parent().remove_child(vampire_game)
	vampire_game.free()
	passed = passed and vampire_passed
	print("Vampire ranged support slot probe: first=%d after_overtake=%d second=%d" % [
		vampire_target, vampire_target_kept, vampire_follower_target,
	])
	var profiler_report := _profile_ranged_targeting()
	print("Late-game combat CPU sample (24 ranged units: 12 Orc + 12 Vampire, 60 frames):\n%s" % profiler_report)
	if not passed:
		push_error("Ranged support ownership, Vampire support, release, march, or snapshot exclusion failed.")
		await get_tree().process_frame
		get_tree().quit(1)
		return
	print("PASS: one ranged troop owns the support slot; the other remains free to advance.")
	await get_tree().process_frame
	get_tree().quit(0)

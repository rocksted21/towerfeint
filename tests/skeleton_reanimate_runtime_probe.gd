extends Node

const MATCH_SCRIPT = preload("res://scripts/arcane_feint_match.gd")
const CoreGate = preload("res://scripts/rendering/core_gate.gd")
const CoreHitbox = preload("res://scripts/match/core_hitbox.gd")
const STEP := 1.0 / 60.0

var failures: Array[String] = []


func _expect(passed: bool, message: String) -> void:
	if not passed:
		failures.append(message)


func _make_game(skeleton_team: String = "red") -> Node2D:
	MatchConfig.mode = MatchConfig.Mode.AI
	MatchConfig.first_match_coached = false
	MatchConfig.teaching_match = false
	MatchConfig.player_hero = "infernal" if skeleton_team == "blue" else "reino_humano"
	MatchConfig.ai_hero = "infernal" if skeleton_team == "red" else "reino_humano"
	var game: Node2D = MATCH_SCRIPT.new()
	game.reveal_enabled = false
	game.wide_central_lane = true
	add_child(game)
	game.set_process(false)
	game.freeze_until_ms = 0
	game.game_over = false
	game.towers.clear()
	game.captured_towers.clear()
	game.pending_troop_spawns.clear()
	game.troop_system._discard_pending_end_of_turn_effects()
	var empty: Array[Dictionary] = []
	game.troop_system._set_troops(empty)
	game.blue_core = game.CORE_MAX_HP
	game.red_core = game.CORE_MAX_HP
	CoreGate.sync_nodes(game, game.core_gate_layer)
	game.combat_phase.begin_combat()
	return game


func _dispose_game(game: Node2D) -> void:
	remove_child(game)
	game.free()
	CoreHitbox.forget()


func _kill_skeleton(game: Node2D, team: String, x: float, entered: bool = true, level: int = 1) -> Dictionary:
	var troop: Dictionary = game.troop_system._make_troop(team, game.FIELD_LANE, x, "skeleton_cursed", level)
	troop["entered_board"] = entered
	troop["wide_offset"] = 0.75
	troop["home_band"] = 0.8
	var troops: Array[Dictionary] = [troop]
	game.troops = troops
	game.troop_system.combat.dmg_core._damage_group(troop, 10000.0)
	_expect(int(troop.hp) == 0, "Skeleton must die before testing its revival.")
	if not game.troop_system.abilities.reanimate.has_pending_end_of_turn_effects():
		# Select the revive branch with a known roll while keeping the shipped
		# balance Resource unchanged. Retry only when the death roll declined it.
		var revive_seed := 1
		seed(revive_seed)
		while randf() >= 0.1:
			revive_seed += 1
			seed(revive_seed)
		seed(revive_seed)
		game.troop_system.abilities.reanimate.try_reanimate(troop)
	_expect(game.troop_system.abilities.reanimate.has_pending_end_of_turn_effects(), "Guaranteed revival must schedule a pending body.")
	return troop


func _rise_after_delay(game: Node2D) -> Dictionary:
	var tuning: Resource = preload("res://tuning/skeleton_reanimate_tuning.tres")
	game.animation_clock += float(tuning.rise_delay) + 0.001
	game.troop_system._move_troops(0.0)
	_expect(game.troops.size() == 1, "Exactly one revived skeleton must replace the corpse.")
	if game.troops.size() != 1:
		return {}
	return game.troops[0]


func _probe_lifecycle() -> void:
	for level in [1, 3]:
		var game: Node2D = _make_game()
		var dead: Dictionary = _kill_skeleton(game, "red", 5.0, true, level)
		var death_clock: float = game.animation_clock
		var tuning: Resource = preload("res://tuning/skeleton_reanimate_tuning.tres")
		game.animation_clock += float(tuning.rise_delay) * 0.5
		game.troop_system._move_troops(0.0)
		_expect(game.troops.is_empty(), "Skeleton must remain a corpse before the rise delay.")
		_expect(not game.combat_phase.field_clear(), "A pending revival must hold the combat open.")
		game.troop_system.abilities.reanimate.try_reanimate(dead)
		game.animation_clock = death_clock
		var risen: Dictionary = _rise_after_delay(game)
		if not risen.is_empty():
			var expected_hp: int = maxi(roundi(float(game.troop_system._troop_max_hp(risen)) * float(tuning.revive_hp_ratio)), 1)
			_expect(int(risen.hp) == expected_hp, "Revived skeleton must have its configured fraction of full HP.")
			_expect(bool(risen.reanimated), "Revived skeleton must record that its single revival was used.")
			_expect(bool(risen.entered_board), "Revival must preserve that the body already entered the board.")
			_expect(is_equal_approx(float(risen.home_band), 0.8) and is_equal_approx(float(risen.wide_offset), 0.75), "Revival must preserve home_band independently of the current vertical position.")
			_expect(str(risen.intro) == "reanim", "Revival must play the rise animation before marching.")
			game.animation_clock += game.troop_system._animation_duration("skeleton_cursed", "death") + 0.001
			game.troop_system._move_troops(0.0)
			_expect(str(risen.intro) == "", "Rise animation must release the revived troop.")
			game.troop_system.combat.dmg_core._damage_group(risen, 10000.0)
			game.troop_system._move_troops(0.0)
			_expect(not game.troop_system._has_pending_end_of_turn_effects() and game.combat_phase.field_clear(), "The revived body must die permanently on its second death.")
		_dispose_game(game)


func _probe_core_edge(team: String, force_before_rise_finishes: bool) -> void:
	var game: Node2D = _make_game(team)
	var enemy: String = "blue" if team == "red" else "red"
	var edge: float = CoreHitbox.near_edge_column(game, enemy, team == "blue", INF)
	_expect(edge != INF, "The runtime probe must use a real enemy core hitbox.")
	if edge == INF:
		_dispose_game(game)
		return
	# The Human core is beyond the grid on either side of the real board.
	_expect(edge <= 0.0 if team == "red" else edge >= float(game.COLS), "Core edge must exercise the out-of-grid revival that held the turn.")
	_kill_skeleton(game, team, edge)
	var risen: Dictionary = _rise_after_delay(game)
	if risen.is_empty():
		_dispose_game(game)
		return
	_expect(is_equal_approx(float(risen.x), edge), "Revival must keep the exact core-edge x, including positions beyond the grid.")
	_expect(bool(risen.entered_board), "A skeleton revived at the enemy core must retain entered_board=true.")
	if force_before_rise_finishes:
		game.combat_phase.force_end()
		_expect(game.troops.size() == 1, "Forcing the turn must preserve a living revived skeleton.")
		game.combat_phase.end_combat()
		game.combat_phase.begin_combat()
	var hp_before: int = int(game.blue_core if team == "red" else game.red_core)
	for frame in 600:
		game.animation_clock += STEP
		game.troop_system._move_troops(STEP)
		game.combat_phase.tick(STEP)
		if game.beat_left <= 0.0:
			break
	var hp_after: int = int(game.blue_core if team == "red" else game.red_core)
	_expect(hp_after < hp_before, "Revived skeleton must reach and damage the real enemy core.")
	_expect(game.troops.is_empty() and game.combat_phase.field_clear(), "Core-edge revival must leave no living troop blocking the next turn.")
	_expect(game.beat_left <= 0.0, "Combat must end naturally after core-edge revival, including after a forced turn.")
	print("Skeleton core-edge probe: team=%s x=%.4f forced=%s cleared=%s closed=%s" % [team, edge, force_before_rise_finishes, game.combat_phase.field_clear(), game.beat_left <= 0.0])
	_dispose_game(game)


func _probe_unentered_body(team: String) -> void:
	var game: Node2D = _make_game(team)
	var spawn_x: float = -0.5 if team == "blue" else float(game.COLS) + 0.5
	_kill_skeleton(game, team, spawn_x, false)
	var risen: Dictionary = _rise_after_delay(game)
	if not risen.is_empty():
		_expect(not bool(risen.entered_board), "Revival must preserve entered_board=false for a body still outside its own spawn.")
		_expect(is_equal_approx(float(risen.x), spawn_x), "A body outside its own spawn must keep its position when revived.")
		game.animation_clock += game.troop_system._animation_duration("skeleton_cursed", "death") + 0.001
		for frame in 120:
			game.animation_clock += STEP
			game.troop_system._move_troops(STEP)
		_expect(bool(risen.get("entered_board", false)), "An unentered revived body must enter normally when it marches onto the board.")
	_dispose_game(game)


func _probe_force_with_only_pending_body() -> void:
	var game: Node2D = _make_game()
	_kill_skeleton(game, "red", 5.0)
	game.troop_system._move_troops(0.0)
	_expect(game.combat_phase.force_end(), "Forcing a turn with only a pending body must recover its empty field.")
	game.combat_phase.end_combat()
	game.combat_phase.begin_combat()
	game.animation_clock += 5.0
	game.troop_system._move_troops(0.0)
	_expect(game.troops.is_empty() and game.combat_phase.field_clear(), "A canceled pending revival must not leak into the next combat.")
	_dispose_game(game)


func _ready() -> void:
	_probe_lifecycle()
	for team in ["red", "blue"]:
		_probe_core_edge(team, false)
		_probe_core_edge(team, true)
		_probe_unentered_body(team)
	_probe_force_with_only_pending_body()
	for failure in failures:
		push_error(failure)
	print("PASS: skeleton revival lifecycle, exact core-edge position, board entry, and natural turn end." if failures.is_empty() else "FAIL: skeleton revival runtime probe (%d failures)." % failures.size())
	get_tree().quit(0 if failures.is_empty() else 1)

extends RefCounted
## Uma leitura linear das tropas a cada 0,5s; consultas posteriores são locais.
## ver docs/notas/rituals__hero_ai.md
const SKILL = preload("res://tuning/hero_skill_tuning.tres")
const PROGRESSION = preload("res://tuning/hero_skill_progression.tres")
var game: Node2D
var lanes: Array = []
var own_towers: Array = []
var own_mines: Array = []
var enemy_towers: Array = []
var slots := {}
var hero_level := 1
var danger := 0.0
var push := 0.0
var own_core := 1.0
var enemy_core := 1.0
var gold := 0
var mana := 0
var beat := 1
var _special_types := {}


func _init(match_node: Node2D) -> void:
	game = match_node
	for roster in MatchConfig.HERO_ROSTERS.values():
		_special_types[str(roster.get("especial", ""))] = true


func observe() -> void:
	hero_level = game.hero_skills.level("red")
	beat = int(game.beat)
	gold = game.ritual_system._ai_spendable_gold()
	mana = game.hero_mana.pips("red") if game.hero_mana != null and game.hero_mana.tuning.enabled else 99
	own_core = clampf(float(game.red_core) / maxf(float(game.CORE_MAX_HP), 1.0), 0.0, 1.0)
	enemy_core = clampf(float(game.blue_core) / maxf(float(game.CORE_MAX_HP), 1.0), 0.0, 1.0)
	lanes.clear()
	for band in HeroUltimateBand.choices(game):
		lanes.append({"band": float(band), "allies": [], "enemies": [], "friend_power": 0.0,
			"enemy_power": 0.0, "danger": 0.0, "push": 0.0, "towers": 0, "mines": 0,
			"bins": {}, "buff_count": 0, "call_level": 0, "call_wave": 0})
	var home: Vector2i = game._hero_cell("red")
	var core_edge: float = game.troop_system.movement._score_goal_x({}, false)
	for troop in game.troops:
		if game.troop_system._group_count(troop) <= 0 or troop.has("hero_skill") or troop.has("tower_march_cell"):
			continue
		var team := str(troop.get("team", ""))
		if team != "red" and team != "blue":
			continue
		var x := float(troop.get("x", -1.0))
		if x < 0.0 or x > float(game.COLS) or str(troop.get("intro", "")) != "" or str(troop.get("outro", "")) != "":
			continue
		var lane: Dictionary = lane_for(float(troop.get("home_band", troop.get("wide_offset", 0.5))))
		var lv := int(troop.get("visual_level", 1))
		var hp := int(troop.get("hp", 0))
		var ratio := clampf(float(hp) / maxf(float(game.troop_system._troop_max_hp(troop)), 1.0), 0.0, 1.0)
		var special := _special_types.has(str(troop.get("type", "")))
		var stats: Dictionary = game.troop_system._troop_stats(troop)
		var power := (1.0 + float(lv - 1) * 0.7 + (2.0 if special else 0.0)) * (0.4 + ratio * 0.6)
		var progress := clampf((x if team == "blue" else float(game.COLS) - x) / maxf(float(game.COLS), 1.0), 0.0, 1.0)
		var eligible: bool = not troop.has("hero_lane_team") and PROGRESSION.allows(hero_level, lv, special)
		if team == "red":
			eligible = eligible and game.hero_skills.in_target_grid("red", troop)
		var row := HeroUltimateBand.row_of(game, float(lane.band)) if game.wide_central_lane else float(troop.get("lane", game.FIELD_LANE))
		var width := maxf(float(SKILL.drum_radius_cells), 1.0)
		var bin := Vector2i(floori(x / width), floori(row / width))
		var summary := {"level": lv, "hp": hp, "ratio": ratio, "special": special, "power": power,
			"x": x, "progress": progress, "eligible": eligible, "charmed": troop.has("charm_from"),
			"charmable": game.hero_skills.charm.in_target_grid("red", troop),
			"blessed": troop.has("martyr_team") or bool(troop.get("martyr_risen", false)),
			"fusion": bool(stats.get("slime_fusion", false)) and x > core_edge + float(SKILL.fuse_core_exclusion_cells),
			"buff_bin": bin, "distance": Vector2(home).distance_to(Vector2(x, row))}
		if team == "blue":
			lane.enemies.append(summary)
			lane.enemy_power += power
			lane.danger = maxf(float(lane.danger), progress)
		else:
			lane.allies.append(summary)
			lane.friend_power += power
			lane.push = maxf(float(lane.push), progress)
			if eligible:
				lane.bins[bin] = int(lane.bins.get(bin, 0)) + 1
	_read_towers()
	danger = 0.0
	push = 0.0
	for lane in lanes:
		var deficit: float = maxf(float(lane.enemy_power) - float(lane.friend_power), 0.0)
		lane.danger = clampf((float(lane.danger) - 0.4) * 1.6 + deficit / 12.0, 0.0, 1.0) if not lane.enemies.is_empty() else 0.0
		danger = maxf(danger, float(lane.danger))
		push = maxf(push, float(lane.push))
		var nearest_anchor := INF
		for ally in lane.allies:
			if not bool(ally.eligible):
				continue
			var count := int(lane.bins.get(ally.buff_bin, 0))
			var approach: float = float(ally.distance) - float(count - 1) * 0.2
			if approach < nearest_anchor:
				nearest_anchor = approach
				lane.buff_count = count


func lane_for(band: float) -> Dictionary:
	if lanes.size() == 1:
		return lanes[0]
	var nearest := MarchBand.nearest_band(band)
	for lane in lanes:
		if is_equal_approx(float(lane.band), nearest):
			return lane
	return lanes[0]


func tower_lane(cell: Vector2i) -> Dictionary:
	return lane_for(MarchBand.for_tower(game, cell))


func _read_towers() -> void:
	own_towers.clear()
	own_mines.clear()
	enemy_towers.clear()
	slots.clear()
	for cell in game.towers:
		var team := str(game.towers[cell])
		if team == "blue":
			enemy_towers.append(cell)
		if team != "red" or (game.tower_march != null and game.tower_march.away(cell)):
			continue
		var slot: String = game.tower_system._tower_slot(cell)
		slots[slot] = int(slots.get(slot, 0)) + 1
		var lane := tower_lane(cell)
		if slot == "mina":
			own_mines.append(cell)
			lane.mines += 1
			continue
		own_towers.append(cell)
		lane.towers += 1
		if game.tower_system.state._is_tower_disabled(cell) or TowerSell.being_sold(game, cell):
			continue
		if slot == "especial" and hero_level < int(PROGRESSION.special_level):
			continue
		var wave: Array = game.tower_system._tower_reinforcement_levels(cell, slot)
		var eligible_levels := 0
		var best_level := 0
		for lv in wave:
			if int(lv) <= PROGRESSION.max_troop_level(hero_level):
				eligible_levels += 1
				best_level = maxi(best_level, int(lv))
		if eligible_levels == 0:
			continue
		var wave_count := eligible_levels
		if str(game.tower_variants.get(cell, "")) == "gemeos":
			wave_count *= 2
		if best_level > int(lane.call_level) or (best_level == int(lane.call_level) and wave_count > int(lane.call_wave)):
			lane.call_level = best_level
			lane.call_wave = wave_count

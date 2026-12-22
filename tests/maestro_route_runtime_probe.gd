extends Node

const MATCH_SCRIPT := preload("res://scripts/arcane_feint_match.gd")

func _ready() -> void:
	var failures: Array[String] = []
	var game := MATCH_SCRIPT.new() as Node2D
	add_child(game)
	game.set_process(false)
	game.reveal_enabled = false
	game.wide_central_lane = true
	game.map_layout._apply_map_layout()
	game.beat = 5
	MatchDebug.maestro_always = true
	for team in ["blue", "red"]:
		for band in [MarchBand.TUNING.north, MarchBand.TUNING.south]:
			var home: Vector2i = HeroMotion.home_cell(game, team)
			if team == "blue":
				game.blue_cell = home
			else:
				game.red_cell = home
			var origin := HeroMotion.draw_pos(game, team)
			var enemy := "red" if team == "blue" else "blue"
			var tower := Vector2i(game.red_zone_min_x() if team == "blue" else 1, 0 if band < 0.5 else game.ROWS - 1)
			game.towers[tower] = enemy
			game.tower_archetypes[tower] = "melee_base"
			game.tower_levels[tower] = 1
			game.hero_ultimate_system._begin(team, band)
			var troop: Dictionary = game.hero_lane_unit.unit(team)
			if troop.is_empty():
				failures.append("Maestro não saiu imediatamente: %s/%s" % [team, band])
				continue
			if not game.hero_ultimate_active.is_empty():
				failures.append("Maestro entrou na encenação antiga.")
			var body_origin: Vector2 = game.hero_lane_unit.world_pos(team) + Vector2(0.0, game.hero_lane_unit.tuning.lane_body_lift_px)
			if body_origin.distance_to(origin) > 0.01:
				failures.append("Maestro não saiu do pé real da casa.")
			var target := Vector2(float(troop.intro_walk_target_x), float(game.FIELD_LANE) + float(game.FIELD_SPAN) * band)
			var split := HeroMaestro.entry_split(troop, target)
			var started: float = game.animation_clock
			game.animation_clock = started + float(troop.intro_walk_duration) * split
			game.troop_system._move_troops(0.01)
			var middle := Vector2(float(game.COLS - 1) * 0.5, float(game.FIELD_LANE) + float(game.FIELD_SPAN) * 0.5)
			if Vector2(float(troop.x), float(troop.lane)).distance_to(middle) > 0.01:
				failures.append("Maestro não passou pelo centro.")
			game.animation_clock = started + float(troop.intro_walk_duration) + 0.0001
			game.troop_system._move_troops(0.01)
			if str(troop.intro) != "" or absf(float(troop.wide_offset) - band) > 0.001:
				failures.append("Maestro não entrou na faixa escolhida.")
			var elapsed := float(troop.intro_walk_duration)
			for frame in 600:
				game.animation_clock += 1.0 / 60.0
				elapsed += 1.0 / 60.0
				game.troop_system._move_troops(1.0 / 60.0)
				game.hero_lane_unit._place(team, troop, 1.0 / 60.0)
				if HeroMaestro.is_holding(troop):
					break
			if not HeroMaestro.is_holding(troop) or str(game.towers[tower]) != team:
				failures.append("Maestro não dominou a torre: %s/%s" % [team, band])
			print("Maestro %s faixa %.2f: torre dominada em %.2fs" % [team, band, elapsed])
			game.hero_lane_unit.retire(team)
			game.towers.erase(tower)
	game.free()
	MatchDebug.maestro_always = false
	for failure in failures:
		push_error(failure)
	print("PASS: origem na casa, centro, faixa e domínio nos dois times." if failures.is_empty() else "FAIL: rota Maestro")
	get_tree().quit(0 if failures.is_empty() else 1)

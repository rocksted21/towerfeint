extends SceneTree

const MATCH_SCRIPT = preload("res://scripts/arcane_feint_match.gd")
const NET_MATCH_SCRIPT = preload("res://scripts/net/net_match.gd")
const TOWER_RANGE_SHAPE = preload("res://scripts/towers/tower_range_shape.gd")
const CoreGate = preload("res://scripts/rendering/core_gate.gd")
const CoreHitbox = preload("res://scripts/match/core_hitbox.gd")
## Lê da tabela de economia (ver scripts/match/economy_tuning.gd) em vez de
## repetir o número: os testes checam a REGRA (não cobra antes de resolver, não
## gasta sem alvo), não o preço do dia.
const INTERRUPT_COST: int = preload("res://tuning/economy_tuning.tres").interrupt_cost
## Desde 2026-09-06 o portão do INTERROMPER é CARGA, não ouro (ver
## scripts/match/interrupt_charges.gd). Os testes abaixo checam a mesma REGRA de
## sempre — não cobra antes de resolver, não gasta sem alvo — só que na moeda
## nova; e um teste novo cobre o loop que motivou a mudança inteira: blefe
## mordido devolve carga pra quem blefou.
const CHARGE_TUNING := preload("res://tuning/interrupt_charge_tuning.tres")

var failures := 0

func _init() -> void:
	_test_hud_and_starting_gold()
	_test_turn_zero_tower_builds_instantly()
	_test_income_is_a_single_turn_deposit()
	_test_ai_cannot_start_interrupt_without_gold()
	_test_ai_interrupt_payment_is_deferred()
	_test_ai_does_not_build_special_tower()
	_test_ai_persists_selected_spawn_grid_for_tower()
	_test_ai_alternates_tower_lanes()
	_test_ai_first_order_is_always_the_neutral_tower_capture()
	_test_interrupt_fails_without_gold_at_resolution()
	_test_interrupt_cancels_and_charges_at_resolution()
	_test_interrupt_does_not_charge_without_a_target()
	_test_player_interrupt_uses_the_same_rule()
	_test_a_bitten_feint_pays_the_bluffer_in_charges()
	_test_missed_feint_stuns_on_resolution_beat_only()
	_test_tower_completion_creates_a_world_alert()
	_test_troops_form_persistent_groups_in_combat()
	_test_wide_lane_troops_from_south_can_score()
	_test_haunting_elite_finishes_at_enemy_core()
	_test_different_troop_types_share_a_combat_zone_without_merging()
	_test_base_reinforcements_spawn_one_unit_per_team_regardless_of_beat()
	_test_base_reinforcements_alternate_troop_type_each_beat()
	_test_beholder_attacks_from_two_grids_behind_the_frontline()
	_test_ranged_without_escort_still_attacks_in_wide_field()
	_test_special_never_pulls_an_enemy_back_toward_its_core()
	_test_special_skills_keep_the_primary_target_as_the_area_center()
	_test_special_skill_finishes_after_primary_target_dies()
	_test_only_one_ranged_troop_supports_a_direct_fight()
	_test_melee_engages_the_ranged_attacker_targeting_it()
	_test_vigia_cruzado_spawns_and_targets_opposite_grid()
	_test_ricochete_returns_a_second_target_for_the_same_projectile()
	_test_ranged_support_slot_does_not_change_owner_by_distance()
	_test_dobra_briga_adds_only_one_direct_slot()
	_test_dobra_briga_positions_beside_an_occupied_target()
	_test_elite_duel_never_starts_generic_flank()
	_test_rouba_posto_transfers_the_frontline_without_creating_a_second_fight()
	_test_melee_troops_only_attack_in_melee_range()
	_test_beholder_formation_never_moves_it_backwards()
	_test_different_melee_troops_keep_stable_visual_slots()
	_test_wide_troops_keep_their_spawn_grid_during_overtake()
	_test_melee_attracts_and_fights_only_inside_its_grid()
	_test_second_troop_only_skips_an_occupied_same_grid_fight()
	_test_blocked_troop_detours_through_body_corridor()
	_test_overlapping_troop_bodies_separate_without_leaving_grid()
	_test_base_melee_does_not_side_step_around_enemy()
	_test_second_troop_cannot_claim_the_same_direct_combat_slot()
	_test_wide_neutral_tower_has_explicit_grid_one_feeder()
	_test_every_row_of_a_zone_feeds_the_same_half()
	_test_band_halo_covers_every_row_of_its_half()
	_test_wave_enters_on_the_grid_of_the_clicked_row()
	_test_tower_hit_cannot_push_troop_out_of_spawn_grid()
	_test_group_damage_preserves_individual_member_health()
	_test_tower_fires_once_per_attack_interval()
	_test_tower_upgrade_range_grows_laterally_only()
	_test_tower_level_attack_profiles()
	_test_tower_projectiles_are_configurable_per_level()
	_test_ranged_tower_alternates_between_its_two_shooters()
	_test_ranged_tower_shooter_animations_follow_level_and_facing()
	_test_neutral_capture_feint()
	_test_capture_is_neutral_only_and_marks_ownership()
	_test_profane_disables_an_enemy_tower_for_two_beats()
	_test_blackout_waits_for_contest_resolution_not_hero_arrival()
	_test_captured_towers_cannot_be_profaned()
	_test_tower_context_menu_offers_only_relevant_actions()
	_test_return_to_paused_ritual_is_available_from_its_cell()
	_test_starting_a_new_ritual_abandons_the_previous_one()
	_test_capture_contest_starts_with_hidden_bid()
	_test_capture_contest_bid_controls()
	_test_capture_contest_keeps_only_the_winning_action()
	_test_capture_contest_tie_cancels_both_actions()
	_test_last_stage_interrupt_resolves_before_completion()
	_test_interrupt_requires_a_nearby_hero()
	_test_arrival_waits_until_the_next_beat_to_cast()
	_test_new_order_does_not_overwrite_active_movement()
	_test_ritual_orders_stop_next_to_their_target()
	_test_ritual_orders_respect_the_other_hero_destination()
	_test_ritual_reports_no_space_when_all_adjacent_cells_are_occupied()
	_test_each_active_tower_spawns_one_reinforcement_per_beat()
	_test_tower_reinforcements_alternate_between_subgrids_north_and_south()
	_test_comeback_lane_duplicates_adjacent_tower_reinforcements()
	_test_pending_tower_reinforcement_is_cancelled_when_source_is_lost()
	_test_tower_upgrade_keeps_troop_type_and_changes_visible_level()
	_test_melee_tower_is_planted_on_the_aimed_row()
	_test_tall_towers_always_stand_on_the_lower_row_of_their_zone()
	_test_upgraded_melee_tower_steps_down_to_fit_its_second_row()
	_test_wide_towers_stand_centered_on_the_aimed_column()
	_test_special_rosters_and_scene_names_are_aligned()
	if failures == 0:
		print("PASS: 70 Arcane Feint economy, towers, reinforcement provenance, troop groups, capture, profanation, tower-menu, paused rituals, movement, interruption, feint, contest, hero positioning, variants, and world-alert tests")
		quit(0)
	else:
		push_error("FAIL: %d Arcane Feint tests failed" % failures)
		quit(1)

func _new_game() -> Node2D:
	var game := MATCH_SCRIPT.new() as Node2D
	root.add_child(game)
	game.call("_ready")
	# FASE DE REVELAÇÃO desligada (2026-08-29, ver game.REVEAL_SECONDS): ela
	# parte a virada em duas e a metade de baixo (_resolve_beat) só roda
	# quando a pausa termina, lá no _process. Estes testes chamam
	# _start_beat() direto e conferem o resultado na linha seguinte — sem
	# isto, todos leriam a virada pela metade.
	game.reveal_enabled = false
	return game

func _dispose(game: Node2D) -> void:
	root.remove_child(game)
	game.free()

func _enable_wide_field(game: Node2D) -> void:
	game.wide_central_lane = true
	game.map_layout._apply_map_layout()

func _expect(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)

func _test_hud_and_starting_gold() -> void:
	var game := _new_game()
	_expect(game.blue_gold == 45 and game.red_gold == 45, "Starting gold must be 45 for both teams.")
	_expect(game.hud != null, "HUD must be created when the match starts.")
	# NENHUM ouro na HUD desde 2026-09-06: o do adversario saiu em 2026-09-04 e
	# o do jogador saiu agora, os dois pra placa do proprio heroi no tabuleiro
	# (ver scripts/heroes/hero_status_pip.gd). O teste guarda essa decisao —
	# se um GoldLabel voltar pro dock, alguem desfez a simetria sem querer.
	_expect(game.hud.get_node_or_null("LeftDock/GoldRow") == null, "Gold must not live in the dock — it belongs to the hero nameplate.")
	_expect(game.hud.get_node_or_null("LeftDock/CoreValueRow") == null, "Core HP must not live in the dock — the core itself is on the board.")
	_expect(game.beat == 0, "Beat counter must start at zero even without a visible turn label.")
	_dispose(game)

func _test_income_is_a_single_turn_deposit() -> void:
	var game := _new_game()
	game._process(1.0)
	_expect(game.blue_gold == 45 and game.red_gold == 45, "Gold must not tick up during a turn.")
	game.red_gold = 0
	game._deposit_turn_income()
	_expect(game.blue_gold == 50 and game.red_gold == 5, "A turn deposit must add exactly 5 gold once to each team.")
	_dispose(game)

func _test_turn_zero_tower_builds_instantly() -> void:
	var game := _new_game()
	var target := Vector2i(2, 1)
	var order := {
		"type": "tower",
		"target": target,
		"cost": game.tower_system._tower_cost_for_slot("melee_base"),
		"slot": "melee_base",
		"variant": "",
		"aim": TowerAim.NEAR,
		"feeder_row": target.y,
	}
	game.turn_zero_system.phase = "prep"
	game.order_sealed = true
	game.queued_order = order
	var gold_before: int = game.blue_gold
	game.turn_zero_system.tick(0.0)
	_expect(game.towers.get(target, "") == "blue", "The first tower must be completed during Turn Zero preparation.")
	_expect(game.tower_levels.get(target, 0) == 1, "The instant first tower must start at level 1.")
	_expect(game.blue_gold == gold_before - int(order.cost), "The instant first tower must charge its normal cost.")
	_expect(game.queued_order.is_empty() and not game.order_sealed, "The instant first tower must clear the queued opening order.")
	_expect(game.turn_zero_system.phase == "done", "Completing the first tower must release the match into the next beat.")
	_dispose(game)

	# Partidas simplificadas podem começar sem Turn Zero; o commit da virada 1
	# precisa aplicar exatamente o mesmo atalho.
	game = _new_game()
	game.beat = 1
	game.turn_zero_system.phase = "off"
	game.order_sealed = true
	game.queued_order = order.duplicate(true)
	var result: Dictionary = game.beat_cycle.consume_blue_queued_order()
	_expect(bool(result.get("instant_tower", false)), "The first tower must also be instant when Turn Zero is disabled.")
	_expect(game.towers.get(target, "") == "blue" and game.blue_active.is_empty(), "The no-Turn-Zero opening must not send the hero to build the first tower.")
	_expect(game.troops.any(func(troop): return troop.team == "blue"), "The instant blue opening tower must release its first troop immediately.")
	_dispose(game)

	# O mesmo vale para a torre instantânea do adversário: ela é concluída depois
	# da leva normal no commit e precisa receber a própria leva sem repetir o P1.
	game = _new_game()
	game.beat = 1
	var red_target := Vector2i(6, 1)
	var red_order := order.duplicate(true)
	red_order["target"] = red_target
	red_order["feeder_row"] = red_target.y
	_expect(game.ritual_progress._complete_initial_tower("red", red_order), "The red opening tower must complete through the instant path.")
	game.beat_cycle._spawn_initial_tower_reinforcement(red_order)
	_expect(game.troops.any(func(troop): return troop.team == "red"), "The instant red opening tower must release its first troop immediately.")
	_dispose(game)

func _test_ai_cannot_start_interrupt_without_gold() -> void:
	var game := _new_game()
	# A abertura fixa da IA (sempre disputar a torre neutra) já foi testada à
	# parte (ver _test_ai_first_order_is_always_the_neutral_tower_capture);
	# aqui o teste é sobre a reação DEPOIS da abertura.
	game.red_opening_stage = 3
	game.red_gold = 999
	game.interrupt_charges.load_net_state({"ic_red": 0, "ic_red_cd": 2})
	game.blue_project = {"type": "tower", "target": Vector2i(4, 3), "progress": 0, "started_beat": 1}
	var order: Dictionary = game._choose_enemy_order()
	_expect(order.type != "interrupt", "AI must not start an interrupt with no charge, however rich it is.")
	_expect(game.interrupt_charges.charges("red") == 0, "A refused interrupt must not touch the charge stock.")
	_dispose(game)

func _test_ai_interrupt_payment_is_deferred() -> void:
	var game := _new_game()
	game.red_opening_stage = 3
	game.red_gold = INTERRUPT_COST
	game.interrupt_charges.load_net_state({"ic_red": 1, "ic_red_cd": 0})
	game.blue_project = {"type": "tower", "target": Vector2i(4, 3), "progress": 0, "started_beat": 1}
	var order: Dictionary = game._choose_enemy_order()
	_expect(order.type == "interrupt", "AI should choose an interrupt while it holds a charge.")
	_expect(game.interrupt_charges.charges("red") == 1, "AI interrupt must not spend the charge before it resolves.")
	_expect(game.red_gold == INTERRUPT_COST, "AI interrupt must not charge gold at all any more.")
	_dispose(game)

func _test_ai_does_not_build_special_tower() -> void:
	var game := _new_game()
	_expect(game.ritual_ai._ai_tower_slot_allowed("melee_especial"), "The AI must allow the elite melee tower.")
	_expect(not game.ritual_ai._ai_tower_slot_allowed("especial"), "The AI must not allow the special tower for now.")
	game.red_opening_stage = 2
	game.red_gold = 999
	var opening_order: Dictionary = game.ritual_ai.choose_enemy_order()
	_expect(opening_order.get("slot", "") == "melee_especial", "The AI opening must use the elite melee tower instead of the special tower.")
	for amount in 8:
		game.towers.clear()
		for index in amount:
			game.towers[Vector2i(index, 0)] = "red"
		var picked_slot: String = game.tower_system._pick_ai_tower_slot()
		_expect(picked_slot != "especial", "The AI tower rotation must never select the special tower.")
	_dispose(game)

func _test_ai_persists_selected_spawn_grid_for_tower() -> void:
	var game := _new_game()
	game.red_opening_stage = 3
	game.red_gold = 999
	var order: Dictionary = game.ritual_ai._ai_tower_order(game.red_gold)
	_expect(order.get("type", "") == "tower", "The normal AI must still be able to create a tower.")
	var selected_grid := int(order.get("feeder_row", -1))
	_expect(game.tower_rows.has(selected_grid), "The AI tower order must choose a valid construction grid.")
	if order.get("type", "") == "tower":
		game._complete_project("red", order)
		var target: Vector2i = order.target
		_expect(int(game.tower_feeder_row.get(target, -1)) == selected_grid, "The AI-selected grid must be stored on the completed tower.")
		game.pending_troop_spawns.clear()
		game._spawn_tower_reinforcements()
		var matching_spawns: Array = game.pending_troop_spawns.filter(func(spawn): return spawn.get("source_tower", Vector2i(-999, -999)) == target)
		_expect(not matching_spawns.is_empty(), "The completed AI tower must queue a reinforcement.")
		if not matching_spawns.is_empty():
			var tower_spawn: Dictionary = matching_spawns[0]
			_expect(int(tower_spawn.get("lane", -1)) in game.tower_system._tower_reinforcement_lane_pool(selected_grid), "Tower reinforcements must spawn in the lane belonging to the selected grid.")
	_dispose(game)

func _test_ai_alternates_tower_lanes() -> void:
	var game := _new_game()
	var initial_rows: Array[int] = game.tower_system._ai_tower_foot_rows()
	_expect(initial_rows.size() >= 2, "The AI must have at least two build lanes on the standard map.")
	if initial_rows.size() >= 2:
		var first_lane := initial_rows[0]
		game.towers[Vector2i(6, 0)] = "red"
		game.tower_feeder_row[Vector2i(6, 0)] = first_lane
		var next_rows: Array[int] = game.tower_system._ai_tower_foot_rows()
		_expect(next_rows[0] != first_lane, "After building in one lane, the AI must prefer the lane with fewer towers.")
	_dispose(game)

func _test_ai_first_order_is_always_the_neutral_tower_capture() -> void:
	var game := _new_game()
	# A única regra fixa exigida pro comportamento da IA: a primeira ordem da
	# partida, sem exceção, é disputar a torre neutra central (5,0) — mesmo
	# que ela também tivesse gold pra reagir a outra coisa.
	game.red_gold = 999
	game.blue_project = {"type": "tower", "target": Vector2i(4, 3), "progress": 0, "started_beat": 1}
	var order: Dictionary = game._choose_enemy_order()
	_expect(order.type == "capture" and order.target == Vector2i(5, 1), "The AI's very first order must always be capturing the neutral tower.")
	_expect(game.red_opening_stage == 1, "The opening stage must advance after the AI's first order.")
	_dispose(game)

func _test_interrupt_fails_without_gold_at_resolution() -> void:
	var game := _new_game()
	game.red_gold = 999
	game.interrupt_charges.load_net_state({"ic_red": 0, "ic_red_cd": 2})
	game.red_cell = Vector2i(5, 3)
	game.red_project = {"type": "interrupt", "target": Vector2i(5, 3), "progress": 0, "started_beat": 1, "cost": 0}
	game.blue_project = {"type": "tower", "target": Vector2i(5, 3), "progress": 0, "started_beat": 1}
	game._advance_projects()
	_expect(not game.blue_project.is_empty(), "A charge-less interrupt must not cancel the enemy ritual.")
	_expect(game.red_gold == 999, "A failed interrupt must not charge gold.")
	_dispose(game)

func _test_interrupt_cancels_and_charges_at_resolution() -> void:
	var game := _new_game()
	game.red_gold = INTERRUPT_COST
	game.interrupt_charges.load_net_state({"ic_red": 1, "ic_red_cd": 0})
	game.red_cell = Vector2i(5, 3)
	game.red_project = {"type": "interrupt", "target": Vector2i(5, 3), "progress": 0, "started_beat": 1, "cost": 0}
	game.blue_project = {"type": "tower", "target": Vector2i(5, 3), "progress": 0, "started_beat": 1}
	game._advance_projects()
	_expect(game.blue_project.is_empty(), "An interrupt backed by a charge must cancel the enemy ritual.")
	_expect(game.interrupt_charges.charges("red") == 0, "A successful interrupt must spend exactly one charge.")
	_expect(game.red_gold == INTERRUPT_COST, "A successful interrupt must not touch gold any more.")
	_expect(game.floating_alerts.size() == 1 and game.floating_alerts[0].text == "TORRE CANCELADA!", "A cancelled tower must create a floating world alert.")
	_dispose(game)

func _test_interrupt_does_not_charge_without_a_target() -> void:
	var game := _new_game()
	game.red_gold = INTERRUPT_COST
	game.interrupt_charges.load_net_state({"ic_red": 1, "ic_red_cd": 0})
	game.red_cell = Vector2i(5, 3)
	game.red_project = {"type": "interrupt", "target": Vector2i(5, 3), "progress": 0, "started_beat": 1, "cost": 0}
	game._advance_projects()
	_expect(game.interrupt_charges.charges("red") == 1, "An interrupt without a target must not spend a charge.")
	_expect(game.red_gold == INTERRUPT_COST, "An interrupt without a target must not spend gold.")
	_expect(game.red_project.is_empty(), "An interrupt without a target must be cleared.")
	_dispose(game)

func _test_player_interrupt_uses_the_same_rule() -> void:
	var game := _new_game()
	game.blue_gold = 999
	game.interrupt_charges.load_net_state({"ic_blue": 0, "ic_blue_cd": 2})
	game.blue_cell = Vector2i(5, 3)
	game.blue_project = {"type": "interrupt", "target": Vector2i(5, 3), "progress": 0, "started_beat": 1, "cost": 0}
	game.red_project = {"type": "tower", "target": Vector2i(5, 3), "progress": 0, "started_beat": 1}
	game._advance_projects()
	_expect(not game.red_project.is_empty(), "A charge-less player interrupt must not cancel the enemy ritual.")
	_expect(game.blue_gold == 999, "A failed player interrupt must not charge gold.")
	_dispose(game)

## O LOOP QUE MOTIVOU A MUDANÇA INTEIRA (2026-09-06, ver
## scripts/match/interrupt_charge_tuning.gd): quem blefa e é MORDIDO sai da
## troca com munição — é isso que faz o feint valer a pena e o INTERROMPER virar
## leitura em vez de reflexo. Sem esta regra o blefe só tirava recurso do outro,
## uma punição que ninguém sentia dois turnos depois.
func _test_a_bitten_feint_pays_the_bluffer_in_charges() -> void:
	var game := _new_game()
	game.interrupt_charges.load_net_state({"ic_red": 1, "ic_red_cd": 0, "ic_blue": 0, "ic_blue_cd": 3})
	game.red_cell = Vector2i(5, 3)
	game.red_project = {"type": "interrupt", "target": Vector2i(5, 3), "progress": 0, "started_beat": 1, "cost": 0}
	# BLEFE do azul: mesma forma de um "tower", tipo "feint" — é o prefixo que
	# ritual_system._try_resolve_interrupt lê pra saber que a mordida foi numa
	# mentira (ver game._plan_at, todo feint começa com "feint").
	game.blue_project = {"type": "feint", "target": Vector2i(5, 3), "progress": 0, "started_beat": 1}
	game._advance_projects()
	_expect(game.blue_project.is_empty(), "Interrupting a feint still cancels the (fake) ritual.")
	_expect(game.interrupt_charges.charges("red") == 0, "Biting a feint costs the biter a charge all the same.")
	_expect(game.interrupt_charges.charges("blue") == CHARGE_TUNING.feint_bite_reward, "A bitten feint must pay its bluffer in charges.")
	_dispose(game)

func _test_missed_feint_stuns_on_resolution_beat_only() -> void:
	var game := _new_game()
	game.beat = 4
	var feint := {"type": "feint", "target": Vector2i(4, 3), "progress": 3, "started_beat": 1}
	game._complete_project("blue", feint)
	_expect(game.hero_stun.stunned("blue"), "A missed feint must stun on the beat in which it resolves, giving the opponent that beat freely.")
	game.beat = 5
	_expect(not game.hero_stun.stunned("blue"), "A missed feint stun must end before the next beat.")
	_dispose(game)

func _test_tower_completion_creates_a_world_alert() -> void:
	var game := _new_game()
	var target := Vector2i(4, 3)
	game._complete_project("blue", {"type": "tower", "target": target, "progress": 3, "started_beat": 1})
	_expect(game.towers.get(target) == "blue", "A completed tower must be owned by its builder.")
	# "TORRE CONSTRUÍDA!" alert removido a pedido do usuário (2026-08-27); torre concluída não cria mais aviso.
	_expect(game.floating_alerts.is_empty(), "A completed tower must no longer create a world alert.")
	_dispose(game)

func _test_each_active_tower_spawns_one_reinforcement_per_beat() -> void:
	var game := _new_game()
	game._spawn_tower_reinforcements()
	_expect(game.troops.is_empty() and game.pending_troop_spawns.size() == 2, "Tower reinforcements must enter the spawn queue instead of appearing in the beat frame.")
	game._process_troop_spawn_queue()
	_expect(game.troops.size() == 1, "Only one queued troop may materialize in a frame.")
	game._process_troop_spawn_queue()
	_expect(game.troops.size() == 2, "Each owned level-1 tower must spawn exactly one troop per beat.")
	# As duas torres iniciais entram como "melee_base" em tower_archetypes,
	# que resolve pro orc_grunt/zombie no roster de cada herói.
	_expect(game.troops.filter(func(troop): return troop.team == "blue").all(func(troop): return troop.type == "orc_grunt"), "The starting blue tower must spawn the Orc's melee_base unit.")
	_expect(game.troops.filter(func(troop): return troop.team == "red").all(func(troop): return troop.type == "zombie"), "The starting red tower must spawn the Vampire's melee_base unit.")
	_dispose(game)

func _test_tower_reinforcements_alternate_between_subgrids_north_and_south() -> void:
	var game := _new_game()
	_enable_wide_field(game)
	game.towers.clear()
	game.tower_levels.clear()
	game.tower_archetypes.clear()
	game.tower_feeder_row.clear()
	var north_tower := Vector2i(2, int(game.tower_rows[1]))
	var south_tower := Vector2i(8, int(game.tower_rows[3]))
	game.towers[north_tower] = "blue"
	game.towers[south_tower] = "red"
	game.tower_levels[north_tower] = 1
	game.tower_levels[south_tower] = 1
	game.tower_archetypes[north_tower] = "melee_base"
	game.tower_archetypes[south_tower] = "melee_base"
	game.tower_feeder_row[north_tower] = int(game.tower_rows[1])
	game.tower_feeder_row[south_tower] = int(game.tower_rows[3])
	var north_bands: Array = MarchBand.tower_spawn_bands(game, int(game.tower_feeder_row[north_tower]))
	var south_bands: Array = MarchBand.tower_spawn_bands(game, int(game.tower_feeder_row[south_tower]))
	var north_first := MarchBand.for_tower(game, north_tower)
	var south_first := MarchBand.for_tower(game, south_tower)
	for _beat in 4:
		game._spawn_tower_reinforcements()
	var north_spawns: Array = game.pending_troop_spawns.filter(func(spawn): return spawn.get("source_tower", Vector2i(-1, -1)) == north_tower)
	var south_spawns: Array = game.pending_troop_spawns.filter(func(spawn): return spawn.get("source_tower", Vector2i(-1, -1)) == south_tower)
	_expect(north_spawns.size() == 4, "A north melee_base tower must queue four troops across four reinforcement calls.")
	_expect(south_spawns.size() == 4, "A south melee_base tower must queue four troops across four reinforcement calls.")
	for index in mini(north_spawns.size(), south_spawns.size()):
		var north_spawn: Dictionary = north_spawns[index]
		var south_spawn: Dictionary = south_spawns[index]
		var expected_north := north_first if index % 2 == 0 else (float(north_bands[1]) if is_equal_approx(north_first, float(north_bands[0])) else float(north_bands[0]))
		var expected_south := south_first if index % 2 == 0 else (float(south_bands[1]) if is_equal_approx(south_first, float(south_bands[0])) else float(south_bands[0]))
		_expect(is_equal_approx(float(north_spawn.get("wide_offset_hint", -1.0)), expected_north), "A north tower must alternate every reinforcement between its two north grids.")
		_expect(is_equal_approx(float(south_spawn.get("wide_offset_hint", -1.0)), expected_south), "A south tower must alternate every reinforcement between its two south grids.")
		_expect(int(north_spawn.get("lane", -1)) == int(game.FIELD_LANE), "Alternating a north spawn must keep it in the north lane.")
		_expect(int(south_spawn.get("lane", -1)) == int(game.FIELD_LANE), "Alternating a south spawn must keep it in the south lane.")
	_dispose(game)

## A faixa de virada duplica os reforços das torres da zona adjacente;
## a leva normal continua entrando no campo central.
func _test_comeback_lane_duplicates_adjacent_tower_reinforcements() -> void:
	var game := _new_game()
	game.wide_central_lane = true
	game.map_layout._apply_map_layout()
	game.comeback_lane_system.active = true
	game.comeback_lane_system.open_north = true
	game.comeback_lane_system.lane_row = -2
	game.towers.clear()
	game.tower_levels.clear()
	game.tower_archetypes.clear()
	game.tower_feeder_row.clear()
	var north_melee_tower := Vector2i(2, 0)
	var north_ranged_tower := Vector2i(4, 1)
	var south_tower := Vector2i(8, 7)
	game.towers[north_melee_tower] = "blue"
	game.towers[north_ranged_tower] = "blue"
	game.towers[south_tower] = "red"
	game.tower_levels[north_melee_tower] = 1
	game.tower_levels[north_ranged_tower] = 1
	game.tower_levels[south_tower] = 1
	game.tower_archetypes[north_melee_tower] = "melee_base"
	game.tower_archetypes[north_ranged_tower] = "alcance"
	game.tower_archetypes[south_tower] = "melee_base"
	game.tower_feeder_row[north_melee_tower] = 0
	game.tower_feeder_row[north_ranged_tower] = 1
	game.tower_feeder_row[south_tower] = 7
	game.tower_system._spawn_tower_reinforcements()
	var blue_melee_spawns: Array = game.pending_troop_spawns.filter(func(spawn): return spawn.get("source_tower") == north_melee_tower)
	var blue_ranged_spawns: Array = game.pending_troop_spawns.filter(func(spawn): return spawn.get("source_tower") == north_ranged_tower)
	var red_spawns: Array = game.pending_troop_spawns.filter(func(spawn): return spawn.get("source_tower") == south_tower)
	var blue_melee_field: Array = blue_melee_spawns.filter(func(spawn): return int(spawn.lane) == int(game.FIELD_LANE))
	var blue_melee_echo: Array = blue_melee_spawns.filter(func(spawn): return int(spawn.lane) == -2)
	var blue_ranged_field: Array = blue_ranged_spawns.filter(func(spawn): return int(spawn.lane) == int(game.FIELD_LANE))
	var blue_ranged_echo: Array = blue_ranged_spawns.filter(func(spawn): return int(spawn.lane) == -2)
	_expect(blue_melee_field.size() == 1 and blue_melee_echo.size() == 1, "A north melee tower must keep its field spawn and add one matching comeback-lane spawn.")
	_expect(blue_ranged_field.size() == 2 and blue_ranged_echo.size() == 2, "A north ranged tower must duplicate both of its normal field-grid spawns into the comeback lane.")
	_expect(red_spawns.size() == 1 and int(red_spawns[0].lane) == int(game.FIELD_LANE), "A tower outside the opened north side must keep feeding only the field.")
	for field_spawn in blue_melee_field + blue_ranged_field:
		var matching_echo: Array = (blue_melee_echo + blue_ranged_echo).filter(func(spawn):
			return (
				int(spawn.lane) == -2
				and spawn.get("source_tower") == field_spawn.get("source_tower")
				and str(spawn.type) == str(field_spawn.type)
				and int(spawn.level) == int(field_spawn.level)
				and is_equal_approx(float(spawn.wide_offset_hint), float(field_spawn.wide_offset_hint))
				and is_equal_approx(float(spawn.delay), float(field_spawn.delay))
			)
		)
		_expect(matching_echo.size() == 1, "Each adjacent-zone field spawn must have an equivalent comeback-lane copy.")
	# O id -2 da faixa norte também precisa sobreviver à fila e virar corredor.
	for _spawn_index in 8:
		game.troop_system._process_troop_spawn_queue(100.0)
	var north_lane_troops: Array = game.troops.filter(func(troop): return troop.team == "blue" and int(troop.lane) == -2)
	_expect(north_lane_troops.size() == 3, "North comeback-lane reinforcements must be spawned from the pending queue.")
	_expect(north_lane_troops.all(func(troop): return troop.has(TroopRunnerRoute.ROW)), "North comeback-lane reinforcements must receive the runner route.")
	_expect(not red_spawns.any(func(spawn): return int(spawn.lane) == -2), "The unadjacent construction zone must not feed the open comeback lane.")
	game.pending_troop_spawns.clear()
	game.comeback_lane_system.open_north = false
	game.comeback_lane_system.lane_row = int(game.ROWS)
	game.tower_system._spawn_tower_reinforcements()
	var south_blue_spawns: Array = game.pending_troop_spawns.filter(func(spawn): return spawn.team == "blue")
	var south_red_spawns: Array = game.pending_troop_spawns.filter(func(spawn): return spawn.team == "red")
	_expect(south_blue_spawns.size() == 3 and south_blue_spawns.all(func(spawn): return int(spawn.lane) == int(game.FIELD_LANE)), "Opening the south must leave north-zone towers on the central field only.")
	_expect(south_red_spawns.size() == 2 and south_red_spawns.any(func(spawn): return int(spawn.lane) == int(game.FIELD_LANE)) and south_red_spawns.any(func(spawn): return int(spawn.lane) == int(game.ROWS)), "Opening the south must preserve the south tower's field spawn and add its lane copy.")
	game.pending_troop_spawns.clear()
	game.wave_hold.set_armed("blue", true)
	game.wave_hold.begin_beat()
	game.tower_system._spawn_tower_reinforcements()
	_expect(not game.pending_troop_spawns.any(func(spawn): return spawn.team == "blue"), "Wave Hold must block both the field reinforcement and its comeback-lane copy.")
	_dispose(game)

func _test_pending_tower_reinforcement_is_cancelled_when_source_is_lost() -> void:
	var game := _new_game()
	var source_tower := Vector2i(4, 1)
	game.towers[source_tower] = "blue"
	game.troop_system._queue_troop_spawn("blue", 3, 0.0, "skeleton", 1, 0.0, -1.0, false, {}, source_tower)
	game.towers.erase(source_tower)
	game._process_troop_spawn_queue()
	_expect(game.troops.is_empty() and game.pending_troop_spawns.is_empty(), "A queued tower reinforcement must be discarded when its source tower no longer exists.")
	_dispose(game)

func _test_tower_upgrade_keeps_troop_type_and_changes_visible_level() -> void:
	var game := _new_game()
	var target := Vector2i(2, 1)
	game._complete_project("blue", {"type": "upgrade", "target": target, "progress": 3, "started_beat": 1})
	_expect(game._tower_level(target) == 2, "An upgrade ritual must advance the tower to level 2.")
	_expect(game.tower_nodes[target].get_node("torre1/Nivel2").visible, "Only the level-2 tower node must be visible after its upgrade.")
	game.troops = []
	game._spawn_tower_reinforcements()
	game._process_troop_spawn_queue()
	game._process_troop_spawn_queue()
	# Evoluir troca qualidade (stats da torre), nunca o tipo da tropa — ela
	# continua sendo o mesmo orc_grunt de antes do upgrade.
	_expect(game.troops.any(func(troop): return troop.team == "blue" and troop.type == "orc_grunt"), "Upgrading a tower must not change which troop type it spawns.")
	_dispose(game)

func _test_special_rosters_and_scene_names_are_aligned() -> void:
	var tower_scenes := preload("res://scripts/data/tower_scenes.gd")
	_expect(MatchConfig.HERO_ROSTERS["vampire"]["especial"] == "beholder_vampire", "Vampire's special must spawn the Beholder.")
	_expect(MatchConfig.HERO_ROSTERS["infernal"]["especial"] == "lich", "Infernal's special must spawn the Lich.")
	var vampire_scene_path: String = tower_scenes.TOWER_SCENE_PATHS["vampire"]["especial"]
	var infernal_scene_path: String = tower_scenes.TOWER_SCENE_PATHS["infernal"]["especial"]
	_expect(vampire_scene_path.ends_with("Torre_Vampire_Especial.tscn") and FileAccess.file_exists(vampire_scene_path), "Vampire's special must use the Vampire-named tower scene.")
	_expect(infernal_scene_path.ends_with("Torre_Infernal_Especial.tscn") and FileAccess.file_exists(infernal_scene_path), "Infernal's special must use the Infernal-named tower scene.")
	var vampire_scene := load(vampire_scene_path) as PackedScene
	var infernal_scene := load(infernal_scene_path) as PackedScene
	if vampire_scene == null or infernal_scene == null:
		return
	var vampire_tower := vampire_scene.instantiate() as Node2D
	var infernal_tower := infernal_scene.instantiate() as Node2D
	_expect(vampire_tower != null and vampire_tower.name == "TorreVampireEspecial" and vampire_tower.get("tower_audio_id") == "VampireEspecial", "The Vampire special scene metadata must identify Vampire.")
	_expect(infernal_tower != null and infernal_tower.name == "TorreInfernalEspecial" and infernal_tower.get("tower_audio_id") == "InfernalEspecial", "The Infernal special scene metadata must identify Infernal.")
	if vampire_tower != null:
		vampire_tower.free()
	if infernal_tower != null:
		infernal_tower.free()

func _test_troops_form_persistent_groups_in_combat() -> void:
	var game := _new_game()
	game.troops = [
		game.troop_system._make_troop("blue", 3, 4.2, "skeleton"),
		game.troop_system._make_troop("blue", 3, 3.5, "skeleton"),
		game.troop_system._make_troop("red", 3, 4.8, "skeleton"),
	]
	game._troops_fight(0.0)
	_expect(game.troops.size() == 2, "Allied troops of the same type must group when combat begins.")
	var blue_groups = game.troops.filter(func(troop): return troop.team == "blue")
	var blue_group: Dictionary = blue_groups[0]
	_expect(game._group_count(blue_group) == 2, "The grouped sprite must represent both blue skeletons.")
	game._move_troops(0.2)
	blue_groups = game.troops.filter(func(troop): return troop.team == "blue")
	blue_group = blue_groups[0]
	_expect(game._group_count(blue_group) == 2, "A formed group must stay together after the battle advances.")
	_dispose(game)

func _test_wide_lane_troops_from_south_can_score() -> void:
	var game := _new_game()
	_enable_wide_field(game)
	# Os núcleos seguem a posição de repouso da câmera do campo largo.
	game.camera_base_position = Vector2(176.0, game.CAMERA_Y_BOTH_LANES)
	game.camera_base_zoom = Vector2.ONE * game.CAMERA_ZOOM_CLASSIC
	if game.world_camera != null:
		game.world_camera.position = game.camera_base_position
	CoreHitbox.forget()
	CoreGate.sync_nodes(game, game.core_gate_layer)

	# A elite nível 2 tem recuo visual de formação; esse recuo não pode
	# impedir o contato lógico com o núcleo.
	var blue: Dictionary = game.troop_system._make_troop("blue", game.FIELD_LANE, 0.0, "orc_berserker", 2)
	blue.x = CoreHitbox.near_edge_column(game, "red", true, INF) - 0.2
	blue["home_band"] = 0.75
	blue["wide_offset"] = 0.75
	blue["entered_board"] = true
	var red: Dictionary = game.troop_system._make_troop("red", game.FIELD_LANE, 0.0, "orc_berserker", 2)
	red.x = CoreHitbox.near_edge_column(game, "blue", false, INF) + 0.2
	red["home_band"] = 0.75
	red["wide_offset"] = 0.75
	red["entered_board"] = true
	var troops: Array[Dictionary] = [blue, red]
	game.troops = troops
	var blue_core_before: int = game.blue_core
	var red_core_before: int = game.red_core
	for _step in 90:
		game.animation_clock += 1.0 / 30.0
		game.troop_system._move_troops(1.0 / 30.0)
	_expect(game.blue_core < blue_core_before, "A red level-2 elite on the southern rail must reach the blue core's HitBox and score.")
	_expect(game.red_core < red_core_before, "A blue level-2 elite on the southern rail must reach the red core's HitBox and score.")
	_dispose(game)

func _test_haunting_elite_finishes_at_enemy_core() -> void:
	var game := _new_game()
	_enable_wide_field(game)
	game.camera_base_position = Vector2(176.0, game.CAMERA_Y_BOTH_LANES)
	game.camera_base_zoom = Vector2.ONE * game.CAMERA_ZOOM_CLASSIC
	if game.world_camera != null:
		game.world_camera.position = game.camera_base_position
	CoreHitbox.forget()
	CoreGate.sync_nodes(game, game.core_gate_layer)

	var core_edge: float = CoreHitbox.near_edge_column(game, "red", true, INF)
	var ghost: Dictionary = game.troop_system._make_troop("blue", game.FIELD_LANE, 0.0, "ghost")
	ghost.x = core_edge - 0.7
	ghost["wide_offset"] = 0.75
	ghost["home_band"] = 0.75
	ghost["entered_board"] = true
	ghost["haunting"] = true
	# A ranged enemy farther back keeps the ghost's raid active without engaging it.
	var ranged_enemy: Dictionary = game.troop_system._make_troop("red", game.FIELD_LANE, core_edge - 6.0, "imp")
	ranged_enemy["wide_offset"] = 0.75
	ranged_enemy["home_band"] = 0.75
	ranged_enemy["entered_board"] = true
	var troops: Array[Dictionary] = [ghost, ranged_enemy]
	game.troops = troops
	var red_core_before: int = game.red_core
	for _step in 180:
		game.animation_clock += 1.0 / 30.0
		game.troop_system._move_troops(1.0 / 30.0)
	_expect(game.red_core < red_core_before, "A haunting Vampire elite must stop its raid and score when it reaches the enemy core.")
	_dispose(game)

func _test_different_troop_types_share_a_combat_zone_without_merging() -> void:
	var game := _new_game()
	game.troops = [
		game.troop_system._make_troop("blue", 3, 4.2, "skeleton"),
		game.troop_system._make_troop("blue", 3, 3.6, "beholder"),
		game.troop_system._make_troop("red", 3, 4.8, "skeleton"),
	]
	game._troops_fight(0.0)
	_expect(game.troops.size() == 3, "Different troop types must remain separate groups in one combat zone.")
	_dispose(game)

func _test_base_reinforcements_spawn_one_unit_per_team_regardless_of_beat() -> void:
	var game := _new_game()
	game.beat = 27
	game._spawn_base_reinforcements()
	_expect(game.troops.is_empty() and game.pending_troop_spawns.size() == 2, "The base must queue exactly one reinforcement per team, no matter how high the beat number is.")
	for _index in 2:
		game._process_troop_spawn_queue()
	_expect(game.troops.size() == 2, "A late-game beat must still spawn only one troop per team from the base.")
	_expect(game.troops.filter(func(troop): return troop.team == "blue").all(func(troop): return is_equal_approx(float(troop.x), 0.0)), "P1's base reinforcement must spawn in the first grid.")
	_expect(game.troops.filter(func(troop): return troop.team == "red").all(func(troop): return is_equal_approx(float(troop.x), float(game.COLS - 1))), "P2's base reinforcement must spawn in the last grid.")
	_dispose(game)

func _test_base_reinforcements_alternate_troop_type_each_beat() -> void:
	var game := _new_game()
	game._spawn_base_reinforcements()
	for _index in 2:
		game._process_troop_spawn_queue()
	# O tipo vem do exército do próprio herói agora (ver HERO_TROOP_ROSTER),
	# não de um par genérico igual pros dois lados.
	_expect(game.troops.filter(func(troop): return troop.team == "blue").all(func(troop): return troop.type == "orc_grunt"), "The first blue base reinforcement must be the Orc's melee_base unit.")
	_expect(game.troops.filter(func(troop): return troop.team == "red").all(func(troop): return troop.type == "zombie"), "The first red base reinforcement must be the Vampire's melee_base unit.")
	game.troops = []
	game._spawn_base_reinforcements()
	for _index in 2:
		game._process_troop_spawn_queue()
	_expect(game.troops.filter(func(troop): return troop.team == "blue").all(func(troop): return troop.type == "orc_berserker"), "The base must alternate to the Orc's melee_especial unit next.")
	_expect(game.troops.filter(func(troop): return troop.team == "red").all(func(troop): return troop.type == "ghost"), "The base must alternate to the Vampire's melee_especial unit next.")
	_dispose(game)

func _test_beholder_attacks_from_two_grids_behind_the_frontline() -> void:
	var game := _new_game()
	var beholder = game.troop_system._make_troop("blue", 2, 2.0, "beholder")
	var enemy = game.troop_system._make_troop("red", 2, 4.0, "skeleton")
	game.troops = [beholder, enemy]
	_expect(is_equal_approx(game._troop_range(beholder), 2.0), "Beholder range must be exactly two grids.")
	_expect(game._troop_is_blocked(beholder), "Beholder must hold position and attack an enemy two grids away.")
	_expect(not game._troop_is_blocked(enemy), "Melee infantry must keep advancing until it reaches melee range.")
	game._troops_fight(game.TROOP_ATTACK_INTERVAL)
	_expect(game._group_total_hp(game.troops[1]) == game.TROOP_TYPES.skeleton.max_hp - 1, "Beholder must damage an enemy exactly two grids away.")
	_dispose(game)

func _test_ranged_without_escort_still_attacks_in_wide_field() -> void:
	var game := _new_game()
	_enable_wide_field(game)
	var ranged: Dictionary = game.troop_system._make_troop("blue", game.FIELD_LANE, 2.0, "beholder")
	var enemy: Dictionary = game.troop_system._make_troop("red", game.FIELD_LANE, 4.0, "skeleton")
	for unit in [ranged, enemy]:
		unit["home_band"] = MarchBand.TUNING.north
		unit["wide_offset"] = MarchBand.TUNING.north
	game.troops = [ranged, enemy]
	game.troop_system.combat.targeting.begin_frame()
	_expect(game.troop_system.combat.targeting._attack_target_index(0) == 1, "A ranged troop without a melee escort must still acquire a target in the wide field.")
	_expect(game._troop_is_blocked(ranged), "A ranged troop with no escort must stop in its own attack range instead of walking to the core.")
	var before := float(ranged.x)
	game.troop_system._move_troops(0.1)
	_expect(is_equal_approx(float(ranged.x), before), "A ranged troop with an available support slot must hold position and attack.")
	var enemy_hp_before: int = game.troop_system._group_total_hp(enemy)
	game._troops_fight(game.TROOP_ATTACK_INTERVAL)
	_expect(game._group_total_hp(enemy) < enemy_hp_before, "A ranged troop without an escort must actually damage the enemy from its attack range.")
	_dispose(game)

func _test_special_never_pulls_an_enemy_back_toward_its_core() -> void:
	var game := _new_game()
	var special: Dictionary = game.troop_system._make_troop("blue", game.FIELD_LANE, 4.0, "lich")
	var enemy: Dictionary = game.troop_system._make_troop("red", game.FIELD_LANE, 2.5, "skeleton")
	game.troops = [special, enemy]
	game.troop_system.combat.targeting.begin_frame()
	_expect(not game.troop_system.combat.reach._direct_troop_combat_allowed(special, enemy), "A special behind the enemy must not acquire a target behind its own core.")
	_expect(game.troop_system.combat.targeting._attack_target_index(0) == -1, "A special behind the enemy must not pull that enemy backward.")
	_expect(not game._troop_is_blocked(special), "A special behind the enemy must keep marching instead of stopping to fight backward.")
	_dispose(game)

func _test_special_skills_keep_the_primary_target_as_the_area_center() -> void:
	var game := _new_game()
	var lich: Dictionary = game.troop_system._make_troop("blue", game.FIELD_LANE, 2.0, "lich")
	var primary: Dictionary = game.troop_system._make_troop("red", game.FIELD_LANE, 4.0, "skeleton")
	var closer: Dictionary = game.troop_system._make_troop("red", game.FIELD_LANE, 3.0, "skeleton")
	lich["casting_locked_enemy"] = primary
	game.troops = [lich, closer, primary]
	_expect(game.troop_system.abilities.lich._locked_cast_target_index(lich) == 2, "The Lich skill must keep the enemy locked when another enemy becomes closer during the cast.")
	var stone_gnoll: Dictionary = game.troop_system._make_troop("blue", game.FIELD_LANE, 2.0, "stone_gnoll")
	stone_gnoll["attack_locked_enemy"] = primary
	game.troops = [stone_gnoll, closer, primary]
	_expect(game.troop_system.abilities.projectiles._central_splash_victim(0, stone_gnoll, 4.0) == 2, "The Stone Gnoll area attack must keep its locked enemy as the central victim.")
	_dispose(game)

func _test_special_skill_finishes_after_primary_target_dies() -> void:
	var game := _new_game()
	var lich: Dictionary = game.troop_system._make_troop("blue", game.FIELD_LANE, 2.0, "lich")
	var primary: Dictionary = game.troop_system._make_troop("red", game.FIELD_LANE, 4.0, "skeleton")
	var collateral: Dictionary = game.troop_system._make_troop("red", game.FIELD_LANE, 3.0, "skeleton")
	primary["members"] = []
	lich["casting_locked_enemy"] = primary
	lich["lich_fire_at"] = 0.0
	lich["lich_fire_skill"] = "book"
	game.troops = [lich, collateral, primary]
	game.troop_system.abilities.lich._resolve_pending_lich_fires()
	_expect(float(lich.get("lich_fire_at", 0.0)) < 0.0 and not lich.has("casting_locked_enemy"), "A Lich cast must resolve and release its lock even when the primary target dies during the cast.")
	var collateral_hp: int = game.troop_system._group_total_hp(collateral)
	game.troop_system.abilities.lich._apply_lich_missile_hit(lich, primary, game.troop_system._troop_world_position(primary))
	_expect(game.troop_system._group_total_hp(collateral) == collateral_hp, "A Lich projectile whose captured victim died must not retarget a nearby enemy.")
	var stone_gnoll: Dictionary = game.troop_system._make_troop("blue", game.FIELD_LANE, 2.0, "stone_gnoll")
	stone_gnoll["attack_locked_enemy"] = primary
	game.troops = [stone_gnoll, collateral, primary]
	_expect(game.troop_system.abilities.boulder._farthest_enemy_in_range(0, stone_gnoll) == -1, "A Stone Gnoll boulder must not choose a replacement primary after its locked target dies.")
	_dispose(game)

func _test_only_one_ranged_troop_supports_a_direct_fight() -> void:
	var game := _new_game()
	var melee = game.troop_system._make_troop("blue", game.FIELD_LANE, 1.2, "skeleton")
	var ranged_first = game.troop_system._make_troop("blue", game.FIELD_LANE, 0.0, "beholder")
	var ranged_second = game.troop_system._make_troop("blue", game.FIELD_LANE, 0.0, "orc_hunter")
	var enemy = game.troop_system._make_troop("red", game.FIELD_LANE, 2.0, "skeleton")
	game.troops = [melee, ranged_first, ranged_second, enemy]
	game.troop_system.combat.targeting.begin_frame()
	_expect(game.troop_system.combat.targeting._attack_target_index(0) == 3, "The melee troop must claim the direct fight.")
	_expect(game.troop_system.combat.targeting._attack_target_index(1) == 3, "The first ranged troop must claim the separate support slot.")
	_expect(game.troop_system.combat.targeting._attack_target_index(2) == -1, "The second ranged troop must not join the same fight.")
	var before := float(ranged_second.x)
	game.troop_system._move_troops(0.1)
	_expect(float(ranged_second.x) > before, "A ranged troop without the support slot must keep marching toward the core.")
	_dispose(game)

func _test_melee_engages_the_ranged_attacker_targeting_it() -> void:
	var game := _new_game()
	var archer: Dictionary = game.troop_system._make_troop("blue", game.TOP_LANE, 2.0, "orc_hunter")
	var closer_enemy: Dictionary = game.troop_system._make_troop("blue", game.TOP_LANE, 2.28, "skeleton")
	var defender: Dictionary = game.troop_system._make_troop("red", game.TOP_LANE, 2.2, "orc_grunt")
	var troops: Array[Dictionary] = [archer, closer_enemy, defender]
	game.troops = troops
	game.troop_system.combat.targeting.begin_frame()
	_expect(game.troop_system.combat.targeting._attack_target_index(0) == 2, "The ranged attacker must acquire the melee troop it is shooting.")
	_expect(game.troop_system.combat.targeting._attack_target_index(2) == 0, "The melee troop must prioritize the ranged attacker targeting it over a closer enemy.")
	_expect(game.troop_system._troop_is_blocked(defender), "The melee troop must stop and engage its ranged attacker once inside melee reach.")
	archer.erase("combat_target_lock")
	archer.erase("combat_target_lock_index")
	game.troop_system.combat.targeting.begin_frame()
	_expect(game.troop_system.combat.targeting._attack_target_index(2) == 1, "Without an active ranged attack lock, the melee troop must return to its normal nearest-target choice.")
	_dispose(game)

func _test_vigia_cruzado_spawns_and_targets_opposite_grid() -> void:
	var game := _new_game()
	_enable_wide_field(game)
	game.towers.clear()
	game.tower_levels.clear()
	game.tower_archetypes.clear()
	game.tower_feeder_row.clear()
	game.tower_variants.clear()
	var source_tower := Vector2i(2, int(game.tower_rows[3]))
	game.towers[source_tower] = "blue"
	game.tower_levels[source_tower] = 1
	game.tower_archetypes[source_tower] = "alcance"
	game.tower_feeder_row[source_tower] = int(game.tower_rows[3])
	game.tower_variants[source_tower] = "vigia_cruzado"
	game.tower_system._spawn_tower_reinforcements()
	var matching_spawns: Array = game.pending_troop_spawns.filter(func(spawn): return spawn.get("source_tower", Vector2i(-1, -1)) == source_tower)
	_expect(matching_spawns.size() == 2, "A wide-field Alcance tower must queue one troop for each band.")
	if matching_spawns.size() < 2:
		_dispose(game)
		return
	var first_spawn: Dictionary = matching_spawns[0]
	var second_spawn: Dictionary = matching_spawns[1]
	var first_grid := MarchBand.band_index_for(float(first_spawn.get("wide_offset_hint", -1.0)))
	var second_grid := MarchBand.band_index_for(float(second_spawn.get("wide_offset_hint", -1.0)))
	_expect(first_grid != second_grid, "A south-zone Alcance tower must spawn its paired troops in opposite grids despite the sub-lane offset.")
	var vigia: Dictionary = game.troop_system._make_troop("blue", game.FIELD_LANE, 2.0, "orc_hunter")
	vigia["home_band"] = float(first_spawn.get("wide_offset_hint", -1.0))
	vigia["wide_offset"] = float(first_spawn.get("wide_offset_hint", -1.0))
	game.troop_system.movement._apply_variant_mods(vigia, first_spawn.get("variant_mods", {}))
	_expect(bool(vigia.get("variant_cross_lane_support", false)), "The Vigia Cruzado modifier must reach newly spawned troops.")
	var same_grid_enemy: Dictionary = game.troop_system._make_troop("red", game.FIELD_LANE, 4.0, "orc_grunt")
	same_grid_enemy["home_band"] = float(first_spawn.get("wide_offset_hint", -1.0))
	same_grid_enemy["wide_offset"] = float(first_spawn.get("wide_offset_hint", -1.0))
	var opposite_grid_enemy: Dictionary = game.troop_system._make_troop("red", game.FIELD_LANE, 4.0, "orc_grunt")
	opposite_grid_enemy["home_band"] = float(second_spawn.get("wide_offset_hint", -1.0))
	opposite_grid_enemy["wide_offset"] = float(second_spawn.get("wide_offset_hint", -1.0))
	var test_troops: Array[Dictionary] = [vigia, same_grid_enemy, opposite_grid_enemy]
	game.troops = test_troops
	var target: Dictionary = game.troop_system.combat.targeting._cross_lane_target(vigia)
	_expect(is_same(target, opposite_grid_enemy), "Vigia Cruzado must ignore same-grid enemies and acquire an enemy in the opposite grid.")
	game.troop_system.combat._resolve_cross_lane_support()
	_expect(bool(vigia.get("cross_lane_support_casting", false)), "Vigia Cruzado must enter its support-attack animation before launching the shot.")
	var expected_facing := "down" if game.troop_system.combat.reach._troop_row(opposite_grid_enemy) > game.troop_system.combat.reach._troop_row(vigia) else "up"
	_expect(vigia.get("attack_facing", "") == expected_facing, "Vigia Cruzado must face vertically toward the opposite grid while firing.")
	_expect(game.troop_system._troop_is_attacking(vigia), "Vigia Cruzado's support animation must pause its march until the shot finishes.")
	opposite_grid_enemy["x"] = 7.0
	_expect(game.troop_system.combat.targeting._cross_lane_target(vigia).is_empty(), "Vigia Cruzado must not shoot an opposite-grid enemy beyond its horizontal attack range.")
	_dispose(game)

func _test_ricochete_returns_a_second_target_for_the_same_projectile() -> void:
	var game := _new_game()
	_enable_wide_field(game)
	var attacker: Dictionary = game.troop_system._make_troop("blue", game.FIELD_LANE, 2.0, "orc_hunter")
	attacker["variant_ricochet"] = true
	attacker["variant_ricochet_damage_mult"] = 0.65
	attacker["home_band"] = MarchBand.TUNING.north
	attacker["wide_offset"] = MarchBand.TUNING.north
	var first_target: Dictionary = game.troop_system._make_troop("red", game.FIELD_LANE, 4.0, "orc_grunt")
	first_target["home_band"] = MarchBand.TUNING.north
	first_target["wide_offset"] = MarchBand.TUNING.north
	var second_target: Dictionary = game.troop_system._make_troop("red", game.FIELD_LANE, 4.2, "orc_grunt")
	second_target["home_band"] = MarchBand.TUNING.south
	second_target["wide_offset"] = MarchBand.TUNING.south
	var ricochet_troops: Array[Dictionary] = [attacker, first_target, second_target]
	game.troops = ricochet_troops
	var hit: Dictionary = game.troop_system.combat.ranged_fire._resolve_ranged_impact(attacker, first_target, 1, 2.0)
	_expect(is_same(hit.get("target", {}), second_target), "Ricochete must identify a victim in the other grid after the primary hit.")
	_expect(hit.get("on_hit", Callable()) is Callable, "Ricochete must carry the secondary hit to the projectile that completed the first flight.")
	_dispose(game)

func _test_ranged_support_slot_does_not_change_owner_by_distance() -> void:
	var game := _new_game()
	_enable_wide_field(game)
	var ranged_first: Dictionary = game.troop_system._make_troop("blue", game.FIELD_LANE, 3.7, "orc_hunter")
	var ranged_second: Dictionary = game.troop_system._make_troop("blue", game.FIELD_LANE, 3.2, "vampire")
	var enemy: Dictionary = game.troop_system._make_troop("red", game.FIELD_LANE, 4.0, "orc_grunt")
	for unit in [ranged_first, ranged_second, enemy]:
		unit["home_band"] = MarchBand.TUNING.north
		unit["wide_offset"] = MarchBand.TUNING.north
	game.troops = [ranged_first, ranged_second, enemy]
	game.troop_system.combat.targeting.begin_frame()
	_expect(game.troop_system.combat.targeting._attack_target_index(0) == 2, "The first ranged troop in range must claim the support slot.")
	_expect(is_same(ranged_first.get("combat_target_lock"), enemy), "The ranged troop must persist the enemy it engaged.")
	_expect(int(ranged_first.get("combat_target_lock_index", -1)) == 2, "The persistent target must cache its troop-list index.")
	var farther_enemy: Dictionary = game.troop_system._make_troop("red", game.FIELD_LANE, 8.0, "orc_grunt")
	game.troops.insert(0, farther_enemy)
	ranged_second["x"] = 3.9
	game.troop_system.combat.targeting.begin_frame()
	_expect(game.troop_system.combat.targeting._attack_target_index(1) == 3, "An already-engaged ranged troop must keep its target after the troop list shifts and another archer moves closer.")
	_expect(int(ranged_first.get("combat_target_lock_index", -1)) == 3, "A shifted target must refresh its cached troop-list index once.")
	_expect(game.troop_system.combat.targeting._attack_target_index(2) == -1, "A closer second archer must not take the occupied support slot.")
	var follower_before := float(ranged_second.x)
	game.troop_system._move_troops(0.1)
	_expect(float(ranged_second.x) > follower_before, "A ranged troop that loses the occupied support slot must keep advancing.")
	enemy["members"].clear()
	game.troop_system.combat.targeting.begin_frame()
	_expect(game.troop_system.combat.targeting._attack_target_index(1) == -1, "A ranged target lock must release when its enemy dies.")
	_expect(not ranged_first.has("combat_target_lock") and not ranged_first.has("combat_target_lock_index"), "A dead target must release both the cached reference and index.")
	enemy["members"] = [12]
	ranged_first["type"] = "vampire"
	ranged_second["type"] = "orc_hunter"
	ranged_first["x"] = 3.7
	ranged_second["x"] = 3.2
	game.troop_system.combat.targeting.begin_frame()
	_expect(game.troop_system.combat.targeting._attack_target_index(1) == 3, "A Vampire ranged troop must claim the same persistent support slot when it engages first.")
	ranged_second["x"] = 3.9
	game.troop_system.combat.targeting.begin_frame()
	_expect(game.troop_system.combat.targeting._attack_target_index(1) == 3 and game.troop_system.combat.targeting._attack_target_index(2) == -1, "A following Orc ranged troop must not take a Vampire's occupied support slot.")
	var sanitized_lock: Dictionary = NET_MATCH_SCRIPT.new(game)._sanitize({
		"combat_target_lock": enemy,
		"combat_target_lock_index": 3,
		"x": 4.0,
	})
	_expect(not sanitized_lock.has("combat_target_lock") and not sanitized_lock.has("combat_target_lock_index"), "A host-local target reservation must not recurse into the network snapshot.")
	_dispose(game)

func _test_dobra_briga_adds_only_one_direct_slot() -> void:
	var game := _new_game()
	_enable_wide_field(game)
	var first: Dictionary = game.troop_system._make_troop("blue", game.FIELD_LANE, 2.0, "orc_grunt")
	var elite: Dictionary = game.troop_system._make_troop("blue", game.FIELD_LANE, 2.0, "orc_berserker")
	var ranged_first: Dictionary = game.troop_system._make_troop("blue", game.FIELD_LANE, 1.0, "orc_hunter")
	var ranged_second: Dictionary = game.troop_system._make_troop("blue", game.FIELD_LANE, 1.0, "orc_hunter")
	var enemy: Dictionary = game.troop_system._make_troop("red", game.FIELD_LANE, 2.5, "orc_grunt")
	TowerVariants._apply_variant_mods(elite, game.TOWER_VARIANTS["melee_especial"]["dobra_briga"])
	for unit in [first, elite, ranged_first, ranged_second, enemy]:
		unit["home_band"] = MarchBand.TUNING.north
		unit["wide_offset"] = MarchBand.TUNING.north
	game.troops = [first, elite, ranged_first, ranged_second, enemy]
	game.troop_system.combat.targeting.begin_frame()
	_expect(game.troop_system.combat.targeting._attack_target_index(0) == 4, "Dobra-Briga must leave the first direct slot available to the first melee troop.")
	_expect(game.troop_system.combat.targeting._attack_target_index(1) == 4, "Dobra-Briga must allow one additional direct melee attacker against the same target.")
	_expect(game.troop_system.combat.targeting._attack_target_index(2) == 4, "Dobra-Briga must not remove the independent ranged support slot.")
	_expect(game.troop_system.combat.targeting._attack_target_index(3) == -1, "A second ranged troop must still ignore the fight even when Dobra-Briga adds a direct slot.")
	_dispose(game)

func _test_dobra_briga_positions_beside_an_occupied_target() -> void:
	var game := _new_game()
	_enable_wide_field(game)
	var first: Dictionary = game.troop_system._make_troop("blue", game.FIELD_LANE, 2.1, "orc_grunt")
	var elite: Dictionary = game.troop_system._make_troop("blue", game.FIELD_LANE, 1.2, "orc_berserker")
	var enemy: Dictionary = game.troop_system._make_troop("red", game.FIELD_LANE, 2.5, "orc_grunt")
	TowerVariants._apply_variant_mods(elite, game.TOWER_VARIANTS["melee_especial"]["dobra_briga"])
	for unit in [first, elite, enemy]:
		unit["home_band"] = MarchBand.TUNING.north
		unit["wide_offset"] = MarchBand.TUNING.north
	game.troops = [first, elite, enemy]
	var before_offset := float(elite.wide_offset)
	var repositioning := TroopBandDodge.tick(game, game.troop_system, elite, 0.1)
	_expect(repositioning, "Dobra-Briga must enter a cached positioning route when the direct slot is occupied.")
	_expect(is_same(elite.get("dobra_briga_target_ref", {}), enemy), "Dobra-Briga must reserve the occupied enemy as its 2x1 target.")
	_expect(absf(float(elite.wide_offset) - before_offset) > 0.001, "Dobra-Briga must move laterally instead of walking into the first melee body.")
	_expect(not enemy.has("hitstop_until"), "The replacement 2x1 positioning must not stun the enemy.")
	_dispose(game)

func _test_elite_duel_never_starts_generic_flank() -> void:
	var game := _new_game()
	_enable_wide_field(game)
	var blue: Dictionary = game.troop_system._make_troop("blue", game.FIELD_LANE, 2.0, "orc_berserker")
	var red: Dictionary = game.troop_system._make_troop("red", game.FIELD_LANE, 2.5, "orc_berserker")
	for unit in [blue, red]:
		unit["home_band"] = MarchBand.TUNING.north
		unit["wide_offset"] = MarchBand.TUNING.north
	game.troops = [blue, red]
	game.animation_clock += 0.21
	game.troop_system._move_troops(0.1)
	for unit in [blue, red]:
		_expect(not unit.has("flanking"), "An elite duel must not enter the removed generic flank state.")
		_expect(not unit.has("flank_target_ref"), "An elite duel must not keep a generic flank target.")
		_expect(not unit.has("hitstop_until"), "An elite duel must not stun either side because of flank order.")
	_dispose(game)

func _test_rouba_posto_transfers_the_frontline_without_creating_a_second_fight() -> void:
	var game := _new_game()
	var base: Dictionary = game.troop_system._make_troop("blue", game.FIELD_LANE, 2.0, "orc_grunt")
	var elite: Dictionary = game.troop_system._make_troop("blue", game.FIELD_LANE, 1.7, "orc_berserker")
	var enemy: Dictionary = game.troop_system._make_troop("red", game.FIELD_LANE, 2.5, "orc_grunt")
	TowerVariants._apply_variant_mods(elite, game.TOWER_VARIANTS["melee_especial"]["rouba_posto"])
	base["combat_target_lock"] = enemy
	game.troops = [base, elite, enemy]
	var base_before := float(base.x)
	var elite_before := float(elite.x)
	_expect(game.troop_system.movement._try_steal_post(elite), "Rouba-Posto must find an engaged melee_base ally in the same grid.")
	_expect(float(elite.x) > elite_before and float(elite.x) > float(base.x), "Rouba-Posto must put the elite in front of the base ally.")
	_expect(float(base.x) < base_before and not base.has("combat_target_lock") and not base.has("combat_target_lock_index"), "Rouba-Posto must release the base ally back into the march.")
	game.troop_system.combat.targeting.begin_frame()
	_expect(game.troop_system.combat.targeting._attack_target_index(1) == 2, "After taking the post, the elite must own the direct fight.")
	_dispose(game)

func _test_melee_troops_only_attack_in_melee_range() -> void:
	var game := _new_game()
	var melee_types := ["skeleton", "orc_grunt", "orc_berserker", "zombie", "ghost", "ent", "lizardman", "demon", "skeleton_cursed", "slime_padrao", "slime_cria", "slime_melee_elite", "swordsman_1_3", "swordsman_4_6"]
	for troop_type in melee_types:
		var troop: Dictionary = game.troop_system._make_troop("blue", game.FIELD_LANE, 2.0, troop_type)
		var enemy: Dictionary = game.troop_system._make_troop("red", game.FIELD_LANE, 3.2, "skeleton")
		game.troops = [troop, enemy]
		_expect(is_equal_approx(game.troop_system._troop_attack_reach(troop), game.TROOP_MELEE_RANGE), "%s must use melee range instead of the global two-grid support reach." % troop_type)
		_expect(game.troop_system.combat.targeting._attack_target_index(0) == -1, "%s must not attack an enemy outside melee range." % troop_type)
	_dispose(game)

func _test_beholder_formation_never_moves_it_backwards() -> void:
	var game := _new_game()
	var beholder = game.troop_system._make_troop("blue", 2, 2.0, "beholder")
	var ally = game.troop_system._make_troop("blue", 2, 2.0, "skeleton")
	var enemy = game.troop_system._make_troop("red", 2, 3.0, "skeleton")
	game.troops = [beholder, ally, enemy]
	_expect(game._group_formation_offset(beholder) == Vector2.ZERO, "Entering a formation must never visually move a Beholder.")
	_dispose(game)

func _test_different_melee_troops_keep_stable_visual_slots() -> void:
	var game := _new_game()
	var skeleton = game.troop_system._make_troop("blue", 3, 4.0, "skeleton")
	var swordsman = game.troop_system._make_troop("blue", 3, 4.0, "swordsman")
	game.troops = [skeleton, swordsman, game.troop_system._make_troop("red", 3, 4.6, "skeleton")]
	var skeleton_offset = game._group_formation_offset(skeleton)
	var swordsman_offset = game._group_formation_offset(swordsman)
	_expect(is_equal_approx(skeleton_offset.x, 0.0) and is_equal_approx(swordsman_offset.x, 0.0) and is_equal_approx(skeleton_offset.y, -swordsman_offset.y) and not is_zero_approx(skeleton_offset.y), "Skeletons and swordsmen must have fixed, opposite visual slots without changing their horizontal position.")
	_dispose(game)

func _test_wide_troops_keep_their_spawn_grid_during_overtake() -> void:
	var game := _new_game()
	_enable_wide_field(game)
	var troop: Dictionary = game.troop_system._make_troop("blue", game.FIELD_LANE, 1.0, "skeleton")
	var blocker: Dictionary = game.troop_system._make_troop("blue", game.FIELD_LANE, 1.4, "skeleton")
	var home: float = MarchBand.TUNING.north
	troop["home_band"] = home
	troop["wide_offset"] = home
	blocker["home_band"] = home
	blocker["wide_offset"] = home
	game.troop_system.movement.pathing._sidestep_around(troop, blocker, 1.0)
	var half := TroopBandLock.half(game)
	_expect(float(troop.wide_offset) >= home - half and float(troop.wide_offset) <= home + half, "An overtaking troop must search for space only inside its own spawn grid.")
	_dispose(game)

func _test_melee_attracts_and_fights_only_inside_its_grid() -> void:
	var game := _new_game()
	_enable_wide_field(game)
	var upper: Dictionary = game.troop_system._make_troop("blue", game.FIELD_LANE, 3.0, "orc_grunt")
	var lower: Dictionary = game.troop_system._make_troop("red", game.FIELD_LANE, 3.0, "orc_grunt")
	var grid_edge_half: float = TroopBandLock.half(game)
	upper["home_band"] = 0.39
	upper["wide_offset"] = 0.39 + grid_edge_half
	upper["converge_jitter"] = 0.0
	upper["attack_phase"] = 0.9
	lower["home_band"] = 0.61
	lower["wide_offset"] = 0.61 - grid_edge_half
	var test_troops: Array[Dictionary] = [upper, lower]
	game.troops = test_troops
	var reach: float = game.troop_system._troop_attack_reach(upper)
	_expect(is_equal_approx(reach, game.TROOP_MELEE_RANGE), "Melee attraction must not increase melee attack reach.")
	_expect(is_equal_approx(game.troop_system.movement.pathing._wide_converge_offset(upper), -1.0), "Melee troops from the north and south grids must not attract each other.")
	_expect(is_equal_approx(game.troop_system.movement.pathing._cached_wide_converge_offset(upper), -1.0), "The scheduled alignment scan must also reject the opposite grid.")
	_expect(not game.troop_system.combat.reach._direct_troop_combat_allowed(upper, lower), "Melee troops from the north and south grids must never enter direct combat.")
	_expect(game.troop_system.combat.reach._combat_distance(upper, lower) <= reach, "The cross-grid regression setup must place the troops inside physical melee reach.")
	game.troop_system.combat.targeting.begin_frame()
	_expect(game.troop_system.combat.targeting._attack_target_index(0) == -1, "Melee troops from different grids must not acquire an attack target, even at close range.")
	var archer: Dictionary = game.troop_system._make_troop("blue", game.FIELD_LANE, 3.0, "orc_hunter")
	archer["home_band"] = 0.39
	archer["wide_offset"] = 0.39 + grid_edge_half
	_expect(not game.troop_system.combat.reach._direct_troop_combat_allowed(archer, lower), "Ranged troops must also remain restricted to their own grid.")

	# Um alvo novo pode esperar a próxima varredura vazia (até 0.3s), mas então
	# é encontrado mesmo que as tropas agora estejam em contato.
	lower["home_band"] = 0.39
	lower["wide_offset"] = 0.42
	game.animation_clock += 0.1
	game.troop_system.combat.targeting.begin_frame()
	_expect(game.troop_system.combat.targeting._attack_target_index(0) == -1, "An empty target scan must stay cached briefly instead of rescanning every frame.")
	_expect(is_equal_approx(game.troop_system.movement.pathing._cached_wide_converge_offset(upper), -1.0), "The alignment scan must also stay cached briefly.")
	game.animation_clock += 0.31
	game.troop_system.combat.targeting.begin_frame()
	_expect(game.troop_system.combat.targeting._attack_target_index(0) == 1, "After the short rescan interval, a same-grid enemy in contact must be acquired.")
	_expect(game.troop_system.movement.pathing._cached_wide_converge_offset(upper) >= 0.0, "After the short rescan interval, a same-grid enemy must be found for alignment.")

	# Dentro do mesmo grid, o melee começa a alinhar antes do alcance do golpe.
	upper["wide_offset"] = 0.39
	lower["converge_jitter"] = 0.0
	lower["x"] = 4.5
	_expect(game.troop_system.movement.pathing._wide_converge_offset(upper) >= 0.0, "Melee troops must align with a nearby enemy in their own grid.")
	var offset_before := float(upper.get("wide_offset", 0.39))
	game.troop_system.movement.pathing._drift_inside_wide_lane(upper, 0.1)
	_expect(float(upper.get("wide_offset", offset_before)) > offset_before, "Melee troops must move toward a same-grid fight before attack range.")
	_expect(game.troop_system.combat.reach._direct_troop_combat_allowed(upper, lower), "Melee troops in the same grid may enter direct combat.")
	game.troop_system.combat.targeting.begin_frame()
	_expect(game.troop_system.combat.targeting._attack_target_index(0) == -1, "Melee troops must not acquire an attack target at the attraction distance.")
	lower["x"] = 5.1
	_expect(is_equal_approx(game.troop_system.movement.pathing._wide_converge_offset(upper), -1.0), "Melee attraction must stop beyond two grids.")
	lower["x"] = 3.0
	lower["wide_offset"] = float(upper.get("wide_offset", 0.39))
	game.animation_clock += 0.31
	game.troop_system.combat.targeting.begin_frame()
	_expect(game.troop_system.combat.targeting._attack_target_index(0) == 1, "Same-grid melee troops may animate and attack after entering their real attack reach.")
	var other_lane: Dictionary = game.troop_system._make_troop("red", game.FIELD_LANE + 1, 3.1, "orc_grunt")
	other_lane["home_band"] = 0.39
	other_lane["wide_offset"] = 0.39
	_expect(not game.troop_system.combat.reach._direct_troop_combat_allowed(upper, other_lane), "Troops in different lanes must never enter direct combat.")
	_dispose(game)

func _test_second_troop_only_skips_an_occupied_same_grid_fight() -> void:
	var game := _new_game()
	_enable_wide_field(game)
	var first: Dictionary = game.troop_system._make_troop("blue", game.FIELD_LANE, 2.0, "skeleton")
	var second: Dictionary = game.troop_system._make_troop("blue", game.FIELD_LANE, 1.4, "skeleton")
	var enemy: Dictionary = game.troop_system._make_troop("red", game.FIELD_LANE, 2.5, "skeleton")
	for troop in [first, second, enemy]:
		troop["home_band"] = MarchBand.TUNING.north
		troop["wide_offset"] = MarchBand.TUNING.north
	game.troops = [first, second, enemy]
	_expect(game.troop_system.combat.reach._is_engaged(first), "The first troop must be the one occupying the same-grid combat slot.")
	_expect(TroopBandDodge._slot_taken(game, game.troop_system, second, enemy), "The second troop must recognize an occupied combat slot in its own grid.")
	_dispose(game)

func _test_blocked_troop_detours_through_body_corridor() -> void:
	var game := _new_game()
	_enable_wide_field(game)
	var front: Dictionary = game.troop_system._make_troop("blue", game.FIELD_LANE, 2.0, "skeleton")
	var follower: Dictionary = game.troop_system._make_troop("blue", game.FIELD_LANE, 1.4, "skeleton")
	var enemy: Dictionary = game.troop_system._make_troop("red", game.FIELD_LANE, 2.5, "skeleton")
	for troop in [front, follower, enemy]:
		troop["home_band"] = MarchBand.TUNING.north
		troop["wide_offset"] = MarchBand.TUNING.north
	follower["converge_jitter"] = 0.05
	var detour_troops: Array[Dictionary] = [front, follower, enemy]
	game.troops = detour_troops
	game.troop_system.combat.targeting.begin_frame()
	front["attack_clock"] = 10000.0
	enemy["attack_clock"] = 10000.0
	var follower_grid_before := TroopBandLock.grid_index(game, follower, game.troop_system)
	var movement_bounds := TroopBandLock.movement_bounds(game, follower)
	_expect(TroopBandDodge._slot_taken(game, game.troop_system, follower, enemy), "The front troop must reserve the 1x1 fight before the follower detours.")
	_expect(movement_bounds.y - movement_bounds.x > 0.3, "The body corridor must give the follower enough physical room to leave its spawn rail.")
	game.animation_clock += 0.21
	var x_before := float(follower.x)
	var band_before := float(follower.get("wide_offset", 0.0))
	game.troop_system._move_troops(0.1)
	_expect(follower.has("dodge_band"), "A follower that loses the occupied slot must hold a detour around the active fight.")
	_expect(absf(float(follower.get("wide_offset", band_before)) - band_before) > 0.03, "The detour must physically move the follower sideways, not only set a target.")
	_expect(float(follower.x) > x_before, "The follower must keep marching while it goes around the occupied 1x1 fight.")
	_expect(TroopBandLock.grid_index(game, follower, game.troop_system) == follower_grid_before, "A physical detour must preserve the troop's original combat grid.")
	for _frame in 60:
		game.animation_clock += 0.1
		game.troop_system._move_troops(0.1)
	_expect(float(follower.x) > float(enemy.x) and not follower.has("dodge_band"), "A follower must pass the occupied fight and resume its straight march on the other side.")
	var exit_dx := absf(float(follower.x) - float(enemy.x)) * float(game.CELL)
	var exit_dy := absf(float(follower.wide_offset) - float(enemy.wide_offset)) * float(game.FIELD_SPAN) * float(game.CELL)
	_expect(exit_dx * exit_dx + exit_dy * exit_dy >= pow(TroopPathing.TROOP_BODY_DIAMETER_PIXELS, 2.0), "A follower must clear the occupied fighter's 8 px body before resuming alignment.")
	_dispose(game)

func _test_overlapping_troop_bodies_separate_without_leaving_grid() -> void:
	var game := _new_game()
	_enable_wide_field(game)
	var first: Dictionary = game.troop_system._make_troop("blue", game.FIELD_LANE, 2.0, "skeleton")
	var second: Dictionary = game.troop_system._make_troop("blue", game.FIELD_LANE, 2.0, "skeleton")
	for troop in [first, second]:
		troop["home_band"] = MarchBand.TUNING.north
		troop["wide_offset"] = MarchBand.TUNING.north
	var body_troops: Array[Dictionary] = [first, second]
	game.troops = body_troops
	var original_grid := TroopBandLock.grid_index(game, second, game.troop_system)
	for _step in 10:
		game.animation_clock += 0.21
		game.troop_system.movement.pathing._apply_wide_separation(second, 0.2)
	var gap_pixels := absf(float(first.wide_offset) - float(second.wide_offset)) * float(game.FIELD_SPAN) * float(game.CELL)
	_expect(gap_pixels > 14.0, "Overlapping circular troop bodies must separate until nearly their 16 px diameter apart.")
	_expect(bool(second.get("wide_body_unlocked", false)), "Body separation must use the same wider physical corridor as combat detours.")
	_expect(TroopBandLock.grid_index(game, second, game.troop_system) == original_grid, "Soft body separation must never move a troop into the neighboring combat grid.")
	_dispose(game)

func _test_base_melee_does_not_side_step_around_enemy() -> void:
	var game := _new_game()
	_enable_wide_field(game)
	var troop: Dictionary = game.troop_system._make_troop("blue", game.FIELD_LANE, 1.0, "orc_grunt")
	var enemy: Dictionary = game.troop_system._make_troop("red", game.FIELD_LANE, 2.2, "orc_grunt")
	for unit in [troop, enemy]:
		unit["home_band"] = MarchBand.TUNING.north
		unit["wide_offset"] = MarchBand.TUNING.north
	game.troops = [troop, enemy]
	var before := float(troop.wide_offset)
	var dodging := TroopBandDodge.tick(game, game.troop_system, troop, 0.1)
	_expect(not dodging and is_equal_approx(float(troop.wide_offset), before), "A melee_base troop must approach an enemy straight instead of starting a lateral flank.")
	_dispose(game)

func _test_second_troop_cannot_claim_the_same_direct_combat_slot() -> void:
	var game := _new_game()
	_enable_wide_field(game)
	var first: Dictionary = game.troop_system._make_troop("blue", game.FIELD_LANE, 2.0, "orc_grunt")
	# Mesma distância exata do inimigo: este era o caso que deixava 2x1.
	var second: Dictionary = game.troop_system._make_troop("blue", game.FIELD_LANE, 2.0, "orc_grunt")
	var enemy: Dictionary = game.troop_system._make_troop("red", game.FIELD_LANE, 2.5, "orc_grunt")
	for unit in [first, second, enemy]:
		unit["home_band"] = MarchBand.TUNING.north
		unit["wide_offset"] = MarchBand.TUNING.north
	game.troops = [first, second, enemy]
	game.troop_system.combat.targeting.begin_frame()
	_expect(game.troop_system.combat.targeting._attack_target_index(0) == 2, "The first melee_base troop must claim the direct combat slot.")
	_expect(game.troop_system.combat.targeting._attack_target_index(1) == -1, "The second melee_base troop must not start a second attack on the same enemy.")
	_dispose(game)

func _test_wide_neutral_tower_has_explicit_grid_one_feeder() -> void:
	var game := _new_game()
	_enable_wide_field(game)
	var neutral: Vector2i = game.neutral_tower_cell
	_expect(int(game.tower_feeder_row.get(neutral, -1)) == int(game.tower_rows[0]), "The wide-field neutral tower must explicitly feed grid 1 instead of using its physical anchor row.")
	_expect(MarchBand.band_index_for(MarchBand.for_tower(game, neutral)) == 0, "The wide-field neutral tower must spawn on the north half of the field.")
	_dispose(game)

## A ZONA MANDA (2026-09-14): com duas faixas, QUALQUER fileira da zona norte
## alimenta a metade de cima e qualquer uma da sul a de baixo — é a promessa
## que o jogador lê no próprio clique ("construí em cima, briga em cima").
## Antes eram 4 faixas e a fileira dentro da zona também escolhia.
func _test_every_row_of_a_zone_feeds_the_same_half() -> void:
	var game := _new_game()
	_enable_wide_field(game)
	if not MarchBand.is_pair():
		# Modo de medição de 4 faixas ligado (ver MarchBandTuning.band_count):
		# lá a fileira dentro da zona escolhe, que é o oposto desta regra.
		_dispose(game)
		return
	for row in [int(game.tower_rows[0]), int(game.tower_rows[1])]:
		var anchor := Vector2i(2, int(game.tower_rows[1]))
		game.tower_feeder_row[anchor] = row
		_expect(MarchBand.band_index_for(MarchBand.for_tower(game, anchor)) == 0, "Every row of the north zone must feed the north half.")
	for row in [int(game.tower_rows[2]), int(game.tower_rows[3])]:
		var anchor := Vector2i(2, int(game.tower_rows[3]))
		game.tower_feeder_row[anchor] = row
		_expect(MarchBand.band_index_for(MarchBand.for_tower(game, anchor)) == 1, "Every row of the south zone must feed the south half.")
	# Sem registro nenhum a resposta continua sendo a metade da própria zona.
	var bare := Vector2i(3, int(game.tower_rows[1]))
	game.tower_feeder_row.erase(bare)
	_expect(MarchBand.band_index_for(MarchBand.for_tower(game, bare)) == 0, "A north tower with no feeder record must still feed the north half.")

	# SUB-TRILHO: mesma faixa, alturas DIFERENTES — é o que evita duas torres da
	# mesma zona cuspirem a leva empilhada no mesmo ponto (ver #sub-trilho).
	if MarchBand.TUNING.sub_lane_offset > 0.0:
		var probe := Vector2i(2, int(game.tower_rows[1]))
		game.tower_feeder_row[probe] = int(game.tower_rows[0])
		var outer_band: float = MarchBand.for_tower(game, probe)
		game.tower_feeder_row[probe] = int(game.tower_rows[1])
		var inner_band: float = MarchBand.for_tower(game, probe)
		_expect(not is_equal_approx(outer_band, inner_band), "The two rows of a zone must march at different heights.")
		_expect(MarchBand.band_index_for(outer_band) == MarchBand.band_index_for(inner_band), "Both rows of a zone must still belong to the same fighting half.")
	_dispose(game)

## O HALO acende a METADE inteira, não uma fileira sozinha: com duas faixas
## gordas, marcar uma linha só mostrava menos da metade do terreno da leva.
func _test_band_halo_covers_every_row_of_its_half() -> void:
	var game := _new_game()
	_enable_wide_field(game)
	if not MarchBand.is_pair():
		_dispose(game)
		return
	var north_rows: Array[int] = MarchBand.rows_for_band(game, MarchBand.TUNING.north)
	var south_rows: Array[int] = MarchBand.rows_for_band(game, MarchBand.TUNING.south)
	_expect(north_rows.size() >= 2, "The north half must light more than a single row.")
	_expect(south_rows.size() >= 2, "The south half must light more than a single row.")
	for row in north_rows:
		_expect(not south_rows.has(row), "A row must belong to one half only.")
	_dispose(game)

## A WAVE também escolhe grid: os três entram na faixa da fileira clicada, e
## juntos — a fila deles é no eixo X.
func _test_wave_enters_on_the_grid_of_the_clicked_row() -> void:
	var game := _new_game()
	_enable_wide_field(game)
	var aimed_row: int = int(game.FIELD_LANE) + 1
	var expected: float = MarchBand.band_for_any_row(game, aimed_row)
	game.troop_system._spawn_wave("blue", int(game.FIELD_LANE), "orc_grunt", 0.0, 1, expected)
	_expect(game.pending_troop_spawns.size() == 3, "A wave must queue its three troops.")
	for spawn in game.pending_troop_spawns:
		_expect(is_equal_approx(float(spawn.get("wide_offset_hint", -1.0)), expected), "Every troop of a wave must enter on the grid the clicked row chose.")
	_expect(MarchBand.all_bands().size() == MarchBand.TUNING.band_count, "all_bands() must follow the band_count switch.")
	_expect(MarchBand.all_bands().any(func(band): return is_equal_approx(float(band), expected)), "The wave grid must be one of the march bands, never a loose height.")
	_dispose(game)

func _test_tower_hit_cannot_push_troop_out_of_spawn_grid() -> void:
	var game := _new_game()
	_enable_wide_field(game)
	var troop: Dictionary = game.troop_system._make_troop("red", game.FIELD_LANE, 4.0, "zombie")
	troop["home_band"] = MarchBand.TUNING.north
	troop["wide_offset"] = MarchBand.TUNING.north
	# Simula o estado imediatamente antes do dano: algum ajuste vertical já
	# tentou jogar o alvo para o lado da grid vizinha.
	troop["wide_offset"] = MarchBand.TUNING.south
	game.troops = [troop]
	game.tower_system._apply_tower_hit(troop, 1, game.neutral_tower_cell)
	var half := TroopBandLock.half(game)
	var home: float = MarchBand.TUNING.north
	_expect(float(troop.wide_offset) >= home - half and float(troop.wide_offset) <= home + half, "Tower damage, including the Orc boulder impact, must preserve the troop's spawn grid.")
	_dispose(game)

func _test_group_damage_preserves_individual_member_health() -> void:
	var game := _new_game()
	var group = game.troop_system._make_troop("blue", 3, 3.0, "skeleton")
	group.members = [1, 3]
	game._damage_group(group, 2)
	_expect(game._group_count(group) == 1 and int(group.members[0]) == 2, "Group damage must remove the weakened member before damaging the next one.")
	_dispose(game)

func _test_tower_fires_once_per_attack_interval() -> void:
	var game := _new_game()
	# A torre azul começa em (2, 1); a tropa vermelha fica dentro de seu alcance.
	game.troops = [game.troop_system._make_troop("red", 2, 2.0, "skeleton")]
	var skeleton_hp: int = game.TROOP_TYPES.skeleton.max_hp
	game._process(1.49)
	_expect(game._group_total_hp(game.troops[0]) == skeleton_hp, "A tower must not damage before its full 1.50-second interval.")
	game._process(0.01)
	_expect(game._group_total_hp(game.troops[0]) == skeleton_hp - 2, "A level-1 tower shot must deal exactly 2 HP after its 1.50-second interval.")
	_dispose(game)

func _test_tower_upgrade_range_grows_laterally_only() -> void:
	var base_level_one: Vector2i = TOWER_RANGE_SHAPE.far_for("melee_base", 1)
	var elite_level_one: Vector2i = TOWER_RANGE_SHAPE.far_for("melee_especial", 1)
	var especial_level_one: Vector2i = TOWER_RANGE_SHAPE.far_for("especial", 1)
	var level_one: Vector2i = TOWER_RANGE_SHAPE.far_for("alcance", 1)
	var level_two: Vector2i = TOWER_RANGE_SHAPE.far_for("alcance", 2)
	var level_three: Vector2i = TOWER_RANGE_SHAPE.far_for("alcance", 3)
	var level_four: Vector2i = TOWER_RANGE_SHAPE.far_for("alcance", 4)
	var alcance_ring: Dictionary = TOWER_RANGE_SHAPE.TUNING.ring("alcance")
	_expect(base_level_one == Vector2i(3, 2) and elite_level_one == Vector2i(3, 2) and especial_level_one == Vector2i(4, 3) and int(alcance_ring.near) == 3 and level_one == Vector2i(5, 2), "Every tower must gain one lateral base grid while keeping its vertical base range.")
	_expect(level_two.x == level_one.x + 1 and level_two.y == level_one.y, "A tower upgrade must add one range grid sideways without extending forward.")
	_expect(level_three.x == level_one.x + 2 and level_three.y == level_one.y, "Level 3 must keep forward range fixed and add a second lateral grid.")
	_expect(level_four == level_three, "The captured Forge at level 4 must keep the same lateral-only range as level 3.")
	_expect(TOWER_RANGE_SHAPE.far_for("melee_especial", 2) == elite_level_one and TOWER_RANGE_SHAPE.far_for("melee_especial", 3) == elite_level_one, "The Elite must keep the larger base range without gaining range on upgrade.")

func _test_tower_level_attack_profiles() -> void:
	var game := _new_game()
	var cell := Vector2i(2, 1)
	game.tower_levels[cell] = 2
	var level_two = game._tower_stats(cell)
	_expect(int(level_two.damage) == 3 and is_equal_approx(float(level_two.cooldown), 1.0) and int(level_two.shots) == 1, "Level 2 towers must fire one 3-damage shot every second.")
	game.tower_levels[cell] = 3
	var level_three = game._tower_stats(cell)
	game._queue_tower_volley(cell, level_three)
	_expect(game.pending_tower_shots.size() == 2 and int(game.pending_tower_shots[0].damage) == 3 and is_equal_approx(float(game.pending_tower_shots[1].delay), 0.1), "Level 3 towers must queue two 3-damage shots separated by 0.1 seconds.")
	_dispose(game)

func _test_tower_projectiles_are_configurable_per_level() -> void:
	var game := _new_game()
	var tower := game.tower_nodes.get(Vector2i(2, 1)) as Node2D
	_expect(tower != null and tower.has_method("get_projectile_scene"), "Each tower scene root must expose its projectile configuration in the Inspector.")
	if tower != null:
		_expect(tower.call("get_projectile_scene", 1) is PackedScene and tower.call("get_projectile_scene", 2) is PackedScene and tower.call("get_projectile_scene", 3) is PackedScene, "Tower levels 1, 2, and 3 must each have a selectable projectile scene.")
	_dispose(game)

## Torre_Orc_Alcance são dois goblins de lança lado a lado, cada um com o seu
## marcador "Tiro_Esquerda"/"Tiro_Direita" no nível — a torre alterna entre os
## dois a cada tiro em vez de disparar dos dois de uma vez (ver
## TOWER_SHOOTER_PAIRS/_tower_take_shooter).
func _test_ranged_tower_alternates_between_its_two_shooters() -> void:
	var game := _new_game()
	var cell := Vector2i(1, 5)
	game.towers[cell] = "blue"
	game.tower_levels[cell] = 1
	game.tower_archetypes[cell] = "alcance"
	game._sync_tower_node(cell)
	var first: Dictionary = game._tower_take_shooter(cell)
	var second: Dictionary = game._tower_take_shooter(cell)
	var third: Dictionary = game._tower_take_shooter(cell)
	_expect(first.has("marker") and second.has("marker"), "The orc ranged tower must expose one shooting marker per goblin.")
	_expect(first.get("marker") != second.get("marker"), "Two consecutive shots must leave from different goblins.")
	_expect(first.get("marker") == third.get("marker"), "The third shot must come back around to the first goblin.")
	_expect(first.get("body") != null and second.get("body") != null, "Each marker must resolve the goblin body that plays the attack animation.")
	_dispose(game)

## O goblin tem os 3 níveis dentro do próprio SpriteFrames ("<ação>_<direção>_
## lvl<1-3>"), não em cenas separadas — o nível da torre precisa chegar no
## nome da animação, senão a torre nível 3 mostraria o goblin nível 1.
func _test_ranged_tower_shooter_animations_follow_level_and_facing() -> void:
	var game := _new_game()
	var cell := Vector2i(1, 5)
	game.towers[cell] = "blue"
	game.tower_levels[cell] = 3
	game.tower_archetypes[cell] = "alcance"
	game._sync_tower_node(cell)
	var shooter: Dictionary = game._tower_take_shooter(cell)
	var body := shooter.get("body") as Node2D
	_expect(body != null, "The level-3 orc ranged tower must still resolve its goblin bodies.")
	if body == null:
		_dispose(game)
		return
	var sprite := body.get_node("AnimatedSprite2D") as AnimatedSprite2D
	_expect(sprite.animation == "idle_down_lvl3", "A level-3 tower must idle on the level-3 goblin art, not the scene's level-1 autoplay.")
	# Alvo bem acima do goblin: ataque "up", e o idle guardado pra quando a
	# animação terminar tem de ser o idle DA MESMA direção.
	game._play_tower_shooter_attack(shooter, body.global_position + Vector2(0, -200), 3)
	_expect(sprite.animation == "attack_up_lvl3", "A goblin shooting upwards must play the upward attack of its level.")
	_expect(str(sprite.get_meta("tower_idle_animation", "")) == "idle_up_lvl3", "After an upward attack the goblin must settle into the upward idle.")
	game._play_tower_shooter_attack(shooter, body.global_position + Vector2(200, 0), 3)
	_expect(sprite.animation == "attack_side_lvl3" and sprite.flip_h, "A goblin shooting to its right must play the side attack mirrored.")
	_dispose(game)

func _test_neutral_capture_feint() -> void:
	var game := _new_game()
	var target := Vector2i(5, 3)
	game.selected_action = "feint"
	game._plan_at(target)
	_expect(game.order_sealed and game.queued_order.type == "feint_capture", "Feint on a neutral tower must prepare a capture feint.")
	_expect(int(game.queued_order.cost) == 10, "A capture feint must keep the 10-gold feint cost.")
	game._complete_project("blue", {"type": "feint_capture", "target": target, "progress": 3, "started_beat": 1})
	_expect(game.towers.get(target) == "neutral", "A capture feint must not change neutral tower ownership.")
	_dispose(game)

func _test_capture_is_neutral_only_and_marks_ownership() -> void:
	var game := _new_game()
	var neutral_target := Vector2i(5, 3)
	game.selected_action = "capture"
	game._plan_at(neutral_target)
	_expect(game.order_sealed and game.queued_order.type == "capture", "Capture must accept a neutral tower.")
	game._complete_project("blue", {"type": "capture", "target": neutral_target, "progress": 3, "started_beat": 1})
	_expect(game.towers.get(neutral_target) == "blue", "A captured neutral tower must join the capturing team.")
	_expect(game.captured_towers.get(neutral_target) == "blue", "A captured tower must retain its captured-origin marker.")
	game.queued_order = {}
	game.order_sealed = false
	game.towers[neutral_target] = "red"
	game.captured_towers[neutral_target] = "red"
	game.selected_action = "capture"
	game._plan_at(neutral_target)
	_expect(game.order_sealed and game.queued_order.type == "capture", "Capture must allow a neutral-origin tower to be recaptured from the rival.")
	game.queued_order = {}
	game.order_sealed = false
	game.selected_action = "capture"
	game._plan_at(Vector2i(8, 3))
	_expect(game.queued_order.is_empty(), "Capture must reject an enemy tower that was built, not born neutral.")
	_dispose(game)

func _test_profane_disables_an_enemy_tower_for_two_beats() -> void:
	var game := _new_game()
	var target := Vector2i(8, 3)
	game._complete_project("blue", {"type": "profane", "target": target, "progress": 3, "started_beat": 1})
	_expect(int(game.disabled_towers.get(target, 0)) == 3, "Profanation must begin with three disabled beats.")
	game._tick_disabled_towers()
	_expect(int(game.disabled_towers.get(target, 0)) == 2, "The first beat must leave two disabled beats.")
	game._tick_disabled_towers()
	_expect(int(game.disabled_towers.get(target, 0)) == 1, "The second beat must leave one disabled beat.")
	game._tick_disabled_towers()
	_expect(not game.disabled_towers.has(target), "The tower must reactivate after its third disabled beat.")
	_dispose(game)

func _test_blackout_waits_for_contest_resolution_not_hero_arrival() -> void:
	var game := _new_game()
	game.blackout_deploy_pending = true
	game.map_event = {
		"cell": game.blackout_cell,
		"prize": BlackoutShield.PRIZE,
		"contest_pending": true,
	}
	game.tower_system._deploy_blackout_if_due()
	_expect(game.blackout_deploy_pending and game.arcane_blackout_beats == 0, "A blackout must wait while the generator decision is unresolved.")
	game.map_event.erase("contest_pending")
	game.capture_contest = {"target": game.blackout_cell, "map_event": true}
	game.tower_system._deploy_blackout_if_due()
	_expect(game.blackout_deploy_pending and game.arcane_blackout_beats == 0, "A blackout must wait while the generator auction is open.")

	# Depois da decisão, o marcador ainda pode existir enquanto o vencedor
	# caminha. Isso não deve empurrar o apagão para a virada seguinte.
	game.capture_contest = {}
	game.map_event["won_by"] = "blue"
	game.blackout_immune_team = "blue"
	game.tower_system._deploy_blackout_if_due()
	_expect(not game.blackout_deploy_pending, "A resolved generator claim must release the pending blackout before the hero arrives.")
	_expect(game.arcane_blackout_beats == game._apagao_silence_beats(), "The blackout must begin on the due beat once the winner is known.")
	_dispose(game)

func _test_captured_towers_cannot_be_profaned() -> void:
	var game := _new_game()
	var target := Vector2i(5, 3)
	game.towers[target] = "red"
	game.captured_towers[target] = "red"
	game.selected_action = "profane"
	_expect(not game._is_valid_target_for_selected_action(target), "A captured tower must not be a valid Profanar target.")
	game._plan_at(target)
	_expect(game.queued_order.is_empty(), "A captured tower must reject Profanar.")
	game._open_tower_menu(target)
	for child in game.tower_menu.get_children():
		if child is Button:
			_expect(not child.text.begins_with("PROFANAR"), "The captured tower menu must not offer Profanar.")
	_dispose(game)

func _test_tower_context_menu_offers_only_relevant_actions() -> void:
	var game := _new_game()
	game._open_tower_menu(Vector2i(5, 3))
	_expect(game.tower_menu.visible, "Clicking a tower must open its contextual menu.")
	_expect(game.tower_menu.get_child_count() == 3, "A neutral tower menu must contain its title, Capture, and Feint.")
	game._open_tower_menu(Vector2i(8, 3))
	_expect(game.tower_menu.get_child_count() == 3, "A built enemy tower menu must offer Profanar and its matching Feint.")
	game.selected_action = "feint"
	game._plan_at(Vector2i(8, 3))
	_expect(game.queued_order.type == "feint_profane", "Feint on an enemy tower must imitate Profanar.")
	game.queued_order = {}
	game.order_sealed = false
	game.red_project = {"type": "tower", "target": Vector2i(8, 3), "progress": 1, "started_beat": 1}
	game.selected_action = "feint"
	game._plan_at(Vector2i(8, 3))
	# Não existe blefe de cancelamento (removido 2026-08-21): o Feint sobre uma
	# torre inimiga continua imitando Profanar, tenha ritual em cima ou não.
	_expect(game.queued_order.type == "feint_profane", "Feint over an enemy ritual must still imitate Profanar, never Cancelar.")
	game.queued_order = {}
	game.order_sealed = false
	game._open_tower_menu(Vector2i(8, 3))
	_expect(game.tower_menu.get_child_count() == 4, "A tower with an enemy ritual must offer the real Interromper plus the Profanar feint.")
	game.red_project = {}
	game.towers[Vector2i(5, 3)] = "red"
	game.captured_towers[Vector2i(5, 3)] = "red"
	game.selected_action = "feint"
	game._plan_at(Vector2i(5, 3))
	_expect(game.queued_order.type == "feint_capture", "Feint on a captured neutral tower must imitate Capturar, never Profanar.")
	_dispose(game)

func _test_return_to_paused_ritual_is_available_from_its_cell() -> void:
	var game := _new_game()
	var target := Vector2i(4, 3)
	game.blue_project = {"type": "tower", "target": target, "progress": 1, "started_beat": 1}
	game.blue_cell = Vector2i(2, 3)
	game._open_tower_menu(target)
	_expect(game.tower_menu.get_child_count() == 2, "A paused construction cell must offer Return to Ritual.")
	game._queue_tower_menu_action("resume", target)
	_expect(game.queued_order.type == "resume" and int(game.queued_order.cost) == 0, "Return to Ritual must prepare a free return order.")
	_dispose(game)

func _test_starting_a_new_ritual_abandons_the_previous_one() -> void:
	var game := _new_game()
	game.blue_project = {"type": "tower", "target": Vector2i(3, 3), "progress": 2, "started_beat": 1}
	game.blue_arrived_order = {"type": "profane", "target": Vector2i(8, 3), "cost": 15}
	game._execute_arrived_order("blue")
	_expect(game.blue_project.type == "profane" and game.blue_project.target == Vector2i(8, 3), "Starting a new ritual must become the hero's current ritual.")
	_expect(game.blue_paused_project.type == "tower" and game.blue_paused_project.target == Vector2i(3, 3), "Starting a new ritual must preserve one paused ritual.")
	_dispose(game)

func _contest_project(type: String, target: Vector2i) -> Dictionary:
	return {"type": type, "target": target, "progress": 0, "started_beat": 1, "cost": 10}

func _test_capture_contest_starts_with_hidden_bid() -> void:
	var game := _new_game()
	var target := Vector2i(5, 3)
	game.blue_project = _contest_project("capture", target)
	game.red_project = _contest_project("feint_capture", target)
	game.queued_order = {"type": "tower", "target": Vector2i(3, 3), "cost": 35}
	game.order_sealed = true
	_expect(game._start_capture_contest_if_needed(), "Matching capture attempts on a neutral tower must start a contest.")
	_expect(game.capture_contest.target == target, "The contest must keep the contested tower target.")
	_expect(game.blue_contest_bid == 0 and game.red_contest_bid == 10, "The player starts at a zero bid while the AI keeps a secret planned bid.")
	_expect(game.queued_order.is_empty() and not game.order_sealed, "The contest must replace a previously queued action for that turn.")
	game.match_ui._update_ui()
	_expect(game.hud.get_node("ContestPanel").visible, "The secret-bid panel must open during a capture contest.")
	_dispose(game)

func _test_capture_contest_bid_controls() -> void:
	var game := _new_game()
	game.capture_contest = {"target": Vector2i(5, 3)}
	game.blue_gold = 17
	game._adjust_contest_bid(5)
	game._adjust_contest_bid(10)
	_expect(game.blue_contest_bid == 15, "The yellow controls must add 5 and 10 gold to the bid.")
	game._adjust_contest_bid(-5)
	_expect(game.blue_contest_bid == 10, "The red controls must subtract gold from the bid.")
	game._adjust_contest_bid(-10)
	_expect(game.blue_contest_bid == 0, "The bid controls must not reduce a bid below zero.")
	game._adjust_contest_bid(50)
	_expect(game.blue_contest_bid == 17, "The bid controls must not exceed the available gold.")
	_dispose(game)

func _test_capture_contest_keeps_only_the_winning_action() -> void:
	var game := _new_game()
	var target := Vector2i(5, 3)
	game.beat = 4
	game.blue_project = _contest_project("feint_capture", target)
	game.red_project = _contest_project("capture", target)
	game.capture_contest = {"target": target}
	game.blue_contest_bid = 15
	game.red_contest_bid = 10
	game.floating_alerts.append({"text": "RITUAL CANCELADO!", "color": Color.WHITE, "target": target, "age": 1.0})
	game._resolve_capture_contest()
	_expect(game.blue_gold == 30 and game.red_gold == 50, "The winner's bid must be donated to the loser after both bids are paid.")
	_expect(game.red_project.is_empty(), "The losing capture action must be cancelled.")
	_expect(game.blue_project.type == "feint_capture" and game.blue_project.started_beat == 4 and game.blue_project.contest_winner, "The winning feint must continue as a protected capture-looking ritual.")
	_expect(game.floating_alerts.size() == 1 and game.floating_alerts[0].text == "LANCE AZUL VENCEU!", "A winning bid must be the only contest-resolution alert.")
	_expect(game._choose_enemy_order().get("type", "") != "interrupt", "The AI must not immediately interrupt a ritual won in the contest.")
	game.beat = 5
	game.blue_cell = Vector2i(4, 3)
	game._advance_projects()
	_expect(int(game.blue_project.progress) == 1, "A winning contest ritual must continue progressing on the next beat.")
	_dispose(game)

func _test_capture_contest_tie_cancels_both_actions() -> void:
	var game := _new_game()
	var target := Vector2i(5, 3)
	game.blue_project = _contest_project("capture", target)
	game.red_project = _contest_project("capture", target)
	game.capture_contest = {"target": target}
	game.blue_contest_bid = 10
	game.red_contest_bid = 10
	game._resolve_capture_contest()
	_expect(game.blue_project.is_empty() and game.red_project.is_empty(), "A tied contest must cancel both capture actions.")
	_expect(game.towers.get(target) == "neutral", "A tied contest must leave the tower neutral.")
	_expect(game.blue_gold == 35 and game.red_gold == 35, "Both tied bids must be burned.")
	_dispose(game)

func _test_last_stage_interrupt_resolves_before_completion() -> void:
	var game := _new_game()
	var target := Vector2i(5, 3)
	game.blue_gold = INTERRUPT_COST
	game.blue_cell = Vector2i(4, 3)
	game.red_project = {"type": "tower", "target": target, "progress": 2, "started_beat": 1}
	game.queued_order = {"type": "interrupt", "target": target, "cost": INTERRUPT_COST}
	game.order_sealed = true
	game._start_beat()
	_expect(game.red_project.is_empty(), "An adjacent interrupt must cancel a ritual at its final stage before completion.")
	_expect(game.blue_gold == 8, "The final-stage interrupt must charge its cost after the turn deposit.")
	_dispose(game)

func _test_interrupt_requires_a_nearby_hero() -> void:
	var game := _new_game()
	var target := Vector2i(5, 3)
	game.blue_gold = INTERRUPT_COST
	game.blue_cell = Vector2i(0, 3)
	game.red_project = {"type": "tower", "target": target, "progress": 2, "started_beat": 1}
	game._start_project("blue", {"type": "interrupt", "target": target, "cost": INTERRUPT_COST})
	_expect(not game.red_project.is_empty(), "A distant hero must not cancel a ritual remotely.")
	_expect(game.blue_gold == INTERRUPT_COST, "A distant interrupt must not charge before the hero reaches the target.")
	_dispose(game)

func _test_arrival_waits_until_the_next_beat_to_cast() -> void:
	var game := _new_game()
	var target := Vector2i(2, 2)
	game.blue_active = {"type": "tower", "target": target, "cost": 35}
	game._finish_order("blue")
	_expect(game.blue_project.is_empty() and game.blue_arrived_order.type == "tower", "Reaching a target must queue the ritual instead of casting immediately.")
	game._start_beat()
	_expect(game.blue_arrived_order.is_empty() and game.blue_project.type == "tower", "The queued ritual must begin on the following beat.")
	_dispose(game)

func _test_new_order_does_not_overwrite_active_movement() -> void:
	var game := _new_game()
	var moving_order := {"type": "tower", "target": Vector2i(4, 2), "cost": 35}
	game.blue_active = moving_order.duplicate()
	game.blue_path.append(Vector2i(1, 3))
	game.blue_path.append(Vector2i(2, 3))
	game.queued_order = {"type": "feint", "target": Vector2i(3, 2), "cost": 10}
	game.order_sealed = true
	game._start_beat()
	_expect(game.blue_active.type == "tower" and game.queued_order.type == "feint", "A queued order must wait instead of replacing the hero's active movement.")
	_dispose(game)

func _test_ritual_orders_stop_next_to_their_target() -> void:
	var game := _new_game()
	var target := Vector2i(2, 1)
	game.blue_active = {"type": "upgrade", "target": target, "cost": 30}
	_expect(game._begin_order(game.blue_active, "blue"), "A ritual with free surrounding cells must start moving.")
	# A torre ocupa as DUAS fileiras da zona, então "ao lado" vale pra qualquer
	# face do footprint, não só da célula-âncora (ver _order_footprint_cells).
	var body: Array = game._order_footprint_cells(game.blue_active)
	var stop: Vector2i = game.blue_path.back() if not game.blue_path.is_empty() else target
	var beside := body.any(func(cell): return stop.distance_squared_to(cell) == 1)
	_expect(not game.blue_path.is_empty() and not body.has(stop) and beside, "Ritual orders must end on a grid beside the tower footprint, never on the tower itself.")
	_dispose(game)

func _test_ritual_orders_respect_the_other_hero_destination() -> void:
	var game := _new_game()
	var target := Vector2i(5, 1)
	game.red_cell = Vector2i(4, 1)
	game.blue_active = {"type": "capture", "target": target, "cost": 30}
	_expect(game._begin_order(game.blue_active, "blue"), "A ritual must use another adjacent grid when one is occupied by the rival hero.")
	_expect(game.blue_path.back() != game.red_cell, "A hero must not reserve the grid occupied by the other hero.")
	_dispose(game)

func _test_ritual_reports_no_space_when_all_adjacent_cells_are_occupied() -> void:
	var game := _new_game()
	var target := Vector2i(5, 1)
	game.blue_active = {"type": "capture", "target": target, "cost": 30}
	# Bloqueia as vizinhas das DUAS fileiras que a torre ocupa; tapar só as
	# quatro ao redor da âncora ainda deixaria as da fileira de cima livres.
	var body: Array = game._order_footprint_cells(game.blue_active)
	for body_cell in body:
		for cell in [body_cell + Vector2i.LEFT, body_cell + Vector2i.RIGHT, body_cell + Vector2i.UP, body_cell + Vector2i.DOWN]:
			if not body.has(cell):
				game.towers[cell] = "neutral"
	_expect(not game._begin_order(game.blue_active, "blue"), "A ritual must not start when no adjacent grid is free.")
	_expect(game.blue_active.is_empty() and game.status.contains("SEM ESPAÇO"), "A blocked ritual must clear its order and report SEM ESPAÇO.")
	_dispose(game)

## A arte de toda torre é desenhada pra cima do nó, então a âncora é o "pé"
## dela. Uma melee ocupa 1 célula no nível 1 e por isso pode pisar em qualquer
## uma das duas fileiras da zona — inclusive a colada nas rotas, que era
## impossível de mirar antes de 2026-08-21.
func _test_melee_tower_is_planted_on_the_aimed_row() -> void:
	var game := _new_game()
	for aimed_row in [0, 1, 4, 5]:
		var anchor: Vector2i = game._resolve_tower_anchor("melee_base", Vector2i(3, aimed_row))
		_expect(anchor == Vector2i(3, aimed_row), "A level-1 melee tower must stand on the very row the player aimed at (row %d)." % aimed_row)
	# Mirar a fileira 4 (colada nas rotas, na zona de baixo) ainda reserva as
	# duas fileiras da zona, senão o nível 3 não teria pra onde crescer.
	var reserved: Array = game._tower_footprint_cells(Vector2i(3, 4), "melee_base")
	_expect(reserved.has(Vector2i(3, 4)) and reserved.has(Vector2i(3, 5)) and reserved.size() == 2, "A melee tower must reserve both rows of its zone even while it only fills one.")
	_dispose(game)

func _test_tall_towers_always_stand_on_the_lower_row_of_their_zone() -> void:
	var game := _new_game()
	for slot in ["alcance", "especial"]:
		_expect(game._resolve_tower_anchor(slot, Vector2i(1, 0)) == Vector2i(1 - int(game._tower_footprint_size(slot).x / 2), 1), "A %s tower aimed at the top zone must stand on row 1 so its two-cell art fits." % slot)
		_expect(game._resolve_tower_anchor(slot, Vector2i(1, 4)) == Vector2i(1 - int(game._tower_footprint_size(slot).x / 2), 5), "A %s tower aimed at the bottom zone must stand on row 5 so its two-cell art fits." % slot)
	_dispose(game)

## O caso que o usuário descreveu: planta a melee na fileira 4 (colada nas
## rotas) e, ao virar nível 2, ela desce pra fileira 5 — a arte cresce pra
## cima, então esse é o único jeito dela ganhar altura sem invadir a rota.
func _test_upgraded_melee_tower_steps_down_to_fit_its_second_row() -> void:
	var game := _new_game()
	var anchor := Vector2i(3, 4)
	_expect(game._tower_foot_cell(anchor, "melee_base", 1) == Vector2i(3, 4), "A level-1 melee tower must keep its foot on the row it was planted on.")
	_expect(game._tower_foot_cell(anchor, "melee_base", 2) == Vector2i(3, 5), "Growing to level 2 must drop the melee tower onto the lower row of its zone.")
	# Na zona de cima a fileira mirada já é a de baixo, então evoluir não move.
	_expect(game._tower_foot_cell(Vector2i(3, 1), "melee_base", 2) == Vector2i(3, 1), "A melee tower planted on row 1 must not move when it grows.")
	_dispose(game)

## A arte de cada torre já nasce centralizada na origem local do nó — a
## célula-âncora é só a borda esquerda do footprint reservado, nunca onde o
## nó deve realmente sentar. Sem esse desvio, uma torre "especial" (3 células
## de largura) nascia com a arte inteira puxada uma célula pra esquerda do
## quadrado azul que mostra o footprint (que este já centraliza certo).
func _test_wide_towers_stand_centered_on_the_aimed_column() -> void:
	var game := _new_game()
	var aimed_col := 2
	var anchor: Vector2i = game._resolve_tower_anchor("especial", Vector2i(aimed_col, 4))
	_expect(anchor.x == aimed_col - 1, "A width-3 tower's anchor must sit one column left of the aimed cell (sanity check on the setup below).")
	var foot: Vector2i = game._tower_foot_cell(anchor, "especial", 1)
	_expect(foot.x == aimed_col, "A width-3 tower's foot must land back on the column the player aimed at, not on the footprint's left edge.")
	# Largura par (alcance, 2 células): não há coluna central exata, mas a
	# mesma fórmula deve continuar devolvendo a coluna mirada.
	var alcance_anchor: Vector2i = game._resolve_tower_anchor("alcance", Vector2i(aimed_col, 4))
	var alcance_foot: Vector2i = game._tower_foot_cell(alcance_anchor, "alcance", 1)
	_expect(alcance_foot.x == aimed_col, "A width-2 tower's foot must also land back on the aimed column.")
	# Largura 1 (melee): âncora e pé sempre coincidem, nenhuma mudança aqui.
	var melee_anchor: Vector2i = game._resolve_tower_anchor("melee_base", Vector2i(aimed_col, 4))
	_expect(game._tower_foot_cell(melee_anchor, "melee_base", 1).x == melee_anchor.x, "A width-1 tower's foot must stay exactly on its anchor column.")
	_dispose(game)

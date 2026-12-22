extends Node

const MATCH_SCRIPT := preload("res://scripts/arcane_feint_match.gd")
const NET_MATCH_SCRIPT := preload("res://scripts/net/net_match.gd")


func _ready() -> void:
	var failures: Array[String] = []
	var game := MATCH_SCRIPT.new() as Node2D
	add_child(game)
	game.reveal_enabled = false
	game.wide_central_lane = true
	game.map_layout._apply_map_layout()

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
	var original_grid := TroopBandLock.grid_index(game, follower, game.troop_system)
	game.animation_clock += 0.21
	var x_before := float(follower.x)
	var offset_before := float(follower.wide_offset)
	game.troop_system._move_troops(0.1)
	var detoured := follower.has("dodge_band") and absf(float(follower.wide_offset) - offset_before) > 0.03
	var kept_marching := float(follower.x) > x_before
	var kept_grid := TroopBandLock.grid_index(game, follower, game.troop_system) == original_grid
	for _frame in 60:
		game.animation_clock += 0.1
		game.troop_system._move_troops(0.1)
	var passed_battle := float(follower.x) > float(enemy.x) and not follower.has("dodge_band")
	var exit_dx := absf(float(follower.x) - float(enemy.x)) * float(game.CELL)
	var exit_dy := absf(float(follower.wide_offset) - float(enemy.wide_offset)) * float(game.FIELD_SPAN) * float(game.CELL)
	var exits_without_overlap := exit_dx * exit_dx + exit_dy * exit_dy >= pow(TroopPathing.TROOP_BODY_DIAMETER_PIXELS, 2.0)
	if not detoured:
		failures.append("A tropa que perdeu a vaga 1x1 não saiu lateralmente para contornar a briga.")
	if not kept_marching:
		failures.append("A tropa em desvio parou de avançar no eixo X.")
	if not kept_grid:
		failures.append("O desvio mudou a identidade da faixa de combate da tropa.")
	if not passed_battle:
		failures.append("A tropa não passou pela luta ocupada para retomar a marcha depois dela.")
	if not exits_without_overlap:
		failures.append("A tropa ainda estava sobreposta ao corpo da luta quando retomou a marcha.")
	print("Detour probe: dodge=%s march=%s passed=%s clear_body=%s grid=%s x=%.2f band=%.3f" % [str(detoured), str(kept_marching), str(passed_battle), str(exits_without_overlap), str(kept_grid), float(follower.x), float(follower.wide_offset)])

	var first_body: Dictionary = game.troop_system._make_troop("blue", game.FIELD_LANE, 6.0, "skeleton")
	var second_body: Dictionary = game.troop_system._make_troop("blue", game.FIELD_LANE, 6.0, "skeleton")
	for troop in [first_body, second_body]:
		troop["home_band"] = MarchBand.TUNING.north
		troop["wide_offset"] = MarchBand.TUNING.north
	var body_troops: Array[Dictionary] = [first_body, second_body]
	game.troops = body_troops
	var body_grid := TroopBandLock.grid_index(game, second_body, game.troop_system)
	for _step in 10:
		game.animation_clock += 0.21
		game.troop_system.movement.pathing._apply_wide_separation(second_body, 0.2)
	var gap_pixels := absf(float(first_body.wide_offset) - float(second_body.wide_offset)) * float(game.FIELD_SPAN) * float(game.CELL)
	# O corredor largo deixou de ser prova de que houve separação (2026-09-17,
	# ver docs/notas/troops__troop_body_corridor.md): ele só é pedido quando o
	# trilho REALMENTE barra o corpo, e estes dois se abrem dentro do trilho.
	var bodies_separated := gap_pixels > 14.0
	var body_kept_grid := TroopBandLock.grid_index(game, second_body, game.troop_system) == body_grid
	if not bodies_separated:
		failures.append("Corpos sobrepostos não abriram espaço macio dentro da faixa.")
	if not body_kept_grid:
		failures.append("A separação dos corpos cruzou o limite do grid lógico.")
	print("Body probe: gap=%.1fpx separated=%s grid=%s" % [gap_pixels, str(bodies_separated), str(body_kept_grid)])

	# Os nomes acompanham TroopSeparation/TroopBodyCorridor: os caches de
	# colisão viraram `_sep_*` e o estado do corredor virou `wide_body_until`.
	var local_state: Dictionary = NET_MATCH_SCRIPT.new(game)._sanitize({
		TroopBodyCorridor.UNTIL_KEY: 4.0,
		"_sep_push": Vector2(0.0, 0.5),
		"_sep_next_scan_at": 4.0,
	})
	if local_state.size() != 1 or not local_state.has(TroopBodyCorridor.UNTIL_KEY):
		failures.append("O estado do corredor deve sincronizar, mas os caches de separação devem ficar locais.")
	if TroopBandDodge.DECISION_RESCAN_SECONDS != 0.2 or TroopPathing.SEPARATION_RESCAN_SECONDS != 0.2:
		failures.append("A busca do desvio e a busca de colisão devem ficar em 5 Hz.")
	var profile_troops: Array[Dictionary] = []
	for index in 12:
		var blue: Dictionary = game.troop_system._make_troop("blue", game.FIELD_LANE, 2.0 + float(index) * 0.03, "skeleton")
		var red: Dictionary = game.troop_system._make_troop("red", game.FIELD_LANE, 4.0 + float(index) * 0.03, "skeleton")
		for troop in [blue, red]:
			troop["home_band"] = MarchBand.TUNING.north
			troop["wide_offset"] = MarchBand.TUNING.north
			troop["attack_clock"] = -100.0
		profile_troops.append(blue)
		profile_troops.append(red)
	game.troops = profile_troops
	MatchLoopProfiler.active = true
	for _frame in 180:
		game.animation_clock += 1.0 / 60.0
		game.match_loop.prof.begin()
		game.troop_system._move_troops(1.0 / 60.0)
	var profile_report: String = game.match_loop.prof.report(12)
	MatchLoopProfiler.active = false
	print("March profile (24 tropas, 180 frames, campo largo):\n%s" % profile_report)
	game.get_parent().remove_child(game)
	game.free()

	if failures.is_empty():
		print("PASS: desvio de batalha, corpos sem sobreposição, grid estável, cache local e scans a 5 Hz.")
	else:
		for failure in failures:
			push_error(failure)
		get_tree().quit(1)
		return
	await get_tree().process_frame
	get_tree().quit(0)

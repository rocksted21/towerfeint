extends Node
## MICROBANCADA (2026-09-16, auditoria de FPS): custo POR CHAMADA das funções
## quentes das tropas com N tropas no campo largo, e a conferência de que a
## tabela da escolta dá o MESMO resultado da varredura antiga. Headless.
## ver HANDOFF_2026-09-16_FPS.md
##   "$G" --headless --path . res://tools/MicroBench.tscn -- 80

const MATCH_SCRIPT := preload("res://scripts/arcane_feint_match.gd")
const TYPES := {
	"blue": ["orc_grunt", "orc_berserker", "orc_hunter", "stone_gnoll"],
	"red": ["zombie", "ghost", "vampire", "beholder_vampire"],
}

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var n := int(args[0]) if args.size() > 0 else 80
	# ESPALHAMENTO (2026-09-17): a bancada nascia com todas as tropas em x 3..8,
	# 5 das 11 colunas. Nessa densidade uma janela de vizinhos não filtra nada e
	# a bancada mede um caso que a partida não tem. `largura` abre o campo.
	var largura := float(args[1]) if args.size() > 1 else 5.0
	var x0 := 5.5 - largura * 0.5
	var x1 := 5.5 + largura * 0.5
	print("MICRO espalhamento x=%.1f..%.1f" % [x0, x1])
	var game := MATCH_SCRIPT.new() as Node2D
	add_child(game)
	game.reveal_enabled = false
	game.wide_central_lane = true
	game.map_layout._apply_map_layout()
	var ts = game.troop_system
	var rng := RandomNumberGenerator.new()
	rng.seed = 12345
	var troops: Array[Dictionary] = []
	for i in n:
		var team := "blue" if i % 2 == 0 else "red"
		var types: Array = TYPES[team]
		var t: Dictionary = ts._make_troop(team, game.FIELD_LANE, rng.randf_range(x0, x1), types[i % types.size()])
		var band: float = MarchBand.TUNING.north if rng.randf() < 0.5 else MarchBand.TUNING.south
		t["home_band"] = band
		t["wide_offset"] = clampf(band + rng.randf_range(-0.08, 0.08), 0.0, 1.0)
		t["attack_clock"] = -100.0
		troops.append(t)
	game.troops = troops
	ts.combat.targeting.begin_frame()
	game.animation_clock = 10.0
	print("MICRO n=%d" % n)
	TroopEscort.begin_frame()
	var same := 0
	var diff := 0
	var with_plan := 0
	for t in troops:
		var fast: Dictionary = TroopEscort.plan_for(game, ts, t)
		var slow: Dictionary = TroopEscort._plan_for_scan(game, ts, t)
		if not slow.is_empty():
			with_plan += 1
		if fast.is_empty() == slow.is_empty() and (fast.is_empty() or (is_same(fast.ward, slow.ward) and is_equal_approx(float(fast.spot_x), float(slow.spot_x)))):
			same += 1
		else:
			diff += 1
	print("  EQUIVALENCIA escolta tabela x varredura: iguais=%d diferentes=%d (com plano=%d)" % [same, diff, with_plan])
	TroopEscort.begin_frame()
	var a: Dictionary = troops[0]
	var b: Dictionary = troops[1]
	_bench("(custo da lambda vazia)", 200000, func(): pass)
	_bench("TroopBandLock.same_grid", 200000, func(): TroopBandLock.same_grid(game, a, b, ts))
	_bench("TroopBandLock.grid_index", 200000, func(): TroopBandLock.grid_index(game, a, ts))
	_bench("ts._troop_slot_of_type (fachada x3)", 200000, func(): ts._troop_slot_of_type("orc_hunter"))
	_bench("ts._group_count (fachada x3)", 200000, func(): ts._group_count(a))
	_bench("ts._combat_distance", 100000, func(): ts._combat_distance(a, b))
	_bench("game._troop_visual_row (Node call)", 100000, func(): game._troop_visual_row(a))
	_bench("reach._direct_troop_combat_allowed", 100000, func(): ts.combat.reach._direct_troop_combat_allowed(a, b))
	_bench("game.animation_clock (get por nome)", 200000, func(): return game.animation_clock)
	var ranged: Dictionary = {}
	for t in troops:
		if ts._troop_slot_of_type(str(t.type)) == "alcance":
			ranged = t
			break
	_bench("TroopEscort.ahead_column", 2000, func(): TroopEscort.ahead_column(game, ts, ranged, false))
	_bench("TroopEscort.plan_for (2x ahead_column)", 2000, func(): TroopEscort.plan_for(game, ts, ranged))
	var enemy: Dictionary = troops[1] if str(troops[1].team) != str(ranged.team) else troops[2]
	_bench("TroopBandDodge._slot_taken (ranged)", 2000, func(): TroopBandDodge._slot_taken(game, ts, ranged, enemy))
	_bench("TroopBandDodge._slot_taken (melee)", 2000, func(): TroopBandDodge._slot_taken(game, ts, a, b))
	_bench("reach._is_engaged (sem cache)", 500, func():
		a.erase("_engaged_cache")
		ts.combat.reach._is_engaged(a))
	_bench("reach._troop_is_blocked", 500, func(): ts.combat.reach._troop_is_blocked(a))
	_bench("pathing._has_open_combat_slot", 500, func(): ts.movement.pathing._has_open_combat_slot(a))
	_bench("pathing._apply_wide_separation (scan)", 2000, func():
		a.erase("_sep_push")
		ts.movement.pathing._apply_wide_separation(a, 0.016))
	# Laço inteiro: um quadro com TODOS os caches vencidos (o que acontece
	# quando o FPS cai abaixo de 10) contra um quadro com cache válido.
	_bench("_move_troops quadro caches vencidos", 5, func():
		for t in troops:
			for k in t.keys():
				if str(k).begins_with("_") and (str(k).ends_with("_at") or str(k).ends_with("_until")):
					t.erase(k)
			t.erase("blocked_visual_next_refresh")
		game.animation_clock += 0.001
		ts._move_troops(0.001))
	_bench("_move_troops quadro caches válidos", 5, func():
		game.animation_clock += 0.0001
		ts._move_troops(0.0001))
	_bench("_sync_troop_visuals", 5, func(): ts._sync_troop_visuals())
	# Os ajudantes chamados POR TROPA dentro da marcha (os ~14 ms sem rótulo).
	_bench("ts._has_status", 100000, func(): ts._has_status(a, "preso"))
	_bench("ts._troop_stats", 100000, func(): ts._troop_stats(a))
	_bench("ts._hero_velocity_scale", 100000, func(): ts._hero_velocity_scale("blue"))
	_bench("TroopCoreApproach.approaching", 100000, func(): TroopCoreApproach.approaching(game, ts, a))
	_bench("TroopRunnerRoute.is_runner", 100000, func(): TroopRunnerRoute.is_runner(a))
	_bench("TowerMarch.is_walker", 100000, func(): TowerMarch.is_walker(a))
	_bench("HeroBody.shove", 20000, func(): HeroBody.shove(game, ts, a, 0.001))
	_bench("ts._troop_attack_reach", 100000, func(): ts._troop_attack_reach(a))
	_bench("ts._troop_max_hp", 100000, func(): ts._troop_max_hp(a))
	_bench("TroopBandLock.apply", 50000, func(): TroopBandLock.apply(game, ts, a))
	_bench("pathing._row_span", 100000, func(): ts.movement.pathing._row_span(a))
	var elite: Dictionary = a
	for t in troops:
		if ts._troop_slot_of_type(str(t.type)) == "melee_especial":
			elite = t
			break
	_bench("flank._flank_target", 2000, func(): ts.movement.flank._flank_target(elite))
	_bench("TroopFlankBackSlot.fighting", 20000, func(): TroopFlankBackSlot.fighting(game, ts, a))
	_bench("TroopFlankBackSlot.holds", 20000, func(): TroopFlankBackSlot.holds(game, ts, a, b))
	_bench("pathing._movement_is_blocked (sem cache)", 500, func():
		a.erase("_movement_blocked_cache")
		a.erase("_movement_blocked_next_scan_at")
		ts.movement.pathing._movement_is_blocked(a))
	_bench("TroopBandDodge.tick", 2000, func(): TroopBandDodge.tick(game, ts, a, 0.001))
	_bench("pathing._cached_wide_converge_offset", 20000, func(): ts.movement.pathing._cached_wide_converge_offset(a))
	_bench("pathing._wide_converge_offset (sem cache)", 2000, func(): ts.movement.pathing._wide_converge_offset(a))
	_bench("targeting._attack_target_index (sem cache)", 500, func():
		a.erase("_target_decision_next_scan_at")
		a.erase("_target_no_enemy_until")
		ts.combat.targeting._attack_target_index(0))
	# BREAKDOWN do quadro: liga o MatchLoopProfiler do jogo e roda 30 quadros
	# com os caches vencidos, que e o quadro caro.
	if game.match_loop != null:
		MatchLoopProfiler.active = true
		for frame in 30:
			for t in troops:
				for k in t.keys():
					if str(k).begins_with("_") and (str(k).ends_with("_at") or str(k).ends_with("_until")):
						t.erase(k)
				t.erase("blocked_visual_next_refresh")
			game.animation_clock += 0.016
			game.match_loop.prof.begin()
			ts._move_troops(0.016)
			game.match_loop.prof.lap("TOTAL_move_troops")
		print(game.match_loop.prof.report(20))
		MatchLoopProfiler.active = false
	else:
		print("  (sem match_loop: nao da pra usar o MatchLoopProfiler)")
	# ── PAREAMENTO (2026-09-17) ──
	ts.pairing.tick()
	var paired := 0
	for t in troops:
		if not ts.pairing.partner(t).is_empty():
			paired += 1
	print("  PAREAMENTO ativo=%s pareados=%d/%d" % [ts.pairing.active(), paired, troops.size()])
	var pa: Dictionary = troops[0]
	for t in troops:
		if not ts.pairing.partner(t).is_empty():
			pa = t
			break
	var pb: Dictionary = ts.pairing.partner(pa)
	if pb.is_empty():
		pb = troops[1]
	_bench("pairing.active", 200000, func(): ts.pairing.active())
	_bench("pairing.tick (sem prazo)", 200000, func(): ts.pairing.tick())
	_bench("pairing.partner (com par)", 100000, func(): ts.pairing.partner(pa))
	_bench("pairing.verdict (com par)", 100000, func(): ts.pairing.verdict(pa, pb))
	_bench("pairing.hold (com par)", 100000, func(): ts.pairing.hold(pa, 0.001))
	_bench("pairing._rebuild (varredura)", 200, func(): ts.pairing._rebuild())
	_bench("NB.near_x (janela de inimigos)", 100000, func(): TroopNeighbors.near_x(game, TroopNeighbors.enemy_team(pa), int(pa.get("lane", -1)), float(pa.x), 0.78))
	_bench("NB.index_of", 200000, func(): TroopNeighbors.index_of(pa))
	_bench("NB._build (1x por quadro)", 2000, func():
		TroopNeighbors.begin_frame()
		TroopNeighbors.near_x(game, "blue", int(pa.get("lane", -1)), 0.0, 0.1))
	_bench("TroopBandDodge._enemy_ahead", 2000, func(): TroopBandDodge._enemy_ahead(game, ts, pa))
	_bench("TroopBandDodge._slot_taken (melee pareado)", 2000, func(): TroopBandDodge._slot_taken(game, ts, pa, pb))
	get_tree().quit()

func _bench(label: String, iterations: int, body: Callable) -> void:
	var t0 := Time.get_ticks_usec()
	for i in iterations:
		body.call()
	var usec := float(Time.get_ticks_usec() - t0)
	print("  %10.1f us/chamada  %s" % [usec / iterations, label])

extends RefCounted
class_name CombatDebugProbe

## Diagnóstico de mira da tropa ELITE da Velara contra a PORRADA do Gorlas.
## Ativado só no cenário de debug; ver docs/notas/ui__debug__match_debug.md#elite-vs-porrada

const ENABLED_IN_DEBUG := false

var game: Node2D
var combat: TroopCombat
var _next_id := 1
var _last_target_signature := ""
var _last_swing_signature := ""
var _last_impact_signature := ""
var _last_lock_signature := ""
var _target_report_next_at: Dictionary = {}


func _init(match_node: Node2D, troop_combat: TroopCombat) -> void:
	game = match_node
	combat = troop_combat


func begin_frame() -> void:
	pass


func note_target_decision(troop_index: int, enemy_index: int) -> void:
	if not _target_probe_enabled() or troop_index < 0:
		return
	if troop_index >= game.troops.size():
		return
	var troop: Dictionary = game.troops[troop_index]
	if _is_focus_elite(troop):
		_report_target(troop, enemy_index, "DECISAO")
	if not _legacy_enabled() or enemy_index < 0 or enemy_index >= game.troops.size():
		return
	var enemy: Dictionary = game.troops[enemy_index]
	if not _crosses_zone(troop, enemy):
		return
	var signature := "target|%d|%d|%d" % [_id(troop), _id(enemy), int(floor(float(game.animation_clock)))]
	if signature == _last_target_signature:
		return
	_last_target_signature = signature
	_emit("TARGET_CROSS", troop, enemy)


func note_combat_hold(troop: Dictionary, reason: String) -> void:
	if _target_probe_enabled() and _is_focus_elite(troop):
		_report_target(troop, -1, "ESPERA: " + reason)


func note_missed_impact(troop: Dictionary) -> void:
	if not _target_probe_enabled() or not _is_focus_elite(troop):
		return
	print("[ALVO ELITE][IMPACTO VAZIO] t=%.2f #%d %s perdeu o alvo antes do impacto. trava=%s" % [
		float(game.animation_clock), _id(troop), _label(troop), _dict_label(troop.get("attack_locked_enemy", {}))
	])


func note_attack_start(troop: Dictionary, enemy: Dictionary, _troop_index: int) -> void:
	if _target_probe_enabled() and _is_focus_pair(troop, enemy):
		print("[ALVO ELITE][GOLPE] t=%.2f #%d %s -> #%d %s dist=%.3f reach=%.3f impacto_em=%.2f" % [
			float(game.animation_clock), _id(troop), _label(troop), _id(enemy), _label(enemy),
			combat.reach._combat_distance(troop, enemy), combat.reach._troop_attack_reach(troop),
			float(troop.get("attack_impact_at", -1.0))
		])
	if not _legacy_enabled() or not _crosses_zone(troop, enemy):
		return
	var signature := "swing|%d|%d|%d" % [_id(troop), _id(enemy), int(floor(float(game.animation_clock)))]
	if signature == _last_swing_signature:
		return
	_last_swing_signature = signature
	_emit("SWING_CROSS", troop, enemy)


func note_impact(troop: Dictionary, enemy: Dictionary, _enemy_index: int) -> void:
	if _target_probe_enabled() and _is_focus_pair(troop, enemy):
		print("[ALVO ELITE][ACERTO] t=%.2f #%d %s -> #%d %s hp_alvo=%d" % [
			float(game.animation_clock), _id(troop), _label(troop), _id(enemy), _label(enemy), int(enemy.get("hp", 0))
		])
	if not _legacy_enabled() or not _crosses_zone(troop, enemy):
		return
	var signature := "impact|%d|%d|%d" % [_id(troop), _id(enemy), int(floor(float(game.animation_clock)))]
	if signature == _last_impact_signature:
		return
	_last_impact_signature = signature
	_emit("IMPACT_CROSS", troop, enemy)


func note_spawn(troop: Dictionary, source: String) -> void:
	if not _legacy_enabled() or not bool(game.wide_central_lane):
		return
	var slot := combat.ts._troop_slot_of_type(str(troop.get("type", "")))
	if slot != "alcance":
		return
	_emit_spawn(troop, source)


func note_lock_clamp(troop: Dictionary, raw_offset: float, locked_offset: float) -> void:
	if not _legacy_enabled() or not bool(game.wide_central_lane):
		return
	var signature := "lock|%d|%d" % [_id(troop), int(floor(float(game.animation_clock)))]
	if signature == _last_lock_signature:
		return
	_last_lock_signature = signature
	print("[LANE-DEBUG][LOCK_CLAMP] t=%.2f #%d %s home=%.2f raw=%.2f fixed=%.2f" % [
		float(game.animation_clock), _id(troop), _label(troop),
		TroopBandLock.home(troop), raw_offset, locked_offset
	])


func note_slot_blocked(_troop: Dictionary, _blocker: Dictionary, _mine: float, _theirs: float) -> void:
	# A vaga continua funcionando; não registrar cada consulta dela no Output.
	pass


func end_frame() -> void:
	pass


func _crosses_zone(first: Dictionary, second: Dictionary) -> bool:
	if not bool(game.wide_central_lane):
		return false
	if str(first.get("team", "")) == str(second.get("team", "")):
		return false
	return TroopBandLock.grid_index(game, first, combat.ts) != TroopBandLock.grid_index(game, second, combat.ts)


func _target_probe_enabled() -> bool:
	return OS.is_debug_build() and MatchConfig.mode == MatchConfig.Mode.AI \
		and MatchDebug.elite_vs_porrada_test and is_instance_valid(game)


func _legacy_enabled() -> bool:
	return ENABLED_IN_DEBUG and OS.is_debug_build() and is_instance_valid(game)


func _is_focus_elite(troop: Dictionary) -> bool:
	if str(troop.get("team", "")) != "blue" or MatchConfig.player_hero != "vampire":
		return false
	var roster: Dictionary = MatchConfig.HERO_ROSTERS.get("vampire", {})
	return str(troop.get("type", "")) == str(roster.get("melee_especial", "ghost"))


func _is_focus_porrada(troop: Dictionary) -> bool:
	var roster: Dictionary = MatchConfig.HERO_ROSTERS.get("orc", {})
	return str(troop.get("team", "")) == "red" and str(troop.get("type", "")) == str(roster.get("melee_base", "orc_grunt"))


func _is_focus_pair(attacker: Dictionary, target: Dictionary) -> bool:
	return _is_focus_elite(attacker) and _is_focus_porrada(target)


func _report_target(attacker: Dictionary, target_index: int, event: String) -> void:
	var attacker_id := _id(attacker)
	if float(game.animation_clock) < float(_target_report_next_at.get(attacker_id, -1.0)):
		return
	_target_report_next_at[attacker_id] = float(game.animation_clock) + 0.5
	var selected := "nenhum"
	if target_index >= 0 and target_index < game.troops.size():
		selected = "#%d %s" % [_id(game.troops[target_index]), _label(game.troops[target_index])]
	var candidates: Array[String] = []
	var total_candidates := 0
	var alive_candidates := 0
	var attacker_index := _find_troop_index(attacker)
	for enemy_index in game.troops.size():
		var enemy: Dictionary = game.troops[enemy_index]
		if not _is_focus_porrada(enemy):
			continue
		total_candidates += 1
		if combat.numbers._group_count(enemy) > 0:
			alive_candidates += 1
		if candidates.size() < 4:
			candidates.append(_candidate_line(attacker, enemy, attacker_index, enemy_index))
	var cycle := combat._troop_attack_cycle(attacker)
	var state := "dodge=%s flank=%s frozen=%s fear=%s intro=%s outro=%s slide=%s casting=%s" % [
		str(TroopBandDodge.dodging(attacker)),
		str(attacker.get("flanking", "")),
		str(TroopHitStop.frozen(attacker, float(game.animation_clock))),
		str(combat.status._has_status(attacker, "medo")),
		str(attacker.get("intro", "")), str(attacker.get("outro", "")),
		str(TroopRamPush.sliding(game, attacker)),
		str(bool(attacker.get("casting", false)))
	]
	var locked := _dict_label(attacker.get("combat_target_lock", {}))
	var scan_wait := maxf(float(attacker.get("_target_decision_next_scan_at", 0.0)) - float(game.animation_clock), 0.0)
	var empty_wait := maxf(float(attacker.get("_target_no_enemy_until", 0.0)) - float(game.animation_clock), 0.0)
	var slot_wait := maxf(float(attacker.get("_combat_slot_retry_at", 0.0)) - float(game.animation_clock), 0.0)
	print("[ALVO ELITE][%s] t=%.2f beat=%d #%d %s x=%.2f lane=%d row=%.2f grid=%d -> %s | atk=%.2f/%.2f pending=%.2f | lock=%s | espera(scan=%.2f vazio=%.2f vaga=%.2f) | %s | PORRADA viva=%d/%d %s" % [
		event, float(game.animation_clock), int(game.beat), attacker_id, _label(attacker),
		float(attacker.get("x", 0.0)), int(attacker.get("lane", -1)), combat.reach._troop_row(attacker),
		TroopBandLock.grid_index(game, attacker, combat.ts), selected,
		float(attacker.get("attack_clock", 0.0)), cycle, float(attacker.get("attack_impact_at", -1.0)),
		locked, scan_wait, empty_wait, slot_wait, state, alive_candidates, total_candidates,
		"; ".join(candidates) if not candidates.is_empty() else "sem tropas orc_grunt"
	])


func _candidate_line(attacker: Dictionary, enemy: Dictionary, attacker_index: int, enemy_index: int) -> String:
	var live := combat.numbers._group_count(enemy) > 0
	var same_lane := int(attacker.get("lane", -1)) == int(enemy.get("lane", -1))
	var same_grid := not bool(game.wide_central_lane) or TroopBandLock.same_grid(game, attacker, enemy, combat.ts)
	var direct := combat.reach._direct_troop_combat_allowed(attacker, enemy)
	var dx := absf(float(attacker.get("x", 0.0)) - float(enemy.get("x", 0.0)))
	var distance := combat.reach._combat_distance(attacker, enemy)
	var reach := combat.reach._troop_attack_reach(attacker)
	var slot := false
	if live and direct and dx <= reach and distance <= reach:
		slot = combat.targeting._combat_slot_available(attacker, enemy, attacker_index, enemy_index)
	var reason := "PRONTO"
	if not live:
		reason = "morta"
	elif not same_lane:
		reason = "lane diferente"
	elif not same_grid:
		reason = "grid/faixa diferente"
	elif dx > reach:
		reason = "fora alcance X"
	elif not direct:
		reason = "combate direto negado"
	elif distance > reach:
		reason = "distancia fora do alcance"
	elif not slot:
		reason = "vaga ocupada"
	return "#%d x=%.2f lane=%d grid=%d dx=%.2f d=%.2f/r=%.2f vaga=%s %s" % [
		_id(enemy), float(enemy.get("x", 0.0)), int(enemy.get("lane", -1)),
		TroopBandLock.grid_index(game, enemy, combat.ts), dx, distance, reach,
		str(slot) if live and direct and dx <= reach and distance <= reach else "—", reason
	]


func _find_troop_index(troop: Dictionary) -> int:
	for index in game.troops.size():
		if is_same(game.troops[index], troop):
			return index
	return -1


func _dict_label(value: Variant) -> String:
	return _label(value) if value is Dictionary and not value.is_empty() else "nenhuma"


func _id(troop: Dictionary) -> int:
	if not troop.has("combat_debug_id"):
		troop["combat_debug_id"] = _next_id
		_next_id += 1
	return int(troop.get("combat_debug_id", 0))


func _emit(kind: String, attacker: Dictionary, target: Dictionary) -> void:
	print("[LANE-DEBUG][%s] t=%.2f #%d %s grid=%d -> #%d %s grid=%d" % [
		kind, float(game.animation_clock), _id(attacker), _label(attacker),
		TroopBandLock.grid_index(game, attacker, combat.ts), _id(target), _label(target),
		TroopBandLock.grid_index(game, target, combat.ts)
	])


func _emit_spawn(troop: Dictionary, source: String) -> void:
	print("[LANE-DEBUG][RANGED_SPAWN] t=%.2f #%d %s source=%s home=%.2f current=%.2f" % [
		float(game.animation_clock), _id(troop), _label(troop), source,
		TroopBandLock.home(troop), float(troop.get("wide_offset", 0.5))
	])


func _label(troop: Dictionary) -> String:
	return "%s/%s" % [str(troop.get("team", "?")), str(troop.get("type", "?"))]

extends RefCounted
class_name RitualSystem
## ritual_system.gd — fachada do bloco de RITUAIS/ORDENS (ver REFACTOR_NOTES.md).
## Tudo que é ordem/ritual/projeto do herói: caminhar até o alvo, começar/
## pausar/retomar/completar/interromper um projeto (torre, upgrade, captura,
## profanação, feint), a disputa de captura, o congelamento dramático do
## INTERROMPER, e a escolha de ordem da IA.
## ver docs/notas/rituals__ritual_system.md#cabecalho
var game: Node2D

## A COLUNA DO RITUAL — quem mede a faixa vertical acima da torre e responde "de que…
## ver docs/notas/rituals__ritual_system.md#ritualcolumn
const RitualColumn = preload("res://scripts/rituals/ritual_column.gd")
const COLUMN_TUNING: RitualColumnTuning = preload("res://tuning/ritual_column_tuning.tres")

## INVESTIDA DO INTERROMPER: o time stop no clique e a atravessada do herói.
## Módulo à parte porque é uma cena inteira (congelamento próprio, clones,
## pouso). Ver scripts/rituals/interrupt_dash.gd.
var interrupt_dash: InterruptDash

func _init(match_node: Node2D) -> void:
	game = match_node
	interrupt_dash = InterruptDash.new(match_node)

# ─────────────────────── estado bruto do ritual ───────────────────────────
# Acessores triviais, usados por praticamente todo módulo — ficam aqui em
# vez de forwardar mais um salto.

func _project(team: String) -> Dictionary:
	return game.blue_project if team == "blue" else game.red_project

func _set_project(team: String, value: Dictionary) -> void:
	if team == "blue":
		game.blue_project = value
	else:
		game.red_project = value

func _paused_project(team: String) -> Dictionary:
	return game.blue_paused_project if team == "blue" else game.red_paused_project

func _set_paused_project(team: String, value: Dictionary) -> void:
	if team == "blue":
		game.blue_paused_project = value
	else:
		game.red_paused_project = value

func _pending_interrupt(team: String) -> Dictionary:
	return game.blue_pending_interrupt if team == "blue" else game.red_pending_interrupt

func _set_pending_interrupt(team: String, value: Dictionary) -> void:
	if team == "blue":
		game.blue_pending_interrupt = value
	else:
		game.red_pending_interrupt = value

## Chegar ao ritual guardado troca os papéis: o que estava ativo fica na
## única vaga de pausa, e o alvo escolhido volta a ser o ritual principal.
func _resume_project(team: String, target: Vector2i) -> void:
	var paused := _paused_project(team)
	if paused.is_empty() or paused.target != target:
		return
	var current := _project(team)
	paused.erase("_frozen_pause")
	_set_project(team, paused)
	_set_paused_project(team, current)

# ────────────────────────── ritual_freeze.gd ───────────────────────────────

func _begin_dramatic_freeze(target: Vector2i, bluff: bool = false, bluff_hero: String = "", seconds: float = -1.0, kind: String = "cancel", interrupter_hero: String = "") -> void:
	game.ritual_freeze.begin_dramatic_freeze(target, bluff, bluff_hero, seconds, kind, interrupter_hero)

func _begin_auction_payout(winner: String, loser: String, amount: int, cell: Vector2i) -> void:
	game.ritual_freeze.begin_auction_payout(winner, loser, amount, cell)

func _begin_auction_burn(cell: Vector2i) -> void:
	game.ritual_freeze.begin_auction_burn(cell)

func _update_cancel_marks() -> void:
	game.ritual_freeze.update_cancel_marks()

func _update_freeze() -> void:
	game.ritual_freeze.update_freeze()

func _thaw() -> void:
	game.ritual_freeze.thaw()

# ─────────────────────────── ritual_ai.gd ──────────────────────────────────

func _choose_enemy_order() -> Dictionary:
	return game.ritual_ai.choose_enemy_order()

func _ai_spendable_gold() -> int:
	return game.ritual_ai._ai_spendable_gold()

# ─────────────────────────── ritual_orders.gd ──────────────────────────────

func _begin_order(order: Dictionary, team: String) -> bool:
	return game.ritual_orders.begin_order(order, team)

func _move_heroes() -> void:
	game.ritual_orders.move_heroes()

func _advance_hero(team: String) -> void:
	game.ritual_orders.advance_hero(team)

func _hero_home(team: String) -> Vector2i:
	return game.ritual_orders.hero_home(team)

func _hero_is_idle(team: String) -> bool:
	return game.ritual_orders.hero_is_idle(team)

func _send_idle_hero_home(team: String, ignore_freeze: bool = false) -> void:
	game.ritual_orders.send_idle_hero_home(team, ignore_freeze)

func _finish_order(team: String) -> void:
	game.ritual_orders.finish_order(team)

func _clear_active_order(team: String) -> void:
	game.ritual_orders.clear_active_order(team)

func _execute_arrived_order(team: String) -> void:
	game.ritual_orders.execute_arrived_order(team)

func _set_path(team: String, path: Array[Vector2i]) -> void:
	game.ritual_orders.set_path(team, path)

func _report_no_space(team: String, target: Vector2i) -> void:
	game.ritual_orders.report_no_space(team, target)

# ─────────────────────────── ritual_progress.gd ────────────────────────────

func _advance_projects() -> bool:
	return game.ritual_progress._advance_projects()

func _resolve_interrupt_order(team: String, order: Dictionary) -> void:
	game.ritual_progress._resolve_interrupt_order(team, order)

func _queue_interrupt_after_ultimate(team: String, target: Vector2i) -> bool:
	return game.ritual_progress._queue_interrupt_after_ultimate(team, target)

func _resolve_interrupt_after_ultimate(team: String) -> void:
	game.ritual_progress._resolve_interrupt_after_ultimate(team)

# ─────────────────────────── ritual_contest.gd ─────────────────────────────

func _adjust_contest_bid(amount: int, team := "blue") -> void:
	game.ritual_contest._adjust_contest_bid(amount, team)

func _resolve_capture_contest() -> void:
	game.ritual_contest._resolve_capture_contest()

func _show_floating_alert(text: String, color: Color, target: Vector2i, blink_tail: bool = false, y_shift: float = 0.0, expire_with_freeze: bool = false, boxless: bool = false, level_up: bool = false) -> void:
	game.ritual_contest._show_floating_alert(text, color, target, blink_tail, y_shift, expire_with_freeze, boxless, level_up)

# ─────────────────────────── ritual_visuals.gd ─────────────────────────────

func _sync_cast_loop_audio() -> void:
	game.ritual_visuals.sync_cast_loop_audio()

func _sync_cast_rings() -> void:
	game.ritual_visuals.sync_cast_rings()

func _ritual_block_below(team: String, project: Dictionary) -> bool:
	return game.ritual_visuals.ritual_block_below(team, project)

func _project_footprint_center(project: Dictionary) -> Vector2:
	return game.ritual_visuals.project_footprint_center(project)

func _footprint_center_pos(target: Vector2i, slot: String) -> Vector2:
	return game.ritual_visuals.footprint_center_pos(target, slot)

func _sync_tower_grow_previews() -> void:
	game.ritual_visuals.sync_tower_grow_previews()

func _sync_route_markers() -> void:
	game.ritual_visuals.sync_route_markers()

# ─────────────────────────── ritual_targeting.gd ───────────────────────────

func _has_blue_project_at(cell: Vector2i) -> bool:
	return game.ritual_targeting._has_blue_project_at(cell)

func _is_feint_target(cell: Vector2i, team: String) -> bool:
	return game.ritual_targeting._is_feint_target(cell, team)

func interrupt_target_for_cell(cell: Vector2i, team: String) -> Vector2i:
	return game.ritual_targeting.interrupt_target_for_cell(cell, team)

func interrupt_default_target(team: String) -> Vector2i:
	return game.ritual_targeting.interrupt_default_target(team)

func _has_enemy_project_at(cell: Vector2i, team: String) -> bool:
	return game.ritual_targeting._has_enemy_project_at(cell, team)

func _hero_near(team: String, target: Vector2i, slot: String = "", reach: int = 1) -> bool:
	return game.ritual_targeting._hero_near(team, target, slot, reach)

func _find_interrupt_stand_cell(team: String, order: Dictionary) -> Vector2i:
	return game.ritual_targeting._find_interrupt_stand_cell(team, order)

func _footprint_cells_for_target(target: Vector2i, slot: String = "") -> Array[Vector2i]:
	return game.ritual_targeting._footprint_cells_for_target(target, slot)

func _order_requires_adjacent_cell(order: Dictionary) -> bool:
	return game.ritual_targeting._order_requires_adjacent_cell(order)

func _order_footprint_cells(order: Dictionary) -> Array[Vector2i]:
	return game.ritual_targeting._order_footprint_cells(order)

func _stand_cell_for_order(team: String, order: Dictionary) -> Vector2i:
	return game.ritual_targeting._stand_cell_for_order(team, order)

func _find_free_adjacent_cell(team: String, order: Dictionary) -> Vector2i:
	return game.ritual_targeting._find_free_adjacent_cell(team, order)

func _cell_reserved_by_other_hero(cell: Vector2i, team: String) -> bool:
	return game.ritual_targeting._cell_reserved_by_other_hero(cell, team)

# ─────────────────────────── ritual_labels.gd ──────────────────────────────

func _public_project_name(project: Dictionary) -> String:
	return game.ritual_labels._public_project_name(project)

func _order_label(order: Dictionary, team: String = "blue") -> String:
	return game.ritual_labels._order_label(order, team)

func _order_target_name(order: Dictionary) -> String:
	return game.ritual_labels._order_target_name(order)

func _project_progress_ratio(project: Dictionary, live: bool) -> float:
	return game.ritual_labels._project_progress_ratio(project, live)

func _rewind_project_progress(project: Dictionary, value: float) -> void:
	game.ritual_labels._rewind_project_progress(project, value)

func _project_action_word(project: Dictionary) -> String:
	return game.ritual_labels._project_action_word(project)

func _project_cast_label(project: Dictionary) -> String:
	return game.ritual_labels._project_cast_label(project)

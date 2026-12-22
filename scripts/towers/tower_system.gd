extends RefCounted
class_name TowerSystem
## tower_system.gd — bloco de TORRES tirado do arcane_feint_match.gd
## (2026-08-21, refactor de lógica, ver REFACTOR_NOTES.md). Dividido em 5
## arquivos em 2026-08-24 (o mesmo tinha passado de 2200 linhas): este
## arquivo é a FACHADA (core — menu/fantasma/footprint/geometria/IA de
## construção/tiro genérico) + repasse pros 5 módulos de habilidade/suporte:
## ver docs/notas/towers__tower_system.md#cabecalho
var game: Node2D
var vampire: VampireTower
var orc: OrcTower
var infernal: InfernalTower
var slime: SlimeTower
var religiosos: ReligiososTower
## Torres "tropa + peça" (2026-10-02): herói -> TroopTower (Natureza, Reino Humano).
## ver docs/notas/towers__troop_tower.md
var troop_towers := {}
## Banheira de Sangue (vampire, "especial", 2026-09-21) — laço próprio, fora do
## relógio genérico de tiro, igual ao Beholder que ela substitui.
var blood_tub: VampireBloodTub
var support: TowerSupport
var variants: TowerVariants
var ghost: TowerGhost
var context_menu: TowerContextMenu
var combat: TowerCombat
var flight: TowerProjectileFlight
var geometry: TowerGeometry
var build: TowerBuild
var ai_place: TowerAIPlacement
var events: TowerArcaneEvents
var state: TowerState
var reinf: TowerReinforcements
var nodes: TowerNodes
var capture_lure: TowerCaptureLure
var forge: TowerForge
var dmg: TowerDamage

## Script comum aos 4 projéteis de torre do Slime (ver projectile_slime.gd) — usado só…
## ver docs/notas/towers__tower_system.md#slime-projectile-script
const SLIME_PROJECTILE_SCRIPT := preload("res://scenes/Projectiles/projectile_slime.gd")




func _init(match_node: Node2D) -> void:
	game = match_node
	vampire = VampireTower.new(match_node, self)
	orc = OrcTower.new(match_node, self)
	infernal = InfernalTower.new(match_node, self)
	slime = SlimeTower.new(match_node, self)
	religiosos = ReligiososTower.new(match_node, self)
	troop_towers = {
		"natureza": TroopTower.new(match_node, self, {
			"melee_base": load("res://tuning/natureza_planta_tuning.tres"),
			"melee_especial": load("res://tuning/natureza_lagartomem_tuning.tres"),
			"alcance": load("res://tuning/natureza_cogumelo_tuning.tres"),
			"especial": load("res://tuning/natureza_ent_tuning.tres"),
		}),
		"reino_humano": TroopTower.new(match_node, self, {
			"melee_base": load("res://tuning/reino_humano_espadachim_tuning.tres"),
			"melee_especial": load("res://tuning/reino_humano_cavaleiro_tuning.tres"),
			"alcance": load("res://tuning/reino_humano_rato_tuning.tres"),
			"especial": load("res://tuning/reino_humano_campeao_tuning.tres"),
		}),
	}
	blood_tub = VampireBloodTub.new(match_node, self)
	support = TowerSupport.new(match_node, self)
	variants = TowerVariants.new(match_node, self)
	ghost = TowerGhost.new(match_node, self)
	context_menu = TowerContextMenu.new(match_node, self)
	combat = TowerCombat.new(match_node, self)
	flight = TowerProjectileFlight.new(match_node, self)
	geometry = TowerGeometry.new(match_node, self)
	build = TowerBuild.new(match_node, self)
	ai_place = TowerAIPlacement.new(match_node, self)
	events = TowerArcaneEvents.new(match_node, self)
	state = TowerState.new(match_node, self)
	reinf = TowerReinforcements.new(match_node, self)
	nodes = TowerNodes.new(match_node, self)
	capture_lure = TowerCaptureLure.new(match_node, self)
	forge = TowerForge.new(match_node, self)
	dmg = TowerDamage.new(match_node, self)


func _tower_scene_roster_for_team(team: String) -> Dictionary:
	return build._tower_scene_roster_for_team(team)

func _start_tower_build(slot: String, variant: String = "") -> void:
	build._start_tower_build(slot, variant)

func _tower_variant_key(cell: Vector2i) -> String:
	return build._tower_variant_key(cell)

func _tower_variant_stats(cell: Vector2i) -> Dictionary:
	return build._tower_variant_stats(cell)

func _variant_label(slot: String, key: String) -> String:
	return build._variant_label(slot, key)

func _tower_variant_target_mode(cell: Vector2i) -> String:
	return build._tower_variant_target_mode(cell)

func _tower_info_line(cell: Vector2i) -> String:
	return build._tower_info_line(cell)

func _tower_slot_label(slot: String) -> String:
	return build._tower_slot_label(slot)

func _start_tower_feint(slot: String) -> void:
	build._start_tower_feint(slot)

func _spawn_tower_ghost(slot: String) -> void:
	build._spawn_tower_ghost(slot)

func _clear_tower_ghost() -> void:
	build._clear_tower_ghost()

func _update_tower_ghost() -> void:
	build._update_tower_ghost()

func _confirm_tower_ghost(anchor: Vector2i) -> void:
	build._confirm_tower_ghost(anchor)

func _open_tower_menu(cell: Vector2i, team: String = "blue", pointer_screen_position: Vector2 = Vector2(-1.0, -1.0), feint_only: bool = false) -> void:
	build._open_tower_menu(cell, team, pointer_screen_position, feint_only)

func _close_tower_menu() -> void:
	build._close_tower_menu()

func _find_ai_tower_anchor(slot: String, forced_rows: Array = []) -> Vector2i:
	return ai_place._find_ai_tower_anchor(slot, forced_rows)

func _ai_south_foot_row() -> int:
	return ai_place._ai_south_foot_row()

func _ai_tower_foot_rows() -> Array[int]:
	return ai_place._ai_tower_foot_rows()

func _ai_field_half_pressure(top: bool) -> int:
	return ai_place._ai_field_half_pressure(top)


func _wide_ai_tower_foot_rows() -> Array[int]:
	return ai_place._wide_ai_tower_foot_rows()


func _ai_lane_pressure(lane: int) -> int:
	return ai_place._ai_lane_pressure(lane)


func _row_tower_count(team: String, row: int) -> int:
	return ai_place._row_tower_count(team, row)

func _pick_ai_upgradable_tower() -> Vector2i:
	return ai_place._pick_ai_upgradable_tower()

func _ai_tower_count() -> int:
	return ai_place._ai_tower_count()

func _pick_ai_tower_slot() -> String:
	return ai_place._pick_ai_tower_slot()

func _tick_disabled_towers() -> void:
	events._tick_disabled_towers()

func _tick_capture_immunity() -> void:
	events._tick_capture_immunity()

func _tick_arcane_events() -> void:
	events._tick_arcane_events()

func _tick_blackout() -> void:
	events._tick_blackout()

func _deploy_blackout_if_due() -> void:
	events._deploy_blackout_if_due()

func _is_arcane_event_beat(b: int) -> bool:
	return events._is_arcane_event_beat(b)

func _is_surto_beat(b: int) -> bool:
	return events._is_surto_beat(b)

func _tick_neutral_tower_evolve() -> void:
	events._tick_neutral_tower_evolve()


func _trigger_surto_arcano() -> void:
	events._trigger_surto_arcano()

func _telegraph_surto() -> void:
	events._telegraph_surto()

func _surto_targets() -> Array:
	return events._surto_targets()

func _surto_cluster(target: Vector2i) -> Array:
	return events._surto_cluster(target)

func _tower_level(cell: Vector2i) -> int:
	return state._tower_level(cell)

func _tower_upgrade_cost(cell: Vector2i, from_level: int = -1) -> int:
	return state._tower_upgrade_cost(cell, from_level)

func _tower_upgrade_effective_level(cell: Vector2i, team: String = "blue") -> int:
	return state._tower_upgrade_effective_level(cell, team)

func _tower_cost_for_slot(slot: String) -> int:
	return state._tower_cost_for_slot(slot)

func _tower_slot(cell: Vector2i) -> String:
	return state._tower_slot(cell)

func _tower_troop_type(cell: Vector2i) -> String:
	return state._tower_troop_type(cell)


func _tower_reinforcement_levels(cell: Vector2i, slot: String) -> Array:
	return reinf._tower_reinforcement_levels(cell, slot)


func _slot_formation_setback(slot: String) -> float:
	return reinf._slot_formation_setback(slot)


func _spawn_tower_reinforcements(only_cells: Array = [], cluster_at: Dictionary = {}, top_only: bool = false, call_options: Dictionary = {}) -> void:
	reinf._spawn_tower_reinforcements(only_cells, cluster_at, top_only, call_options)

## ver docs/notas/towers__tower_reinforcements.md#leva-no-mesmo-grid
func _reinforcement_landing_spots(cell: Vector2i) -> Array:
	return reinf._reinforcement_landing_spots(cell)

func _sync_tower_nodes() -> void:
	nodes._sync_tower_nodes()

func _purge_orphan_tower_nodes() -> void:
	nodes._purge_orphan_tower_nodes()

func _sync_tower_node(cell: Vector2i) -> void:
	nodes._sync_tower_node(cell)


func _is_tower_disabled(cell: Vector2i) -> bool:
	return state._is_tower_disabled(cell)


func _update_disabled_tower_fx() -> void:
	nodes._update_disabled_tower_fx()

func _blackout_dims(cell: Vector2i) -> bool:
	return nodes._blackout_dims(cell)

func _is_capturable_tower(cell: Vector2i, team: String) -> bool:
	return state._is_capturable_tower(cell, team)

func _is_profanable_tower(cell: Vector2i, team: String) -> bool:
	return state._is_profanable_tower(cell, team)

func _tower_archetype_stats(cell: Vector2i) -> Dictionary:
	return state._tower_archetype_stats(cell)

func _tower_stats(cell: Vector2i) -> Dictionary:
	return state._tower_stats(cell)

func _is_support_slot(cell: Vector2i) -> bool:
	return state._is_support_slot(cell)

func _update_tower_attacks(delta: float) -> void:
	combat._update_tower_attacks(delta)

func _vampire_grave_beat_fire() -> void:
	combat._vampire_grave_beat_fire()

func _update_vampire_cannons(delta: float) -> void:
	combat._update_vampire_cannons(delta)

func _update_forge_tower(delta: float) -> void:
	forge._update_forge_tower(delta)

func _forge_cooldown_for_level(level: int) -> float:
	return forge._forge_cooldown_for_level(level)

func _forge_smith(node: Node) -> AnimatedSprite2D:
	return forge._forge_smith(node)

func _forge_play(smith: AnimatedSprite2D, anim: StringName) -> void:
	forge._forge_play(smith, anim)

func _forge_range_grids() -> float:
	return forge._forge_range_grids()

func _forge_muzzle_position(node: Node2D) -> Vector2:
	return forge._forge_muzzle_position(node)

func _forge_grid_distance(troop: Dictionary) -> float:
	return forge._forge_grid_distance(troop)

func _forge_nearest_enemy_index(owner: String) -> int:
	return forge._forge_nearest_enemy_index(owner)

func _forge_nearest_enemy_grid_distance(owner: String) -> float:
	return forge._forge_nearest_enemy_grid_distance(owner)

func _forge_strike(owner: String, muzzle: Vector2) -> void:
	forge._forge_strike(owner, muzzle)

func _forge_on_hit(target: Dictionary, damage: int) -> void:
	forge._forge_on_hit(target, damage)

func _forge_launch_cinder(from_pos: Vector2, to_pos: Vector2, on_hit: Callable) -> void:
	forge._forge_launch_cinder(from_pos, to_pos, on_hit)

func _forge_reinforcement_bonus_team() -> String:
	return forge._forge_reinforcement_bonus_team()

func _queue_tower_volley(cell: Vector2i, stats: Dictionary) -> void:
	combat._queue_tower_volley(cell, stats)

func _threat_score(troop: Dictionary) -> float:
	return combat._threat_score(troop)

func _tower_fire_once(cell: Vector2i, damage: int) -> void:
	combat._tower_fire_once(cell, damage)

func _apply_tower_stagger(troop: Dictionary) -> void:
	dmg._apply_tower_stagger(troop)

func _tower_support_fire(cell: Vector2i, slot: String, owner: String) -> void:
	combat._tower_support_fire(cell, slot, owner)

func _fire_tower_projectile(cell: Vector2i, source_position: Vector2, target_position: Vector2, shot_index: int = 0, scene_override: PackedScene = null, on_hit: Callable = Callable(), target_troop: Dictionary = {}) -> Node2D:
	return flight._fire_tower_projectile(cell, source_position, target_position, shot_index, scene_override, on_hit, target_troop)


func _tower_level_node_at(tower_node: Node2D, level: int) -> Node2D:
	return nodes._tower_level_node_at(tower_node, level)

func _tower_level_node(cell: Vector2i) -> Node2D:
	return nodes._tower_level_node(cell)

func _vampire_marker_position(cell: Vector2i, node_name: String) -> Vector2:
	return nodes._vampire_marker_position(cell, node_name)

func _tower_root_marker_position(cell: Vector2i, node_name: String) -> Vector2:
	return nodes._tower_root_marker_position(cell, node_name)

func _tower_take_shooter(cell: Vector2i) -> Dictionary:
	return nodes._tower_take_shooter(cell)

func _tower_shooter_animation(sprite: AnimatedSprite2D, action: String, facing: String, level: int) -> String:
	return nodes._tower_shooter_animation(sprite, action, facing, level)

func _play_tower_shooter_attack(shooter: Dictionary, target_position: Vector2, level: int, cell: Vector2i = Vector2i(-1, -1)) -> void:
	nodes._play_tower_shooter_attack(shooter, target_position, level, cell)

func _record_tower_attack_animation(cell: Vector2i, sprite: AnimatedSprite2D, anim: String, idle_anim: String = "default", speed_scale: float = 1.0) -> void:
	nodes._record_tower_attack_animation(cell, sprite, anim, idle_anim, speed_scale)

func _on_tower_shooter_animation_finished(sprite: AnimatedSprite2D) -> void:
	nodes._on_tower_shooter_animation_finished(sprite)

func _reset_tower_shooter_idle(level_node: Node2D, level: int) -> void:
	nodes._reset_tower_shooter_idle(level_node, level)

func _sprite_frame_start_time(frames: SpriteFrames, animation: StringName, frame_index: int) -> float:
	return nodes._sprite_frame_start_time(frames, animation, frame_index)

func _enemy_indices_in_tower_range(cell: Vector2i, owner: String) -> Array[int]:
	return dmg._enemy_indices_in_tower_range(cell, owner)


func _tower_marker_node(cell: Vector2i, node_name: String) -> Node2D:
	return nodes._tower_marker_node(cell, node_name)


func _resolve_projectile_hit(on_hit: Callable) -> void:
	dmg._resolve_projectile_hit(on_hit)


func _tower_damage(damage: float, cell: Vector2i = Vector2i(-1, -1), share: float = 1.0) -> float:
	return dmg._tower_damage(damage, cell, share)


func _damage_hero_of(cell: Vector2i) -> String:
	return dmg._damage_hero_of(cell)


## Quem a ELITE acerta — ver TowerDamage._elite_targets.
func _elite_targets(cell: Vector2i, owner: String) -> Array[Dictionary]:
	return dmg._elite_targets(cell, owner)


func _apply_tower_hit(troop: Dictionary, damage: int, cell: Vector2i = Vector2i(-1, -1), share: float = 1.0) -> void:
	dmg._apply_tower_hit(troop, damage, cell, share)


## O hit stop do arquétipo — ver TowerDamage._apply_hit_stop. Repassado porque
## as torres que batem por fora de _apply_tower_hit (sopro do Diabrete, caixão
## do vampiro, catapulta do slime) precisam pedir o congelamento na mão.
func _apply_hit_stop(troop: Dictionary, cell: Vector2i) -> void:
	dmg._apply_hit_stop(troop, cell)


func _apply_tower_hit_stagger(troop: Dictionary, damage: int, cell: Vector2i = Vector2i(-1, -1)) -> void:
	dmg._apply_tower_hit_stagger(troop, damage, cell)


func _purge_dead_troops() -> void:
	dmg._purge_dead_troops()



## --- repasses pra tower_geometry.gd (footprint / âncora / alcance) --------
func _vampire_cannon_scan_row(anchor: Vector2i) -> int:
	return geometry._vampire_cannon_scan_row(anchor)

func _tower_range_rect(anchor: Vector2i, slot: String, level: int = 1) -> Rect2:
	return geometry._tower_range_rect(anchor, slot, level)

func _tower_reaches(cell: Vector2i, point: Vector2) -> bool:
	return geometry._tower_reaches(cell, point)

func _tower_origin(cell: Vector2i) -> Vector2:
	return geometry._tower_origin(cell)

func _tower_range_cells(anchor: Vector2i, slot: String, _hero: String, level: int) -> Array[Vector2i]:
	return geometry._tower_range_cells(anchor, slot, _hero, level)

func _built_tower_range_cells(cell: Vector2i) -> Array[Vector2i]:
	return geometry._built_tower_range_cells(cell)

func _tower_reinforcement_lane_pool(feeder_row: int) -> Array[int]:
	return geometry._tower_reinforcement_lane_pool(feeder_row)

func _tower_comeback_echo_lane(feeder_row: int) -> int:
	return geometry._tower_comeback_echo_lane(feeder_row)

func _is_tower_cell(cell: Vector2i) -> bool:
	return geometry._is_tower_cell(cell)

func _tower_footprint_size(slot: String) -> Vector2i:
	return geometry._tower_footprint_size(slot)

func _tower_zone_base_row(y: int) -> int:
	return geometry._tower_zone_base_row(y)

func _resolve_tower_anchor(slot: String, cell: Vector2i, team := "blue") -> Vector2i:
	return geometry._resolve_tower_anchor(slot, cell, team)

func _tower_anchor_x_shift(slot: String) -> int:
	return geometry._tower_anchor_x_shift(slot)

func _tower_anchor_row(_slot: String, y: int) -> int:
	return geometry._tower_anchor_row(_slot, y)

func _tower_visual_height(slot: String, level: int) -> int:
	return geometry._tower_visual_height(slot, level)

func _tower_foot_cell(anchor: Vector2i, slot: String, level: int) -> Vector2i:
	return geometry._tower_foot_cell(anchor, slot, level)

func _tower_visual_position(anchor: Vector2i, slot: String, level: int, hero_id: String = "") -> Vector2:
	return geometry._tower_visual_position(anchor, slot, level, hero_id)

func _tower_footprint_cells(anchor: Vector2i, slot: String) -> Array[Vector2i]:
	return geometry._tower_footprint_cells(anchor, slot)

func _is_tower_footprint_free(anchor: Vector2i, slot: String) -> bool:
	return geometry._is_tower_footprint_free(anchor, slot)

func _has_free_tower_footprint(slot: String, team: String) -> bool:
	return geometry._has_free_tower_footprint(slot, team)

func _register_tower_footprint(anchor: Vector2i, slot: String) -> void:
	geometry._register_tower_footprint(anchor, slot)

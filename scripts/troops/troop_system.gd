extends RefCounted
class_name TroopSystem

## troop_system.gd — FACHADA da lógica de tropas/combate (2026-08-22: o
## arquivo original tinha passado de 1900 linhas, principalmente por causa
## das 3 skills do Lich e das unidades especiais consumindo cada vez mais
## texto — pedido do usuário pra dividir por responsabilidade, não por
## unidade). O bloco inteiro veio originalmente de arcane_feint_match.gd
## ver docs/notas/troops__troop_system.md#cabecalho
const TroopPairing = preload("res://scripts/troops/troop_pairing.gd")
var game: Node2D
## PAREAMENTO: quem briga com quem, decidido a ~3 células (ver troop_pairing.gd).
var pairing: TroopPairing
var movement: TroopMovement
var combat: TroopCombat
var abilities: TroopAbilities
var visuals: TroopVisuals

func _init(match_node: Node2D) -> void:
	game = match_node
	pairing = TroopPairing.new(match_node, self)
	movement = TroopMovement.new(match_node, self)
	combat = TroopCombat.new(match_node, self)
	abilities = TroopAbilities.new(match_node, self)
	visuals = TroopVisuals.new(match_node, self)


# ---- troop_movement.gd ----

func _move_troops(delta: float) -> void:
	movement._move_troops(delta)

func _instantiate_troop_body(troop_type: String) -> Node2D:
	return movement._instantiate_troop_body(troop_type)

func _make_troop(team: String, lane: int, spawn_x: float, troop_type: String = "skeleton", visual_level: int = 1) -> Dictionary:
	return movement._make_troop(team, lane, spawn_x, troop_type, visual_level)

func _spawn_wave(team: String, lane: int, troop_type: String = "skeleton", delay: float = 0.0, visual_level: int = 1, band: float = -1.0) -> void:
	movement._spawn_wave(team, lane, troop_type, delay, visual_level, band)

func _queue_troop_spawn(team: String, lane: int, spawn_x: float, troop_type: String = "skeleton", visual_level: int = 1, delay: float = 0.0, wide_offset_hint: float = -1.0, forge_troop: bool = false, variant_mods: Dictionary = {}, source_tower: Variant = null) -> void:
	movement._queue_troop_spawn(team, lane, spawn_x, troop_type, visual_level, delay, wide_offset_hint, forge_troop, variant_mods, source_tower)

func _lane_has_living_troop_type(team: String, troop_type: String, lane: int) -> bool:
	return movement._lane_has_living_troop_type(team, troop_type, lane)

func _process_troop_spawn_queue(delta: float) -> void:
	movement._process_troop_spawn_queue(delta)

func _prune_invalid_pending_spawns() -> void:
	movement.spawn._prune_invalid_pending_spawns()


func _has_pending_end_of_turn_effects() -> bool:
	return abilities.has_pending_end_of_turn_effects()


func _resolve_pending_end_of_turn_effects() -> void:
	abilities.resolve_pending_end_of_turn_effects()


func _discard_pending_end_of_turn_effects() -> void:
	abilities.discard_pending_end_of_turn_effects()

func _spawn_reviving_troop(owner: String, spawn_pos: Vector2, target_lane: int, troop_type: String, walk_in_duration: float = 0.0, visual_level: int = 1, target_wide_offset: float = -1.0) -> void:
	movement._spawn_reviving_troop(owner, spawn_pos, target_lane, troop_type, walk_in_duration, visual_level, target_wide_offset)

func _spawn_charging_troop(owner: String, spawn_pos: Vector2, target: Dictionary, troop_type: String, damage: int, speed: float, visual_level: int = 1) -> void:
	movement._spawn_charging_troop(owner, spawn_pos, target, troop_type, damage, speed, visual_level)

func _queue_troop_death(troop: Dictionary) -> void:
	movement._queue_troop_death(troop)

func _free_troop_visual(troop: Dictionary) -> void:
	movement._free_troop_visual(troop)

func _set_troops(new_troops: Array[Dictionary]) -> void:
	movement._set_troops(new_troops)


# ---- troop_combat.gd ----

func _troops_fight(delta: float) -> void:
	combat._troops_fight(delta)

func _grant_level_beat_shields() -> void:
	combat._grant_level_beat_shields()

func _troop_slot_of_type(troop_type: String) -> String:
	return combat._troop_slot_of_type(troop_type)

func _troop_attack_recovery(troop: Dictionary) -> float:
	return combat._troop_attack_recovery(troop)

func _troop_attack_cycle(troop: Dictionary) -> float:
	return combat._troop_attack_cycle(troop)

func _troop_animation_speed(troop: Dictionary) -> float:
	return float(troop.get("variant_animation_speed", 1.0))

func _arm_attack_clock(troop: Dictionary) -> void:
	combat._arm_attack_clock(troop)

func _nearest_enemy_in_attack_range(index: int) -> int:
	return combat._nearest_enemy_in_attack_range(index)

func _troop_is_blocked(troop: Dictionary) -> bool:
	return combat._troop_is_blocked(troop)

func _blocking_enemy(troop: Dictionary) -> Dictionary:
	return combat._blocking_enemy(troop)

func _formation_is_broken(troop: Dictionary) -> bool:
	return combat._formation_is_broken(troop)

func _nearest_enemy_within(troop: Dictionary, max_distance: float) -> Dictionary:
	return combat._nearest_enemy_within(troop, max_distance)

func _enemy_ranged_troop_exists(troop: Dictionary) -> bool:
	return combat._enemy_ranged_troop_exists(troop)

func _is_blocked_by_ranged_enemy(troop: Dictionary) -> bool:
	return combat._is_blocked_by_ranged_enemy(troop)

func _shares_combat_band(first: Dictionary, second: Dictionary) -> bool:
	return combat._shares_combat_band(first, second)

func _combat_distance(first: Dictionary, second: Dictionary) -> float:
	return combat._combat_distance(first, second)

func _is_in_combat_zone(troop: Dictionary) -> bool:
	return combat._is_in_combat_zone(troop)

func _resolve_pending_melee_impacts() -> void:
	combat._resolve_pending_melee_impacts()

func _troop_attack_impact_delay(troop: Dictionary) -> float:
	return combat._troop_attack_impact_delay(troop)

func _troop_attack_facing(attacker: Dictionary, target: Dictionary) -> String:
	return combat._troop_attack_facing(attacker, target)

func _group_count(troop: Dictionary) -> int:
	return combat._group_count(troop)

func _group_total_hp(troop: Dictionary) -> int:
	return combat._group_total_hp(troop)

func _group_max_hp(troop: Dictionary) -> int:
	return combat._group_max_hp(troop)

func _troop_max_hp(troop: Dictionary) -> int:
	return combat._troop_max_hp(troop)

func _troop_stats(troop: Dictionary) -> Dictionary:
	return combat._troop_stats(troop)

func _troop_attack(troop: Dictionary) -> int:
	return combat._troop_attack(troop)

func _troop_damage_roll(troop: Dictionary, enemy: Dictionary) -> float:
	return combat._troop_damage_roll(troop, enemy)

func _troop_range(troop: Dictionary) -> float:
	return combat._troop_range(troop)

func _is_engaged(troop: Dictionary) -> bool:
	return combat._is_engaged(troop)

func _same_lane(first: Dictionary, second: Dictionary) -> bool:
	return combat._same_lane(first, second)

func _troop_attack_reach(troop: Dictionary) -> float:
	return combat._troop_attack_reach(troop)

func _troop_row(troop: Dictionary) -> float:
	return combat._troop_row(troop)

func _is_ranged_troop(troop: Dictionary) -> bool:
	return combat._is_ranged_troop(troop)

func _is_frontline_troop(troop: Dictionary) -> bool:
	return combat._is_frontline_troop(troop)

func _apply_armor_defense(troop: Dictionary, damage: float) -> float:
	return combat._apply_armor_defense(troop, damage)

func _damage_group(troop: Dictionary, damage: float, allow_share: bool = true, kind: String = DamageNumbers.KIND_HIT, attacker: Dictionary = {}) -> void:
	combat._damage_group(troop, damage, allow_share, kind, attacker)

func _apply_lifesteal(attacker: Dictionary, damage_dealt: float) -> void:
	combat._apply_lifesteal(attacker, damage_dealt)

func _ally_ahead(troop: Dictionary) -> Dictionary:
	return combat._ally_ahead(troop)

func _allies_ahead(troop: Dictionary, limit: int = 3) -> Array:
	return combat._allies_ahead(troop, limit)

func _most_wounded(groups: Array) -> Dictionary:
	return combat._most_wounded(groups)

func _lifesteal_heal_amount(attacker: Dictionary, damage_dealt: float) -> int:
	return combat._lifesteal_heal_amount(attacker, damage_dealt)

func _heal_group(group: Dictionary, amount: int) -> bool:
	return combat._heal_group(group, amount)

func _apply_burn(troop: Dictionary, duration: float, damage_per_tick: int, is_infernal: bool = false) -> void:
	combat._apply_burn(troop, duration, damage_per_tick, is_infernal)

## --- Slime (2026-08-26): ácido e gosma, ver TroopCombat.ACID_STATUS/
## GOO_STATUS. Repassados aqui porque as torres do Slime (slime_tower.gd)
## chamam pelo caminho de sempre, game.troop_system.<nome>().
func _apply_acid(troop: Dictionary) -> void:
	combat._apply_acid(troop)

func _apply_goo(troop: Dictionary, duration: float) -> void:
	combat._apply_goo(troop, duration)

func _apply_status(troop: Dictionary, icon: String, duration: float) -> void:
	combat._apply_status(troop, icon, duration)

func _has_status(troop: Dictionary, icon: String) -> bool:
	return combat._has_status(troop, icon)

func _prune_expired_status(troop: Dictionary) -> void:
	combat._prune_expired_status(troop)

func _troop_buff_entry(troop: Dictionary, icon: String) -> Dictionary:
	return combat._troop_buff_entry(troop, icon)

## Igual a _troop_buff_entry, mas só LÊ (não cria a entrada se não existir)
## — pra quem só quer CONSULTAR um status (ex.: troop_visuals lendo o
## "stacks" da queimadura pra escolher o visual, ver _sync_burn_stack).
func _find_status_entry(troop: Dictionary, icon: String) -> Dictionary:
	return combat._find_status_entry(troop, icon)

func _troop_buff_field(troop: Dictionary, icon: String, field: String, default: Variant) -> Variant:
	return combat._troop_buff_field(troop, icon, field, default)

## Célula de atributo carregada pelo herói (ver combat._hero_buff_value…
## ver docs/notas/troops__troop_system.md#hero-buff-value
func _hero_buff_value(team: String, attr: String) -> int:
	return combat._hero_buff_value(team, attr)

func _hero_velocity_scale(team: String) -> float:
	return combat._hero_velocity_scale(team)

func _nearest_enemy_indices_in_range(troop: Dictionary, max_count: int) -> Array[int]:
	return combat._nearest_enemy_indices_in_range(troop, max_count)

func _nearest_enemy_index_at(source: Dictionary, atk_range: float) -> int:
	return combat._nearest_enemy_index_at(source, atk_range)

## Único ponto chamado de FORA de troops/ (tower_system.gd, ver _tower_support_fire)…
## ver docs/notas/troops__troop_system.md#fury-stacks
func _fury_stacks(troop: Dictionary) -> int:
	return combat._fury_stacks(troop)


## Quantas vezes mais rápido o sprite deste grupo anda (fúria do Orc, ver
## TroopCombat._troop_attack_anim_speed). 1.0 pra todo mundo que não está
## furioso.
func _troop_attack_anim_speed(troop: Dictionary) -> float:
	return combat._troop_attack_anim_speed(troop)


func _troop_has_weapon_effect(troop: Dictionary) -> bool:
	return combat._troop_has_weapon_effect(troop)


## Compatibilidade: indica se a espada única do Orc já está equipada.
func _troop_weapon_rack_is_full(troop: Dictionary) -> bool:
	return combat._troop_weapon_rack_is_full(troop)


# ---- troop_abilities.gd ----

func _resolve_pending_casts() -> void:
	abilities._resolve_pending_casts()

func _spawn_lich_missile_ring(troop: Dictionary) -> void:
	abilities._spawn_lich_missile_ring(troop)

func _resolve_pending_lich_fires() -> void:
	abilities._resolve_pending_lich_fires()

func _fire_lich_missile(troop: Dictionary, target: Dictionary, target_index: int) -> void:
	abilities._fire_lich_missile(troop, target, target_index)

func _fire_lich_missile_shot(troop: Dictionary, projectile_scene: PackedScene, source_position: Vector2) -> void:
	abilities._fire_lich_missile_shot(troop, projectile_scene, source_position)

# _lich_missile_target_index/_fire_lich_missile_hit/_apply_lich_knockback/…
# ver docs/notas/troops__troop_system.md#fire-lich-book-spell

func _fire_lich_book_spell(troop: Dictionary, target: Dictionary, target_index: int) -> void:
	abilities._fire_lich_book_spell(troop, target, target_index)

func _fire_lich_book_hit(troop: Dictionary, hit_troop: Dictionary, source_position: Vector2) -> void:
	abilities._fire_lich_book_hit(troop, hit_troop, source_position)

func _fire_lich_fire_pillar(troop: Dictionary, target: Dictionary, target_index: int) -> void:
	abilities._fire_lich_fire_pillar(troop, target, target_index)

func _troop_marker_position(troop: Dictionary, node_name: String) -> Vector2:
	return abilities._troop_marker_position(troop, node_name)

func _resolve_splash_impact(index: int, troop: Dictionary) -> void:
	abilities._resolve_splash_impact(index, troop)

func _resolve_boulder_throw_impact(index: int, troop: Dictionary) -> void:
	abilities._resolve_boulder_throw_impact(index, troop)

func _wave_hop_delay(gnoll_pos: Vector2, target_pos: Vector2) -> float:
	return abilities._wave_hop_delay(gnoll_pos, target_pos)

func _troop_behavior(troop_type: String) -> TroopBehavior:
	return abilities._troop_behavior(troop_type)

func _troop_projectile_scene(troop_type: String) -> PackedScene:
	return abilities._troop_projectile_scene(troop_type)

func _fire_beholder_projectiles(source: Dictionary, target: Dictionary, scene_override: PackedScene = null, on_hit: Callable = Callable()) -> void:
	abilities._fire_beholder_projectiles(source, target, scene_override, on_hit)

func _queue_beholder_shot(projectile_scene: PackedScene, source_position: Vector2, target_position: Vector2, launch_delay: float, level: int = 1) -> void:
	abilities._queue_beholder_shot(projectile_scene, source_position, target_position, launch_delay, level)

func _launch_beholder_projectile(projectile_scene: PackedScene, source_position: Vector2, target_position: Vector2, level: int = 1) -> void:
	abilities._launch_beholder_projectile(projectile_scene, source_position, target_position, level)

func _explode_dying_troop(troop: Dictionary) -> void:
	abilities._explode_dying_troop(troop)

func _split_dying_troop(troop: Dictionary) -> void:
	abilities._split_dying_troop(troop)

func _reanimate_dying_troop(troop: Dictionary) -> void:
	abilities._reanimate_dying_troop(troop)

func _splash_goo_at_target(troop: Dictionary, target_index: int) -> void:
	abilities._splash_goo_at_target(troop, target_index)



func _resolve_decapitations() -> void:
	abilities._resolve_decapitations()

func _fire_beholder_kamehameha(source: Dictionary, target: Dictionary, on_hit: Callable = Callable()) -> void:
	abilities._fire_beholder_kamehameha(source, target, on_hit)

func _fire_beholder_eye_burst(source: Dictionary, target_index: int) -> void:
	abilities._fire_beholder_eye_burst(source, target_index)

func _fire_boomerang_attack(troop: Dictionary, target: Dictionary, target_index: int) -> void:
	abilities._fire_boomerang_attack(troop, target, target_index)

func _launch_boomerang_projectile(projectile_scene: PackedScene, source_position: Vector2, target_position: Vector2, on_hit: Callable = Callable(), resolve_return: Callable = Callable()) -> void:
	abilities._launch_boomerang_projectile(projectile_scene, source_position, target_position, on_hit, resolve_return)


# ---- troop_visuals.gd ----

func _troop_world_position(troop: Dictionary) -> Vector2:
	return visuals._troop_world_position(troop)

func _sync_troop_visuals() -> void:
	visuals._sync_troop_visuals()

func _hit_hop_offset(troop: Dictionary) -> Vector2:
	return visuals._hit_hop_offset(troop)

func _update_troop_visual_node(node: Node2D, troop: Dictionary, bob_offset: Vector2 = Vector2.ZERO, visual_state: Variant = null) -> void:
	visuals._update_troop_visual_node(node, troop, bob_offset, visual_state)

func _troop_frame(troop: Dictionary, animation: String) -> int:
	return visuals._troop_frame(troop, animation)

func _troop_is_attacking(troop: Dictionary) -> bool:
	return visuals._troop_is_attacking(troop)

## Caçador Orc voltando da investida pro lugar de origem (ver…
## ver docs/notas/troops__troop_system.md#hunter-is-recovering
func _hunter_is_recovering(troop: Dictionary) -> bool:
	return visuals._hunter_is_recovering(troop)

func _troop_is_hurt(troop: Dictionary) -> bool:
	return visuals._troop_is_hurt(troop)

func _should_flip_side_sprite(character_type: String, team: String) -> bool:
	return visuals._should_flip_side_sprite(character_type, team)

func _animation_frame_count(raw_character_type: String, animation: String) -> int:
	return visuals._animation_frame_count(raw_character_type, animation)

func _animation_duration(character_type: String, animation: String) -> float:
	return visuals._animation_duration(character_type, animation)

func _group_formation_offset(troop: Dictionary) -> Vector2:
	return visuals._group_formation_offset(troop)

func _troop_render_alias(character_type: String) -> String:
	return visuals._troop_render_alias(character_type)

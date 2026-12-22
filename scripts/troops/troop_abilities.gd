extends RefCounted
class_name TroopAbilities

## troop_abilities.gd — bloco de HABILIDADES ESPECIAIS tirado de
## troop_system.gd no split de 2026-08-22 (o arquivo tinha passado de 1900
## linhas, e as unidades especiais — Lich com 3 skills, Cobra do Vampiro,
## splash do Gnoll de Pedra — já respondiam por boa parte do texto). Aqui
## mora todo ataque que NÃO é o golpe/tiro genérico de troop_combat.gd: cast
## ver docs/notas/troops__troop_abilities.md#cabecalho
const GammaWaveEffect := preload("res://scenes/Projectiles/gamma_wave_effect.gd")
## Pedregulho arremessado pelo Gnoll de Pedra (ver "boulder_throw" em…
## ver docs/notas/troops__troop_abilities.md#stone-gnoll-boulder-scene
const STONE_GNOLL_BOULDER_SCENE := preload("res://scenes/Projectiles/Projectile_Pedregulho.tscn")
## Tempo de voo do pedregulho (mais lento que RANGED_PROJECTILE_TRAVEL_TIME — ver…
## ver docs/notas/troops__troop_abilities.md#stone-gnoll-boulder-travel-time
const STONE_GNOLL_BOULDER_TRAVEL_TIME := 0.7
const STONE_GNOLL_BOULDER_ARC_HEIGHT := 46.0
## Ataque em área do Gnoll de Pedra (Onda Gama e pedregulho): o alvo central — o…
## ver docs/notas/troops__troop_abilities.md#splash-falloff
const SPLASH_FALLOFF := 0.5
## Nerf 2026-08-31 (pedido do usuário: nível 3 "engolindo o exército" — a Onda Dupla…
## ver docs/notas/troops__troop_abilities.md#double-wave-splash-falloff
const DOUBLE_WAVE_SPLASH_FALLOFF := 0.3
## Nerf 2026-08-31 (pedido do usuário: "o pedregulho do nível 3 tá foríssimo, desce…
## ver docs/notas/troops__troop_abilities.md#boulder-level3-damage-mult
const BOULDER_LEVEL3_DAMAGE_MULT := 2.0 / 3.0

var game: Node2D
var ts: TroopSystem

## Reanimação dos Ossos Amaldiçoados (melee_base do Infernal) — módulo próprio,
## ver skeleton_reanimate.gd. Chamado de TroopCombatDamage._damage_group via
## ts._reanimate_dying_troop, no mesmo ponto de _split_dying_troop.
var reanimate: SkeletonReanimate
## MÁRTIR do Vossan (skill, 2026-09-30): a ungida levanta uma vez. ver martyr_rise.gd
const MartyrRise = preload("res://scripts/troops/martyr_rise.gd")
var martyr

## Quique do Slime à Distância e Ninhada do Slime Chefe (2026-09-05, faxina de…
## ver docs/notas/troops__troop_abilities.md#ricochet
var ricochet: SlimeRicochet
var boss_spit: SlimeBossSpit
var suction: SlimeBossSuction
var religious_leader: ReligiousLeader
var lich: TroopLich
var beholder: TroopBeholder
var boulder: TroopBoulder
var death_fx: TroopDeathEffects
var support_skills: TroopSupportSkills
var projectiles: TroopProjectileHits

## Script comum aos projéteis de TROPA do Slime (Alcance/Chefe, ver…
## ver docs/notas/troops__troop_abilities.md#slime-projectile-script
const SLIME_PROJECTILE_SCRIPT := preload("res://scenes/Projectiles/projectile_slime.gd")

## Lanças cravadas em campo agora (ver ProjectileSpear.embed_in_target/ play_impact e…
## ver docs/notas/troops__troop_abilities.md#target-spears
var _target_spears: Array = []

## Quantas lanças cravadas ao MESMO TEMPO um único alvo aguenta antes de a
## mais antiga ser retirada (ver retire_now() em projectile_spear.gd).
const MAX_SPEARS_PER_TARGET := 1

func _init(match_node: Node2D, troop_system: TroopSystem) -> void:
	game = match_node
	ts = troop_system
	reanimate = SkeletonReanimate.new(match_node, troop_system)
	martyr = MartyrRise.new(match_node, troop_system)
	ricochet = SlimeRicochet.new(match_node, troop_system)
	boss_spit = SlimeBossSpit.new(match_node, troop_system)
	suction = SlimeBossSuction.new(match_node, troop_system)
	religious_leader = ReligiousLeader.new(match_node, troop_system)
	lich = TroopLich.new(match_node, troop_system, self)
	beholder = TroopBeholder.new(match_node, troop_system, self)
	boulder = TroopBoulder.new(match_node, troop_system, self)
	death_fx = TroopDeathEffects.new(match_node, troop_system, self)
	support_skills = TroopSupportSkills.new(match_node, troop_system, self)
	projectiles = TroopProjectileHits.new(match_node, troop_system, self)


func _reanimate_dying_troop(troop: Dictionary) -> void:
	death_fx._reanimate_dying_troop(troop)


## Fecha o "casting" do Lich (ver "cast_duration" em troop_registry.gd) — quem chegou…
## ver docs/notas/troops__troop_abilities.md#resolve-pending-casts
func _resolve_pending_casts() -> void:
	for index in game.troops.size():
		var troop: Dictionary = game.troops[index]
		if not bool(troop.get("casting", false)):
			continue
		if game.animation_clock < float(troop.get("casting_until", 0.0)):
			continue
		troop["casting"] = false
		var skill := str(troop.get("lich_pending_skill", "missile"))
		troop.attack_started = game.animation_clock
		troop["lich_fire_at"] = game.animation_clock + ts._troop_attack_impact_delay(troop)
		troop["lich_fire_skill"] = skill
		game.troops[index] = troop
		if skill == "missile":
			var ring_delay: float = float(maxi(lich.LICH_MISSILE_RING_FRAME - 1, 0)) / game.SPRITE_FPS
			var ring_tween := game.create_tween()
			ring_tween.tween_interval(ring_delay)
			ring_tween.tween_callback(lich._spawn_lich_missile_ring.bind(troop))


func has_pending_end_of_turn_effects() -> bool:
	return religious_leader.has_pending() or death_fx.has_pending_end_of_turn_effects() or reanimate.has_pending_end_of_turn_effects() or martyr.has_pending()


func resolve_pending_end_of_turn_effects() -> void:
	# Dano em cadeia pode enfileirar uma nova divisão/explosão durante a
	# drenagem; cada módulo faz sua própria passagem até ficar estável.
	death_fx.resolve_pending_end_of_turn_effects()
	reanimate.resolve_pending_end_of_turn_effects()
	martyr.resolve_pending()


func discard_pending_end_of_turn_effects() -> void:
	religious_leader.discard()
	death_fx.discard_pending_end_of_turn_effects()
	reanimate.discard_pending_end_of_turn_effects()
	martyr.discard()

func _spawn_lich_missile_ring(troop: Dictionary) -> void:
	lich._spawn_lich_missile_ring(troop)


func _resolve_pending_lich_fires() -> void:
	lich._resolve_pending_lich_fires()


func _fire_lich_missile(troop: Dictionary, _target: Dictionary, _target_index: int) -> void:
	lich._fire_lich_missile(troop, _target, _target_index)


func _fire_lich_missile_shot(troop: Dictionary, projectile_scene: PackedScene, source_position: Vector2) -> void:
	lich._fire_lich_missile_shot(troop, projectile_scene, source_position)


func _nearest_enemy_index_at_position(troop: Dictionary, position: Vector2, radius: float = 20.0) -> int:
	return projectiles._nearest_enemy_index_at_position(troop, position, radius)


func _apply_lich_missile_hit(troop: Dictionary, hit_troop: Dictionary, hit_position: Vector2) -> void:
	lich._apply_lich_missile_hit(troop, hit_troop, hit_position)


func _fire_lich_book_spell(troop: Dictionary, target: Dictionary, target_index: int) -> void:
	lich._fire_lich_book_spell(troop, target, target_index)


func _fire_lich_book_hit(troop: Dictionary, hit_troop: Dictionary, source_position: Vector2) -> void:
	lich._fire_lich_book_hit(troop, hit_troop, source_position)


func _apply_book_hit(troop: Dictionary, hit_troop: Dictionary, damage: int) -> void:
	lich._apply_book_hit(troop, hit_troop, damage)


func _fire_lich_fire_pillar(troop: Dictionary, _target: Dictionary, _target_index: int) -> void:
	lich._fire_lich_fire_pillar(troop, _target, _target_index)


func _apply_lich_fire_beam_hit(troop: Dictionary, hit_troop: Dictionary, hit_position: Vector2) -> void:
	lich._apply_lich_fire_beam_hit(troop, hit_troop, hit_position)


func _troop_marker_position(troop: Dictionary, node_name: String) -> Vector2:
	return projectiles._troop_marker_position(troop, node_name)


func _flip_aware_marker_position(troop: Dictionary, node_name: String) -> Vector2:
	return projectiles._flip_aware_marker_position(troop, node_name)


func _claim_spear_slot(target: Dictionary, spear: Node2D) -> void:
	beholder._claim_spear_slot(target, spear)


func _beholder_shot_origin(source: Dictionary) -> Vector2:
	return beholder._beholder_shot_origin(source)


func _resolve_splash_impact(index: int, troop: Dictionary) -> void:
	projectiles._resolve_splash_impact(index, troop)


func _wave_hop_delay(gnoll_pos: Vector2, target_pos: Vector2) -> float:
	return projectiles._wave_hop_delay(gnoll_pos, target_pos)


func _central_splash_victim(index: int, troop: Dictionary, reach: float) -> int:
	return projectiles._central_splash_victim(index, troop, reach)


func _resolve_boulder_throw_impact(index: int, troop: Dictionary) -> void:
	boulder._resolve_boulder_throw_impact(index, troop)


func _boulder_throw_range(troop: Dictionary) -> float:
	return boulder._boulder_throw_range(troop)


func _farthest_enemy_in_range(index: int, troop: Dictionary) -> int:
	return boulder._farthest_enemy_in_range(index, troop)


func _step_boulder_arc(t: float, projectile: Node2D, source_position: Vector2, target_position: Vector2) -> void:
	boulder._step_boulder_arc(t, projectile, source_position, target_position)


func _land_boulder_throw(index: int, projectile: Node2D, landing_position: Vector2) -> void:
	boulder._land_boulder_throw(index, projectile, landing_position)


func _apply_boulder_splash_damage(index: int) -> void:
	boulder._apply_boulder_splash_damage(index)


func _beholder_kamehameha_origin(source: Dictionary) -> Vector2:
	return beholder._beholder_kamehameha_origin(source)


func _fire_beholder_kamehameha(source: Dictionary, target: Dictionary, on_hit: Callable = Callable()) -> void:
	beholder._fire_beholder_kamehameha(source, target, on_hit)


func _fire_beholder_eye_burst(source: Dictionary, target_index: int) -> void:
	beholder._fire_beholder_eye_burst(source, target_index)

func _blink_beholder_eye(shot: Node2D, source: Dictionary) -> void:
	beholder._blink_beholder_eye(shot, source)


## Instância do script de comportamento desta tropa (ver…
## ver docs/notas/troops__troop_abilities.md#troop-behavior

func _troop_behavior(troop_type: String) -> TroopBehavior:
	if game.troop_behavior_instances.has(troop_type):
		return game.troop_behavior_instances[troop_type]
	var behavior_script: GDScript = game.TroopBehaviors.TROOP_BEHAVIORS.get(troop_type)
	var behavior: TroopBehavior = behavior_script.new() if behavior_script != null else null
	game.troop_behavior_instances[troop_type] = behavior
	return behavior

func _troop_projectile_scene(troop_type: String) -> PackedScene:
	return beholder._troop_projectile_scene(troop_type)


func _fire_beholder_projectiles(source: Dictionary, target: Dictionary, scene_override: PackedScene = null, on_hit: Callable = Callable()) -> void:
	beholder._fire_beholder_projectiles(source, target, scene_override, on_hit)


func _queue_beholder_shot(projectile_scene: PackedScene, source_position: Vector2, target_position: Vector2, launch_delay: float, level: int = 1, target_troop: Dictionary = {}, on_hit: Callable = Callable(), shooter_team: String = "neutral") -> void:
	beholder._queue_beholder_shot(projectile_scene, source_position, target_position, launch_delay, level, target_troop, on_hit, shooter_team)


func _launch_beholder_projectile(projectile_scene: PackedScene, source_position: Vector2, target_position: Vector2, level: int = 1, target_troop: Dictionary = {}, on_hit: Callable = Callable(), shooter_team: String = "neutral", travel_time: float = -1.0) -> void:
	beholder._launch_beholder_projectile(projectile_scene, source_position, target_position, level, target_troop, on_hit, shooter_team, travel_time)


func _retire_projectile(projectile: Node2D) -> void:
	projectiles._retire_projectile(projectile)


func _move_projectile_lively(t: float, projectile: Node2D, from_position: Vector2, to_position: Vector2, arc_height: float, wobble_amplitude: float, wobble_cycles: float) -> void:
	projectiles._move_projectile_lively(t, projectile, from_position, to_position, arc_height, wobble_amplitude, wobble_cycles)


func _on_imp_arc_landed(projectile: Node2D) -> void:
	projectiles._on_imp_arc_landed(projectile)


func _explode_dying_troop(troop: Dictionary) -> void:
	death_fx._explode_dying_troop(troop)


func _resolve_death_blast(phantom: Dictionary, world_position: Vector2, radius: float, damage: int, burn_duration: float, polvora: bool = false) -> void:
	death_fx._resolve_death_blast(phantom, world_position, radius, damage, burn_duration, polvora)


func _spawn_imp_death_blast(world_position: Vector2) -> void:
	death_fx._spawn_imp_death_blast(world_position)

func _spawn_polvora_burst(world_position: Vector2) -> void:
	death_fx._spawn_polvora_burst(world_position)


func _fire_boomerang_attack(troop: Dictionary, target: Dictionary, target_index: int) -> void:
	support_skills._fire_boomerang_attack(troop, target, target_index)


func _resolve_boomerang_heal(troop: Dictionary, outbound_damage: int, connected: bool, fallback_position: Vector2) -> Array[Dictionary]:
	return support_skills._resolve_boomerang_heal(troop, outbound_damage, connected, fallback_position)


func _launch_boomerang_projectile(projectile_scene: PackedScene, source_position: Vector2, target_position: Vector2, on_hit: Callable = Callable(), resolve_return: Callable = Callable(), shooter_team: String = "red") -> void:
	support_skills._launch_boomerang_projectile(projectile_scene, source_position, target_position, on_hit, resolve_return, shooter_team)


func _begin_boomerang_return(projectile: Node2D, projectile_scene: PackedScene, fallback_position: Vector2, resolve_return: Callable, shooter_team: String = "red") -> void:
	support_skills._begin_boomerang_return(projectile, projectile_scene, fallback_position, resolve_return, shooter_team)


func _send_heal_snake(projectile: Node2D, destination: Vector2, shooter_team: String = "red", target_troop: Dictionary = {}) -> void:
	support_skills._send_heal_snake(projectile, destination, shooter_team, target_troop)


func _spawn_lich_cast_ring(world_position: Vector2) -> void:
	lich._spawn_lich_cast_ring(world_position)

func _fade_out_lich_altar_piece(troop: Dictionary, node_name: String, fade_duration: float) -> void:
	lich._fade_out_lich_altar_piece(troop, node_name, fade_duration)

func _hide_lich_altar_piece(piece: CanvasItem) -> void:
	lich._hide_lich_altar_piece(piece)

func _launch_lich_book_projectile(source_position: Vector2, target_position: Vector2, on_hit: Callable = Callable(), shooter_team: String = "blue", homing_troop: Dictionary = {}) -> void:
	lich._launch_lich_book_projectile(source_position, target_position, on_hit, shooter_team, homing_troop)

func _spawn_fire_pillar_effect(world_position: Vector2) -> void:
	lich._spawn_fire_pillar_effect(world_position)

func _spawn_fire_pillar_wave_effect(world_position: Vector2, direction_x: float) -> void:
	lich._spawn_fire_pillar_wave_effect(world_position, direction_x)


func _plant_lich_pyre(world_position: Vector2, team: String, duration: float, level: int = 3) -> void:
	lich._plant_lich_pyre(world_position, team, duration, level)


func _end_lich_pyre(visual: Node) -> void:
	lich._end_lich_pyre(visual)


func _lich_pyre_tick(world_position: Vector2, team: String, radius: float, burn_seconds: float) -> void:
	lich._lich_pyre_tick(world_position, team, radius, burn_seconds)


func _spawn_gamma_wave_effect(world_position: Vector2, direction: Vector2) -> void:
	boulder._spawn_gamma_wave_effect(world_position, direction)

func _spawn_boulder_impact_effect(world_position: Vector2) -> void:
	boulder._spawn_boulder_impact_effect(world_position)

func _attach_frozen_block_effect(troop: Dictionary, duration: float) -> void:
	boulder._attach_frozen_block_effect(troop, duration)


## --- Exército Slime (2026-08-26) -------------------------------------- As três…
## ver docs/notas/troops__troop_abilities.md#split-dying-troop

func _split_dying_troop(troop: Dictionary) -> void:
	death_fx._split_dying_troop(troop)


func _resolve_slime_split(phantom: Dictionary) -> void:
	death_fx._resolve_slime_split(phantom)


func _splash_goo_at_target(troop: Dictionary, target_index: int) -> void:
	support_skills._splash_goo_at_target(troop, target_index)


func _heal_group(troop: Dictionary, amount: int) -> void:
	support_skills._heal_group(troop, amount)


func _decapitate_vampire(body: Dictionary) -> bool:
	return death_fx._decapitate_vampire(body)


func _decap_body_by_id(id: int) -> Dictionary:
	return death_fx._decap_body_by_id(id)


func _spawn_decap_head(phantom: Dictionary) -> void:
	death_fx._spawn_decap_head(phantom)


func _collapse_decapitated_body(head: Dictionary) -> void:
	death_fx._collapse_decapitated_body(head)


func _resolve_decapitations() -> void:
	death_fx._resolve_decapitations()


func _spawn_decap_pulse(world_position: Vector2) -> void:
	death_fx._spawn_decap_pulse(world_position)

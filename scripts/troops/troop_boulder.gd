extends RefCounted
class_name TroopBoulder
const PROJECTILE_VISUAL_DEPTH := preload("res://scripts/rendering/projectile_visual_depth.gd")
const TOWER_PROJECTILE_FLIGHT := preload("res://scripts/towers/tower_projectile_flight.gd")
## troop_boulder.gd — o PEDREGULHO do Gnoll de Pedra (quebra de
## troop_abilities.gd, 2026-09-09). O arremesso: alcance, alvo mais longe,
## o arco da pedra no ar, o pouso, o respingo de dano — mais a Onda Gama e o
## bloco de gelo, que são efeitos da mesma família.
## ver docs/notas/troops__troop_boulder.md#cabecalho
var game: Node2D
var ts: TroopSystem
var core: TroopAbilities

func _init(match_node: Node2D, troop_system: TroopSystem, troop_abilities: TroopAbilities) -> void:
	game = match_node
	ts = troop_system
	core = troop_abilities

## 2ª skill do Gnoll de Pedra (ver "boulder_throw" em troop_registry.gd, alterna com…
## ver docs/notas/troops__troop_boulder.md#resolve-boulder-throw-impact
func _resolve_boulder_throw_impact(index: int, troop: Dictionary) -> void:
	var target_index := _farthest_enemy_in_range(index, troop)
	var locked_target: Variant = troop.get("attack_locked_enemy", {})
	var target: Dictionary = game.troops[target_index] if target_index >= 0 else (locked_target if locked_target is Dictionary else {})
	if target.is_empty():
		return
	# Som dedicado (ver AudioManager.play_gnoll_boulder_throw), além do "Ataque" genérico…
	# ver docs/notas/troops__troop_boulder.md#bloco-3
	AudioManager.play_gnoll_boulder_throw()
	var source_position := ts._troop_world_position(troop)
	var target_position := ts._troop_world_position(target)
	var projectile := core.STONE_GNOLL_BOULDER_SCENE.instantiate() as Node2D
	if projectile == null:
		_apply_boulder_splash_damage(index, troop)
		return
	game.add_child(projectile)
	projectile.position = source_position
	PROJECTILE_VISUAL_DEPTH.set_below_actors(projectile)
	# DOBRA a escala que a cena já tem (Pedregulho nasce em 0.25) só no arremesso da…
	# ver docs/notas/troops__troop_boulder.md#bloco-4
	projectile.scale *= 2.0
	if game.net_match != null:
		game.net_match.record_projectile(core.STONE_GNOLL_BOULDER_SCENE.resource_path, source_position, target_position, 1, int(target.get("net_id", 0)))
	var tween := game.create_tween()
	if TOWER_PROJECTILE_FLIGHT._should_home(projectile, target, game):
		tween.tween_method(_step_boulder_homing.bind(projectile, source_position, target_position, target), 0.0, 1.0, core.STONE_GNOLL_BOULDER_TRAVEL_TIME)
	else:
		tween.tween_method(_step_boulder_arc.bind(projectile, source_position, target_position), 0.0, 1.0, core.STONE_GNOLL_BOULDER_TRAVEL_TIME)
	tween.tween_callback(_land_boulder_throw.bind(index, projectile, target_position, troop))

## "boulder_range" (ver troop_registry.gd) é só o alcance de MIRA do arremesso, maior…
## ver docs/notas/troops__troop_boulder.md#boulder-throw-range
func _boulder_throw_range(troop: Dictionary) -> float:
	return float(ts._troop_stats(troop).get("boulder_range", ts._troop_range(troop)))

## Mesma varredura de _resolve_splash_impact (banda de lane + alcance estendido, ver…
## ver docs/notas/troops__troop_boulder.md#farthest-enemy-in-range
func _farthest_enemy_in_range(index: int, troop: Dictionary) -> int:
	# O pedregulho é a segunda skill do mesmo golpe: o inimigo central continua
	# sendo o alvo travado no início, não um novo alvo escolhido pelo maior
	# alcance do arremesso.
	var locked: Variant = troop.get("attack_locked_enemy", {})
	if locked is Dictionary and not locked.is_empty():
		for locked_index in game.troops.size():
			var locked_candidate: Dictionary = game.troops[locked_index]
			if locked_candidate.team == troop.team or ts._group_count(locked_candidate) <= 0:
				continue
			if (is_same(locked_candidate, locked) or (locked_candidate.has("combat_debug_id") and locked.has("combat_debug_id") and locked_candidate.get("combat_debug_id") == locked.get("combat_debug_id"))) and ts._combat_distance(troop, locked_candidate) <= _boulder_throw_range(troop):
				return locked_index
		# Havia um alvo reservado, mas ele morreu durante a skill. O pedregulho
		# ainda voa para a posição capturada; nunca escolhe um novo alvo.
		return -1
	var farthest_index := -1
	var farthest_distance := -1.0
	var throw_range := _boulder_throw_range(troop)
	for other_index in game.troops.size():
		if other_index == index:
			continue
		var other: Dictionary = game.troops[other_index]
		if ts._group_count(other) <= 0 or other.team == troop.team or not ts._shares_combat_band(troop, other):
			continue
		var distance := ts._combat_distance(troop, other)
		if distance > throw_range:
			continue
		if distance > farthest_distance:
			farthest_index = other_index
			farthest_distance = distance
	return farthest_index

## Posição do pedregulho durante o voo (0.0 = saiu da mão, 1.0 = pousou) — interpola…
## ver docs/notas/troops__troop_boulder.md#step-boulder-arc
func _step_boulder_arc(t: float, projectile: Node2D, source_position: Vector2, target_position: Vector2) -> void:
	if not is_instance_valid(projectile):
		return
	var flat := source_position.lerp(target_position, t)
	var arc := sin(t * PI) * core.STONE_GNOLL_BOULDER_ARC_HEIGHT
	projectile.position = flat - Vector2(0.0, arc)
	projectile.rotation = t * TAU * 2.0

func _step_boulder_homing(t: float, projectile: Node2D, source_position: Vector2, fallback_position: Vector2, target: Dictionary) -> void:
	if not is_instance_valid(projectile):
		return
	var target_position := TOWER_PROJECTILE_FLIGHT._homing_target_position(projectile, fallback_position, target, ts, t >= 1.0)
	var flat := source_position.lerp(target_position, t)
	var arc := sin(t * PI) * core.STONE_GNOLL_BOULDER_ARC_HEIGHT
	projectile.position = flat - Vector2(0.0, arc)
	projectile.rotation = t * TAU * 2.0

## Pouso do pedregulho: some, estoura a partícula de impacto (ver…
## ver docs/notas/troops__troop_boulder.md#land-boulder-throw
func _land_boulder_throw(index: int, projectile: Node2D, landing_position: Vector2, troop: Dictionary = {}) -> void:
	if is_instance_valid(projectile):
		landing_position = projectile.global_position
		projectile.queue_free()
	AudioManager.play_gnoll_boulder_impact()
	_spawn_boulder_impact_effect(landing_position)
	_apply_boulder_splash_damage(index, troop)

func _apply_boulder_splash_damage(index: int, troop: Dictionary = {}) -> void:
	if troop.is_empty():
		if index < 0 or index >= game.troops.size():
			return
		troop = game.troops[index]
	if ts._group_count(troop) <= 0:
		return
	# A lista pode mudar durante o voo; o Eco não pertence à lista.
	index = -1
	for current_index in game.troops.size():
		if is_same(game.troops[current_index], troop):
			index = current_index
			break
	var throw_range := _boulder_throw_range(troop)
	var central_index := core.projectiles._central_splash_victim(index, troop, throw_range)
	var locked_target: Variant = troop.get("attack_locked_enemy", {})
	var has_locked_target: bool = locked_target is Dictionary and not locked_target.is_empty()
	var impact_center: Dictionary = game.troops[central_index] if central_index >= 0 else (locked_target if has_locked_target else troop)
	for other_index in game.troops.size():
		if other_index == index:
			continue
		var other: Dictionary = game.troops[other_index]
		if ts._group_count(other) <= 0 or other.team == troop.team or not ts._shares_combat_band(troop, other):
			continue
		if ts._combat_distance(impact_center, other) > throw_range:
			continue
		var damage := ts._troop_damage_roll(troop, other)
		if other_index != central_index:
			damage *= core.SPLASH_FALLOFF
		if int(troop.get("visual_level", 1)) >= 3:
			damage *= core.BOULDER_LEVEL3_DAMAGE_MULT
		ts._damage_group(other, damage, true, DamageNumbers.KIND_HIT, troop)
		var hop_delay := core.projectiles._wave_hop_delay(ts._troop_world_position(impact_center), ts._troop_world_position(other))
		other["hit_hop_started"] = game.animation_clock + hop_delay
		# Pedido do usuário 2026-08-22: "o pulo tá só estético, ele continua andando na…
		# ver docs/notas/troops__troop_boulder.md#bloco-10
		ts._apply_status(other, "preso", hop_delay + TroopVisuals.HIT_HOP_DURATION)
		game.troops[other_index] = other
		ts._apply_lifesteal(troop, damage)

func _spawn_gamma_wave_effect(world_position: Vector2, direction: Vector2) -> void:
	var effect := game.GAMMA_WAVE_EFFECT_SCENE.instantiate() as Node2D
	if effect == null:
		return
	effect.direction = direction
	effect.position = world_position
	effect.z_index = 0
	game.add_child(effect)
	if game.net_match != null:
		game.net_match.record_ultimate_fx(game.GAMMA_WAVE_EFFECT_SCENE.resource_path, world_position, 0, 1.0, {"direction": direction})

## Poeira/estilhaços de quando o pedregulho do Gnoll de Pedra pousa (ver
## BOULDER_IMPACT_EFFECT_SCENE/_land_boulder_throw). Pedido do usuário
## 2026-08-22. Se autodestrói sozinha.
func _spawn_boulder_impact_effect(world_position: Vector2) -> void:
	var effect := game.BOULDER_IMPACT_EFFECT_SCENE.instantiate() as Node2D
	if effect == null:
		return
	effect.position = world_position
	PROJECTILE_VISUAL_DEPTH.set_below_actors(effect)
	game.add_child(effect)

## Cola o bloco de gelo (ver FROZEN_BLOCK_EFFECT_SCENE) no nó visual da tropa enquanto…
## ver docs/notas/troops__troop_boulder.md#attach-frozen-block-effect
func _attach_frozen_block_effect(troop: Dictionary, duration: float) -> void:
	var visual_nodes: Array = troop.get("visual_nodes", [])
	if visual_nodes.is_empty() or not is_instance_valid(visual_nodes[0]):
		return
	var body: Node2D = visual_nodes[0]
	var effect := game.FROZEN_BLOCK_EFFECT_SCENE.instantiate() as Node2D
	if effect == null:
		return
	body.add_child(effect)
	effect.position = Vector2.ZERO
	effect.z_index = 4
	effect.set("duration", duration)

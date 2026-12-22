extends RefCounted
class_name TroopSupportSkills
const PROJECTILE_VISUAL_DEPTH := preload("res://scripts/rendering/projectile_visual_depth.gd")
const TOWER_PROJECTILE_FLIGHT := preload("res://scripts/towers/tower_projectile_flight.gd")
## troop_support_skills.gd — as habilidades de APOIO da tropa (quebra de
## troop_abilities.gd, 2026-09-09). O bumerangue que vai e volta curando, a
## cobra de cura que procura o aliado mais ferido, a cura do pelotão e o
## respingo de gosma no alvo.
## ver docs/notas/troops__troop_support_skills.md#cabecalho
var game: Node2D
var ts: TroopSystem
var core: TroopAbilities

func _init(match_node: Node2D, troop_system: TroopSystem, troop_abilities: TroopAbilities) -> void:
	game = match_node
	ts = troop_system
	core = troop_abilities

## Cobra do Vampiro (alcance) — "boomerang" (ver troop_registry.gd, "range" 3.0 =…
## ver docs/notas/troops__troop_support_skills.md#fire-boomerang-attack
func _fire_boomerang_attack(troop: Dictionary, target: Dictionary, target_index: int) -> void:
	var projectile_scene := core.beholder._troop_projectile_scene(str(troop.get("type", "")))
	var source_position := core.projectiles._flip_aware_marker_position(troop, "Tiro1")
	var target_position := ts._troop_world_position(target)
	var outbound_damage := ts._troop_damage_roll(troop, target)
	# `connected` é um flag compartilhado por referência: o golpe da IDA marca
	# true só se achou o alvo vivo e causou dano — sem isso, a cobra que
	# chega num alvo já morto ainda curaria o aliado de graça.
	var connected := [false]
	var outbound_hit: Callable
	if bool(troop.get("variant_ricochet", false)):
		outbound_hit = func() -> Dictionary:
			if ts._group_count(target) <= 0:
				return {}
			ts.combat._land_weapon_attack(troop, target)
			ts._damage_group(target, outbound_damage, true, DamageNumbers.KIND_HIT, troop)
			connected[0] = true
			return ts.combat.ranged_fire._resolve_variant_ricochet(troop, target, outbound_damage, false)
	else:
		outbound_hit = func() -> void:
			if ts._group_count(target) <= 0:
				return
			ts._damage_group(target, outbound_damage, true, DamageNumbers.KIND_HIT, troop)
			connected[0] = true
	# A cura (suga-vida) NÃO entra junto com o dano da ida — ela espera a cobra verde…
	# ver docs/notas/troops__troop_support_skills.md#resolve-return
	var resolve_return := func() -> Array[Dictionary]:
		return _resolve_boomerang_heal(troop, outbound_damage, connected[0], source_position)
	# 2026-08-26: a IDA batia antes de a cobra sair da mão. Agora o golpe
	# entra quando ela alcança o alvo.
	if projectile_scene != null:
		_launch_boomerang_projectile(projectile_scene, source_position, target_position, outbound_hit, resolve_return, str(troop.get("team", "red")), target)
	else:
		# Sem cena de projétil não há viagem nenhuma: dano e cura saem juntos.
		outbound_hit.call()
		resolve_return.call()

## Aplica a suga-vida da VOLTA e devolve a posição de mundo de cada aliado
## curado (uma por cobra verde a nascer). Ver _fire_boomerang_attack pro
## comportamento por nível.
func _resolve_boomerang_heal(troop: Dictionary, outbound_damage: int, connected: bool, fallback_position: Vector2) -> Array[Dictionary]:
	var destinations: Array[Dictionary] = []
	if not connected:
		# A ida não pegou ninguém vivo: a cobra só recua e some, sem curar.
		destinations.append({"troop": {}, "position": fallback_position})
		return destinations
	var heal_amount := ts._lifesteal_heal_amount(troop, float(outbound_damage))
	var slots := 3 if int(troop.get("visual_level", 1)) >= 3 else 1
	var allies := ts._allies_ahead(troop, slots)
	if allies.is_empty():
		# Ninguém à frente: cura o próprio Vampiro (fallback de sempre).
		if heal_amount > 0:
			ts._heal_group(troop, heal_amount)
		destinations.append({"troop": troop, "position": ts._troop_world_position(troop)})
		return destinations
	for i in slots:
		var ally: Dictionary = allies[i] if i < allies.size() else ts._most_wounded(allies)
		if ally.is_empty():
			continue
		if heal_amount > 0:
			ts._heal_group(ally, heal_amount)
		destinations.append({"troop": ally, "position": ts._troop_world_position(ally)})
	return destinations

func _launch_boomerang_projectile(projectile_scene: PackedScene, source_position: Vector2, target_position: Vector2, on_hit: Callable = Callable(), resolve_return: Callable = Callable(), shooter_team: String = "red", target_troop: Dictionary = {}) -> void:
	var projectile := projectile_scene.instantiate() as Node2D
	if projectile == null:
		if on_hit.is_valid():
			on_hit.call()
		if resolve_return.is_valid():
			resolve_return.call()
		return
	game.add_child(projectile)
	# Luz de trajeto da Cobra do Vampiro (elite).
	projectile.position = source_position
	PROJECTILE_VISUAL_DEPTH.set_below_actors(projectile)
	if game.net_match != null:
		game.net_match.record_projectile(projectile_scene.resource_path, source_position, target_position, 1, int(target_troop.get("net_id", 0)), false, false, true)
	var out_direction := target_position - source_position
	if not out_direction.is_zero_approx():
		projectile.rotation = out_direction.angle()
	var tween := game.create_tween()
	if TOWER_PROJECTILE_FLIGHT._should_home(projectile, target_troop, game):
		tween.tween_method(TOWER_PROJECTILE_FLIGHT._move_projectile_homing_lively.bind(projectile, source_position, target_position, target_troop, game, 0.0, 0.0, 0.0), 0.0, 1.0, game.RANGED_PROJECTILE_TRAVEL_TIME)
	else:
		tween.tween_property(projectile, "position", target_position, game.RANGED_PROJECTILE_TRAVEL_TIME)
	# O golpe da ida, no ponto em que a cobra alcança o alvo e vira pra voltar.
	tween.tween_callback(_resolve_boomerang_outbound_arrival.bind(
		projectile, projectile_scene, source_position, on_hit, resolve_return, shooter_team
	))


## A ida do bumerangue pode fazer um salto extra antes da volta de cura.
## ver docs/notas/troops__troop_support_skills.md#boomerang-ricochet
func _resolve_boomerang_outbound_arrival(projectile: Node2D, projectile_scene: PackedScene, fallback_position: Vector2, on_hit: Callable, resolve_return: Callable, shooter_team: String) -> void:
	var result: Variant = on_hit.call() if on_hit.is_valid() else null
	if result is Dictionary and _continue_boomerang_ricochet(projectile, result, projectile_scene, fallback_position, resolve_return, shooter_team):
		return
	_begin_boomerang_return(projectile, projectile_scene, fallback_position, resolve_return, shooter_team)


func _continue_boomerang_ricochet(projectile: Node2D, result: Dictionary, projectile_scene: PackedScene, fallback_position: Vector2, resolve_return: Callable, shooter_team: String) -> bool:
	var target: Dictionary = result.get("target", {})
	var on_hit: Callable = result.get("on_hit", Callable())
	if target.is_empty() or ts._group_count(target) <= 0 or not on_hit.is_valid():
		return false
	var destination := ts._troop_world_position(target)
	var direction := destination - projectile.position
	if direction.is_zero_approx():
		return false
	if projectile.has_method("embed_in_target"):
		projectile.embed_in_target(target, ts)
	projectile.rotation = direction.angle()
	if game.net_match != null:
		game.net_match.record_projectile(
			projectile_scene.resource_path, projectile.position, destination, 1,
			int(target.get("net_id", 0)), true
		)
	var tween := game.create_tween()
	tween.tween_property(projectile, "position", destination, float(game.RANGED_PROJECTILE_TRAVEL_TIME))
	tween.tween_callback(_resolve_boomerang_ricochet_arrival.bind(
		projectile, projectile_scene, fallback_position, on_hit, resolve_return, shooter_team
	))
	return true


func _resolve_boomerang_ricochet_arrival(projectile: Node2D, projectile_scene: PackedScene, fallback_position: Vector2, on_hit: Callable, resolve_return: Callable, shooter_team: String) -> void:
	if on_hit.is_valid():
		on_hit.call()
	_begin_boomerang_return(projectile, projectile_scene, fallback_position, resolve_return, shooter_team)

## Perna de VOLTA da Cobra do Vampiro: aplica a cura (via resolve_return) e manda uma…
## ver docs/notas/troops__troop_support_skills.md#begin-boomerang-return
func _begin_boomerang_return(projectile: Node2D, projectile_scene: PackedScene, fallback_position: Vector2, resolve_return: Callable, shooter_team: String = "red") -> void:
	var destinations: Array[Dictionary] = []
	if resolve_return.is_valid():
		var resolved = resolve_return.call()
		if resolved is Array:
			for destination in resolved:
				if destination is Dictionary:
					destinations.append(destination)
		elif resolved is PackedVector2Array:
			for position in resolved:
				destinations.append({"troop": {}, "position": position})
	if destinations.is_empty():
		destinations.append({"troop": {}, "position": fallback_position})
	if not is_instance_valid(projectile):
		return
	# Primeira cobra: reaproveita o projétil da ida.
	var first_target: Dictionary = destinations[0].get("troop", {})
	_send_heal_snake(projectile, destinations[0].get("position", fallback_position), shooter_team, first_target)
	# nível 3: cobras verdes extras nascem no ponto onde a ida virou.
	var turn_position := projectile.position
	for i in range(1, destinations.size()):
		var extra := projectile_scene.instantiate() as Node2D
		if extra == null:
			continue
		game.add_child(extra)
		extra.position = turn_position
		PROJECTILE_VISUAL_DEPTH.set_below_actors(extra)
		var extra_target: Dictionary = destinations[i].get("troop", {})
		_send_heal_snake(extra, destinations[i].get("position", fallback_position), shooter_team, extra_target)

## Uma cobra verde viajando até `destination` (aliado curado) e estourando
## na chegada. Ver _begin_boomerang_return.
func _send_heal_snake(projectile: Node2D, destination: Vector2, shooter_team: String = "red", target_troop: Dictionary = {}) -> void:
	if game.net_match != null:
		var scene_path := projectile.get_scene_file_path()
		if scene_path.is_empty():
			scene_path = "res://scenes/Projectiles/Projectile_Vampire_Alcance.tscn"
		game.net_match.record_projectile(
			scene_path, projectile.position, destination, 1,
			int(target_troop.get("net_id", 0)), false, true, true
		)
	if projectile.has_method("enter_heal_return"):
		projectile.enter_heal_return()
	var direction := destination - projectile.position
	if not direction.is_zero_approx():
		projectile.rotation = direction.angle()
	var tween := game.create_tween()
	var source_position := projectile.position
	if TOWER_PROJECTILE_FLIGHT._should_home(projectile, target_troop, game):
		tween.tween_method(TOWER_PROJECTILE_FLIGHT._move_projectile_homing_lively.bind(projectile, source_position, destination, target_troop, game, 0.0, 0.0, 0.0), 0.0, 1.0, game.RANGED_PROJECTILE_TRAVEL_TIME)
	else:
		tween.tween_property(projectile, "position", destination, game.RANGED_PROJECTILE_TRAVEL_TIME)
	if projectile.has_method("play_heal_arrival"):
		tween.tween_callback(projectile.play_heal_arrival)
	else:
		tween.tween_callback(projectile.queue_free)

## Poça de gosma em volta de onde o tiro caiu: gruda TODO inimigo no raio.
## ver docs/notas/troops__troop_support_skills.md#splash-goo-at-target
func _splash_goo_at_target(troop: Dictionary, target_index: int) -> void:
	var duration := float(ts._troop_stats(troop).get("goo_duration", troop.get("goo_duration", 0.0)))
	if duration <= 0.0:
		return
	if target_index < 0 or target_index >= game.troops.size():
		return
	var center: Dictionary = game.troops[target_index]
	var radius := float(ts._troop_stats(troop).get("goo_radius", troop.get("goo_radius", 1.0)))
	for index in game.troops.size():
		var other: Dictionary = game.troops[index]
		if ts._group_count(other) <= 0 or other.team == troop.team:
			continue
		if ts._combat_distance(center, other) > radius:
			continue
		ts._apply_goo(other, duration)
		game.troops[index] = other

## A BOCA ANTIGA DO CHEFE saiu em 2026-09-05, inteira: engolir filhote ferido pra se…
## ver docs/notas/troops__troop_support_skills.md#bloco-6

## Cura simples de uma tropa, sem passar do HP máximo — mesma regra de…
## ver docs/notas/troops__troop_support_skills.md#heal-group
func _heal_group(troop: Dictionary, amount: int) -> void:
	var hp := int(troop.get("hp", 0))
	if hp <= 0 or amount <= 0:
		return
	troop["hp"] = mini(hp + amount, ts._troop_max_hp(troop))
	ts.combat._refresh_fury(troop)

extends Node

const MATCH_SCRIPT := preload("res://scripts/arcane_feint_match.gd")
const EFFECT_SCENES := preload("res://scripts/data/effect_scenes.gd")
const VAMPIRE_COFFIN_SCENE := preload("res://scenes/Projectiles/Projectile_Torre_Vamp1.tscn")
const HEROES := ["orc", "vampire", "infernal", "slime"]
const SLOTS := ["melee_base", "melee_especial", "alcance"]


func _probe_orc_persistent_sword(game: Node2D, config: Node, cell: Vector2i, failures: Array[String]) -> void:
	config.set("player_hero", "orc")
	game.towers[cell] = "blue"
	game.tower_archetypes[cell] = "melee_especial"
	game.tower_levels[cell] = 1
	var attacker: Dictionary = game.troop_system._make_troop("blue", game.TOP_LANE, 3.0, "orc_grunt")
	var base_range: float = game.troop_system._troop_range(attacker)
	var base_target: Dictionary = game.troop_system._make_troop("red", game.TOP_LANE, 3.5, "skeleton")
	var base_damage: float = game.troop_system._troop_damage_roll(attacker, base_target)
	var body: Node2D = attacker.visual_nodes[0]
	var equipped: bool = game.tower_system.support._attach_weapon_effect_node(attacker, cell, 1)
	var level_one: Dictionary = game.ORC_WEAPON_CHARGE_STATS[1]
	game.tower_system.support._apply_weapon_buff(attacker, level_one, cell)
	if not equipped:
		failures.append("Espada Orc N1 não equipou no visual da tropa.")
	var rack := body.get_node_or_null(game.WEAPON_EFFECT_NODE_NAME) as OrcCarriedWeapons
	if rack == null or rack.count() != 1 or rack.scene_paths() != [str(EFFECT_SCENES.WEAPON_BUFF_EFFECT_PATHS[0])]:
		failures.append("Espada Orc N1 deve aparecer como um único item da cena N1.")
	var client_troop: Dictionary = game.troop_system._make_troop("blue", game.TOP_LANE, 3.0, "orc_grunt")
	if not is_equal_approx(game.troop_system._troop_range(attacker), base_range):
		failures.append("A espada persistente não deve aumentar o alcance da tropa.")

	for level in [1, 2, 3]:
		if level > 1:
			game.tower_levels[cell] = level
			attacker["x"] = float(game.COLS) - 3.0
			if game.tower_system._tower_reaches(cell, game.troop_system._troop_world_position(attacker)):
				failures.append("Teste do upgrade Orc N%d precisa estar fora do alcance da torre." % level)
			var remote_upgrade_troops: Array[Dictionary] = [attacker]
			game.troops = remote_upgrade_troops
			game.tower_system._tower_support_fire(cell, "melee_especial", "blue")
		var stats: Dictionary = game.ORC_WEAPON_CHARGE_STATS[level]
		var expected: float = base_damage * (1.0 + float(stats.damage_bonus) / 100.0)
		var roll_one: float = game.troop_system._troop_damage_roll(attacker, base_target)
		var roll_two: float = game.troop_system._troop_damage_roll(attacker, base_target)
		if not is_equal_approx(roll_one, expected) or not is_equal_approx(roll_one, roll_two):
			failures.append("Espada Orc N%d deve dar dano previsível de %.2f (recebido %.2f/%.2f)." % [level, expected, roll_one, roll_two])
		if rack == null or rack.count() != 1 or rack.weapon_level() != level:
			failures.append("Upgrade Orc N%d deve trocar a cena sem consumir ou duplicar a espada." % level)
		elif rack.scene_paths() != [str(EFFECT_SCENES.WEAPON_BUFF_EFFECT_PATHS[level - 1])]:
			failures.append("Espada Orc N%d está usando a cena visual errada." % level)
		if game.tower_system.support._troop_weapon_source_level(attacker, cell) != level:
			failures.append("Bônus da espada Orc não acompanhou o upgrade para N%d." % level)
		if attacker.get("weapon_rack", []) != [level - 1]:
			failures.append("Retrato de rede da espada Orc não publicou o nível N%d." % level)
		client_troop["weapon_rack"] = [level - 1]
		TroopWeaponRackNet.sync_client(game, client_troop)
		var client_body: Node2D = client_troop.visual_nodes[0]
		var client_rack := client_body.get_node_or_null(game.WEAPON_EFFECT_NODE_NAME) as OrcCarriedWeapons
		if client_rack == null or client_rack.count() != 1 or client_rack.weapon_level() != level:
			failures.append("Cliente não reconstruiu uma única espada Orc no nível N%d." % level)

		var target_x := float(attacker.x) + 0.5
		var target: Dictionary = game.troop_system._make_troop("red", game.TOP_LANE, target_x, "skeleton")
		var hp_before: int = game.troop_system._group_total_hp(target)
		game.animation_clock += 1.0
		attacker["attack_impact_at"] = game.animation_clock
		attacker["attack_locked_enemy"] = target
		var combat_troops: Array[Dictionary] = [attacker, target]
		game.troops = combat_troops
		game.troop_system.combat._prepare_weapon_attack(attacker, target, 0.05)
		game.troop_system.combat._resolve_pending_melee_impacts()
		var target_world_position: Vector2 = game.troop_system._troop_world_position(target)
		var strike_direction := signf(target_world_position.x - rack.global_position.x)
		var strike_offset := rack._pivot.position.x - rack._base_position.x
		if strike_offset * strike_direction < 20.0:
			failures.append("A espada Orc N%d precisa avançar com força na direção do alvo." % level)
		var hp_after: int = game.troop_system._group_total_hp(game.troops[1])
		var applied := hp_before - hp_after
		var expected_applied := roundi(expected * float(game.troop_system.combat.DAMAGE_SCALE))
		if applied != expected_applied:
			failures.append("Golpe Orc N%d aplicou %d de HP; esperado %d num único ataque." % [level, applied, expected_applied])
		if rack == null or rack.count() != 1:
			failures.append("O golpe Orc N%d consumiu a espada persistente." % level)

	# O caminho de colisão dos projéteis usa _apply_ranged_hit, separado do
	# resolvedor de impactos com efeitos adicionais; confirma a mesma sincronia.
	var ranged_target: Dictionary = game.troop_system._make_troop("red", game.TOP_LANE, float(attacker.x) + 0.5, "skeleton")
	var ranged_hp_before: int = game.troop_system._group_total_hp(ranged_target)
	var ranged_damage: float = game.troop_system._troop_damage_roll(attacker, ranged_target)
	var ranged_troops: Array[Dictionary] = [attacker, ranged_target]
	game.troops = ranged_troops
	game.troop_system.combat.ranged_fire._apply_ranged_hit(attacker, ranged_target, ranged_damage)
	var ranged_hp_after: int = game.troop_system._group_total_hp(game.troops[1])
	if ranged_hp_before - ranged_hp_after != roundi(ranged_damage * float(game.troop_system.combat.DAMAGE_SCALE)):
		failures.append("O impacto de projétil com espada deve aplicar somente o dano normal calculado.")
	if rack == null or rack.count() != 1:
		failures.append("O impacto de projétil consumiu a espada persistente.")


func _probe_infernal_ranged_single_target(game: Node2D, config: Node, cell: Vector2i, failures: Array[String]) -> void:
	config.set("player_hero", "infernal")
	game.towers[cell] = "blue"
	game.tower_archetypes[cell] = "alcance"
	game.tower_levels[cell] = 1
	var target: Dictionary = game.troop_system._make_troop("red", game.TOP_LANE, 3.0, "skeleton")
	var neighbor: Dictionary = game.troop_system._make_troop("red", game.TOP_LANE, 3.15, "skeleton")
	if not game.tower_system._tower_reaches(cell, game.troop_system._troop_world_position(target)):
		failures.append("Alvo de teste do sopro Infernal precisa estar no alcance.")
	if not game.tower_system._tower_reaches(cell, game.troop_system._troop_world_position(neighbor)):
		failures.append("Segundo alvo de teste do sopro Infernal precisa estar no alcance.")
	var troops: Array[Dictionary] = [target, neighbor]
	game.troops = troops
	var target_hp_before: int = game.troop_system._group_total_hp(target)
	var neighbor_hp_before: int = game.troop_system._group_total_hp(neighbor)
	game.tower_system.infernal._infernal_imp_fire(cell, "blue")
	await get_tree().create_timer(0.2).timeout
	var target_damage: int = target_hp_before - game.troop_system._group_total_hp(target)
	var neighbor_damage: int = neighbor_hp_before - game.troop_system._group_total_hp(neighbor)
	if target_damage <= 0:
		failures.append("O sopro de alcance Infernal não aplicou dano ao alvo escolhido.")
	if neighbor_damage != 0:
		failures.append("O sopro de alcance Infernal atingiu um segundo inimigo (%d de dano)." % neighbor_damage)


func _probe_vampire_coffin_single_target(game: Node2D, config: Node, cell: Vector2i, failures: Array[String]) -> void:
	config.set("player_hero", "vampire")
	game.towers[cell] = "blue"
	game.tower_archetypes[cell] = "alcance"
	game.tower_levels[cell] = 1
	var previous_tower := game.tower_nodes.get(cell) as Node2D
	if previous_tower != null:
		previous_tower.queue_free()
	game.tower_nodes.erase(cell)
	game.tower_system._sync_tower_node(cell)
	var target: Dictionary = game.troop_system._make_troop("red", game.TOP_LANE, 3.0, "skeleton")
	var neighbor: Dictionary = game.troop_system._make_troop("red", game.TOP_LANE, 3.1, "skeleton")
	if not game.tower_system._tower_reaches(cell, game.troop_system._troop_world_position(target)):
		failures.append("Alvo de teste do caixão Vampiro precisa estar no alcance.")
	if not game.tower_system._tower_reaches(cell, game.troop_system._troop_world_position(neighbor)):
		failures.append("Segundo alvo de teste do caixão Vampiro precisa estar no alcance.")
	var tower_troops: Array[Dictionary] = [target, neighbor]
	game.troops = tower_troops
	var target_hp_before: int = game.troop_system._group_total_hp(target)
	var neighbor_hp_before: int = game.troop_system._group_total_hp(neighbor)
	game.tower_system.vampire._vampire_ranged_fire(cell, "blue")
	var coffin: Node2D
	for child in game.get_children():
		if child.has_method("setup_coffin") and str(child.get("_owner_team")) == "blue":
			coffin = child as Node2D
			break
	if coffin == null:
		failures.append("A torre de alcance Vampiro não criou o caixão de teste.")
		return
	var selected_target: Dictionary = coffin.get("_target_troop")
	if not is_same(selected_target, target) and not is_same(selected_target, neighbor):
		failures.append("O caixão não preservou a tropa selecionada pela torre Vampiro.")
		return
	var other_target: Dictionary = neighbor if is_same(selected_target, target) else target
	await get_tree().create_timer(0.7).timeout
	var target_damage: int = target_hp_before - game.troop_system._group_total_hp(target)
	var neighbor_damage: int = neighbor_hp_before - game.troop_system._group_total_hp(neighbor)
	var selected_damage: int = target_damage if is_same(selected_target, target) else neighbor_damage
	var other_damage: int = neighbor_damage if is_same(selected_target, target) else target_damage
	if selected_damage <= 0:
		failures.append("O caixão de alcance Vampiro não aplicou dano à tropa escolhida.")
	if other_damage != 0:
		failures.append("O caixão de alcance Vampiro causou %d de dano em outra tropa." % other_damage)
	await get_tree().create_timer(0.9).timeout
	if not game.troop_system._has_status(selected_target, game.troop_system.combat.GOO_STATUS):
		failures.append("A névoa do caixão não aplicou lentidão à tropa escolhida.")
	if game.troop_system._has_status(other_target, game.troop_system.combat.GOO_STATUS):
		failures.append("A névoa do caixão aplicou lentidão a uma tropa vizinha.")

	# O Ultimate usa o mesmo script sem alvo individual; seu campo de área deve
	# continuar aplicando a névoa nas tropas cobertas.
	var ultimate_target: Dictionary = game.troop_system._make_troop("red", game.TOP_LANE, 3.0, "skeleton")
	var ultimate_neighbor: Dictionary = game.troop_system._make_troop("red", game.TOP_LANE, 3.1, "skeleton")
	var ultimate_troops: Array[Dictionary] = [ultimate_target, ultimate_neighbor]
	game.troops = ultimate_troops
	var ultimate_coffin := VAMPIRE_COFFIN_SCENE.instantiate() as Node2D
	game.add_child(ultimate_coffin)
	await get_tree().process_frame
	ultimate_coffin.call("setup_coffin", "blue", 1, 3.0)
	ultimate_coffin.call("_deal_area_hit", 0)
	if not game.troop_system._has_status(ultimate_target, game.troop_system.combat.GOO_STATUS) or not game.troop_system._has_status(ultimate_neighbor, game.troop_system.combat.GOO_STATUS):
		failures.append("O caixão do Ultimate perdeu a névoa em área ao redor do alvo.")
	ultimate_coffin.queue_free()


func _ready() -> void:
	var game := MATCH_SCRIPT.new() as Node2D
	add_child(game)
	game.call("_ready")
	var baseline := preload("res://tuning/tower_baseline_tuning.tres")
	var config := get_node("/root/MatchConfig")
	var previous_hero := str(config.get("player_hero"))
	var cell := Vector2i(2, 1)
	game.towers[cell] = "blue"
	var failures: Array[String] = []
	for slot in SLOTS:
		game.tower_archetypes[cell] = slot
		for level in [1, 2, 3]:
			game.tower_levels[cell] = level
			var reference_damage := -1.0
			var reference_cooldown := -1.0
			var reference_base_damage := -1.0
			var reference_shots := -1
			for hero in HEROES:
				config.set("player_hero", hero)
				var stats: Dictionary = game.tower_system._tower_stats(cell)
				var applied_damage: float = game.tower_system._tower_damage(999.0, cell)
				if reference_damage < 0.0:
					reference_damage = applied_damage
					reference_cooldown = float(stats.cooldown)
					reference_base_damage = float(stats.damage)
					reference_shots = int(stats.shots)
				else:
					if not is_equal_approx(float(stats.damage), reference_base_damage):
						failures.append("%s N%d dano-base diferente para %s" % [slot, level, hero])
					if not is_equal_approx(applied_damage, reference_damage):
						failures.append("%s N%d dano aplicado diferente para %s" % [slot, level, hero])
					if not is_equal_approx(float(stats.cooldown), reference_cooldown):
						failures.append("%s N%d recarga diferente para %s" % [slot, level, hero])
					if int(stats.shots) != reference_shots:
						failures.append("%s N%d tiros por rajada diferentes para %s" % [slot, level, hero])
	if not is_equal_approx(VampireTower.VAMPIRE_CANNON_COOLDOWN, baseline.base_cooldown):
		failures.append("O canhão da Base Vampira precisa usar a cadência comum da Base.")
	var expected_reductions := [0, 15, 25]
	for level in [1, 2, 3]:
		var bastion: Dictionary = game.ORC_BASTION_STATS[level]
		var defense: Dictionary = game.TOWER_SUPPORT_STATS["melee_base"][level]
		if int(bastion.ricochets) + 1 != level:
			failures.append("Bastião N%d deve acertar até %d inimigo(s) com um único escudo." % [level, level])
		if int(defense.shield_stacks) != level or int(defense.reduction) != expected_reductions[level - 1]:
			failures.append("Bastião N%d deve manter um buff com %d carga(s) e %d%% de redução." % [level, level, expected_reductions[level - 1]])
	_probe_orc_persistent_sword(game, config, cell, failures)
	await _probe_infernal_ranged_single_target(game, config, cell, failures)
	await _probe_vampire_coffin_single_target(game, config, cell, failures)
	config.set("player_hero", previous_hero)
	if failures.is_empty():
		print("PASS: torres padrão simétricas; espada Orc persiste/sincroniza; sopro Infernal e caixão Vampiro de alcance atingem apenas um alvo; Ultimate Vampiro mantém névoa em área.")
		get_tree().quit(0)
	else:
		for failure in failures:
			push_error(failure)
		get_tree().quit(1)

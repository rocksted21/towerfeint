extends RefCounted
class_name TowerCombat
## tower_combat.gd — despacho e mira do TIRO de torre, tirado de tower_system.gd
## em 2026-08-31 (mesma leva de tower_ghost/tower_context_menu; só
## reorganização, nenhum comportamento mudou).
## ver docs/notas/towers__tower_combat.md#cabecalho
var game: Node2D
var core: TowerSystem

## Relógio de recarga do canhão da Torre_Vampire_MeleeBase, por célula — ritmo
## PRÓPRIO, separado de game.tower_attack_clocks (a rajada de zumbi). Ver
## _update_vampire_cannons.
var _cannon_clocks: Dictionary = {}
## Rebusca do canhão quando não há alvo: evita varrer game.troops em todo
## frame sem inimigos. A resposta continua rápida (até 100 ms).
var _cannon_next_scan_at: Dictionary = {}
const VAMPIRE_CANNON_SCAN_INTERVAL := 0.1

func _init(match_node: Node2D, tower_system: TowerSystem) -> void:
	game = match_node
	core = tower_system

func _update_tower_attacks(delta: float) -> void:
	# APAGÃO TOTAL (ver game.arcane_blackout_beats): durante o evento o lado apagado não…
	# ver docs/notas/towers__tower_combat.md#bloco-2
	for cell in game.towers:
		var owner: String = game.towers[cell]
		# A FORJA neutra tem laço próprio (_update_forge_tower) — nunca entra no
		# despacho genérico de tiro, nem quando capturada.
		if cell == game.neutral_tower_cell:
			continue
		# APAGÃO: as torres de SUPORTE continuam trabalhando (2026-08-30, queixa do usuário…
		# ver docs/notas/towers__tower_combat.md#support-slot
		var support_slot: bool = core._is_support_slot(cell)
		var blackout: bool = game.blackout_hits(owner)
		if (blackout and not support_slot) or owner == "neutral" or core._is_tower_disabled(cell) or int(game.tower_pending_shot_counts.get(cell, 0)) > 0:
			continue
		# Olho do Beholder (vampire, especial): saiu do relógio genérico — pedido do usuário…
		# ver docs/notas/towers__tower_combat.md#bloco-4
		if core._tower_slot(cell) == "especial" and game._hero_id_for_team(owner) == "vampire":
			continue
		# Rainha do Slime (especial, 2026-09-28): pare pela LEVA da virada, não por
		# este relógio — por ele ela repunha cria a luta inteira (ver SlimeTower.queen_tick).
		if core._tower_slot(cell) == "especial" and game._hero_id_for_team(owner) == "slime":
			continue
		# MINA DE OURO (10-02): não atira — só paga ouro (ver gold_mine.gd).
		if core._tower_slot(cell) == "mina":
			continue
		# Caixão do Vampiro (melee_base, 2026-09-16) voltou pro relógio genérico:
		# a Lápide 1x/virada e o canhão saíram, ver vampire_coffin.gd.
		var stats := core._tower_stats(cell)
		var remaining := float(game.tower_attack_clocks.get(cell, stats.cooldown)) - delta
		if remaining > 0.0:
			game.tower_attack_clocks[cell] = remaining
			continue
		_queue_tower_volley(cell, stats)

	# Os três laços abaixo varrem torre a torre e cada um já pergunta pelo dono
	# (ver game.blackout_hits lá dentro): rodam sempre, e quem está apagado é
	# quem cai fora — antes eles eram desligados de uma vez pro tabuleiro todo.
	# _update_vampire_cannons saiu do laço em 2026-09-16 (o canhão da Lápide
	# não existe mais na cena; a função fica pra histórico).
	# A especial do Vampiro roda FORA do relógio genérico, e desde 2026-09-21
	# são DUAS peças: a Banheira de Sangue (bebe e transborda) ou o Olho do
	# Beholder, que ela substituiu e que volta desligando `enabled` em
	# tuning/vampire_blood_tub_tuning.tres. A mesma chave escolhe a CENA (ver
	# TowerScenes._path_for) — regra e arte nunca saem de sincronia.
	if VampireBloodTub.TUNING.enabled:
		core.blood_tub.tick(delta)
	else:
		core.infernal._update_vampire_beholder_casts(delta)
	# POÇAS DE LAVA da Fornalha de Ossos (ver infernal_cauldron_pools.gd).
	# ver docs/notas/towers__tower_combat.md#bloco-5
	core.infernal.cauldron_pools.tick(delta)
	# Ninhada da Rainha do Slime: uma cria por vez, agendada na leva (ver slime_tower.gd).
	core.slime.queen_tick(delta)
	core._update_forge_tower(delta)

	for index in game.pending_tower_shots.size():
		var pending: Dictionary = game.pending_tower_shots[index]
		pending.delay = maxf(float(pending.delay) - delta, 0.0)
		game.pending_tower_shots[index] = pending
	game.tower_shot_gap_left = maxf(game.tower_shot_gap_left - delta, 0.0)
	if game.tower_shot_gap_left > 0.0:
		return
	for index in game.pending_tower_shots.size():
		var pending: Dictionary = game.pending_tower_shots[index]
		if float(pending.delay) > 0.0:
			continue
		game.pending_tower_shots.remove_at(index)
		var cell: Vector2i = pending.cell
		game.tower_pending_shot_counts[cell] = maxi(int(game.tower_pending_shot_counts.get(cell, 1)) - 1, 0)
		var shot_owner: String = str(game.towers.get(cell, "neutral"))
		if (not game.blackout_hits(shot_owner) or core._is_support_slot(cell)) and shot_owner != "neutral" and not core._is_tower_disabled(cell):
			_tower_fire_once(cell, int(pending.damage))
		if bool(pending.is_last):
			game.tower_attack_clocks[cell] = float(pending.cooldown)
		game.tower_shot_gap_left = game.TOWER_GLOBAL_SHOT_INTERVAL
		break

## Canhão da Torre_Vampire_MeleeBase — tique próprio, à parte da invocação de zumbi…
## ver docs/notas/towers__tower_combat.md#update-vampire-cannons
func _update_vampire_cannons(delta: float) -> void:
	for cell in game.towers:
		var owner: String = game.towers[cell]
		if owner == "neutral" or core._is_tower_disabled(cell) or cell == game.neutral_tower_cell:
			_cannon_next_scan_at.erase(cell)
			continue
		# APAGÃO deste lado (ver game.blackout_hits): o canhão cala junto com o
		# resto do tiro — mas só do lado que não religou o gerador.
		if game.blackout_hits(owner):
			_cannon_next_scan_at.erase(cell)
			continue
		if core._tower_slot(cell) != "melee_base" or game._hero_id_for_team(owner) != "vampire":
			_cannon_next_scan_at.erase(cell)
			continue
		var remaining := float(_cannon_clocks.get(cell, 0.0)) - delta
		if remaining > 0.0:
			_cannon_clocks[cell] = remaining
			_cannon_next_scan_at.erase(cell)
			continue
		var now: float = game.animation_clock
		var next_scan_at: float = float(_cannon_next_scan_at.get(cell, -1.0))
		if next_scan_at < 0.0:
			next_scan_at = core.dmg.next_target_scan_at(cell, now, VAMPIRE_CANNON_SCAN_INTERVAL)
		if now < next_scan_at:
			_cannon_next_scan_at[cell] = next_scan_at
			continue
		if core.vampire._vampire_cannon_fire(cell, owner):
			_cannon_clocks[cell] = VampireTower.VAMPIRE_CANNON_COOLDOWN
			_cannon_next_scan_at.erase(cell)
		else:
			_cannon_clocks[cell] = 0.0
			_cannon_next_scan_at[cell] = core.dmg.next_target_scan_at(cell, now, VAMPIRE_CANNON_SCAN_INTERVAL)


## Lápide desligada em 2026-09-16 (virou o Caixão, ver vampire_coffin.gd).
const LAPIDE_POR_VIRADA := false

## Chamado dos Mortos (Lápides, vampire melee_base) virou 1 invocação POR VIRADA (nerf…
## ver docs/notas/towers__tower_combat.md#vampire-grave-beat-fire
func _vampire_grave_beat_fire() -> void:
	# 2026-09-16: a base do Vampiro virou o Caixão (vampire_coffin.gd) e atira
	# pelo relógio genérico; a invocação por virada está DESLIGADA. Fica o
	# corpo pra reverter se a Lápide voltar.
	if not LAPIDE_POR_VIRADA:
		return
	for cell in game.towers:
		var owner: String = game.towers[cell]
		if owner == "neutral" or cell == game.neutral_tower_cell or game.captured_towers.has(cell):
			continue
		if core._tower_slot(cell) != "melee_base" or game._hero_id_for_team(owner) != "vampire":
			continue
		if core._is_tower_disabled(cell) or game.blackout_hits(owner):
			continue
		core.vampire._vampire_grave_fire(cell, owner)

func _queue_tower_volley(cell: Vector2i, stats: Dictionary) -> void:
	var shots_per_volley := int(stats.shots)
	game.tower_pending_shot_counts[cell] = shots_per_volley
	for shot_index in range(shots_per_volley):
		game.pending_tower_shots.append({
			"cell": cell,
			"damage": int(stats.damage),
			"delay": float(shot_index) * game.TOWER_BURST_SHOT_DELAY,
			"is_last": shot_index == shots_per_volley - 1,
			"cooldown": float(stats.cooldown),
		})

## Pontua a "ameaça" de um grupo pra mira CERTEIRO (ver _tower_fire_once, case…
## ver docs/notas/towers__tower_combat.md#threat-score
func _threat_score(troop: Dictionary) -> float:
	var is_especial: bool = game.troop_system._troop_slot_of_type(str(troop.get("type", ""))) == "especial"
	var level: int = clampi(int(troop.get("visual_level", 1)), 1, 3)
	var hp: int = game.troop_system._group_total_hp(troop)
	return (1000000.0 if is_especial else 0.0) + float(level) * 10000.0 + float(hp)

func _tower_fire_once(cell: Vector2i, damage: int) -> void:
	var owner: String = game.towers.get(cell, "neutral")
	if owner == "neutral":
		return
	var slot := core._tower_slot(cell)
	var hero: String = game._hero_id_for_team(owner)
	# Torre neutra pré-colocada (game.neutral_tower_cell): é sempre o Altar do Demônio…
	# ver docs/notas/towers__tower_combat.md#bloco-9
	if game.captured_towers.has(cell):
		core.infernal._infernal_altar_fire(cell, owner)
		return
	# Altar do Demônio (infernal, melee_base): sai ANTES do despacho genérico de suporte…
	# ver docs/notas/towers__tower_combat.md#bloco-10
	if hero == "infernal" and slot == "melee_base":
		core.infernal._infernal_altar_fire(cell, owner)
		return
	# Fornalha de Ossos (infernal, melee_especial): só a rajada de borbulhas dela, NADA…
	# ver docs/notas/towers__tower_combat.md#bloco-11
	if hero == "infernal" and slot == "melee_especial":
		core.infernal._infernal_cauldron_fire(cell, owner)
		return
	if slot == "melee_base" or slot == "melee_especial":
		_tower_support_fire(cell, slot, owner)
		return
	# Especial do Vampire: Beholder, conforme o roster e a cena nomeada…
	# ver docs/notas/towers__tower_combat.md#bloco-12
	if hero == "vampire" and slot == "alcance":
		core.vampire._vampire_ranged_fire(cell, owner)
		return
	if hero == "orc" and slot == "especial":
		core.orc._orc_cave_fire(cell, owner)
		return
	# Alcance do Orc (2026-08-27): virou o Gnoll de Pedra jogando pedregulho em vez dos 2…
	# ver docs/notas/towers__tower_combat.md#bloco-13
	if hero == "orc" and slot == "alcance":
		core.orc._orc_boulder_fire(cell, owner)
		return
	if hero == "infernal" and slot == "alcance":
		core.infernal._infernal_imp_fire(cell, owner)
		return
	# Especial do Infernal: Lich no roster; a mecânica do Núcleo de Runas é
	# mantida neste módulo histórico (era do Vampire, revive corpo próximo).
	if hero == "infernal" and slot == "especial":
		core.vampire._infernal_special_fire(cell, owner)
		return
	# Slime (2026-08-26, ver slime_tower.gd): a Catapulta estoura em área em vez do tiro…
	# ver docs/notas/towers__tower_combat.md#bloco-14
	if hero == "slime" and slot == "alcance":
		core.slime._slime_catapult_fire(cell, owner)
		return
	# A Rainha não atira: a ninhada sai pela leva (SlimeTower.queen_wave/queen_tick).
	if hero == "slime" and slot == "especial":
		return
	# Religiosos (2026-09-22): o PÚLPITO e o RELICÁRIO precisam tocar o "attack"
	# da arte antes de soltar o golpe — sem isto os dois ficavam parados no
	# idle (o especial estava até dentro de _tower_support_fire, que só recebe
	# melee_base/melee_especial, e por isso nunca rodava).
	if hero == "religiosos" and slot == "alcance":
		core.religiosos._pulpit_fire(cell, owner, damage)
		return
	if hero == "religiosos" and slot == "especial":
		core.religiosos._reliquary_fire(cell, owner, damage)
		return
	# Torres "tropa + peça" (Natureza, Reino Humano): a tropa toca o ataque e
	# solta no quadro de contato — ver troop_tower.gd.
	var troop_tower: TroopTower = core.troop_towers.get(hero)
	if troop_tower != null and (slot == "alcance" or slot == "especial"):
		troop_tower.fire_ranged(cell, owner, slot, damage)
		return
	var origin: Vector2 = game._cell_to_pos(cell)
	var archetype_stats := core._tower_archetype_stats(cell)
	var enemy_indices: Array[int] = []
	for index in game.troops.size():
		var troop: Dictionary = game.troops[index]
		if troop.team == owner:
			continue
		# Alcance QUADRADO medido do footprint (ver _tower_reaches) — era um
		# círculo em pixel a partir de `origin` até a padronização 2026-08-30.
		if core._tower_reaches(cell, game.troop_system._troop_world_position(troop)):
			if not TowerVariantEffects.tower_can_target(troop, game.animation_clock):
				continue
			enemy_indices.append(index)
	# MIRA EM QUEM ANDA (ver TowerDamage.prefer_marching): vale pros quatro
	# modos de mira daqui de baixo, inclusive o "all" — quem está preso na
	# briga sai da conta enquanto houver alguém marchando no alcance.
	enemy_indices = core.dmg.prefer_marching(enemy_indices)
	if not enemy_indices.is_empty():
		# Torres de dois atiradores (hoje só a Torre_Orc_Alcance): UM goblin por rajada…
		# ver docs/notas/towers__tower_combat.md#shooter
		var shooter := core._tower_take_shooter(cell)
		var shot_origin: Vector2 = (shooter.marker as Node2D).global_position if shooter.has("marker") else origin
		# A variante pode sobrepor o alvo do arquétipo (hoje só CERTEIRO ->
		# "threat", ver TowerVariants._tower_variant_target_mode). "" = usa o
		# target_mode do arquétipo de sempre.
		var target_mode := core._tower_variant_target_mode(cell)
		if target_mode == "":
			target_mode = str(archetype_stats.get("target_mode", "nearest"))
		match target_mode:
			"all":
				# Bastião/Arcano: um tiro, todo mundo no alcance leva — cada um
				# no instante em que O SEU projétil chega (ver `on_hit` em
				# _fire_tower_projectile), não todos no disparo.
				for index in enemy_indices:
					var troop: Dictionary = game.troops[index]
					core._fire_tower_projectile(cell, shot_origin, game.troop_system._troop_world_position(troop), 0, null, core._apply_tower_hit.bind(troop, damage, cell), troop)
				core._play_tower_shooter_attack(shooter, game.troop_system._troop_world_position(game.troops[enemy_indices[0]]), core._tower_level(cell), cell)
			"highest_hp":
				# Sentinela: sempre mira a ameaça real, não o primeiro que aparece.
				var best_index := enemy_indices[0]
				for index in enemy_indices:
					if game.troop_system._group_total_hp(game.troops[index]) > game.troop_system._group_total_hp(game.troops[best_index]):
						best_index = index
				var troop: Dictionary = game.troops[best_index]
				var target_position: Vector2 = game.troop_system._troop_world_position(troop)
				core._fire_tower_projectile(cell, shot_origin, target_position, 0, null, core._apply_tower_hit.bind(troop, damage, cell), troop)
				core._play_tower_shooter_attack(shooter, target_position, core._tower_level(cell), cell)
			"threat":
				# CERTEIRO (variante da torre DISTÂNCIA): mira a MAIOR ameaça — tropa "especial"…
				# ver docs/notas/towers__tower_combat.md#best-index
				var best_index := -1
				var locked: Dictionary = game.tower_certeiro_lock.get(cell, {})
				if not locked.is_empty():
					for index in enemy_indices:
						if is_same(game.troops[index], locked):
							best_index = index
							break
				if best_index == -1:
					best_index = enemy_indices[0]
					var best_score := _threat_score(game.troops[best_index])
					for index in enemy_indices:
						var score := _threat_score(game.troops[index])
						if score > best_score:
							best_index = index
							best_score = score
					game.tower_certeiro_lock[cell] = game.troops[best_index]
				var troop: Dictionary = game.troops[best_index]
				var target_position: Vector2 = game.troop_system._troop_world_position(troop)
				core._fire_tower_projectile(cell, shot_origin, target_position, 0, null, core._apply_tower_hit.bind(troop, damage, cell), troop)
				core._play_tower_shooter_attack(shooter, target_position, core._tower_level(cell), cell)
			_:
				# Brutamontes (e fallback): o mais próximo, com stagger se o
				# arquétipo tiver a flag.
				var nearest_index := enemy_indices[0]
				var nearest_distance := origin.distance_to(game.troop_system._troop_world_position(game.troops[nearest_index]))
				for index in enemy_indices:
					var distance := origin.distance_to(game.troop_system._troop_world_position(game.troops[index]))
					if distance < nearest_distance:
						nearest_index = index
						nearest_distance = distance
				var troop: Dictionary = game.troops[nearest_index]
				var target_position: Vector2 = game.troop_system._troop_world_position(troop)
				var hit := core._apply_tower_hit_stagger.bind(troop, damage, cell) if bool(archetype_stats.get("stagger", false)) else core._apply_tower_hit.bind(troop, damage, cell)
				core._fire_tower_projectile(cell, shot_origin, target_position, 0, null, hit, troop)
				core._play_tower_shooter_attack(shooter, target_position, core._tower_level(cell), cell)
	# A limpeza dos mortos mudou de lugar junto com o dano: quem morre agora
	# morre na COLISÃO, depois desta função já ter voltado — cada `on_hit`
	# chama _purge_dead_troops por conta própria.


## `buffs_only` (2026-08-30): estamos no APAGÃO TOTAL.
## ver docs/notas/towers__tower_combat.md#tower-support-fire
func _tower_support_fire(cell: Vector2i, slot: String, owner: String) -> void:
	var hero: String = game._hero_id_for_team(owner)
	var buffs_only: bool = game.blackout_hits(owner)
	# Lápide (invoca zumbi + golpe) e Névoa (dano em área): são rajada, não
	# buff — no apagão simplesmente não saem.
	if hero == "vampire" and (slot == "melee_base" or slot == "melee_especial"):
		if buffs_only:
			return
		if slot == "melee_base":
			# Caixão (2026-09-16): tampa abre e sai um morcego, ver vampire_coffin.gd.
			core.vampire.coffin.fire(cell, owner)
		else:
			core.vampire._vampire_mist_fire(cell, owner)
		return
	if hero == "orc" and slot == "melee_base":
		# Bastião do Orc (2026-09-02): escudo(s) ricocheteiam nos inimigos + armor no aliado…
		# ver docs/notas/towers__tower_combat.md#bloco-18
		if buffs_only:
			return
		core.orc._orc_bastion_fire(cell, owner)
		return
	# Religiosos (2026-09-22, ver religiosos_tower.gd): sino e vela são dano
	# (calam no apagão); a Absolvição do Relicário é cura, então passa.
	if hero == "religiosos" and slot == "melee_base":
		if not buffs_only:
			core.religiosos._bell_fire(cell, owner)
		return
	if hero == "religiosos" and slot == "melee_especial":
		if not buffs_only:
			core.religiosos._candle_fire(cell, owner)
		return
	# Torres "tropa + peça" (Natureza, Reino Humano): porrada e elite são dano
	# (calam no apagão), como o sino e a vela — ver troop_tower.gd.
	var troop_tower: TroopTower = core.troop_towers.get(hero)
	if troop_tower != null:
		if not buffs_only:
			troop_tower.fire_melee(cell, owner, slot)
		return
	# Poça (área de gosma no inimigo) e Cuspidor (dano + ácido) do Slime: nenhum
	# dos dois é buff, então também calam no apagão.
	if hero == "slime" and (slot == "melee_base" or slot == "melee_especial"):
		if buffs_only:
			return
		if slot == "melee_base":
			core.slime._slime_pool_fire(cell, owner)
		else:
			core.slime._slime_acid_fire(cell, owner)
		return
	var origin: Vector2 = game._cell_to_pos(cell)
	var archetype_stats := core._tower_archetype_stats(cell)
	var support_stats: Dictionary = game.TOWER_SUPPORT_STATS.get(slot, {}).get(core._tower_level(cell), {})
	var ally_indices: Array[int] = []
	for index in game.troops.size():
		var troop: Dictionary = game.troops[index]
		if troop.team != owner:
			continue
		if core._tower_reaches(cell, game.troop_system._troop_world_position(troop)):
			ally_indices.append(index)
	var orc_weapon_charge := hero == "orc" and slot == "melee_especial"
	# O soco do Brutamontes é dano, independente do buff — por isso roda antes do…
	# ver docs/notas/towers__tower_combat.md#bloco-19
	if orc_weapon_charge and not buffs_only:
		core.orc._orc_brute_punch(cell, origin, owner)
	if ally_indices.is_empty() and not orc_weapon_charge:
		return
	var buff_targets := ally_indices
	var weapon_level := core._tower_level(cell)
	var orc_charge_stats: Dictionary = game.ORC_WEAPON_CHARGE_STATS.get(weapon_level, game.ORC_WEAPON_CHARGE_STATS[1])
	if orc_weapon_charge:
		var new_targets: Array[int] = ally_indices.filter(func(index): return core.support._troop_weapon_source_level(game.troops[index], cell) == 0)
		var upgrade_targets: Array[int] = []
		for index in game.troops.size():
			var troop: Dictionary = game.troops[index]
			if str(troop.get("team", "")) != owner:
				continue
			var source_level := core.support._troop_weapon_source_level(troop, cell)
			if source_level > 0 and source_level < weapon_level:
				upgrade_targets.append(index)
		new_targets = core.orc._orc_weapon_charge_targets(origin, new_targets, int(orc_charge_stats.get("charges", 1)))
		upgrade_targets = core.orc._orc_weapon_charge_targets(origin, upgrade_targets, upgrade_targets.size())
		buff_targets = new_targets
		buff_targets.append_array(upgrade_targets)
	elif str(archetype_stats.get("target_mode", "all")) == "nearest":
		buff_targets = [core.support._pick_round_robin_ally(cell, buff_targets)]
	for index in buff_targets:
		var troop: Dictionary = game.troops[index]
		if slot == "melee_base":
			core.support._apply_armor_buff(troop, support_stats, cell)
		elif orc_weapon_charge:
			# Equipa/atualiza antes do bônus, assim não há espada invisível.
			if core.support._attach_weapon_effect_node(troop, cell, weapon_level):
				core.support._apply_weapon_buff(troop, orc_charge_stats, cell, true)
		else:
			core.support._apply_weapon_buff(troop, support_stats, cell)
		game.troops[index] = troop
		var ally_position: Vector2 = game.troop_system._troop_world_position(troop)
		if slot == "melee_base":
			# No apagão o escudo veste o aliado e para ali: ricochete é dano,
			# e dano é o que o apagão cala.
			var ricochet := Callable() if buffs_only else Callable(core.support, "_ricochet_shield_at_enemy").bind(cell, origin, ally_position, support_stats)
			core.support._fire_shield_projectile(cell, origin, ally_position, true, ricochet, null, troop)
		else:
			# Upgrades Orc já concedidos persistem fora do alcance; não desenha
			# um projétil atravessando o mapa para uma atualização remota.
			if not orc_weapon_charge or core._tower_reaches(cell, ally_position):
				core._fire_tower_projectile(cell, origin, ally_position, 0, null, Callable(), troop)

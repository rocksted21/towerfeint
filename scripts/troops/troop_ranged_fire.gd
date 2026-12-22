extends RefCounted
class_name TroopRangedFire
const PenanceCross = preload("res://scripts/troops/penance_cross.gd")

## troop_ranged_fire.gd — o disparo à distância genérico de tropa e a
## CHEGADA do projétil, tirados de troop_combat.gd no split de 2026-08-31 (o
## arquivo tinha passado de 2600 linhas). Aqui mora: o atraso de frame do
## rojão (Diabrete nível 1/2), o ciclo "voando" do Diabrete nível 3, o corpo
## único de disparo (_fire_ranged_shot_now), a cena de tiro por nível do
## ver docs/notas/troops__troop_ranged_fire.md#cabecalho

## Recuo real do Diabrete depois de cada tiro (ver "recoil_grids"/ "recoil_trigger" em…
## ver docs/notas/troops__troop_ranged_fire.md#imp-recoil-slide-duration
const IMP_RECOIL_SLIDE_DURATION := 0.18

## Nível mínimo do Diabrete pro ataque voador (ver "imp_flying" em
## _troops_fight) — só o 3 merece o espetáculo; 1 e 2 continuam com o rojão
## comum (só o frame de saída muda, ver "imp" em TROOP_ATTACK_IMPACT_FRAMES).
const IMP_FLIGHT_MIN_LEVEL := 3

## Duração do ciclo da animação "voando" pro jogo (ver "imp_flying" e…
## ver docs/notas/troops__troop_ranged_fire.md#imp-flight-cycle-duration
const IMP_FLIGHT_CYCLE_DURATION := 8.0 / 15.0

## Zona de explosão do ataque voador (nível 3) — pedido do usuário 2026-08-25.
## ver docs/notas/troops__troop_ranged_fire.md#imp-impact-zone-radius
const IMP_IMPACT_ZONE_RADIUS := 1.2
const IMP_IMPACT_ZONE_DAMAGE := 1

var game: Node2D
var ts: TroopSystem

func _init(match_node: Node2D, troop_system: TroopSystem) -> void:
	game = match_node
	ts = troop_system


func _apply_shot_recoil(troop: Dictionary) -> void:
	var stats := ts.combat._troop_stats(troop)
	var recoil_grids := float(stats.get("recoil_grids", 0.0))
	if recoil_grids <= 0.0:
		return
	if ts.combat._nearest_enemy_index_at(troop, float(stats.get("recoil_trigger", 0.0))) < 0:
		return
	# back_dir é o OPOSTO do avanço do próprio time (azul avança +x, vermelho
	# -x) — mesma convenção dos outros empurrões do jogo.
	var back_dir := -1.0 if troop.team == "blue" else 1.0
	troop["knockback_started"] = game.animation_clock
	troop["knockback_from_x"] = float(troop.x)
	troop["knockback_target_x"] = clampf(float(troop.x) + back_dir * recoil_grids, 0.0, float(game.COLS))
	troop["knockback_duration"] = IMP_RECOIL_SLIDE_DURATION
	ts.combat._spawn_imp_recoil_puff(ts._troop_world_position(troop))


## Disparo com atraso de frame (ver "ranged_fire_at" em _troops_fight, pedido do…
## ver docs/notas/troops__troop_ranged_fire.md#resolve-pending-ranged-fires
func _resolve_pending_ranged_fires() -> void:
	for index in game.troops.size():
		var troop: Dictionary = game.troops[index]
		var fire_at := float(troop.get("ranged_fire_at", -1.0))
		if fire_at < 0.0 or game.animation_clock < fire_at:
			continue
		troop["ranged_fire_at"] = -1.0
		# Cena diferente pra este disparo (hoje só o ataque voador do Diabrete nível 3, ver…
		# ver docs/notas/troops__troop_ranged_fire.md#scene-override
		var scene_override: PackedScene = troop.get("ranged_projectile_override", null)
		troop["ranged_projectile_override"] = null
		game.troops[index] = troop
		_fire_ranged_shot_now(index, scene_override)


## Estado voador do Diabrete nível 3 (ver "imp_flying"/"imp_flying_started" em…
## ver docs/notas/troops__troop_ranged_fire.md#resolve-pending-imp-flights
func _resolve_pending_imp_flights() -> void:
	for index in game.troops.size():
		var troop: Dictionary = game.troops[index]
		if not bool(troop.get("imp_flying", false)):
			continue
		if ts.combat._group_count(troop) <= 0:
			troop["imp_flying"] = false
			game.troops[index] = troop
			continue
		var elapsed := float(game.animation_clock) - float(troop.get("imp_flying_started", game.animation_clock))
		if elapsed < IMP_FLIGHT_CYCLE_DURATION:
			continue
		troop["imp_flying"] = false
		troop["imp_landed_at"] = game.animation_clock
		troop.attack_started = game.animation_clock
		var fire_delay := ts.combat._troop_attack_impact_delay(troop)
		if is_zero_approx(fire_delay):
			game.troops[index] = troop
			_fire_ranged_shot_now(index, game.IMP_SPECIAL_PROJECTILE_SCENE)
			continue
		# Guardado no Dictionary, não passado direto: quem de fato dispara é…
		# ver docs/notas/troops__troop_ranged_fire.md#bloco-8
		troop["ranged_fire_at"] = game.animation_clock + fire_delay
		troop["ranged_projectile_override"] = game.IMP_SPECIAL_PROJECTILE_SCENE
		game.troops[index] = troop


## Corpo de verdade de um disparo à distância genérico — reaproveitado pelos dois…
## ver docs/notas/troops__troop_ranged_fire.md#fire-ranged-shot-now
func _fire_ranged_shot_now(attacker_index: int, scene_override: PackedScene = null) -> void:
	if attacker_index < 0 or attacker_index >= game.troops.size():
		return
	var troop: Dictionary = game.troops[attacker_index]
	if ts.combat._group_count(troop) <= 0:
		return
	# COBERTURA (ver TOWER_VARIANTS.alcance.cobertura): um tiro sim, um não vai
	# no ALIADO da frente em vez do inimigo. A vez do aliado só é gasta quando
	# existe alguém na frente pra blindar — sem ninguém, o tiro segue normal no
	# inimigo e a vez fica guardada pro próximo.
	if bool(troop.get("variant_cover", false)):
		if bool(troop.get("cover_shot_last", false)):
			troop["cover_shot_last"] = false
		else:
			var cover_ally := _cover_shield_target(troop)
			if not cover_ally.is_empty():
				troop["cover_shot_last"] = true
				_fire_cover_shot(troop, cover_ally)
				return
	var enemy_index := ts.combat._attack_target_index(attacker_index)
	if enemy_index < 0:
		return
	var enemy: Dictionary = game.troops[enemy_index]
	_fire_ranged_shot(troop, enemy, enemy_index, scene_override)


## Disparo com atacante e alvo explícitos; também atende o corpo temporário do Eco.
func _fire_ranged_shot(troop: Dictionary, enemy: Dictionary, enemy_index: int, scene_override: PackedScene = null) -> void:
	if ts._group_count(troop) <= 0 or ts._group_count(enemy) <= 0:
		return
	# Diabrete tem voz própria pro tiro (ver AudioManager.play_imp_rojao_shot,
	# pedido do usuário 2026-08-25) — o resto das tropas continua no Ataque
	# genérico de sempre.
	if str(troop.get("type", "")) == "imp":
		AudioManager.play_imp_rojao_shot()
	else:
		AudioManager.play_troop_attack(str(troop.type), str(troop.team))
	var ranged_damage := ts.combat._troop_damage_roll(troop, enemy)
	# Penitência do Monge também pertence ao Padre Religioso: golpes recebidos
	# carregam o próximo disparo, que consome a carga e causa dano multiplicado.
	var penance: Dictionary = MonkPenance.strike(troop, ts.combat._troop_stats(troop), ranged_damage)
	ranged_damage = float(penance["damage"])
	if bool(penance.get("consecrated", false)):
		ts.abilities.religious_leader.empowered_shot(troop, enemy, _resolve_ranged_impact.bind(troop, enemy, enemy_index, ranged_damage))
		_apply_shot_recoil(troop)
		return
	# Cena por NÍVEL do Slime à Distância/Chefe (2026-08-30) — os sprites de cada nível…
	# ver docs/notas/troops__troop_ranged_fire.md#bloco-10
	if scene_override == null:
		scene_override = _slime_ranged_projectile_override(troop)
	# Todo o pacote de IMPACTO (dano, suga-vida, poça de gosma, zona de explosão do…
	# ver docs/notas/troops__troop_ranged_fire.md#bloco-11
	var impact := _resolve_ranged_impact.bind(troop, enemy, enemy_index, ranged_damage)
	# Padre com a Penitência cheia: a CRUZ DE LUZ sai quando o tiro CHEGA, não quando sai.
	if bool(penance.get("big", false)):
		impact = _resolve_penance_impact.bind(troop, enemy, enemy_index, ranged_damage)
	ts._fire_beholder_projectiles(troop, enemy, scene_override, impact)
	# NINHADA do Slime Chefe (2026-09-05, ver slime_boss_spit.gd): o tiro acima já é UM…
	# ver docs/notas/troops__troop_ranged_fire.md#bloco-12
	ts.abilities.boss_spit.fire_extra_spawnlings(troop, enemy, ranged_damage)
	_apply_shot_recoil(troop)


## Cena do tiro por NÍVEL do Slime à Distância (gelo/elétrico/sangue) e do Chefe…
## ver docs/notas/troops__troop_ranged_fire.md#slime-ranged-projectile-override
func _slime_ranged_projectile_override(troop: Dictionary) -> PackedScene:
	var level := int(troop.get("visual_level", 1))
	match str(troop.get("type", "")):
		"slime_ranged":
			match level:
				2:
					return game.SLIME_RANGED_LIGHTNING_SCENE
				3:
					# "sangue": não é mais uma cusparada, é uma MORDIDA que viaja — pedido do usuário…
					# ver docs/notas/troops__troop_ranged_fire.md#bloco-14
					return game.SLIME_RANGED_BITE_SCENE
		"slime_boss":
			# NÍVEL NENHUM cai fora daqui desde 2026-09-05: o Chefe cospe FILHOTE (a mesma cena…
			# ver docs/notas/troops__troop_ranged_fire.md#bloco-15
			return ts.abilities.boss_spit.projectile_scene_for(troop)
	return null


## Tiro da Penitência chegando: o impacto normal + a CRUZ DE LUZ na vítima (ver penance_cross.gd).
func _resolve_penance_impact(attacker: Dictionary, enemy: Dictionary, enemy_index: int, damage: float) -> Dictionary:
	if ts.combat._group_count(enemy) > 0:
		PenanceCross.spawn(game, ts._troop_world_position(enemy))
	return _resolve_ranged_impact(attacker, enemy, enemy_index, damage)


## Chegada de um disparo à distância: o golpe cheio no alvo mirado + os efeitos que…
## ver docs/notas/troops__troop_ranged_fire.md#resolve-ranged-impact
func _resolve_ranged_impact(attacker: Dictionary, enemy: Dictionary, enemy_index: int, damage: float) -> Dictionary:
	if ts.combat._group_count(enemy) <= 0:
		# A skill do Beholder não é cancelada porque o alvo primário morreu
		# durante o voo/feixe: a explosão ainda acontece no snapshot da posição
		# travada, sem transformar outro inimigo no novo centro.
		if str(attacker.get("type", "")) == "beholder_vampire":
			_resolve_beholder_vampire_fireball(attacker, enemy, enemy_index)
		return {}
	ts.combat._land_weapon_attack(attacker, enemy)
	ts.combat._damage_group(enemy, damage, true, DamageNumbers.KIND_HIT, attacker)
	if game.war_hero != null:
		game.war_hero.note_blow(attacker, enemy, true)
	ts.combat._apply_lifesteal(attacker, damage)
	# Fogo de quem tem "burn_damage" (ver troop_registry.gd) — mesma função
	# do golpe corpo a corpo, agora genérica pros dois (Diabrete inclusive).
	ts.combat._apply_attack_burn(attacker, enemy)
	# Poça de gosma em área (ver TroopAbilities._splash_goo_at_target). Só quem
	# carrega "goo_duration" chega aqui — a Cusparada do Slime à Distância virou
	# o QUIQUE logo abaixo em 2026-09-05, e a variante ATOLEIRO saiu em
	# 2026-09-18.
	ts._splash_goo_at_target(attacker, enemy_index)
	# QUIQUE do Slime à Distância (ver slime_ricochet.gd): o alvo mirado acabou de levar…
	# ver docs/notas/troops__troop_ranged_fire.md#bloco-17
	ts.abilities.ricochet.start_chain(attacker, enemy, damage, _slime_ranged_projectile_override(attacker))
	var ricochet: Dictionary = {}
	if bool(attacker.get("variant_ricochet", false)):
		ricochet = _resolve_variant_ricochet(attacker, enemy, damage)
	# Golpe cheio de sempre já saiu acima — daqui pra baixo é só o EXTRA do Diabrete…
	# ver docs/notas/troops__troop_ranged_fire.md#bloco-18
	if str(attacker.get("type", "")) == "imp" and int(attacker.get("visual_level", 1)) >= IMP_FLIGHT_MIN_LEVEL:
		_resolve_imp_impact_zone(attacker, enemy_index)
	if str(attacker.get("type", "")) == "beholder_vampire":
		_resolve_beholder_vampire_fireball(attacker, enemy, enemy_index)
	return ricochet


## Teto de cargas de escudo que a COBERTURA empilha num aliado: ela renova a
## proteção, não vira uma pilha de vidas extras.
const COVER_SHIELD_MAX_STACKS := 2

## Quem a COBERTURA blinda: o aliado vivo mais PRÓXIMO à frente dela, dentro da
## própria faixa (no campo largo o escudo não atravessa o grid — quem está na
## outra metade não é a linha de frente dela). {} quando não há ninguém.
## ver docs/notas/troops__troop_ranged_fire.md#cover-shield-target
func _cover_shield_target(troop: Dictionary) -> Dictionary:
	for ally in ts._allies_ahead(troop, 3):
		if not bool(game.wide_central_lane) or TroopBandLock.same_grid(game, troop, ally, ts):
			return ally
	return {}


## O disparo de COBERTURA: mesmo projétil de sempre, só que mirado no aliado —
## não causa dano nenhum, deixa uma carga de escudo (a mesma do Escudo de Pedra,
## ver TroopCombatDamage._apply_armor_defense: engole um golpe INTEIRO).
func _fire_cover_shot(attacker: Dictionary, ally: Dictionary) -> void:
	if ts.combat._group_count(attacker) <= 0 or ts.combat._group_count(ally) <= 0:
		return
	AudioManager.play_troop_attack(str(attacker.type), str(attacker.team))
	ts._fire_beholder_projectiles(attacker, ally, null, _resolve_cover_hit.bind(attacker, ally))
	_apply_shot_recoil(attacker)


func _resolve_cover_hit(attacker: Dictionary, ally: Dictionary) -> void:
	if ts.combat._group_count(ally) <= 0:
		return
	var granted := maxi(int(attacker.get("variant_cover_shield_stacks", 1)), 1)
	var shield := ts._troop_buff_entry(ally, "shield")
	shield["stacks"] = mini(int(shield.get("stacks", 0)) + granted, COVER_SHIELD_MAX_STACKS)


func _fire_cross_lane_support_shot(attacker: Dictionary, target: Dictionary) -> void:
	if ts.combat._group_count(attacker) <= 0 or ts.combat._group_count(target) <= 0:
		return
	AudioManager.play_troop_attack(str(attacker.type), str(attacker.team))
	var damage := ts.combat._troop_damage_roll(attacker, target) * float(attacker.get("variant_support_damage_mult", 0.65))
	ts._fire_beholder_projectiles(attacker, target, null, _resolve_cross_lane_support_hit.bind(attacker, target, damage))


func _resolve_cross_lane_support_hit(attacker: Dictionary, target: Dictionary, damage: float) -> void:
	if ts.combat._group_count(target) <= 0:
		return
	ts.combat._land_weapon_attack(attacker, target)
	ts.combat._damage_group(target, damage, true, DamageNumbers.KIND_HIT, attacker)
	ts.combat._apply_lifesteal(attacker, damage)
	var duration := float(attacker.get("variant_support_buff_duration", 1.5))
	var speed := float(attacker.get("variant_support_attack_speed", 1.2))
	var target_grid := TroopBandLock.grid_index(game, target, ts)
	for index in game.troops.size():
		var ally: Dictionary = game.troops[index]
		if ally.team != attacker.team or ts.combat._group_count(ally) <= 0:
			continue
		if int(ally.get("lane", -1)) != int(target.get("lane", -1)):
			continue
		if TroopBandLock.grid_index(game, ally, ts) != target_grid:
			continue
		ally["cross_lane_attack_speed_until"] = game.animation_clock + duration
		ally["cross_lane_attack_speed"] = maxf(float(ally.get("cross_lane_attack_speed", 1.0)), speed)
		game.troops[index] = ally


## Destino extra do build RICOCHETE, escolhido somente depois do primeiro impacto.
## ver docs/notas/troops__troop_ranged_fire.md#resolve-variant-ricochet
func _resolve_variant_ricochet(attacker: Dictionary, first_target: Dictionary, damage: float, apply_lifesteal: bool = true) -> Dictionary:
	# O alvo inicial pode ter acabado de morrer com este impacto. Ainda assim,
	# sua posição define de onde o projétil salta para a outra lane.
	if ts.combat._group_count(attacker) <= 0 or first_target.is_empty():
		return {}
	var first_grid := TroopBandLock.grid_index(game, first_target, ts)
	var best: Dictionary = {}
	var best_distance := INF
	for candidate in game.troops:
		if candidate.team == attacker.team or ts.combat._group_count(candidate) <= 0:
			continue
		if str(candidate.get("outro", "")) != "":
			continue
		# Em faixa larga, quica para o sub-trilho oposto da mesma lane. Nos
		# mapas normais, usa outra lane lógica. O primeiro tiro continua usando
		# o alvo normal da tropa; só o impacto pode cruzar de faixa.
		if bool(game.wide_central_lane):
			if int(candidate.get("lane", -1)) != int(first_target.get("lane", -1)):
				continue
			if TroopBandLock.grid_index(game, candidate, ts) == first_grid:
				continue
		elif int(candidate.get("lane", -1)) == int(first_target.get("lane", -1)):
			continue
		if is_same(candidate, first_target):
			continue
		var distance := ts._combat_distance(first_target, candidate)
		if distance < best_distance:
			best_distance = distance
			best = candidate
	if best.is_empty():
		return {}
	var ricochet_damage := damage * float(attacker.get("variant_ricochet_damage_mult", 0.65))
	# A chegada do primeiro projétil devolve este destino ao lançador genérico,
	# que redireciona O MESMO nó para a outra grid antes de tocar o impacto final.
	# Assim um projétil cravável, como a lança do Orc, só fixa no segundo alvo.
	return {
		"target": best,
		"on_hit": _apply_ranged_hit.bind(attacker, best, ricochet_damage, apply_lifesteal),
	}


## O golpe simples de um disparo (dano + suga-vida), pros ataques à distância
## que não têm efeito de área nenhum pendurado. Mesmo contrato do
## _resolve_ranged_impact acima: roda na COLISÃO, não no disparo.
func _apply_ranged_hit(attacker: Dictionary, enemy: Dictionary, damage: float, apply_lifesteal: bool = true) -> void:
	if ts.combat._group_count(enemy) <= 0:
		return
	ts.combat._land_weapon_attack(attacker, enemy)
	ts.combat._damage_group(enemy, damage, true, DamageNumbers.KIND_HIT, attacker)
	if game.war_hero != null:
		game.war_hero.note_blow(attacker, enemy, true)
	if apply_lifesteal:
		ts.combat._apply_lifesteal(attacker, damage)
	ts.combat._apply_attack_burn(attacker, enemy)


func _resolve_imp_impact_zone(troop: Dictionary, target_index: int) -> void:
	if target_index < 0 or target_index >= game.troops.size():
		return
	var target: Dictionary = game.troops[target_index]
	for other_index in game.troops.size():
		if other_index == target_index:
			continue
		var other: Dictionary = game.troops[other_index]
		if ts.combat._group_count(other) <= 0 or other.team == troop.team or not ts.combat._shares_combat_band(troop, other):
			continue
		if ts.combat._combat_distance(target, other) > IMP_IMPACT_ZONE_RADIUS:
			continue
		ts.combat._damage_group(other, IMP_IMPACT_ZONE_DAMAGE, true, DamageNumbers.KIND_HIT, troop)
		game.troops[other_index] = other


## Bola de fogo do Beholder do Vampire (ver "fireball_*" em troop_registry.gd).
## ver docs/notas/troops__troop_ranged_fire.md#resolve-beholder-vampire-fireball
func _resolve_beholder_vampire_fireball(troop: Dictionary, target: Dictionary, _target_index: int) -> void:
	var stats := ts.combat._troop_stats(troop)
	var radius := float(stats.get("fireball_radius", 0.0))
	var burn_damage := int(stats.get("fireball_burn_damage", 0))
	var burn_duration := float(stats.get("fireball_burn_duration", 0.0))
	if radius <= 0.0 or burn_damage <= 0 or burn_duration <= 0.0:
		return
	if target.is_empty():
		return
	# Estoura visualmente onde o tiro caiu mesmo se o alvo mirado morreu no golpe cheio…
	# ver docs/notas/troops__troop_ranged_fire.md#bloco-20
	ts.combat._spawn_beholder_fireball_burst(ts._troop_world_position(target))
	var live_target_index := -1
	for candidate_index in game.troops.size():
		var candidate: Dictionary = game.troops[candidate_index]
		if is_same(candidate, target) or (candidate.has("combat_debug_id") and target.has("combat_debug_id") and candidate.get("combat_debug_id") == target.get("combat_debug_id")):
			live_target_index = candidate_index
			break
	if ts.combat._group_count(target) > 0 and live_target_index >= 0:
		ts.combat._apply_burn(target, burn_duration, burn_damage, true)
		game.troops[live_target_index] = target
	for other_index in game.troops.size():
		var other: Dictionary = game.troops[other_index]
		if ts.combat._group_count(other) <= 0 or other.team == troop.team or not ts.combat._shares_combat_band(troop, other):
			continue
		if is_same(other, target) or (other.has("combat_debug_id") and target.has("combat_debug_id") and other.get("combat_debug_id") == target.get("combat_debug_id")):
			continue
		if ts.combat._combat_distance(target, other) > radius:
			continue
		ts.combat._apply_burn(other, burn_duration, burn_damage, true)
		game.troops[other_index] = other

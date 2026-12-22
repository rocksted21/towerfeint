extends RefCounted
class_name TroopCombat
const PenanceCross = preload("res://scripts/troops/penance_cross.gd")
## Espinho da CASCA (skill da Natureza). ver docs/notas/heroes__hero_skill_bark.md#espinho
const BarkThorns = preload("res://scripts/troops/bark_thorns.gd")

## troop_combat.gd — bloco de COMBATE tirado de troop_system.gd no split de
## 2026-08-22 (o arquivo tinha passado de 1900 linhas). Aqui mora tudo que
## decide QUEM luta com QUEM, quando o golpe sai, quanto dano rola, e aplica
## esse dano/buff/status/morte no Dictionary da tropa. Ataques ESPECIAIS de
## verdade (Lich, Beholder, Cobra do Vampiro, splash do Gnoll) moraram pra
## ver docs/notas/troops__troop_combat.md#cabecalho
const LICH_SKILL_ROTATION := ["missile", "fire_pillar"]
const CROSS_LANE_SUPPORT_IMPACT_FRAME := 4
## Respiro depois que a skill termina de sair de verdade (ver "lich_busy_until" mais…
## ver docs/notas/troops__troop_combat.md#lich-busy-idle-after
const LICH_BUSY_IDLE_AFTER := 0.5
const TroopRamPush = preload("res://scripts/troops/troop_ram_push.gd")

var game: Node2D
var ts: TroopSystem
## VFX puros de golpe/status (instanciar cena + add_child), extraídos em
## 2026-08-31 — ver troop_combat_vfx.gd. As funções `_spawn_*` abaixo viraram
## repasse de 1 linha pra cá.
var vfx: TroopCombatVfx
## Animação sincronizada da espada persistente da Elite do Orc.
var weapon_smash: TroopCombatWeaponSmash
## Disparo à distância genérico de tropa + chegada do projétil, extraídos em
## 2026-08-31 — ver troop_ranged_fire.gd. As 6 funções que _troops_fight
## ainda chama viraram repasse de 1 linha abaixo.
var ranged_fire: TroopRangedFire
var war_echo: TroopWarEcho
## Núcleo de dano (rolagem final, defesa %, desvio pro Chefe Slime, suga-vida, cura de…
## ver docs/notas/troops__troop_combat.md#dmg-core
var dmg_core: TroopCombatDamage
## Fogo/DOT (status "queimando": acender/empilhar/estourar/espalhar/estender…
## ver docs/notas/troops__troop_combat.md#fire
var fire: TroopCombatFire
## ESPAÇAMENTO DOS GOLPES no tempo (2026-09-07, queda de FPS na fase de combate) — ver…
## ver docs/notas/troops__troop_combat.md#stagger
var stagger: TroopAttackStagger
var targeting: TroopTargeting
var reach: TroopReach
var status: TroopStatus
var numbers: TroopNumbers
var rack: TroopWeaponRack
## FAÍSCA DE TODO HIT (2026-09-18, ver troop_hit_vfx.gd) — só porrada e elite.
var hit_vfx: TroopHitVfx
## Novos alvos do Vigia são buscados a 10 Hz. A animação do suporte e seu
## disparo pendente são resolvidos a cada frame, sem repetir a busca O(n²).
var _next_cross_lane_support_scan_at := 0.0
## Mesma ideia pra AMARRA da FALANGE (ver troop_phalanx_aura.gd): descobrir qual
## é a falange viva de cada lane custa uma varredura, e o dano não pode varrer
## nada. O mapa {"time|lane": tropa} é refeito a 2 Hz e lido O(1) no golpe.
var _next_phalanx_scan_at := 0.0
var phalanx_by_lane := {}
var debug_probe: CombatDebugProbe

func _init(match_node: Node2D, troop_system: TroopSystem) -> void:
	game = match_node
	ts = troop_system
	vfx = TroopCombatVfx.new(match_node)
	hit_vfx = TroopHitVfx.new(match_node)
	weapon_smash = TroopCombatWeaponSmash.new(match_node, troop_system)
	ranged_fire = TroopRangedFire.new(match_node, troop_system)
	war_echo = TroopWarEcho.new(match_node, troop_system)
	dmg_core = TroopCombatDamage.new(match_node, troop_system, self)
	fire = TroopCombatFire.new(match_node, troop_system, self)
	stagger = TroopAttackStagger.new()
	targeting = TroopTargeting.new(match_node, troop_system, self)
	reach = TroopReach.new(match_node, troop_system, self)
	status = TroopStatus.new(match_node, troop_system, self)
	numbers = TroopNumbers.new(match_node, troop_system, self)
	rack = TroopWeaponRack.new(match_node, troop_system, self)
	debug_probe = CombatDebugProbe.new(match_node, self)


func _troops_fight(delta: float) -> void:
	var profiling: bool = MatchLoopProfiler.active and game.match_loop != null
	# Impactos de torre podem ter enfileirado efeitos de morte depois do passo
	# anterior. Resolva-os antes de qualquer nova decisão de campo.
	ts._resolve_pending_end_of_turn_effects()
	var profile_start: int = game.match_loop.prof.now() if profiling else 0
	# Teto de golpes DESTE quadro (ver troop_attack_stagger.gd). Tem que vir
	# antes de qualquer coisa que possa disparar golpe.
	stagger.begin_frame()
	TroopAttackStagger.frame_delta = delta
	targeting.begin_frame()
	# PAREAMENTO (ver troop_pairing.gd): comparação de relógio; varre a 2 Hz ou por evento.
	ts.pairing.tick()
	debug_probe.begin_frame()
	if profiling:
		game.match_loop.prof.add("fight:setup", profile_start)
	profile_start = game.match_loop.prof.now() if profiling else 0
	status._tick_burning_troops()
	status._tick_goo_troops()
	status._tick_vampire_blood_bond(delta)
	if profiling:
		game.match_loop.prof.add("fight:status", profile_start)
	profile_start = game.match_loop.prof.now() if profiling else 0
	var religious_profile_start: int = game.match_loop.prof.now() if profiling else 0
	ts.abilities.religious_leader.tick()
	if profiling:
		game.match_loop.prof.add("fight:religious_skills", religious_profile_start)
	_resolve_pending_melee_impacts()
	ts._resolve_pending_casts()
	ts._resolve_pending_lich_fires()
	_resolve_pending_ranged_fires()
	_resolve_pending_imp_flights()
	_resolve_cross_lane_support()
	# FALANGE (ver troop_phalanx_aura.gd): quem é a falange de cada lane, a 2 Hz.
	if game.animation_clock >= _next_phalanx_scan_at:
		_next_phalanx_scan_at = game.animation_clock + TroopPhalanxAura.SCAN_INTERVAL
		phalanx_by_lane = TroopPhalanxAura.scan(game, ts)
	# Sucção do Slime Chefe (ver slime_boss_suction.gd): abre a boca, puxa os
	# corpos em volta e cospe de volta. Um passo por frame, no mesmo lugar dos
	# outros resolvedores pendentes acima.
	ts.abilities.suction.tick()
	if profiling:
		game.match_loop.prof.add("fight:pending", profile_start)
	profile_start = game.match_loop.prof.now() if profiling else 0
	for index in game.troops.size():
		var troop: Dictionary = game.troops[index]
		if numbers._group_count(troop) <= 0:
			continue
		# TORRE MARCHANDO (ver TowerMarch): quem bate é a torre, não a sombra.
		# MAESTRO a caminho da torre inimiga (ver HeroMaestro.walks_through):
		# atravessa sem brigar; o golpe dele é calar a torre, não a linha.
		if TowerMarch.is_walker(troop) or HeroMaestro.passes_by(troop):
			debug_probe.note_combat_hold(troop, "marcha de torre/heroi atravessando")
			continue
		if str(troop.get("intro", "")) == "reviving":
			debug_probe.note_combat_hold(troop, "revivendo")
			# Ainda "saindo da terra" — não briga (ver ts._move_troops).
			_arm_attack_clock(troop)
			game.troops[index] = troop
			continue
		if str(troop.get("outro", "")) == "entering_cave":
			debug_probe.note_combat_hold(troop, "entrando na caverna")
			# Sendo puxado pra dentro da caverna — não briga (ver ts._move_troops).
			_arm_attack_clock(troop)
			game.troops[index] = troop
			continue
		if str(troop.get("outro", "")) == SlimeBossSuction.SUCKED_OUTRO:
			debug_probe.note_combat_hold(troop, "sugada pelo Chefe Slime")
			# Deslizando pra dentro da boca do Slime Chefe — não briga, mesma
			# regra da caverna acima (ver slime_boss_suction.gd).
			_arm_attack_clock(troop)
			game.troops[index] = troop
			continue
		if SlimeBossSuction.is_sucking(troop, float(game.animation_clock)):
			debug_probe.note_combat_hold(troop, "sucção em andamento")
			# O PRÓPRIO Chefe, de boca aberta: a sucção ocupa o gesto de ataque inteiro (a…
			# ver docs/notas/troops__troop_combat.md#bloco-7
			_arm_attack_clock(troop)
			game.troops[index] = troop
			continue
		status._prune_expired_status(troop)
		# HIT STOP (ver TroopHitStop): congelada, não bate. Sem _arm_attack_clock
		# aqui de propósito — o relógio PARA onde estava e retoma depois, então o
		# golpe atrasa exatamente o tempo do congelamento em vez de sair na hora
		# em que ela descongela.
		if TroopHitStop.frozen(troop, float(game.animation_clock)):
			debug_probe.note_combat_hold(troop, "hit-stop")
			game.troops[index] = troop
			continue
		# DESLIZANDO (empurrão, recuo, troca do ROUBA-POSTO): o relógio segue, mas
		# o golpe espera o deslize acabar — anda OU bate, nunca os dois.
		if TroopRamPush.sliding(game, troop):
			debug_probe.note_combat_hold(troop, "deslizando/empurrada")
			troop.attack_clock = minf(float(troop.get("attack_clock", 0.0)) + delta, _troop_attack_cycle(troop))
			game.troops[index] = troop
			continue
		if status._has_status(troop, "medo"):
			debug_probe.note_combat_hold(troop, "medo")
			# Fugindo, não briga — mesmo tratamento de "sem inimigo no
			# alcance" (relógio armado, sem golpe pendente): quando o medo
			# passar, ela volta batendo na hora.
			_arm_attack_clock(troop)
			game.troops[index] = troop
			continue
		# O ataque de apoio do Vigia tem animação e pausa próprias. Enquanto
		# ela toca, não inicia um segundo ataque normal por cima dela.
		if bool(troop.get("cross_lane_support_casting", false)):
			debug_probe.note_combat_hold(troop, "cast de apoio")
			game.troops[index] = troop
			continue
		var enemy_index := targeting._attack_target_index(index)
		if game.animation_clock < float(troop.get("religious_cast_until", 0.0)):
			continue
		debug_probe.note_target_decision(index, enemy_index)
		if enemy_index < 0:
			# SEM ALVO ENQUANTO PAREADA — só build de debug, sem chave de
			# menu, com trava de 0,5s por tropa pra não inundar o console
			# (ver [[feedback_checagem_a_cada_meio_segundo]] na memória).
			# É o gate MAIS CEDO de todos (`_attack_target_index` decide se
			# a tropa nem começa a mirar): se o par existe mas isto ficar
			# sempre -1, a tropa nunca inicia golpe nenhum — "trava sem
			# atacar" de verdade, distinto do "GOLPE NO VAZIO" (que já
			# tinha começado a mirar e perdeu o alvo no impacto).
			# ver docs/notas/troops__troop_pairing.md#golpe-no-vazio
			if OS.is_debug_build() and game.animation_clock >= float(troop.get("_no_target_log_at", -1.0)):
				var mate: Dictionary = ts.pairing.partner(troop)
				if not mate.is_empty():
					troop["_no_target_log_at"] = game.animation_clock + 0.5
					print("[SEM ALVO PAREADA] virada=%d clock=%.2f | %s/%s x=%.1f row=%.4f -> par %s/%s x=%.1f row=%.4f | dist=%.3f reach=%.3f allowed=%s" % [
						int(game.beat), float(game.animation_clock),
						str(troop.get("team", "?")), str(troop.get("type", "?")), float(troop.get("x", 0.0)), float(troop.get("wide_offset", -1.0)),
						str(mate.get("team", "?")), str(mate.get("type", "?")), float(mate.get("x", 0.0)), float(mate.get("wide_offset", -1.0)),
						reach._combat_distance(troop, mate), reach._troop_attack_reach(troop),
						str(reach._direct_troop_combat_allowed(troop, mate))])
			_arm_attack_clock(troop)
			game.troops[index] = troop
			continue
		# A mira/slot é escolhida no máximo a 10 Hz. Revalida a vaga exatamente
		# quando um golpe vai começar, para ninguém furar o 1x1; tropas esperando
		# a vaga tentam de novo em 100 ms, sem varrer todos os aliados por frame.
		if game.animation_clock < float(troop.get("_combat_slot_retry_at", -1.0)):
			debug_probe.note_combat_hold(troop, "aguardando nova tentativa de vaga")
			game.troops[index] = troop
			continue
		var attack_cycle := _troop_attack_cycle(troop)
		troop.attack_clock = float(troop.get("attack_clock", 0.0)) + delta
		var penance_attack_ready := bool(troop.get("penance_attack_ready", false))
		if troop.attack_clock >= attack_cycle or penance_attack_ready:
			if not targeting._selected_target_slot_available(index, enemy_index):
				debug_probe.note_combat_hold(troop, "alvo perdeu a vaga antes do golpe")
				targeting._forget_target_decision(troop)
				var replacement_index: int = targeting._attack_target_index(index)
				if replacement_index < 0:
					debug_probe.note_combat_hold(troop, "nenhum alvo com vaga livre")
					_arm_attack_clock(troop)
					troop["_combat_slot_retry_at"] = game.animation_clock + 0.1
					game.troops[index] = troop
					continue
				enemy_index = replacement_index
				troop.erase("_combat_slot_retry_at")
			if not stagger.allow_swing():
				debug_probe.note_combat_hold(troop, "limite de golpes deste quadro")
				# TETO DE GOLPES DO QUADRO estourou (ver troop_attack_stagger.gd).
				# ver docs/notas/troops__troop_combat.md#bloco-9
				troop.attack_clock = attack_cycle
				game.troops[index] = troop
				continue
			if penance_attack_ready:
				troop.attack_clock = 0.0
			else:
				troop.attack_clock -= attack_cycle
			var enemy: Dictionary = game.troops[enemy_index]
			troop.attack_facing = _troop_attack_facing(troop, enemy)
			if reach._is_ranged_troop(troop):
				troop.erase("penance_attack_ready")
				# ECO DE GUERRA também funciona quando o especial do herói é um
				# atirador: o holograma é uma habilidade do arquétipo, não do tipo
				# físico da tropa.
				if bool(troop.get("variant_eco_guerra", false)) and not bool(troop.get("casting", false)) and not bool(troop.get("imp_flying", false)) \
						and game.animation_clock >= float(troop.get("lich_busy_until", 0.0)) and float(troop.get("attack_impact_at", -1.0)) < 0.0:
					_start_eco_war_echo(troop)
				# Lich (ver "cast_duration" em troop_registry.gd): em vez de atirar na hora, entra em…
				# ver docs/notas/troops__troop_combat.md#cast-duration
				var cast_duration := float(numbers._troop_stats(troop).get("cast_duration", 0.0))
				if ts.abilities.religious_leader.handles(troop):
					ts.abilities.religious_leader.begin(troop)
				elif cast_duration > 0.0:
					# Guarda contra reiniciar o cast por cima de si mesmo se o ciclo de ataque for mais…
					# ver docs/notas/troops__troop_combat.md#bloco-11
					if not bool(troop.get("casting", false)) and game.animation_clock >= float(troop.get("lich_busy_until", 0.0)):
						troop["casting"] = true
						troop["casting_until"] = game.animation_clock + cast_duration
						# Trava o alvo de QUANDO O CANTO COMEÇOU (ver "casting_locked_enemy" em…
						# ver docs/notas/troops__troop_combat.md#bloco-12
						troop["casting_locked_enemy"] = enemy
						_spawn_lich_cast_gather(troop, cast_duration)
						# A skill é decidida AGORA (início do cast), não no fim — mesma convenção de sempre…
						# ver docs/notas/troops__troop_combat.md#skill-turn
						var skill_turn := int(troop.get("lich_skill_turn", 0))
						troop["lich_skill_turn"] = skill_turn + 1
						var pending_skill: String = LICH_SKILL_ROTATION[skill_turn % LICH_SKILL_ROTATION.size()]
						troop["lich_pending_skill"] = pending_skill
						if pending_skill == "book":
							var half_cast := cast_duration / 2.0
							_fade_in_lich_altar_piece(troop, "Pentagrama", 0.0, half_cast)
							_fade_in_lich_altar_piece(troop, "Mesa", half_cast, half_cast)
						# Trava de "ainda ocupado" (ver "lich_busy_until" em ts._move_troops, TroopMovement)…
						# ver docs/notas/troops__troop_combat.md#busy-duration
						var busy_duration := cast_duration + LICH_BUSY_IDLE_AFTER
						if pending_skill == "missile":
							busy_duration += float(TroopLich.LICH_MISSILE_SHOT_COUNT - 1) * TroopLich.LICH_MISSILE_SHOT_STAGGER
						troop["lich_busy_until"] = game.animation_clock + busy_duration
				elif bool(numbers._troop_stats(troop).get("boulder_throw", false)):
					# Golem (stone_gnoll): mira de atirador, mas pedregulho/Onda Gama saem no quadro de impacto.
					# ver docs/notas/troops__troop_combat.md#golem-ranged
					if not _begin_impact_swing(troop, enemy, index, attack_cycle):
						game.troops[index] = troop
						continue
				elif bool(numbers._troop_stats(troop).get("boomerang", false)):
					AudioManager.play_troop_attack(str(troop.type), str(troop.team))
					ts._fire_boomerang_attack(troop, enemy, enemy_index)
				elif str(troop.get("type", "")) == "imp" and int(troop.get("visual_level", 1)) >= TroopRangedFire.IMP_FLIGHT_MIN_LEVEL:
					# Diabrete nível 3 "voa" pro ataque (pedido do usuário 2026-08-25, mudança de plano…
					# ver docs/notas/troops__troop_combat.md#bloco-15
					troop["imp_flying"] = true
					troop["imp_flying_started"] = game.animation_clock
				elif str(troop.get("type", "")) == "beholder_vampire":
					# Beholder do Vampire alterna entre 2 skills a cada golpe (mesmo padrão de contador do…
					# ver docs/notas/troops__troop_combat.md#use-kamehameha
					var use_kamehameha := int(troop.get("beholder_vampire_skill_turn", 0)) % 2 == 0
					troop["beholder_vampire_skill_turn"] = int(troop.get("beholder_vampire_skill_turn", 0)) + 1
					AudioManager.play_troop_attack(str(troop.type), str(troop.team))
					if use_kamehameha:
						# O feixe CRESCE até o alvo (ver GROW_DURATION em beholder_troop_kamehameha.gd) — o…
						# ver docs/notas/troops__troop_combat.md#beam-damage
						var beam_damage := numbers._troop_damage_roll(troop, enemy)
						ts._fire_beholder_kamehameha(troop, enemy, _resolve_ranged_impact.bind(troop, enemy, enemy_index, beam_damage))
						_apply_shot_recoil(troop)
					else:
						ts._fire_beholder_eye_burst(troop, enemy_index)
				else:
					var fire_delay := _troop_attack_impact_delay(troop)
					if is_zero_approx(fire_delay):
						# Nenhuma tropa à distância além do Diabrete nível 1/2
						# tem entrada em TROOP_ATTACK_IMPACT_FRAMES hoje — cai
						# aqui sem NENHUMA mudança de comportamento.
						AudioManager.play_troop_attack(str(troop.type), str(troop.team))
						# O dano é ROLADO aqui (é o golpe desta tropa, com os buffs que ela tem AGORA) mas só…
						# ver docs/notas/troops__troop_combat.md#ranged-damage
						var ranged_damage := numbers._troop_damage_roll(troop, enemy)
						ts._fire_beholder_projectiles(troop, enemy, null, _apply_ranged_hit.bind(troop, enemy, ranged_damage))
						_apply_shot_recoil(troop)
					else:
						# Diabrete nível 1/2 (ver "imp" em TROOP_ATTACK_IMPACT_FRAMES): o rojão só sai no 4º…
						# ver docs/notas/troops__troop_combat.md#bloco-19
						troop["ranged_fire_at"] = game.animation_clock + fire_delay
			else:
				var swing_started := _begin_impact_swing(troop, enemy, index, attack_cycle)
				if swing_started and bool(troop.get("variant_eco_guerra", false)):
					_start_eco_war_echo(troop)
				if not swing_started:
					game.troops[index] = troop
					continue
				troop.erase("penance_attack_ready")
			if not bool(troop.get("casting", false)) and not bool(troop.get("imp_flying", false)):
				troop.attack_started = game.animation_clock
				troop.attack_clock = maxf(troop.attack_clock, 0.0)
				# Penitência cheia: este golpe toca o clipe GRANDE (attack_big_*).
				MonkPenance.note_swing_start(troop)
				game.troops[index] = troop
	debug_probe.end_frame()
	if profiling:
		game.match_loop.prof.add("fight:targeting", profile_start)


## O Vigia Cruzado pausa para mirar e disparar na faixa oposta. O cooldown é
## independente do ataque normal; a marcha só retoma quando a animação acaba.
func _resolve_cross_lane_support() -> void:
	var scan_for_new_targets: bool = game.animation_clock >= _next_cross_lane_support_scan_at
	if scan_for_new_targets:
		_next_cross_lane_support_scan_at = game.animation_clock + 0.1
	for index in game.troops.size():
		var troop: Dictionary = game.troops[index]
		if not bool(troop.get("variant_cross_lane_support", false)) or numbers._group_count(troop) <= 0:
			continue
		if bool(troop.get("cross_lane_support_casting", false)):
			if game.animation_clock >= float(troop.get("support_fire_at", INF)):
				troop.erase("support_fire_at")
				var target := targeting._cross_lane_target(troop)
				if not target.is_empty():
					ranged_fire._fire_cross_lane_support_shot(troop, target)
			if game.animation_clock >= float(troop.get("support_attack_until", INF)):
				var support_started := float(troop.get("support_attack_started", -1.0))
				troop["cross_lane_support_casting"] = false
				troop.erase("support_attack_until")
				troop.erase("support_attack_started")
				troop.erase("support_fire_at")
				troop.erase("support_attack_facing")
				if is_equal_approx(float(troop.get("attack_started", -1.0)), support_started):
					troop.attack_started = -1.0
			else:
				game.troops[index] = troop
				continue
		if not scan_for_new_targets:
			continue
		if str(troop.get("intro", "")) != "" or str(troop.get("outro", "")) != "":
			continue
		if game.animation_clock < float(troop.get("support_next_at", 0.0)):
			continue
		if ts._troop_is_attacking(troop) or bool(troop.get("casting", false)) or bool(troop.get("imp_flying", false)) \
				or float(troop.get("knockback_started", -1.0)) >= 0.0 \
				or TroopHitStop.frozen(troop, float(game.animation_clock)) or status._has_status(troop, "medo") \
				or (str(troop.get("type", "")) == "orc_hunter" and ts._hunter_is_recovering(troop)):
			continue
		var target := targeting._cross_lane_target(troop)
		if target.is_empty():
			troop["support_next_at"] = game.animation_clock + 0.35
			game.troops[index] = troop
			continue
		troop["support_next_at"] = game.animation_clock + float(troop.get("variant_support_cooldown", 1.8))
		var facing := "down" if reach._troop_row(target) > reach._troop_row(troop) else "up"
		var attack_speed := status._troop_attack_anim_speed(troop)
		var animation_duration := ts._animation_duration(str(troop.get("type", "")), "attack") / attack_speed
		troop["cross_lane_support_casting"] = true
		troop["support_attack_started"] = game.animation_clock
		troop["support_attack_until"] = game.animation_clock + animation_duration
		# O Vigia solta a lança no 4º quadro do gesto parado (pedido 2026-09-23);
		# o ataque normal do Caçador Orc continua usando o impacto do 6º quadro.
		var support_fire_delay: float = float(maxi(CROSS_LANE_SUPPORT_IMPACT_FRAME - 1, 0)) / game.SPRITE_FPS / attack_speed
		troop["support_fire_at"] = game.animation_clock + minf(support_fire_delay, animation_duration)
		troop["support_attack_facing"] = facing
		troop["attack_facing"] = facing
		troop["attack_facing_axis"] = "vertical"
		troop.attack_started = game.animation_clock
		game.troops[index] = troop


func _start_eco_war_echo(troop: Dictionary) -> void:
	war_echo.start(troop)

func _apply_ram_impact(attacker: Dictionary, enemy: Dictionary) -> void:
	if not bool(attacker.get("variant_ram", false)) or numbers._group_count(enemy) <= 0:
		return
	# IMUNE (ver TroopRamPush.IMMUNE_KEY): o alvo ainda não teve a vez dele
	# desde o último empurrão. Leva o dano, mas não sai voando de novo — senão
	# o aríete tranca o inimigo num vaivém em que ele nunca chega a bater.
	if not TroopRamPush.pushable(game, enemy):
		return
	TroopRamPush.push(game, attacker, enemy)
	vfx._spawn_ram_impact(ts._troop_world_position(enemy))


## Cache tipo-de-tropa -> slot de torre, montado uma vez a partir de…
## ver docs/notas/troops__troop_combat.md#slot-by-troop-type
var _slot_by_troop_type: Dictionary = {}


func _troop_slot_of_type(troop_type: String) -> String:
	return numbers._troop_slot_of_type(troop_type)


func _troop_attack_recovery(troop: Dictionary) -> float:
	return numbers._troop_attack_recovery(troop)


## Ciclo completo de um golpe: a animação de ataque INTEIRA + o respiro em idle.
## ver docs/notas/troops__troop_combat.md#troop-attack-cycle
func _troop_attack_cycle(troop: Dictionary) -> float:
	var recovery := numbers._troop_attack_recovery(troop) * float(troop.get("recovery_scale", 1.0))
	# Grudado na poça (ver GOO_STATUS): o respiro entre golpes estica. Mexer
	# no RESPIRO e não na animação de propósito — a gosma atrasa o próximo
	# golpe, não deixa o sprite em câmera lenta.
	if status._has_status(troop, GOO_STATUS):
		recovery *= GOO_ATTACK_CYCLE_MULT
	# Fúria encurta o respiro (ver FURY_RECOVERY_PER_STACK) — mesmo lugar da
	# gosma e pelo mesmo motivo: mexer no RESPIRO e não na animação, senão o
	# sprite entra em câmera rápida e a leitura do golpe se perde.
	var fury_stacks := status._fury_stacks(troop)
	if fury_stacks > 0:
		recovery *= maxf(1.0 - FURY_RECOVERY_PER_STACK * float(fury_stacks), FURY_RECOVERY_FLOOR)
	# A animação também encurta (o sprite roda mais rápido, ver _troop_attack_anim_speed)…
	# ver docs/notas/troops__troop_combat.md#cycle
	var cycle := ts._animation_duration(str(troop.type), "attack") / status._troop_attack_anim_speed(troop) + recovery
	# variant_attack_interval_mult: variantes CERTEIRO/RAJADA (DISTÂNCIA) e AVANÇO…
	# ver docs/notas/troops__troop_combat.md#bloco-25
	var support_speed := status._cross_lane_attack_speed(troop)
	return maxf(cycle, float(numbers._troop_stats(troop).get("attack_interval", game.TROOP_ATTACK_INTERVAL))) * float(troop.get("variant_attack_interval_mult", 1.0)) / support_speed


## Sem inimigo ao alcance (ou impedida de brigar por medo/intro/outro): o relógio fica…
## ver docs/notas/troops__troop_combat.md#arm-attack-clock
func _arm_attack_clock(troop: Dictionary) -> void:
	# ...menos o deslocamento de fase DESTA tropa (2026-09-07, ver…
	# ver docs/notas/troops__troop_combat.md#cycle-2
	var cycle := _troop_attack_cycle(troop)
	troop.attack_clock = maxf(cycle - stagger.phase_offset(troop, cycle), 0.0)


func _taunt_target_in_reach(index: int) -> int:
	return targeting._taunt_target_in_reach(index)


func _nearest_enemy_in_attack_range(index: int) -> int:
	return targeting._nearest_enemy_in_attack_range(index)


func _farthest_enemy_in_attack_range(index: int) -> int:
	return targeting._farthest_enemy_in_attack_range(index)


func _decap_partner(troop: Dictionary, partner_type: String) -> Dictionary:
	return targeting._decap_partner(troop, partner_type)


func _nearest_unburned_enemy_in_attack_range(index: int) -> int:
	return targeting._nearest_unburned_enemy_in_attack_range(index)


func _attack_target_index(index: int) -> int:
	return targeting._attack_target_index(index)


func _locked_enemy_index(troop: Dictionary) -> int:
	return targeting._locked_enemy_index(troop)


## Quanto tempo um grupo fica com a formação quebrada depois de ser flanqueado (ver…
## ver docs/notas/troops__troop_combat.md#formation-broken-duration
const FORMATION_BROKEN_DURATION := 4.0

func _formation_is_broken(troop: Dictionary) -> bool:
	return reach._formation_is_broken(troop)


func _troop_is_blocked(troop: Dictionary) -> bool:
	return reach._troop_is_blocked(troop)


func _blocking_enemy(troop: Dictionary) -> Dictionary:
	return targeting._blocking_enemy(troop)


func _nearest_enemy_within(troop: Dictionary, max_distance: float) -> Dictionary:
	return targeting._nearest_enemy_within(troop, max_distance)


func _enemy_ranged_troop_exists(troop: Dictionary) -> bool:
	return reach._enemy_ranged_troop_exists(troop)


func _is_blocked_by_ranged_enemy(troop: Dictionary) -> bool:
	return reach._is_blocked_by_ranged_enemy(troop)


func _shares_combat_band(first: Dictionary, second: Dictionary) -> bool:
	return reach._shares_combat_band(first, second)


func _same_lane(first: Dictionary, second: Dictionary) -> bool:
	return reach._same_lane(first, second)


func _is_engaged(troop: Dictionary) -> bool:
	return reach._is_engaged(troop)


func _troop_row(troop: Dictionary) -> float:
	return reach._troop_row(troop)


func _out_of_reach_x(first: Dictionary, second: Dictionary, reach: float) -> bool:
	return self.reach._out_of_reach_x(first, second, reach)


func _combat_distance(first: Dictionary, second: Dictionary) -> float:
	return reach._combat_distance(first, second)


func _is_in_combat_zone(troop: Dictionary) -> bool:
	return reach._is_in_combat_zone(troop)


func _resolve_pending_melee_impacts() -> void:
	for index in game.troops.size():
		var troop: Dictionary = game.troops[index]
		var impact_at := float(troop.get("attack_impact_at", -1.0))
		if impact_at < 0.0 or game.animation_clock < impact_at:
			continue
		# Limpa antes de aplicar o dano: cada animação só pode acertar uma vez,
		# mesmo se a vítima morrer durante esta atualização.
		troop.attack_impact_at = -1.0
		# MORTEIRO (variante da torre DISTANCIA, 2026-09-02): "splash" deixou de
		# ser so do Gnoll de Pedra e passou a valer por-INSTANCIA tambem — mesmo
		# fallback do "death_blast_*" da POLVORA.
		if bool(numbers._troop_stats(troop).get("splash", troop.get("splash", false))):
			# Gnoll de Pedra (ver "boulder_throw" em troop_registry.gd): alterna Onda Gama /…
			# ver docs/notas/troops__troop_combat.md#bloco-29
			if bool(numbers._troop_stats(troop).get("boulder_throw", false)):
				var use_boulder := int(troop.get("gnoll_skill_turn", 0)) % 2 == 0
				troop["gnoll_skill_turn"] = int(troop.get("gnoll_skill_turn", 0)) + 1
				if use_boulder:
					ts._resolve_boulder_throw_impact(index, troop)
				else:
					ts._resolve_splash_impact(index, troop)
			else:
				ts._resolve_splash_impact(index, troop)
		else:
			# Primeiro tenta o alvo TRAVADO no início do golpe (ver "attack_locked_enemy" em…
			# ver docs/notas/troops__troop_combat.md#enemy-index
			var enemy_index: int = targeting._locked_enemy_index(troop)
			if enemy_index < 0:
				enemy_index = targeting._attack_target_index(index)
			# GOLPE NO VAZIO — só em build de debug (editor), sem chave de menu:
			# o golpe começou mirando alguém, mas NO FRAME DO IMPACTO o alvo já
			# não conta mais (saiu do alcance, perdeu a vaga, morreu). Pra uma
			# tropa PAREADA (TroopPairing.hold devia estar segurando a
			# distância) isto é o "trava sem revidar" — imprime pra achar a
			# causa de verdade em vez de adivinhar de novo.
			# ver docs/notas/troops__troop_pairing.md#golpe-no-vazio
			if enemy_index < 0 and OS.is_debug_build():
				debug_probe.note_missed_impact(troop)
				var mate: Dictionary = ts.pairing.partner(troop)
				if not mate.is_empty():
					print("[GOLPE NO VAZIO] virada=%d clock=%.2f | %s/%s x=%.1f row=%.4f -> par %s/%s x=%.1f row=%.4f | dist=%.3f reach=%.3f" % [
						int(game.beat), float(game.animation_clock),
						str(troop.get("team", "?")), str(troop.get("type", "?")), float(troop.get("x", 0.0)), float(troop.get("wide_offset", -1.0)),
						str(mate.get("team", "?")), str(mate.get("type", "?")), float(mate.get("x", 0.0)), float(mate.get("wide_offset", -1.0)),
						reach._combat_distance(troop, mate), reach._troop_attack_reach(troop)])
			troop.erase("attack_locked_enemy")
			if enemy_index >= 0:
				var enemy: Dictionary = game.troops[enemy_index]
				debug_probe.note_impact(troop, enemy, enemy_index)
				var melee_damage := numbers._troop_damage_roll(troop, enemy)
				# Combo solo do Gnoll (ver "combo_length" em troop_registry.gd, pedido do usuário…
				# ver docs/notas/troops__troop_combat.md#combo-length
				var combo_length := int(numbers._troop_stats(troop).get("combo_length", 0))
				var combo_finisher := false
				if combo_length > 0:
					var combo_count := int(troop.get("melee_combo_count", 0)) + 1
					if combo_count >= combo_length:
						combo_count = 0
						combo_finisher = true
						melee_damage *= game.COMBO_FINISHER_DAMAGE_MULT
						_spawn_x_slash_effect(ts._troop_world_position(enemy))
					troop["melee_combo_count"] = combo_count
				# Penitência do Monge (ver monk_penance.gd): a carga cheia
				# multiplica ESTE soco e solta a mesma marca grande do combo.
				var penance: Dictionary = MonkPenance.strike(troop, numbers._troop_stats(troop), melee_damage)
				if bool(penance["big"]):
					melee_damage = float(penance["damage"])
					combo_finisher = true
					if bool(penance.get("consecrated", false)):
						ts.abilities.religious_leader.empowered_melee(enemy)
					else:
						# CRUZ DE LUZ no quadro do impacto (2026-09-30, trocou o X do combo).
						PenanceCross.spawn(game, ts._troop_world_position(enemy))
				# FAÍSCA DE TODO HIT (2026-09-18, ver troop_hit_vfx.gd): a marca
				# do golpe NORMAL da porrada e da elite. No golpe reforçado do
				# combo a marca GRANDE já ocupou o mesmo ponto de contato, então
				# a pequena não sai junto — uma pancada, uma marca.
				if not combo_finisher:
					var spark := hit_vfx.hit_vfx_key(numbers._troop_stats(troop))
					if not spark.is_empty():
						hit_vfx.spawn(spark, ts._troop_world_position(enemy))
				# (Aqui ficava a marca "wants_flank", que fazia o elite querer rodear depois do…
				# ver docs/notas/troops__troop_combat.md#bloco-32
				match str(numbers._troop_stats(troop).get("melee_impact_vfx", "")):
					"vomit":
						_spawn_vomit_splash_effect(ts._troop_world_position(enemy), 1.0 if troop.team == "blue" else -1.0)
					"ground_bite":
						_spawn_ground_bite_effect(ts._troop_world_position(enemy))
					"demon_fire":
						# Único que nasce no ATACANTE: é a chama saindo da
						# ponta do tridente dele, não uma marca na vítima.
						_spawn_demon_fire_effect(ts._troop_world_position(troop), 1.0 if troop.team == "blue" else -1.0, int(troop.get("visual_level", 1)))
				# Estouro do INSTANTE do impacto (ver "hit_flame" em troop_registry.gd) — nasce no…
				# ver docs/notas/troops__troop_combat.md#bloco-33
				match str(numbers._troop_stats(troop).get("hit_flame", "")):
					"light":
						_spawn_skeleton_hit_flame(ts._troop_world_position(enemy))
					"heavy":
						_spawn_demon_hit_flame(ts._troop_world_position(enemy), 1.0 if troop.team == "blue" else -1.0)
				# Bote do Slime Padrão (2026-08-30) — gelo/fogo por nível, só a cara do sprite…
				# ver docs/notas/troops__troop_combat.md#bloco-34
				if str(troop.get("type", "")) == "slime_padrao":
					_spawn_slime_padrao_bite_vfx(troop, enemy)
				# GUME (variante da elite): quem SOBRA do golpe com pouca vida morre na hora.
				# ver docs/notas/troops__troop_combat.md#execute-bonus
				weapon_smash._land_weapon_attack(troop, enemy)
				var enemy_was_alive := _group_count(enemy) > 0
				var was_decapitated := bool(enemy.get("decapitated", false))
				_damage_group(enemy, melee_damage, true, DamageNumbers.KIND_HIT, troop)
				# Vampiro que perdeu a cabeça NESTE golpe já renasceu corpo: não executa de novo.
				if was_decapitated == bool(enemy.get("decapitated", false)) and TowerVariantEffects.should_execute(troop,
						numbers._group_total_hp(enemy), numbers._troop_max_hp(enemy)):
					dmg_core._execute_group(enemy)
					_spawn_x_slash_effect(ts._troop_world_position(enemy))
				if game.war_hero != null:
					game.war_hero.note_blow(troop, enemy, enemy_was_alive)
				# Este golpe ACERTOU: se ela estava imune a empurrão por ter
				# levado um, a imunidade acaba aqui — ela revidou.
				TroopRamPush.note_attack_landed(troop)
				_apply_ram_impact(troop, enemy)
				# O fogo pega DEPOIS do dano do golpe (ver "burn_damage" em
				# troop_registry.gd): quem já morreu na estocada não sai
				# queimando à toa.
				status._apply_attack_burn(troop, enemy)
				# Corrosão da Slime Elite — mesma janela do fogo: depois do dano.
				status._apply_melee_acid(troop, enemy)
				# Explosão em área da Slime Elite (ver _spawn_slime_elite_burst) — mesma janela do…
				# ver docs/notas/troops__troop_combat.md#bloco-36
				if str(troop.get("type", "")) == "slime_melee_elite":
					_spawn_slime_elite_burst(troop, enemy_index)
				game.troops[enemy_index] = enemy
				_apply_lifesteal(troop, melee_damage)
		game.troops[index] = troop


## Arma um golpe que só bate no quadro de impacto (melee e Golem); false = golpe anterior pendente.
## ver docs/notas/troops__troop_combat.md#bloco-20 e #bloco-21
func _begin_impact_swing(troop: Dictionary, enemy: Dictionary, index: int, attack_cycle: float) -> bool:
	if float(troop.get("attack_impact_at", -1.0)) >= 0.0:
		debug_probe.note_combat_hold(troop, "golpe anterior ainda aguardando impacto")
		troop.attack_clock = attack_cycle
		return false
	AudioManager.play_troop_attack(str(troop.type), str(troop.team))
	# No frame de impacto ela procura o inimigo ainda ao alcance; nunca bate em quem saiu da luta.
	var impact_delay := _troop_attack_impact_delay(troop)
	troop.attack_impact_at = game.animation_clock + impact_delay
	weapon_smash._prepare_weapon_attack(troop, enemy, impact_delay)
	troop["attack_locked_enemy"] = enemy
	debug_probe.note_attack_start(troop, enemy, index)
	return true


func _troop_attack_impact_delay(troop: Dictionary) -> float:
	# O game.renderer usa índices de 0, mas a configuração usa os números visíveis
	# para o time de design. Portanto, frame 7 começa após 6/FPS segundos.
	var alias := ts._troop_render_alias(str(troop.get("type", "skeleton")))
	var raw_frame: Variant = game.TROOP_ATTACK_IMPACT_FRAMES.get(alias, 1)
	# A maioria das entradas é um int só (mesmo quadro nos 3 níveis).
	# ver docs/notas/troops__troop_combat.md#frame-number
	var frame_number: int
	if raw_frame is Dictionary:
		var by_level: Dictionary = raw_frame
		frame_number = int(by_level.get(int(troop.get("visual_level", 1)), 1))
	else:
		frame_number = int(raw_frame)
	# O Ricochete do Caçador usa ataque parado; a lança sai no 4º quadro.
	# ver docs/notas/troops__troop_combat.md#ricochet-shot-frame
	if str(troop.get("type", "")) == "orc_hunter" and bool(troop.get("variant_ricochet", false)):
		frame_number = CROSS_LANE_SUPPORT_IMPACT_FRAME
	# Dividido pela velocidade da animação (ver _troop_attack_anim_speed): o frame de…
	# ver docs/notas/troops__troop_combat.md#bloco-38
	return float(maxi(frame_number - 1, 0)) / game.SPRITE_FPS / status._troop_attack_anim_speed(troop)


## Pra que lado o corpo olha ao encarar `target` — vale pra ataque, pro idle de quem…
## ver docs/notas/troops__troop_combat.md#attack-facing-hysteresis
const ATTACK_FACING_HYSTERESIS := 1.15

func _troop_attack_facing(attacker: Dictionary, target: Dictionary) -> String:
	var dx := float(target.x) - float(attacker.x)
	var dy := reach._troop_row(target) - reach._troop_row(attacker)
	var previous_axis := str(attacker.get("attack_facing_axis", ""))
	var vertical: bool
	if previous_axis == "vertical":
		vertical = absf(dy) * ATTACK_FACING_HYSTERESIS > absf(dx)
	elif previous_axis == "side":
		vertical = absf(dy) > absf(dx) * ATTACK_FACING_HYSTERESIS
	else:
		vertical = absf(dy) > absf(dx)
	attacker["attack_facing_axis"] = "vertical" if vertical else "side"
	if vertical:
		return "down" if dy > 0.0 else "up"
	return "side"


func _group_count(troop: Dictionary) -> int:
	return numbers._group_count(troop)


func _group_total_hp(troop: Dictionary) -> int:
	return numbers._group_total_hp(troop)


func _group_max_hp(troop: Dictionary) -> int:
	return numbers._group_max_hp(troop)


func _troop_max_hp(troop: Dictionary) -> int:
	return numbers._troop_max_hp(troop)


func _troop_level_stats(troop: Dictionary) -> Dictionary:
	return numbers._troop_level_stats(troop)


func _troop_stats(troop: Dictionary) -> Dictionary:
	return numbers._troop_stats(troop)


func _hero_buff_value(team: String, attr: String) -> int:
	return numbers._hero_buff_value(team, attr)

func _hero_velocity_scale(team: String) -> float:
	return numbers._hero_velocity_scale(team)

func _troop_attack(troop: Dictionary) -> int:
	return numbers._troop_attack(troop)

## Rola o dano de um ataque (grupo inteiro, um golpe), sem rolagem de críticos…
## ver docs/notas/troops__troop_combat.md#bloco-40

## Teto do bonus de ataque acumulado: +200% (bate 3x).
## ver docs/notas/troops__troop_combat.md#max-attack-bonus
const MAX_ATTACK_BONUS := 2.0

func _troop_attack_multiplier(troop: Dictionary) -> float:
	return numbers._troop_attack_multiplier(troop)


func _troop_damage_roll(troop: Dictionary, enemy: Dictionary) -> float:
	return numbers._troop_damage_roll(troop, enemy)


## Preparação e contato da espada persistente do Orc — o dano é o do golpe normal.
func _prepare_weapon_attack(troop: Dictionary, enemy: Dictionary, impact_delay: float) -> void:
	weapon_smash._prepare_weapon_attack(troop, enemy, impact_delay)


func _land_weapon_attack(troop: Dictionary, enemy: Dictionary) -> void:
	weapon_smash._land_weapon_attack(troop, enemy)


## --- Disparo à distância de tropa + chegada do projétil: SÓ REPASSE.
## ver docs/notas/troops__troop_combat.md#apply-shot-recoil

func _apply_shot_recoil(troop: Dictionary) -> void:
	ranged_fire._apply_shot_recoil(troop)

func _resolve_pending_ranged_fires() -> void:
	ranged_fire._resolve_pending_ranged_fires()

func _resolve_pending_imp_flights() -> void:
	ranged_fire._resolve_pending_imp_flights()

func _resolve_ranged_impact(attacker: Dictionary, enemy: Dictionary, enemy_index: int, damage: float) -> void:
	ranged_fire._resolve_ranged_impact(attacker, enemy, enemy_index, damage)

func _apply_ranged_hit(attacker: Dictionary, enemy: Dictionary, damage: float) -> void:
	ranged_fire._apply_ranged_hit(attacker, enemy, damage)


func _troop_range(troop: Dictionary) -> float:
	return reach._troop_range(troop)


## Folga do alcance SÓ no frame de impacto de um golpe já iniciado, pro alvo travado…
## ver docs/notas/troops__troop_combat.md#melee-impact-reach-grace
const MELEE_IMPACT_REACH_GRACE := 0.5

## A tropa "especial" ganha alcance a mais (2026-08-29).
## ver docs/notas/troops__troop_combat.md#especial-reach-bonus
const ESPECIAL_REACH_BONUS := 1.0

func _troop_attack_reach(troop: Dictionary) -> float:
	return reach._troop_attack_reach(troop)


func _is_ranged_troop(troop: Dictionary) -> bool:
	return reach._is_ranged_troop(troop)


func _is_frontline_troop(troop: Dictionary) -> bool:
	return reach._is_frontline_troop(troop)


## Apelidos das consts que migraram pro troop_combat_damage.gd no split de 2026-08-31…
## ver docs/notas/troops__troop_combat.md#damage-scale
const DAMAGE_SCALE := TroopCombatDamage.DAMAGE_SCALE
const TROOP_HEAVY_HIT_RATIO := TroopCombatDamage.TROOP_HEAVY_HIT_RATIO
const DAMAGE_FLASH_DURATION := TroopCombatDamage.DAMAGE_FLASH_DURATION
const DAMAGE_FLASH_COLOR := TroopCombatDamage.DAMAGE_FLASH_COLOR
const DEFENSE_REDUCTION_HARD_CEIL := TroopCombatDamage.DEFENSE_REDUCTION_HARD_CEIL


func _apply_armor_defense(troop: Dictionary, damage: float) -> float:
	return numbers._apply_armor_defense(troop, damage)

func _damage_group(troop: Dictionary, damage: float, allow_share: bool = true, kind: String = DamageNumbers.KIND_HIT, attacker: Dictionary = {}) -> void:
	dmg_core._damage_group(troop, damage, allow_share, kind)
	if damage > 0.0 and not attacker.is_empty():
		BarkThorns.reflect(game, self, attacker, troop)

func _share_damage_with_slime_boss(victim: Dictionary, damage: float) -> float:
	return dmg_core._share_damage_with_slime_boss(victim, damage)

func _apply_lifesteal(attacker: Dictionary, damage_dealt: float) -> void:
	dmg_core._apply_lifesteal(attacker, damage_dealt)

func _lifesteal_heal_amount(attacker: Dictionary, damage_dealt: float) -> int:
	return dmg_core._lifesteal_heal_amount(attacker, damage_dealt)

func _heal_group(group: Dictionary, amount: int) -> bool:
	return dmg_core._heal_group(group, amount)


func _ally_ahead(troop: Dictionary) -> Dictionary:
	return targeting._ally_ahead(troop)


func _allies_ahead(troop: Dictionary, limit: int = 3) -> Array:
	return targeting._allies_ahead(troop, limit)


func _most_wounded(groups: Array) -> Dictionary:
	return targeting._most_wounded(groups)


## --- Fogo / DOT: apelidos e repasses ----------------------------------- O bloco de…
## ver docs/notas/troops__troop_combat.md#burn-status
const BURN_STATUS := TroopCombatFire.BURN_STATUS
const BURN_TICK_INTERVAL := TroopCombatFire.BURN_TICK_INTERVAL
const BURN_MAX_STACKS := TroopCombatFire.BURN_MAX_STACKS


func _apply_burn(troop: Dictionary, duration: float, damage_per_tick: int, is_infernal: bool = false, allow_explosion: bool = true, ignite_only: bool = false) -> void:
	status._apply_burn(troop, duration, damage_per_tick, is_infernal, allow_explosion, ignite_only)

func _apply_attack_burn(attacker: Dictionary, victim: Dictionary) -> void:
	status._apply_attack_burn(attacker, victim)

func _tick_burning_troops() -> void:
	status._tick_burning_troops()

func _tick_goo_troops() -> void:
	status._tick_goo_troops()


## --- Skills de nível dos especiais (2026-08-31) -----------------------

func _tick_vampire_blood_bond(delta: float) -> void:
	status._tick_vampire_blood_bond(delta)


## Custo de vida próprio (Vínculo de Sangue): tira `amount` do Vampiro sem
## passar pela defesa/fúria/escudo — é ele se cortando, não um golpe — e
## nunca deixa a tropa abaixo de 1 de vida.
func _damage_group_raw_self_cost(troop: Dictionary, amount: int) -> void:
	var hp := int(troop.get("hp", 0))
	if hp <= 1:
		return
	troop["hp"] = hp - mini(amount * DAMAGE_SCALE, hp - 1)


func _grant_level_beat_shields() -> void:
	status._grant_level_beat_shields()


## --- Ataques por nível do exército Slime (2026-08-30) ------------------ Os sprites…
## ver docs/notas/troops__troop_combat.md#bloco-51

## Slime Padrão (melee_base): os três níveis batem IGUAL, e o ganho de nível dele é a…
## ver docs/notas/troops__troop_combat.md#bloco-52

## Visual do bote (nasce na VÍTIMA, antes do dano — mesmo instante das outras cenas de…
## ver docs/notas/troops__troop_combat.md#spawn-slime-padrao-bite-vfx
func _spawn_slime_padrao_bite_vfx(troop: Dictionary, enemy: Dictionary) -> void:
	var position := ts._troop_world_position(enemy)
	match int(troop.get("visual_level", 1)):
		# nv1 (esporo) removido 2026-08-30 — pedido do usuário: "ta mto carnaval, mta coisa…
		# ver docs/notas/troops__troop_combat.md#bloco-54
		2:
			var frost := game.SLIME_FROST_BITE_BURST_SCENE.instantiate() as Node2D
			if frost != null:
				frost.position = position
				game.add_child(frost)
		3:
			var vapor := game.SLIME_FIRE_VAPOR_BURST_SCENE.instantiate() as Node2D
			if vapor != null:
				vapor.position = position
				game.add_child(vapor)

## Slime Elite (melee_especial): a DONA DO ÁCIDO do Lumali — desde 2026-09-05 ela é a…
## ver docs/notas/troops__troop_combat.md#slime-elite-burst-radius
const SLIME_ELITE_BURST_RADIUS := 1.05
## Nível mínimo pro estouro em área (ver o bloco acima).
const SLIME_ELITE_BURST_MIN_LEVEL := 2

func _spawn_slime_elite_burst(troop: Dictionary, enemy_index: int) -> void:
	if int(troop.get("visual_level", 1)) < SLIME_ELITE_BURST_MIN_LEVEL:
		return
	var origin := ts._troop_world_position(troop)
	match int(troop.get("visual_level", 1)):
		2:
			var ring := game.SLIME_FIRE_RING_BURST_SCENE.instantiate() as Node2D
			if ring != null:
				ring.position = origin
				game.add_child(ring)
		3:
			var spikes := game.SLIME_CRYSTAL_SPIKE_BURST_SCENE.instantiate() as Node2D
			if spikes != null:
				spikes.position = origin
				game.add_child(spikes)
	for index in game.troops.size():
		if index == enemy_index:
			continue
		var other: Dictionary = game.troops[index]
		if other.team == troop.team or numbers._group_count(other) <= 0:
			continue
		if reach._combat_distance(troop, other) > SLIME_ELITE_BURST_RADIUS:
			continue
		status._apply_acid(other)
		game.troops[index] = other


## --- Gosma (exército Slime, 2026-08-26) ------------------------------- Status do Slime.
## ver docs/notas/troops__troop_combat.md#acid-status
const ACID_STATUS := "corroido"
const ACID_DURATION := 3.0
const ACID_DAMAGE_MULT := 1.2

## "grudado" (poça, tropa de alcance e as torres de poça/catapulta): a gosma atrasa E…
## ver docs/notas/troops__troop_combat.md#goo-status
const GOO_STATUS := "grudado"
const GOO_SPEED_MULT := 0.5
const GOO_ATTACK_CYCLE_MULT := 1.4
const GOO_TICK_INTERVAL := 0.5
const GOO_DOT_DAMAGE := 1

## "enjoo" — o novo efeito do Caixão elite do vampiro (2026-08-30).
## ver docs/notas/troops__troop_combat.md#nausea-status
const NAUSEA_STATUS := "enjoo"
const NAUSEA_SPEED_MULT := 0.55


## --- FÚRIA: a marca do exército Orc (2026-08-30) ----------------------- Pedido do…
## ver docs/notas/troops__troop_combat.md#fury-status
const FURY_STATUS := "furia"
## Teto de stacks. 6 é escolhido junto com FURY_ATTACK_PER_STACK abaixo: no topo o orc…
## ver docs/notas/troops__troop_combat.md#fury-max-stacks
const FURY_MAX_STACKS := 6
## PESOS INVERTIDOS em 2026-08-30, no mesmo dia (pedido do usuário depois de ver…
## ver docs/notas/troops__troop_combat.md#fury-attack-per-stack
const FURY_ATTACK_PER_STACK := 0.05
## O MOTOR agora. São três engrenagens diferentes, e as três precisam andar juntas…
## ver docs/notas/troops__troop_combat.md#fury-recovery-per-stack
const FURY_RECOVERY_PER_STACK := 0.13
const FURY_RECOVERY_FLOOR := 0.25
const FURY_ANIM_SPEED_PER_STACK := 0.25


func _fury_stacks(troop: Dictionary) -> int:
	return status._fury_stacks(troop)


func _refresh_fury(troop: Dictionary) -> void:
	status._refresh_fury(troop)


func _troop_attack_anim_speed(troop: Dictionary) -> float:
	return status._troop_attack_anim_speed(troop)


func _fury_attack_multiplier(troop: Dictionary) -> float:
	return status._fury_attack_multiplier(troop)


func _apply_acid(troop: Dictionary) -> void:
	status._apply_acid(troop)


func _apply_goo(troop: Dictionary, duration: float) -> void:
	status._apply_goo(troop, duration)


func _apply_melee_acid(attacker: Dictionary, victim: Dictionary) -> void:
	status._apply_melee_acid(attacker, victim)


func _find_status_entry(troop: Dictionary, icon: String) -> Dictionary:
	return status._find_status_entry(troop, icon)


func _apply_status(troop: Dictionary, icon: String, duration: float) -> void:
	status._apply_status(troop, icon, duration)


func _has_status(troop: Dictionary, icon: String) -> bool:
	return status._has_status(troop, icon)


func _prune_expired_status(troop: Dictionary) -> void:
	status._prune_expired_status(troop)


func _troop_buff_entry(troop: Dictionary, icon: String) -> Dictionary:
	return status._troop_buff_entry(troop, icon)

## Valor numérico de um buff permanente (chave livre, ex.: "value", "execute_bonus")…
## ver docs/notas/troops__troop_combat.md#troop-buff-field

func _troop_buff_field(troop: Dictionary, icon: String, field: String, default: Variant) -> Variant:
	return status._troop_buff_field(troop, icon, field, default)


func _nearest_enemy_indices_in_range(troop: Dictionary, max_count: int) -> Array[int]:
	return targeting._nearest_enemy_indices_in_range(troop, max_count)


func _nearest_enemy_index_at(source: Dictionary, atk_range: float) -> int:
	return targeting._nearest_enemy_index_at(source, atk_range)

## --- VFX de golpe/status: SÓ REPASSE.
## ver docs/notas/troops__troop_combat.md#spawn-x-slash-effect

func _spawn_x_slash_effect(world_position: Vector2) -> void:
	vfx._spawn_x_slash_effect(world_position)

func _spawn_vomit_splash_effect(world_position: Vector2, direction_x: float) -> void:
	vfx._spawn_vomit_splash_effect(world_position, direction_x)

func _spawn_ground_bite_effect(world_position: Vector2) -> void:
	vfx._spawn_ground_bite_effect(world_position)

func _spawn_lifesteal_heal_effect(world_position: Vector2, effect_scene: PackedScene = null) -> void:
	vfx._spawn_lifesteal_heal_effect(world_position, effect_scene)

func _spawn_imp_recoil_puff(world_position: Vector2) -> void:
	vfx._spawn_imp_recoil_puff(world_position)

func _spawn_demon_fire_effect(world_position: Vector2, direction_x: float, level: int) -> void:
	vfx._spawn_demon_fire_effect(world_position, direction_x, level)

func _spawn_beholder_fireball_burst(world_position: Vector2) -> void:
	vfx._spawn_beholder_fireball_burst(world_position)

func _spawn_skeleton_hit_flame(world_position: Vector2) -> void:
	vfx._spawn_skeleton_hit_flame(world_position)

func _spawn_demon_hit_flame(world_position: Vector2, direction_x: float) -> void:
	vfx._spawn_demon_hit_flame(world_position, direction_x)


func _troop_weapon_rack(troop: Dictionary) -> OrcCarriedWeapons:
	return rack._troop_weapon_rack(troop)


func _troop_has_weapon_effect(troop: Dictionary) -> bool:
	return rack._troop_has_weapon_effect(troop)


func _troop_weapon_count(troop: Dictionary) -> int:
	return rack._troop_weapon_count(troop)


func _troop_weapon_rack_is_full(troop: Dictionary) -> bool:
	return rack._troop_weapon_rack_is_full(troop)

func _spawn_lich_cast_gather(troop: Dictionary, duration: float) -> void:
	vfx._spawn_lich_cast_gather(troop, duration)

func _fade_in_lich_altar_piece(troop: Dictionary, node_name: String, start_delay: float, fade_duration: float) -> void:
	vfx._fade_in_lich_altar_piece(troop, node_name, start_delay, fade_duration)

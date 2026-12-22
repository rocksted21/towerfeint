extends RefCounted
class_name TroopMovement
## troop_movement.gd — bloco de MOVIMENTO/CICLO DE VIDA tirado de
## troop_system.gd no split de 2026-08-22 (o arquivo tinha passado de 1900
## linhas). Aqui mora tudo que faz uma tropa NASCER, MARCHAR, FUNDIR com
## SUMIR da lista quando morre — a marcha em si
## (_move_troops) inclui os desvios especiais de movimento (medo, "preso",
## ver docs/notas/troops__troop_movement.md#cabecalho
const CoreDeath = preload("res://scripts/match/core_death_sequence.gd")
## ONDE o núcleo pode ser atingido — o nó "HitBox" que o usuário desenhou dentro de…
## ver docs/notas/troops__troop_movement.md#corehitbox
const CoreHitbox = preload("res://scripts/match/core_hitbox.gd")
const TroopCoreApproach = preload("res://scripts/troops/troop_core_approach.gd")
const SkillMarch = preload("res://scripts/heroes/hero_skill_march.gd")
const WinRush = preload("res://scripts/troops/troop_win_rush.gd")
const HeroSkills = preload("res://scripts/heroes/hero_skills.gd")
const TroopRamPush = preload("res://scripts/troops/troop_ram_push.gd")

var game: Node2D
var ts: TroopSystem
var pathing: TroopPathing
var spawn: TroopSpawn

## Raio de "colisão de verdade" do esqueleto-projétil do Caixão elite do vampiro (ver…
## ver docs/notas/troops__troop_movement.md#charge-collision-radius
const CHARGE_COLLISION_RADIUS := 16.0
const DECISION_RESCAN_SECONDS := 0.1
## Quanto dura o deslize da troca do ROUBA-POSTO (antes era teleporte).
const POST_STEAL_SLIDE_SECONDS := 0.18

func _init(match_node: Node2D, troop_system: TroopSystem) -> void:
	game = match_node
	ts = troop_system
	pathing = TroopPathing.new(match_node, troop_system, self)
	spawn = TroopSpawn.new(match_node, troop_system, self)


func _move_troops(delta: float) -> void:
	var profiling: bool = MatchLoopProfiler.active and game.match_loop != null
	ts._troops_fight(delta)
	var survivors: Array[Dictionary] = []
	for troop in game.troops:
		if ts._group_count(troop) <= 0:
			continue
		# VOLTA DA SKILL: só hero_skills._advance_returns anda com ele, em linha reta como a descida.
		# ver docs/notas/heroes__hero_skills.md#volta-sem-trilho
		if bool(troop.get(HeroSkills.KEY_RETURNING, false)):
			survivors.append(troop)
			continue
		# A reta final tem prioridade sobre as rotas de assombração e desvio;
		# nenhuma delas pode carregar a tropa para além do núcleo.
		if not HeroLooter.is_returning(troop) and TroopCoreApproach.approaching(game, ts, troop):
			if bool(troop.get("haunting", false)):
				troop["haunting"] = false
			if troop.has("dodge_band") or troop.has("_dodge_decision_next_scan_at"):
				TroopBandDodge.clear(troop)
		# Antes de qualquer estado (fuga, empurrão, assombração, marcha): a
		# altura dentro da lane larga é independente do que a tropa está
		# fazendo, então escorrega sempre.
		var profile_start: int = game.match_loop.prof.now() if profiling else 0
		pathing._drift_inside_wide_lane(troop, delta)
		if profiling:
			game.match_loop.prof.add("move:drift", profile_start)
		# TRAVA DE FAIXA (2026-09-14, ver TroopBandLock): a faixa escolhida no
		# clique da torre vira TRILHO — a tropa serpenteia dentro dela e não
		# troca de grid durante a marcha e o combate. Na reta final, porém, ela
		# precisa sair do trilho para alcançar o HitBox do núcleo (ver
		# TroopCoreApproach); sem esta exceção, metade do campo pode ficar fora
		# do alcance vertical e nunca pontua.
		profile_start = game.match_loop.prof.now() if profiling else 0
		var core_approach_active: bool = not HeroLooter.is_returning(troop) \
			and TroopCoreApproach.approaching(game, ts, troop)
		if not core_approach_active:
			TroopBandLock.apply(game, ts, troop)
		if profiling:
			game.match_loop.prof.add("move:lock", profile_start)
		# "intro" (só nos zumbis do Chamado dos Mortos, ver…
		# ver docs/notas/troops__troop_movement.md#outro
		var outro := str(troop.get("outro", ""))
		if outro == "entering_cave":
			var outro_duration := float(troop.get("outro_duration", game.ORC_CAVE_PULL_DURATION))
			var t := clampf((game.animation_clock - float(troop.get("outro_started", game.animation_clock))) / outro_duration, 0.0, 1.0)
			# "outro_curve": a trilha que o usuário desenhou como Path2D na cena da torre, já…
			# ver docs/notas/troops__troop_movement.md#outro-curve
			var outro_curve = troop.get("outro_curve", null)
			var here := Vector2(
				lerpf(float(troop.get("outro_from_x", troop.x)), float(troop.get("outro_target_x", troop.x)), t),
				lerpf(float(troop.get("outro_from_lane", troop.lane)), float(troop.get("outro_target_lane", troop.lane)), t),
			)
			if outro_curve is Curve2D and outro_curve.point_count >= 2:
				here = outro_curve.sample_baked(t * outro_curve.get_baked_length())
			troop.x = here.x
			troop.lane = here.y
			if t >= 1.0:
				AudioManager.play_troop_death(str(troop.type))
				spawn._queue_troop_death(troop)
				continue
			survivors.append(troop)
			continue
		if outro == SlimeBossSuction.SUCKED_OUTRO:
			# SUCÇÃO do Slime Chefe (ver slime_boss_suction.gd): o corpo desliza em linha reta…
			# ver docs/notas/troops__troop_movement.md#suck-duration
			var suck_duration := maxf(float(troop.get("outro_duration", 1.0)), 0.001)
			var suck_t := clampf((game.animation_clock - float(troop.get("outro_started", game.animation_clock))) / suck_duration, 0.0, 1.0)
			troop.x = lerpf(float(troop.get("outro_from_x", troop.x)), float(troop.get("outro_target_x", troop.x)), suck_t)
			troop.lane = lerpf(float(troop.get("outro_from_lane", troop.lane)), float(troop.get("outro_target_lane", troop.lane)), suck_t)
			survivors.append(troop)
			continue
		if outro == "rune_captured":
			# Núcleo de Runas (torre "especial" do infernal, ver…
			# ver docs/notas/troops__troop_movement.md#drag-dur
			var drag_dur := float(troop.get("outro_duration", game.RUNE_DRAG_DUR))
			var elapsed: float = float(game.animation_clock) - float(troop.get("outro_started", game.animation_clock))
			var dt := clampf(elapsed / maxf(drag_dur, 0.001), 0.0, 1.0)
			troop.x = lerpf(float(troop.get("outro_from_x", troop.x)), float(troop.get("outro_target_x", troop.x)), dt)
			troop.lane = lerpf(float(troop.get("outro_from_lane", troop.lane)), float(troop.get("outro_target_lane", troop.lane)), dt)
			if elapsed >= drag_dur + game.RUNE_HOLD_DUR:
				# Fim do "hold": HP volta ao cheio e ele SAI do centro da torre CAMINHANDO RETO (x…
				# ver docs/notas/troops__troop_movement.md#bloco-8
				troop["hp"] = ts._troop_max_hp(troop)
				ts.combat._refresh_fury(troop)
				# Volta para a lane original da captura, não para a lane mais
				# próxima do marcador `revive` dentro da zona da torre.
				var lane_goal := float(troop.get("rune_return_lane", game._nearest_lane(int(round(float(troop.lane))))))
				troop["outro"] = "rune_emerge"
				troop["outro_started"] = game.animation_clock
				troop["outro_from_x"] = troop.x
				troop["outro_from_lane"] = troop.lane
				troop["outro_target_x"] = troop.x
				troop["outro_target_lane"] = lane_goal
				troop["outro_duration"] = maxf(absf(lane_goal - float(troop.lane)) / game.TROOP_SPEED, 0.15)
				troop.erase("rune_cell")
			survivors.append(troop)
			continue
		if outro == "rune_emerge":
			# Saída do centro da torre: anda reto (x fixo) até a lane, aí solta
			# tudo e segue como reforço normal.
			var emerge_dur := float(troop.get("outro_duration", 0.3))
			var et: float = clampf((float(game.animation_clock) - float(troop.get("outro_started", game.animation_clock))) / maxf(emerge_dur, 0.001), 0.0, 1.0)
			troop.x = lerpf(float(troop.get("outro_from_x", troop.x)), float(troop.get("outro_target_x", troop.x)), et)
			troop.lane = lerpf(float(troop.get("outro_from_lane", troop.lane)), float(troop.get("outro_target_lane", troop.lane)), et)
			if et >= 1.0:
				troop.erase("outro")
				troop.erase("outro_started")
				troop.erase("outro_from_x")
				troop.erase("outro_from_lane")
				troop.erase("outro_target_x")
				troop.erase("outro_target_lane")
				troop.erase("outro_duration")
				troop.erase("rune_return_lane")
				troop["walk_started"] = game.animation_clock
			survivors.append(troop)
			continue
		# "charging" (esqueleto do Caixão elite do vampiro, ver…
		# ver docs/notas/troops__troop_movement.md#bloco-9
		if outro == "charging":
			profile_start = game.match_loop.prof.now() if profiling else 0
			var charge_finished := _tick_vampire_skeleton_charge(troop, delta)
			if profiling:
				game.match_loop.prof.add("move:charge", profile_start)
			if charge_finished:
				# Some na hora, sem animação de morte.
				continue
			survivors.append(troop)
			continue
		var intro := str(troop.get("intro", ""))
		if intro == "reviving":
			var elapsed: float = game.animation_clock - float(troop.get("intro_started", game.animation_clock))
			if elapsed >= ts._animation_duration(str(troop.type), "death"):
				troop["intro"] = "walking_in"
				# Base fixa pro lerp de tempo abaixo — precisa ser o instante da
				# TROCA de estado, não o de nascimento (senão o "walk" já
				# começaria adiantado, contando o tempo gasto "reviving").
				troop["intro_walk_started"] = game.animation_clock
				troop["intro_walk_from_lane"] = troop.lane
			survivors.append(troop)
			continue
		# "reanim" (Reanimação dos Ossos Amaldiçoados, ver skeleton_reanimate.gd): igual ao…
		# ver docs/notas/troops__troop_movement.md#bloco-12
		if intro == "reanim":
			var reanim_elapsed: float = game.animation_clock - float(troop.get("intro_started", game.animation_clock))
			if reanim_elapsed >= ts._animation_duration(str(troop.type), "death"):
				troop["intro"] = ""
			survivors.append(troop)
			continue
		if intro == "walking_in":
			# Duração FIXA (não por velocidade — ver game.VAMPIRE_REVIVE_WALK_IN_DURATION), de…
			# ver docs/notas/troops__troop_movement.md#target-lane
			var target_lane := float(troop.get("intro_target_lane", troop.lane))
			var walk_started := float(troop.get("intro_walk_started", game.animation_clock))
			var from_lane := float(troop.get("intro_walk_from_lane", troop.lane))
			var walk_duration := float(troop.get("intro_walk_duration", game.VAMPIRE_REVIVE_WALK_IN_DURATION))
			var t := clampf((game.animation_clock - walk_started) / walk_duration, 0.0, 1.0)
			# SALTO do ULT (hero_ult_entry.gd): a entrada dura mais que o voo; só anda nesta janela.
			var tm := t
			if troop.has("intro_move_to"):
				var m0 := float(troop.get("intro_move_from", 0.0))
				tm = clampf((t - m0) / maxf(float(troop.intro_move_to) - m0, 0.001), 0.0, 1.0)
			# Campo unico (ver game.FIELD_LANE/FIELD_SPAN): depois que as 4 fileiras de combate…
			# ver docs/notas/troops__troop_movement.md#wide-field
			var wide_field: bool = game.wide_central_lane and int(round(target_lane)) == int(game.FIELD_LANE)
			var target_wide_offset := float(troop.get("intro_target_wide_offset", -1.0))
			if wide_field and target_wide_offset < 0.0:
				target_wide_offset = 0.5
			var visual_target: float = (float(game.FIELD_LANE) + game.FIELD_SPAN * target_wide_offset) if wide_field else target_lane
			# A chegada precisa começar imediatamente e manter velocidade constante.
			# O easing anterior dava a sensação de atraso e fazia o herói perder
			# velocidade justamente depois de cruzar o meio do mapa.
			troop.lane = lerpf(from_lane, visual_target, tm)
			if troop.has("intro_walk_from_x"):
				var from_x := float(troop.get("intro_walk_from_x", troop.x))
				var target_x := float(troop.get("intro_walk_target_x", troop.x))
				var arc_x := float(troop.get("intro_walk_arc_x", 0.0))
				troop.x = lerpf(from_x, target_x, tm) + sin(tm * PI) * arc_x
				if troop.has("intro_walk_via_x"):
					var entry_pos := HeroMaestro.entry_position(troop, Vector2(target_x, visual_target), float(game.animation_clock))
					troop.x = entry_pos.x
					troop.lane = entry_pos.y
			if t >= 1.0:
				troop["intro"] = ""
				if wide_field:
					troop.lane = int(game.FIELD_LANE)
					troop["wide_offset"] = target_wide_offset
					troop["home_band"] = target_wide_offset
				else:
					# target_lane já chega em cima de um id exato de lane (sem resto fracionário), então…
					# ver docs/notas/troops__troop_movement.md#bloco-15
					troop.lane = int(round(target_lane))
					troop["wide_offset"] = 0.0
			survivors.append(troop)
			continue
		# "Medo" (torres do vampiro, ver ts._apply_status) quebra a formação: o grupo foge na…
		# ver docs/notas/troops__troop_movement.md#bloco-16
		if ts._has_status(troop, "medo"):
			var flee_dir := -1.0 if troop.team == "blue" else 1.0
			troop.x = clampf(float(troop.x) + flee_dir * game.TROOP_SPEED * delta, 0.0, float(game.COLS))
			survivors.append(troop)
			continue
		# Empurrão do Míssil Arcano do Lich (ver "knockback_started" em…
		# ver docs/notas/troops__troop_movement.md#bloco-17
		if float(troop.get("knockback_started", -1.0)) >= 0.0:
			var kb_duration := float(troop.get("knockback_duration", 0.3))
			var kb_t := clampf((game.animation_clock - float(troop.knockback_started)) / kb_duration, 0.0, 1.0)
			troop.x = lerpf(float(troop.get("knockback_from_x", troop.x)), float(troop.get("knockback_target_x", troop.x)), kb_t)
			if kb_t >= 1.0:
				troop["knockback_started"] = -1.0
			survivors.append(troop)
			continue
		# HIT STOP (2026-09-11, ver TroopHitStop): levou a pancada da torre de
		# ALCANCE e congelou no lugar. Fica DEPOIS dos ramos de "outro" e
		# knockback de propósito — quem está sendo puxado pra caverna ou voando
		# de tranco continua a trajetória, congelado ou não.
		if TroopHitStop.frozen(troop, float(game.animation_clock)):
			survivors.append(troop)
			continue
		# ANDA OU BATE, NUNCA OS DOIS — regra do JOGO INTEIRO (2026-08-29, pedido do usuário…
		# ver docs/notas/troops__troop_movement.md#bloco-18
		if ts._troop_is_attacking(troop):
			# PRESA NA BRIGA: o carimbo é o mesmo do bloco de bloqueio lá
			# embaixo. Quem está no meio do golpe também está presa, e é ele
			# que a torre lê pra mirar em quem ANDA (ver TowerDamage._is_pinned).
			troop["engaged_tick"] = game.animation_clock
			survivors.append(troop)
			continue
		profile_start = game.match_loop.prof.now() if profiling else 0
		var stole_post: bool = _try_steal_post(troop)
		if profiling:
			game.match_loop.prof.add("move:post", profile_start)
		if stole_post:
			survivors.append(troop)
			continue
		# Assombração do Fantasma (ver "backline_raid_chance" em troop_registry.gd, pedido do…
		# ver docs/notas/troops__troop_movement.md#bloco-19
		if bool(troop.get("haunting", false)):
			if not ts._enemy_ranged_troop_exists(troop):
				troop["haunting"] = false
			elif ts._is_blocked_by_ranged_enemy(troop):
				survivors.append(troop)
				continue
			else:
				var haunt_speed := float(ts._troop_stats(troop).get("move_speed", game.TROOP_SPEED))
				troop.x += haunt_speed * delta if troop.team == "blue" else -haunt_speed * delta
				survivors.append(troop)
				continue
		# PAR NA DISTÂNCIA DA BRIGA (ver TroopPairing.hold): para na hora certa,
		# sem esperar a varredura, e não marcha pra longe de par que ficou atrás.
		if ts.pairing.hold(troop, delta):
			if TroopBandDodge.dodging(troop):
				TroopBandDodge.clear(troop)
			troop["engaged_tick"] = game.animation_clock
			survivors.append(troop)
			continue
		# DESVIO DE FAIXA (2026-09-14, ver TroopBandDodge): quem não pegou a
		# VAGA de briga deste inimigo não para na fila atrás dele — escorrega
		# pro lado DENTRO da própria metade e passa marchando.
		profile_start = game.match_loop.prof.now() if profiling else 0
		# TORRE MARCHANDO (ver TowerMarch): não disputa vaga de tropa. Ela só
		# atira andando quando a cena tem walk_attack; sem essa arte, estaciona
		# durante a luta.
		var tower_walker: bool = TowerMarch.is_walker(troop) or HeroMaestro.passes_by(troop)
		var dodging: bool = false if tower_walker else TroopBandDodge.tick(game, ts, troop, delta)
		if profiling:
			game.match_loop.prof.add("move:dodge", profile_start)
		# DOBRA-BRIGA tem rota própria nos DOIS eixos: `_tick_dobra_briga`
		# já moveu o corpo em direção ao ponto lateral/traseiro. Não aplique a
		# marcha reta uma segunda vez neste mesmo frame.
		if dodging and troop.has("dobra_briga_target_ref"):
			survivors.append(troop)
			continue
		# Uma zona de combate trava a rota. Um grupo que nasceu nela continua
		# unido depois da vitória e segue marchando como uma única formação.
		profile_start = game.match_loop.prof.now() if profiling else 0
		var movement_blocked: bool = false
		if not dodging and not tower_walker:
			movement_blocked = pathing._movement_is_blocked(troop)
		if profiling:
			game.match_loop.prof.add("move:blocked", profile_start)
		if not dodging and movement_blocked:
			# Marca que esta tropa está travada brigando (ver TowerDamage._is_pinned).
			troop["engaged_tick"] = game.animation_clock
			# Sorteio único (ver "haunting_rolled") no instante em que a marcha esbarra na linha…
			# ver docs/notas/troops__troop_movement.md#bloco-21
			if not bool(troop.get("haunting_rolled", false)):
				troop["haunting_rolled"] = true
				var raid_chance := float(ts._troop_stats(troop).get("backline_raid_chance", 0.0))
				if raid_chance > 0.0 and randf() < raid_chance and ts._enemy_ranged_troop_exists(troop):
					troop["haunting"] = true
					# Mensagem de status só pra dar visibilidade (2026-08-22, ajuda a depurar já que o…
					# ver docs/notas/troops__troop_movement.md#bloco-23
					game.status = "%s virou espectro e avança pela retaguarda!" % game._team_name(str(troop.team))
			survivors.append(troop)
			continue
		# Chegou aqui = NÃO está mais travada: solta a marca de briga. Saiu da
		# briga na velocidade normal e respeitando a formação — a investida
		# pós-vitória foi removida em 2026-09-25.
		troop.erase("engaged_tick")
		# "Preso" (torre de alcance do vampiro nível 1, ver ts._apply_status):
		# não anda, mas continua lutando normalmente (ver ts._troops_fight).
		if ts._has_status(troop, "preso"):
			survivors.append(troop)
			continue
		# Lich "ocupado" (ver "lich_busy_until" em ts._troops_fight) — pedido do usuário…
		# ver docs/notas/troops__troop_movement.md#bloco-25
		if game.animation_clock < maxf(float(troop.get("lich_busy_until", 0.0)), float(troop.get("religious_cast_until", 0.0))):
			survivors.append(troop)
			continue
		# Slime Chefe de boca aberta (ver slime_boss_suction.gd): a sucção inteira acontece…
		# ver docs/notas/troops__troop_movement.md#bloco-26
		if SlimeBossSuction.is_sucking(troop, float(game.animation_clock)):
			survivors.append(troop)
			continue
		var move_speed := float(ts._troop_stats(troop).get("move_speed", game.TROOP_SPEED)) * float(troop.get("move_speed_scale", 1.0))
		# Célula de velocidade (GAME_DESIGN.md §9.2.1, 2026-08-28) — multiplica
		# a marcha de TODA tropa do time, lido ao vivo (1.0 = neutro, sem
		# célula nenhuma carregada).
		move_speed *= ts._hero_velocity_scale(str(troop.team))
		# TAMBOR do herói (skill): tropa aliada dentro do raio anda mais rápido.
		move_speed *= SkillMarch.speed_mult(troop, float(game.animation_clock))
		# ARRANCADA (2026-10-01): quem saiu vivo do 1x1 dispara (ver troop_win_rush.gd).
		move_speed *= WinRush.speed_mult(troop, float(game.animation_clock))
		# Grudado na poça do Slime (2026-08-26, ver TroopCombat.GOO_STATUS):
		# a gosma não prende (isso é o "preso" do vampiro, logo acima) — ela
		# ARRASTA. A tropa continua avançando, na metade do passo.
		if ts._has_status(troop, TroopCombat.GOO_STATUS):
			move_speed *= TroopCombat.GOO_SPEED_MULT
		# Enjoo do odor do Caixão elite do vampiro (2026-08-30, ver
		# TroopCombat.NAUSEA_STATUS): não prende nem empurra, só arrasta a
		# marcha enquanto o fedor gruda.
		if ts._has_status(troop, TroopCombat.NAUSEA_STATUS):
			move_speed *= TroopCombat.NAUSEA_SPEED_MULT
		# Contornando (ver TroopBandDodge): anda no ritmo de dodge_speed_mult —
		# desde 2026-10-01 é 1,2, quem escapa do 1x1 passa CORRENDO. Não existe
		# mais um estado separado de ultrapassagem: quem perdeu a vaga continua
		# marchando. O herói faz o desvio e segue no pareamento, mas fica fora
		# deste multiplicador (quando era 0,8, a marcha dele parecia morrer).
		if dodging and not troop.has("hero_lane_team"):
			move_speed *= TroopBandDodge.speed_mult()
		# CORREDOR da faixa de virada (2026-09-13, ver TroopRunnerRoute): rota
		# própria, em L, por fora da zona de construção — e por isso ele sai
		# daqui antes da formação, do contorno de aliado e da linha de chegada
		# normal. A rota já É uma fila, e a chegada dela é o núcleo inimigo.
		if TroopRunnerRoute.is_runner(troop):
			var arrived: bool = TroopRunnerRoute.advance(
				game, troop, move_speed * TroopRunnerRoute.TUNING.speed_mult, delta
			)
			if not arrived:
				survivors.append(troop)
				continue
			_score_on_core(troop, str(troop.team) == "blue", true)
			continue
		# Aliado nunca bloqueia aliado. A separação vertical continua sendo
		# apenas visual e é resolvida por _apply_wide_separation().
		# Formacao (ver SLOT_STANDOFF): alcance e especial nao ultrapassam a propria linha de…
		# ver docs/notas/troops__troop_movement.md#limit
		var blue_side: bool = str(troop.team) == "blue"
		var returning_looter: bool = HeroLooter.is_returning(troop)
		var limit := pathing._standoff_limit(troop)
		# Depois do roubo, o SAQUE ignora o limite de formação e volta no
		# sentido contrário ao avanço normal do time.
		if returning_looter:
			limit = -INF if blue_side else INF
		# SKILL DE HERÓI (tambor/encanto/chamado): o herói para onde a skill manda e nunca passa
		# (ver hero_skills.gd#follow_limit).
		var skill_hero: bool = HeroSkills.is_unit(troop) and game.hero_skills != null
		if skill_hero:
			limit = game.hero_skills.follow_limit(troop)
		# Tipo explicito (nao `:=`): valor vindo de Dictionary chega como Variant e o
		# Godot 4.7 nao infere a partir dele.
		var moving_blue: bool = blue_side != returning_looter
		var can_advance: bool = float(troop.x) < limit if moving_blue else float(troop.x) > limit
		if can_advance and not (TowerMarch.is_walker(troop) and game.tower_march.should_hold_for_attack(troop)):
			troop.x += move_speed * delta if moving_blue else -move_speed * delta
			if skill_hero:
				troop.x = minf(float(troop.x), limit) if moving_blue else maxf(float(troop.x), limit)
		# Dano no nucleo AGORA CONTA O NIVEL (2026-08-29).
		# ver docs/notas/troops__troop_movement.md#bloco-29
		if not bool(troop.get("entered_board", true)):
			if float(troop.x) > 0.0 and float(troop.x) < float(game.COLS):
				troop["entered_board"] = true
			else:
				survivors.append(troop)
				continue
		# 2026-09-01: a checagem passou a olhar o TIME.
		# ver docs/notas/troops__troop_movement.md#scoring-blue
		var scoring_blue: bool = str(troop.team) == "blue"
		var goal_x: float = pathing._score_goal_x(troop, scoring_blue)
		var reached: bool
		# RETA FINAL (2026-09-16, ver TroopCoreApproach): com o HitBox do
		# núcleo em cena a tropa segura o x na borda dele, caminha até a altura
		# certa e só pontua quando o corpo TOCA o Area2D. Sem HitBox, vale a
		# coluna de chegada antiga.
		var approaching: bool = not HeroLooter.is_returning(troop) \
			and TroopCoreApproach.approaching(game, ts, troop)
		if approaching:
			TroopCoreApproach.hold_x(game, troop)
			reached = TroopCoreApproach.touching(game, ts, troop)
		else:
			reached = float(troop.x) >= goal_x if scoring_blue else float(troop.x) <= goal_x
			# Barreira final: desvio, formação, empurrão e qualquer ajuste de altura
			# já terminaram. A tropa normal sai deste ciclo sempre dentro da metade
			# em que nasceu; a trava não fica dependente da ordem dos módulos.
			# Na reta final a coleira NÃO vale: o núcleo é um só pras duas faixas.
			TroopBandLock.apply(game, ts, troop)
		# TORRE MARCHANDO (2026-09-18, pedido do usuário: "ela nao pontua
		# mais"): chegar no núcleo não pontua mais — ela para na borda e
		# some junto com o fim do combate (ver TowerMarch._sweep).
		if reached and TowerMarch.is_walker(troop):
			reached = false
			if not approaching:
				troop.x = goal_x
		# HERÓI EM CAMPO: pontua como qualquer tropa, a menos que o tuning
		# desligue (ver HeroLaneUnit.scores_on_core / hero_lane_unit_tuning).
		if reached and game.hero_lane_unit != null and not game.hero_lane_unit.scores_on_core(troop):
			reached = false
			if not approaching:
				troop.x = goal_x
		# ENCANTADA (Velara): mantém o lado novo e pode concluir a marcha no núcleo.
		if not reached:
			survivors.append(troop)
		else:
			_score_on_core(troop, scoring_blue, false)
	spawn._set_troops(survivors)
	# Mortes podem ter enfileirado divisão, explosão, cabeça ou reanimação.
	# Drena antes de o CombatPhase testar o campo, para que o recém-nascido
	# pertença à mesma virada e nunca à janela de decisão seguinte.
	ts._resolve_pending_end_of_turn_effects()
	ts.combat.targeting.invalidate()
	# A guia segura a primeira partida até a instrução terminar; o núcleo não
	# pode encerrar a aula antes da hora.
	if game.first_match_coach != null and game.first_match_coach.tutorial_input_locked():
		return
	if game.blue_core <= 0 or game.red_core <= 0:
		game.game_over = true
		if game.match_ended_ms == 0:
			game.match_ended_ms = Time.get_ticks_msec()
		game.tower_system._clear_tower_ghost()
		var blue_won: bool = game.red_core <= 0
		game.status = "NÚCLEO DESTRUÍDO — %s venceu." % ("AZUL" if blue_won else "VERMELHO")
		# O painel NÃO sobe mais no mesmo frame do golpe (2026-09-04, pedido do usuário: o…
		# ver docs/notas/troops__troop_movement.md#bloco-33
		CoreDeath.play(game, blue_won)


## Persegue a posição atual do alvo; o contato, e não o tempo de voo, fecha o golpe.
func _tick_vampire_skeleton_charge(troop: Dictionary, delta: float) -> bool:
	if troop.has("charge_point"):
		return _tick_skeleton_point_charge(troop, delta)
	var target: Dictionary = troop.get("charge_target", {})
	if target.is_empty() or ts._group_count(target) <= 0 \
			or str(target.get("team", "")) == str(troop.get("team", "")):
		return true

	var formation_offset: Vector2 = ts._group_formation_offset(troop)
	var current_position := Vector2(
		game.ORIGIN.x + float(troop.get("x", 0.0)) * game.CELL,
		game.ORIGIN.y + float(troop.get("charge_row", troop.get("lane", 0.0))) * game.CELL
	) + formation_offset
	var target_position: Vector2 = ts._troop_world_position(target)
	# A pose acompanha o rumo de teleguiagem deste quadro.
	troop["outro_from_x"] = (current_position.x - game.ORIGIN.x - formation_offset.x) / game.CELL
	troop["outro_from_lane"] = (current_position.y - game.ORIGIN.y - formation_offset.y) / game.CELL
	troop["outro_target_x"] = (target_position.x - game.ORIGIN.x - formation_offset.x) / game.CELL
	troop["outro_target_lane"] = (target_position.y - game.ORIGIN.y - formation_offset.y) / game.CELL

	if current_position.distance_to(target_position) <= CHARGE_COLLISION_RADIUS:
		_resolve_vampire_skeleton_charge_hit(troop, target, current_position, target_position)
		return true

	var travel_distance: float = float(troop.get("charge_speed", game.TROOP_SPEED * 3.0)) * float(game.CELL) * maxf(delta, 0.0)
	if travel_distance > 0.0:
		current_position = current_position.move_toward(target_position, travel_distance)
		troop.x = (current_position.x - game.ORIGIN.x - formation_offset.x) / game.CELL
		troop["charge_row"] = (current_position.y - game.ORIGIN.y - formation_offset.y) / game.CELL
		if current_position.distance_to(target_position) <= CHARGE_COLLISION_RADIUS:
			_resolve_vampire_skeleton_charge_hit(troop, target, current_position, target_position)
			return true
	return false


## SALVA CHEIA da elite (ver EliteVolley): corre até o ponto do chão e morde
## quem estiver no raio quando chega.
func _tick_skeleton_point_charge(troop: Dictionary, delta: float) -> bool:
	var formation_offset: Vector2 = ts._group_formation_offset(troop)
	var point: Vector2 = troop.charge_point
	var current_position := Vector2(
		game.ORIGIN.x + float(troop.get("x", 0.0)) * game.CELL,
		game.ORIGIN.y + float(troop.get("charge_row", troop.get("lane", 0.0))) * game.CELL
	) + formation_offset
	var travel_distance: float = float(troop.get("charge_speed", game.TROOP_SPEED * 3.0)) * float(game.CELL) * maxf(delta, 0.0)
	current_position = current_position.move_toward(point, travel_distance)
	troop.x = (current_position.x - game.ORIGIN.x - formation_offset.x) / game.CELL
	troop["charge_row"] = (current_position.y - game.ORIGIN.y - formation_offset.y) / game.CELL
	if current_position.distance_to(point) > CHARGE_COLLISION_RADIUS:
		return false
	game._spawn_bone_impact_effect(point)
	var damage := int(troop.get("charge_damage", 0))
	EliteVolley.ground_hit(game, str(troop.get("team", "")), point, func(enemy: Dictionary) -> void: game.tower_system._apply_tower_hit(enemy, damage))
	return true


func _resolve_vampire_skeleton_charge_hit(troop: Dictionary, target: Dictionary, charge_position: Vector2, target_position: Vector2) -> void:
	# A faísca nasce no contato observado, não no destino antigo nem num grid arredondado.
	game._spawn_bone_impact_effect(charge_position.lerp(target_position, 0.5))
	game.tower_system._apply_tower_hit(target, int(troop.get("charge_damage", 0)))


## O grupo ENCOSTOU no núcleo inimigo: conta o dano e encena o golpe. Saiu do
## corpo de _move_troops em 2026-09-13 porque agora existem DUAS chegadas — a
## marcha normal pelo campo e o fim da rota do corredor (ver TroopRunnerRoute).
## `via_lane` = veio pela faixa de virada (muda só a encenação do pulso).
## ROUBA-POSTO: troca de posição uma única vez por encontro. A elite avança
## para a frente do porrada que já está engajado, enquanto o aliado é solto
## atrás dela e volta ao fluxo normal. Não altera lane nem cria uma segunda
## vaga; apenas muda o dono visual da linha de frente.
func _try_steal_post(troop: Dictionary) -> bool:
	if not bool(troop.get("variant_rouba_posto", false)) or game.animation_clock < float(troop.get("post_steal_cooldown_until", 0.0)):
		return false
	if not _decision_due(troop, "_post_steal_next_check_at"):
		return false
	# Já brigando: não larga a PRÓPRIA luta pra tomar a de outro no intervalo entre golpes.
	if ts._is_engaged(troop):
		return false
	var forward := 1.0 if troop.team == "blue" else -1.0
	var best: Dictionary = {}
	var best_distance := INF
	for ally in game.troops:
		if is_same(ally, troop) or ally.team != troop.team or ts._group_count(ally) <= 0:
			continue
		if ts._troop_slot_of_type(str(ally.get("type", ""))) != "melee_base":
			continue
		if not ts._is_engaged(ally) or not TroopBandLock.same_grid(game, troop, ally, ts):
			continue
		var ahead := (float(ally.x) - float(troop.x)) * forward
		if ahead < -0.25 or ahead > 1.6 or ahead >= best_distance:
			continue
		best_distance = ahead
		best = ally
	if best.is_empty():
		return false
	var elite_x := float(best.x) + forward * 0.28
	var ally_x := float(best.x) - forward * 0.62
	# A troca DESLIZA em vez de teleportar (mesmo trilho de x do empurrão).
	TroopRamPush.slide(game, troop, clampf(elite_x, 0.0, float(game.COLS)), POST_STEAL_SLIDE_SECONDS)
	TroopRamPush.slide(game, best, clampf(ally_x, 0.0, float(game.COLS)), POST_STEAL_SLIDE_SECONDS)
	ts.pairing.transfer(best, troop)
	best.erase("attack_locked_enemy")
	best.erase("combat_target_lock")
	best.erase("combat_target_lock_index")
	best.erase("engaged_tick")
	best["post_steal_released_at"] = game.animation_clock
	troop["post_steal_cooldown_until"] = game.animation_clock + 1.2
	if ts.combat != null and ts.combat.vfx != null:
		ts.combat.vfx._spawn_ram_impact(ts._troop_world_position(troop))
	return true


func _decision_due(troop: Dictionary, next_key: String) -> bool:
	var now: float = float(game.animation_clock)
	if now < float(troop.get(next_key, -1.0)):
		return false
	troop[next_key] = TroopAttackStagger.next_scan_at(now, troop, DECISION_RESCAN_SECONDS, "movement_post")
	return true


func _score_on_core(troop: Dictionary, scoring_blue: bool, via_lane: bool) -> void:
	# Dano de núcleo por corpo (2026-08-30).
	# ver docs/notas/troops__troop_movement.md#core-damage
	var core_damage: int
	if bool(troop.get("forge_troop", false)):
		core_damage = ts._group_count(troop)
	elif ts._troop_slot_of_type(str(troop.get("type", ""))) == "especial":
		core_damage = ts._group_count(troop) * (clampi(int(troop.get("visual_level", 1)), 1, 3) + 2)
	else:
		core_damage = ts._group_count(troop) * clampi(int(troop.get("visual_level", 1)), 1, 3)
	# variant_core_damage_bonus: AVANÇO (variante da torre ESPECIAL, ver
	# TowerVariants._apply_variant_mods). +0 pra toda tropa sem variante.
	core_damage += int(troop.get("variant_core_damage_bonus", 0))
	# HERÓI DE GUERRA: coroada tira +1 e volta pela torre (ver WarHero.on_scored).
	if game.war_hero != null:
		core_damage += game.war_hero.on_scored(troop)
	# TORRE MARCHANDO: o nível já contou acima; aqui o bônus e a saída do
	# tabuleiro (ver TowerMarch.on_scored).
	if game.tower_march != null:
		core_damage += game.tower_march.on_scored(troop)
	# HERÓI EM CAMPO: o nível 4 dele clampa em 3 na conta lá em cima, então o
	# extra da chegada do herói entra aqui (ver HeroLaneUnit.on_scored).
	if game.hero_lane_unit != null:
		core_damage += game.hero_lane_unit.on_scored(troop)
	if scoring_blue:
		game.red_core -= core_damage
		game.status = "Grupo azul atingiu o núcleo vermelho: -%d." % core_damage
		game._pulse_core("red", core_damage, via_lane)
	else:
		game.blue_core -= core_damage
		game.status = "Grupo vermelho atingiu seu núcleo: -%d." % core_damage
		game._pulse_core("blue", core_damage, via_lane)
	# SONDA DE DANO (ver scripts/ui/debug/damage_probe.gd).
	DamageProbe.note_core_hit(
		"red" if scoring_blue else "blue", core_damage,
		int(game.red_core) if scoring_blue else int(game.blue_core))


func _score_goal_x(troop: Dictionary, scoring_blue: bool) -> float:
	return pathing._score_goal_x(troop, scoring_blue)


func _instantiate_troop_body(troop_type: String) -> Node2D:
	return spawn._instantiate_troop_body(troop_type)



func _wide_converge_offset(troop: Dictionary) -> float:
	return pathing._wide_converge_offset(troop)


func _core_funnel_offset(troop: Dictionary) -> float:
	return pathing._core_funnel_offset(troop)


func _drift_inside_wide_lane(troop: Dictionary, delta: float) -> void:
	pathing._drift_inside_wide_lane(troop, delta)


func _row_span(troop: Dictionary) -> float:
	return pathing._row_span(troop)

func _apply_wide_separation(troop: Dictionary, delta: float) -> void:
	pathing._apply_wide_separation(troop, delta)


func _standoff_limit(troop: Dictionary) -> float:
	return pathing._standoff_limit(troop)


func _sidestep_around(troop: Dictionary, blocker: Dictionary, delta: float) -> void:
	pathing._sidestep_around(troop, blocker, delta)


func _break_formation(target: Dictionary) -> void:
	pathing._break_formation(target)


func _movement_is_blocked(troop: Dictionary) -> bool:
	return pathing._movement_is_blocked(troop)


func _live_troop_count(team: String, lane: int) -> int:
	return spawn._live_troop_count(team, lane)


func _lane_is_full(team: String, lane: int, troop_type: String = "") -> bool:
	return spawn._lane_is_full(team, lane, troop_type)


func _make_troop(team: String, lane: int, spawn_x: float, troop_type: String = "skeleton", visual_level: int = 1, wide_offset_hint: float = -1.0, forge_troop: bool = false) -> Dictionary:
	return spawn._make_troop(team, lane, spawn_x, troop_type, visual_level, wide_offset_hint, forge_troop)


func _spawn_wave(team: String, lane: int, troop_type: String = "skeleton", delay: float = 0.0, visual_level: int = 1, band: float = -1.0) -> void:
	spawn._spawn_wave(team, lane, troop_type, delay, visual_level, band)


func _queue_troop_spawn(team: String, lane: int, spawn_x: float, troop_type: String = "skeleton", visual_level: int = 1, delay: float = 0.0, wide_offset_hint: float = -1.0, forge_troop: bool = false, variant_mods: Dictionary = {}, source_tower: Variant = null) -> void:
	spawn._queue_troop_spawn(team, lane, spawn_x, troop_type, visual_level, delay, wide_offset_hint, forge_troop, variant_mods, source_tower)


func _lane_has_living_troop_type(team: String, troop_type: String, lane: int) -> bool:
	return spawn._lane_has_living_troop_type(team, troop_type, lane)


func _process_troop_spawn_queue(delta: float) -> void:
	spawn._process_troop_spawn_queue(delta)


func _apply_variant_mods(troop: Dictionary, mods: Dictionary) -> void:
	spawn._apply_variant_mods(troop, mods)


func _spawn_reviving_troop(owner: String, spawn_pos: Vector2, target_lane: int, troop_type: String, walk_in_duration: float = 0.0, visual_level: int = 1, target_wide_offset: float = -1.0) -> void:
	spawn._spawn_reviving_troop(owner, spawn_pos, target_lane, troop_type, walk_in_duration, visual_level, target_wide_offset)


func _spawn_charging_troop(owner: String, spawn_pos: Vector2, target: Dictionary, troop_type: String, damage: int, speed: float, visual_level: int = 1) -> void:
	spawn._spawn_charging_troop(owner, spawn_pos, target, troop_type, damage, speed, visual_level)


func _queue_troop_death(troop: Dictionary) -> void:
	spawn._queue_troop_death(troop)


func _free_troop_visual(troop: Dictionary) -> void:
	spawn._free_troop_visual(troop)


func _set_troops(new_troops: Array[Dictionary]) -> void:
	spawn._set_troops(new_troops)

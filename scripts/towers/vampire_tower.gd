extends RefCounted
class_name VampireTower
const PROJECTILE_VISUAL_DEPTH := preload("res://scripts/rendering/projectile_visual_depth.gd")
const TOWER_PROJECTILE_FLIGHT := preload("res://scripts/towers/tower_projectile_flight.gd")
const LAZY_ART := preload("res://scripts/data/lazy_art.gd")
const VAMPIRE_MIST_VOLLEY := preload("res://scripts/towers/vampire_mist_volley.gd")
## vampire_tower.gd — módulos do Vampiro e a implementação histórica do Núcleo
## de Runas, tirados de tower_system.gd no split de 2026-08-24
## (o arquivo tinha passado de 2200 linhas, ver REFACTOR_NOTES.md).
## ⚠ DONO ATUAL (troca de 2026-08-27, confirmada 2026-09-08): a torre
## A especial do Infernal é o Núcleo de Runas (_infernal_special_fire /
## _rune_core_capture / INFERNAL_SPECIAL_STATS),
## ver docs/notas/towers__vampire_tower.md#cabecalho
var game: Node2D
var core: TowerSystem
## Caixão (melee_base, 2026-09-16): tampa abre e sai um morcego — substituiu
## Lápide + canhão, que ficam neste arquivo só como histórico.
var coffin: VampireCoffin
var _rune_conversions_by_cell: Dictionary = {}
var _vampire_coffin_cycles: Dictionary = {}

func _init(match_node: Node2D, tower_system: TowerSystem) -> void:
	game = match_node
	core = tower_system
	coffin = VampireCoffin.new(match_node, tower_system)


## Mesma busca acima, mas coleta uma SÉRIE numerada (tiro1, tiro2, ...
## ver docs/notas/towers__vampire_tower.md#vampire-marker-series
func _vampire_marker_series(cell: Vector2i, name_prefix: String) -> Array[Vector2]:
	var positions: Array[Vector2] = []
	var level_node := core._tower_level_node(cell)
	if level_node == null:
		return positions
	var found: Array[Array] = []
	for child in level_node.get_children():
		var child_name := str(child.name)
		if not child_name.begins_with(name_prefix):
			continue
		var suffix := child_name.substr(name_prefix.length())
		if not suffix.is_valid_int():
			continue
		var marker := child as Node2D
		if marker == null:
			continue
		found.append([int(suffix), marker.global_position])
	found.sort_custom(func(a, b): return int(a[0]) < int(b[0]))
	for entry in found:
		positions.append(entry[1])
	return positions

## Cria uma tropa "renascendo": nasce parada em spawn_pos tocando a animação de morte…
## ver docs/notas/towers__vampire_tower.md#vampire-grave-fire

func _vampire_grave_fire(cell: Vector2i, owner: String) -> void:
	var grave_stats: Dictionary = game.VAMPIRE_GRAVE_STATS.get(core._tower_level(cell), game.VAMPIRE_GRAVE_STATS[1])
	var target_lane: int = game._nearest_lane(cell.y)
	var tower_node := game.tower_nodes.get(cell) as Node2D
	# O morto-vivo nasce no marcador "Zombie" (Area2D torre1/NivelX/Zombie que o usuário…
	# ver docs/notas/towers__vampire_tower.md#spawn-pos
	var spawn_pos: Vector2 = core._vampire_marker_position(cell, "Zombie")
	# Caminhada até a lane 3x mais devagar que o padrão (pedido do usuário
	# 2026-08-27: "está quase instantâneo"). Só o zumbi da lápide — o revive do
	# núcleo de runas continua no tempo curto (ver _spawn_reviving_troop).
	var walk_in: float = float(game.VAMPIRE_REVIVE_WALK_IN_DURATION) * 3.0
	# Sempre 1 zumbi por rajada (nerf 2026-09-08: "estava nascendo 2, é pra
	# nascer só 1") — mas no MESMO nível da torre, pra escalar com upgrade em
	# vez de escalar em quantidade (ver comentário de VAMPIRE_GRAVE_STATS).
	var tower_level := core._tower_level(cell)
	var target_wide_offset := MarchBand.for_tower(game, cell) if game.wide_central_lane else -1.0
	game.troop_system._spawn_reviving_troop(owner, spawn_pos, target_lane, game.VAMPIRE_GRAVE_TROOP_TYPE, walk_in, tower_level, target_wide_offset)
	_vampire_grave_strike(cell, owner, grave_stats)
	# Bug 2026-08-21: essa era a única das 4 torres do vampiro que nunca chamava o…
	# ver docs/notas/towers__vampire_tower.md#audio-manager
	var audio_manager := game.get_node_or_null("/root/AudioManager")
	if audio_manager != null and tower_node != null and audio_manager.has_method("play_tower_shot"):
		audio_manager.call("play_tower_shot", str(tower_node.get("tower_audio_id")), core._tower_level(cell))
	# O canhão NÃO sai daqui — ele tem ritmo próprio (VAMPIRE_CANNON_COOLDOWN),
	# tocado por TowerSystem._update_vampire_cannons a cada frame, pra não ficar
	# preso na cadência lenta do spawn de zumbi.

## Canhão em cima do túmulo (Torre_Vampire_MeleeBase, nó "canhao" dentro do nível…
## ver docs/notas/towers__vampire_tower.md#vampire-cannon-aim-time
const VAMPIRE_CANNON_AIM_TIME := 0.18
const VAMPIRE_CANNON_FIRE_FRAME := 3
## O canhão segue a cadência comum da Base enquanto os arquétipos estão
## simétricos; seu disparo continua separado da invocação de zumbi.
const TOWER_BASELINE := preload("res://tuning/tower_baseline_tuning.tres")
const VAMPIRE_CANNON_COOLDOWN := TOWER_BASELINE.base_cooldown

## O nó "canhao" do NÍVEL ATUAL da torre — o usuário desenhou um canhão dentro
## de cada Nivel1/2/3 (torre1/NivelX/canhao), então não dá pra fixar "Nivel1".
## core._tower_level_node já resolve o nó do nível visível.
func _vampire_cannon_node(cell: Vector2i) -> Node2D:
	var level_node := core._tower_level_node(cell)
	if level_node == null:
		return null
	return level_node.get_node_or_null("canhao") as Node2D

## Devolve true quando um tiro foi agendado (mira/anima/dispara), false quando
## não havia canhão ou nenhum inimigo em campo — TowerSystem._update_vampire_cannons usa
## isso pra só gastar o cooldown quando o canhão realmente atira.
func _vampire_cannon_fire(cell: Vector2i, owner: String) -> bool:
	var cannon := _vampire_cannon_node(cell)
	if cannon == null:
		return false
	var muzzle := cannon.get_node_or_null("Tiro1") as Node2D
	# Régua da escolha de alvo: a BORDA DA ZONA VIRADA PRA LANE, não o canhão cru.
	# ver docs/notas/towers__vampire_tower.md#scan-from
	var scan_from := Vector2(cannon.global_position.x, game._cell_to_pos(Vector2i(cell.x, core._vampire_cannon_scan_row(cell))).y)
	var candidates: Array[Dictionary] = []
	for troop in game.troops:
		if str(troop.get("team", "")) == owner or game.troop_system._group_count(troop) <= 0:
			continue
		candidates.append(troop)
	candidates = core.dmg.prefer_marching_troops(candidates)
	var best: Dictionary = {}
	var best_distance := INF
	for troop in candidates:
		var troop_position: Vector2 = game.troop_system._troop_world_position(troop)
		# SEM alcance (pedido do usuário 2026-09-07): o canhão não usa mais o quadrado padrão…
		# ver docs/notas/towers__vampire_tower.md#distance
		var distance := scan_from.distance_to(troop_position)
		if distance < best_distance:
			best_distance = distance
			best = troop
	if best.is_empty():
		return false
	var target_pos: Vector2 = game.troop_system._troop_world_position(best)
	var fire_anim: String = str(cannon.get("animation"))
	if fire_anim == "":
		fire_anim = "default"
	var frame_delay := 0.0
	var frames: SpriteFrames = cannon.get("sprite_frames")
	if frames != null and frames.has_animation(fire_anim):
		frame_delay = core._sprite_frame_start_time(frames, fire_anim, VAMPIRE_CANNON_FIRE_FRAME)
	var tween: Tween = game.create_tween()
	# 1) Mira girando o cano: quanto o vetor pivô->boca precisa virar pra
	# apontar no alvo. Sem o marcador Tiro1 não dá pra saber a orientação da
	# arte, então pula a rotação (a bala nasce no pivô do canhão).
	if muzzle != null:
		var current := muzzle.global_position - cannon.global_position
		var desired := target_pos - cannon.global_position
		if not current.is_zero_approx() and not desired.is_zero_approx():
			tween.tween_property(cannon, "rotation", cannon.rotation + current.angle_to(desired), VAMPIRE_CANNON_AIM_TIME)
	# 2) Toca a animação do canhão do 1º frame e 3) só dispara no 4º frame.
	# ver docs/notas/towers__vampire_tower.md#bloco-10
	tween.tween_callback(_vampire_record_cannon_aim.bind(cell, fire_anim))
	tween.tween_callback(_vampire_play_cannon_anim.bind(cell, fire_anim))
	tween.tween_interval(frame_delay)
	tween.tween_callback(_vampire_launch_cannon_ball.bind(cell, owner))
	return true

## HOST: manda pro cliente o ângulo em que o cano parou + a animação de tiro
## (ver NetMatch.record_cannon_aim / NetVfxReplay._replay_cannon_aim). No-op
## fora do online.
func _vampire_record_cannon_aim(cell: Vector2i, anim: String) -> void:
	if game.net_match == null or not game.net_match.has_method("record_cannon_aim"):
		return
	var cannon := _vampire_cannon_node(cell)
	if cannon == null:
		return
	game.net_match.record_cannon_aim(cell, cannon.rotation, anim)

func _vampire_play_cannon_anim(cell: Vector2i, anim: String) -> void:
	var cannon := _vampire_cannon_node(cell) as AnimatedSprite2D
	if cannon == null or cannon.sprite_frames == null or not cannon.sprite_frames.has_animation(anim):
		return
	cannon.frame = 0
	cannon.play(anim)

## Ângulos (em radianos, relativos ao rumo reto) de cada bola da salva por nível…
## ver docs/notas/towers__vampire_tower.md#vampire-cannon-spread-deg
const VAMPIRE_CANNON_SPREAD_DEG := 30.0

func _vampire_cannon_shot_angles(level: int) -> Array[float]:
	var spread := deg_to_rad(VAMPIRE_CANNON_SPREAD_DEG)
	var angles: Array[float] = [0.0]
	if level >= 2:
		angles.append(spread)
		angles.append(-spread)
	if level >= 3:
		angles.append(spread * 0.5)
		angles.append(-spread * 0.5)
	return angles

func _vampire_launch_cannon_ball(cell: Vector2i, owner: String) -> void:
	var cannon := _vampire_cannon_node(cell)
	if cannon == null:
		return
	var muzzle := cannon.get_node_or_null("Tiro1") as Node2D
	var muzzle_pos: Vector2 = muzzle.global_position if muzzle != null else cannon.global_position
	# Rumo = linha pivô->boca DEPOIS da rotação (é o que o cano está apontando
	# de verdade agora). Se a boca coincidir com o pivô, cai pra direção do
	# próprio ângulo do canhão.
	var direction := muzzle_pos - cannon.global_position
	if direction.is_zero_approx():
		direction = Vector2.RIGHT.rotated(cannon.global_rotation)
	var damage := int(core._tower_stats(cell).get("damage", 2))
	var level := core._tower_level(cell)
	for angle in _vampire_cannon_shot_angles(level):
		_vampire_spawn_cannon_ball(cell, muzzle_pos, direction.rotated(angle), owner, damage, level)
	var audio_manager := game.get_node_or_null("/root/AudioManager")
	if audio_manager != null and audio_manager.has_method("play_cannon_shot"):
		audio_manager.call("play_cannon_shot", level)

## Uma bola da salva: nasce na boca, viaja RETO no `direction` dado e some.
## O golpe da bala: dano na tropa que ela encostar + som de "dano" do canhão
## (só quando acerta de verdade, não quando erra e some).
func _vampire_spawn_cannon_ball(cell: Vector2i, muzzle_pos: Vector2, direction: Vector2, owner: String, damage: int, level: int) -> void:
	var ball := game.VAMPIRE_CANNON_BALL_SCENE.instantiate() as Node2D
	if ball == null:
		return
	game.add_child(ball)
	ball.global_position = muzzle_pos
	PROJECTILE_VISUAL_DEPTH.set_below_actors(ball)
	var on_hit := func(troop: Dictionary) -> void:
		core._apply_tower_hit(troop, damage, cell)
		var am := game.get_node_or_null("/root/AudioManager")
		if am != null and am.has_method("play_cannon_impact"):
			am.call("play_cannon_impact", level)
	if ball.has_method("launch"):
		ball.call("launch", direction, owner, game, on_hit)
	# ONLINE (2026-09-07): o cliente não simula combate, então sem isto a bala…
	# ver docs/notas/towers__vampire_tower.md#bloco-12
	if game.net_match != null and game.net_match.has_method("record_straight_shot"):
		game.net_match.record_straight_shot(game.VAMPIRE_CANNON_BALL_SCENE.resource_path, muzzle_pos, direction)

## Golpe da mão fantasma (2026-08-22, pedido do usuário: "o ataque da torre do zumbi…
## ver docs/notas/towers__vampire_tower.md#vampire-grave-hit-frame
const VAMPIRE_GRAVE_HIT_FRAME := 6
const VAMPIRE_GRAVE_STRIKE_ANIMATION := "default"

func _vampire_grave_strike(cell: Vector2i, owner: String, grave_stats: Dictionary) -> void:
	var damage := int(grave_stats.get("damage", 0))
	if damage <= 0:
		return
	var origin: Vector2 = game._cell_to_pos(cell)
	var candidates: Array[int] = []
	for index in game.troops.size():
		var troop: Dictionary = game.troops[index]
		if troop.team == owner or game.troop_system._group_count(troop) <= 0:
			continue
		if str(troop.get("outro", "")) != "":
			continue
		var troop_position: Vector2 = game.troop_system._troop_world_position(troop)
		# 2026-08-30: era game.VAMPIRE_GRAVE_RANGE (raio próprio de 3 grids).
		# Hoje a lápide usa o alcance padrão da torre, igual todo mundo.
		if not core._tower_reaches(cell, troop_position):
			continue
		if not TowerVariantEffects.tower_can_target(troop, game.animation_clock):
			continue
		candidates.append(index)
	var best_index := -1
	var best_distance := INF
	for index in core.dmg.prefer_marching(candidates):
		var troop_position: Vector2 = game.troop_system._troop_world_position(game.troops[index])
		var distance := origin.distance_to(troop_position)
		if distance >= best_distance:
			continue
		best_distance = distance
		best_index = index
	if best_index < 0:
		return
	var tower_node := game.tower_nodes.get(cell) as Node2D
	if tower_node == null or not tower_node.has_method("get_projectile_scene"):
		return
	var projectile_scene: PackedScene = tower_node.call("get_projectile_scene", core._tower_level(cell)) as PackedScene
	if projectile_scene == null:
		return
	var projectile := projectile_scene.instantiate() as Node2D
	if projectile == null:
		return
	var target: Dictionary = game.troops[best_index]
	var caster_position: Vector2 = tower_node.global_position
	game.add_child(projectile)
	projectile.position = caster_position
	PROJECTILE_VISUAL_DEPTH.set_below_actors(projectile)
	var sprite := projectile.get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
	if sprite == null or sprite.sprite_frames == null or not sprite.sprite_frames.has_animation(VAMPIRE_GRAVE_STRIKE_ANIMATION):
		projectile.queue_free()
		return
	sprite.animation_finished.connect(projectile.queue_free)
	sprite.play(VAMPIRE_GRAVE_STRIKE_ANIMATION)
	var hit_delay := core._sprite_frame_start_time(sprite.sprite_frames, VAMPIRE_GRAVE_STRIKE_ANIMATION, VAMPIRE_GRAVE_HIT_FRAME)
	var tween: Tween = game.create_tween()
	tween.tween_interval(hit_delay)
	tween.tween_callback(_launch_vampire_grave_bolt.bind(cell, caster_position, target, damage))

## Bolinha de ectoplasma (game.VAMPIRE_GRAVE_BOLT_SCENE, Particles2D puro, sem sprite)…
## ver docs/notas/towers__vampire_tower.md#launch-vampire-grave-bolt
func _launch_vampire_grave_bolt(cell: Vector2i, source_position: Vector2, target: Dictionary, damage: int) -> void:
	var target_position: Vector2 = game.troop_system._troop_world_position(target)
	var bolt := game.VAMPIRE_GRAVE_BOLT_SCENE.instantiate() as Node2D
	if bolt == null:
		return
	game.add_child(bolt)
	bolt.position = source_position
	PROJECTILE_VISUAL_DEPTH.set_below_actors(bolt)
	if game.net_match != null:
		game.net_match.record_projectile(game.VAMPIRE_GRAVE_BOLT_SCENE.resource_path, source_position, target_position, 1, int(target.get("net_id", 0)))
	var travel_direction := target_position - source_position
	if not travel_direction.is_zero_approx():
		bolt.rotation = travel_direction.angle()
	var tween: Tween = game.create_tween()
	if TOWER_PROJECTILE_FLIGHT._should_home(bolt, target, game):
		tween.tween_method(TOWER_PROJECTILE_FLIGHT._move_projectile_homing_lively.bind(bolt, source_position, target_position, target, game, 0.0, 0.0, 0.0), 0.0, 1.0, game.RANGED_PROJECTILE_TRAVEL_TIME)
	else:
		tween.tween_property(bolt, "position", target_position, game.RANGED_PROJECTILE_TRAVEL_TIME)
	tween.tween_callback(func() -> void:
		var impact_position := bolt.position if is_instance_valid(bolt) else target_position
		_apply_vampire_grave_strike_damage(cell, target, damage, impact_position)
	)
	tween.tween_callback(bolt.queue_free)

func _apply_vampire_grave_strike_damage(cell: Vector2i, target: Dictionary, damage: int, target_position: Vector2) -> void:
	game._spawn_missile_impact_effect(target_position)
	if game.troop_system._group_count(target) <= 0:
		return
	game.troop_system._damage_group(target, game.tower_system._tower_damage(damage, cell))
	var surviving_troops: Array[Dictionary] = []
	for troop in game.troops:
		if game.troop_system._group_count(troop) > 0:
			surviving_troops.append(troop)
	game.troop_system._set_troops(surviving_troops)
	game.troop_system.combat.targeting.invalidate()
	var audio_manager := game.get_node_or_null("/root/AudioManager")
	var tower_node := game.tower_nodes.get(cell) as Node2D
	if audio_manager != null and tower_node != null and audio_manager.has_method("play_tower_impact"):
		audio_manager.call("play_tower_impact", str(tower_node.get("tower_audio_id")), core._tower_level(cell))

## melee_especial do vampiro ("Caixão elite" -> Emboscada, ver…
## ver docs/notas/towers__vampire_tower.md#vampire-mist-fire
func _vampire_mist_fire(cell: Vector2i, owner: String) -> void:
	if _vampire_coffin_cycles.has(cell):
		return
	var origin: Vector2 = game._cell_to_pos(cell)
	var level_stats: Dictionary = game.VAMPIRE_MIST_STATS.get(core._tower_level(cell), game.VAMPIRE_MIST_STATS[1])
	# Alvos guardados como Dictionaries (tipo-referência), não índices — o ritual do…
	# ver docs/notas/towers__vampire_tower.md#enemies
	var enemies: Array[Dictionary] = []
	for troop in game.troops:
		if troop.team == owner or game.troop_system._group_count(troop) <= 0:
			continue
		if str(troop.get("outro", "")) != "":
			continue
		# Mesmo teste das outras torres: anel da elite + só a própria lane.
		# ver docs/notas/towers__vampire_tower.md#vampire-mist-trigger-rect
		if core._tower_reaches(cell, game.troop_system._troop_world_position(troop)):
			enemies.append(troop)
	enemies = core.dmg.prefer_marching_troops(enemies)
	# MESMO TETO DO LEQUE (ver TowerBaselineTuning.elite_max_targets): o caixão
	# é o melee_especial do vampiro e não passa por TowerDamage._elite_targets,
	# então o corte é repetido aqui — e aqui a lista ainda está na ordem de
	# game.troops, por isso ordena pela distância antes de cortar.
	var elite_cap: int = TowerDamage.BASELINE.elite_max_targets(core._tower_level(cell))
	if elite_cap > 0 and enemies.size() > elite_cap:
		# A ORDEM DE MIRA (ver TowerAim) decide quem sobrevive ao corte; sem
		# ordem escolhida ela ordena pela distância, como antes.
		TowerAim.sort_troops(game, cell, enemies, origin)
		enemies = enemies.slice(0, elite_cap)
	var pulsed := false
	var ritual_beat := int(game.beat)
	# SALVA CHEIA (ver EliteVolley): a elite de área abre o caixão e completa
	# a salva com pontos aleatórios mesmo sem inimigos no alcance.
	var full_volley := EliteVolley.enabled()
	if not enemies.is_empty() or full_volley:
		_vampire_cultist_ritual(cell, owner, enemies, int(level_stats.get("damage", 0)), ritual_beat)
		pulsed = true
	if not pulsed:
		return
	var audio_manager := game.get_node_or_null("/root/AudioManager")
	var tower_node := game.tower_nodes.get(cell) as Node2D
	if audio_manager != null and tower_node != null and audio_manager.has_method("play_tower_shot"):
		audio_manager.call("play_tower_shot", str(tower_node.get("tower_audio_id")), core._tower_level(cell))

## Sequência inteira do Caixão elite (pedido do usuário 2026-08-27, ver…
## ver docs/notas/towers__vampire_tower.md#vampire-cultist-pray-animation
const VAMPIRE_CULTIST_PRAY_ANIMATION := "down_pray"
const VAMPIRE_CULTIST_IDLE_ANIMATION := "down_idle"
const VAMPIRE_COFFIN_RESET_DELAY := 0.4
## Dano garantido do PRÓPRIO baforão a cada abertura do caixão (2026-08-30, pedido do…
## ver docs/notas/towers__vampire_tower.md#vampire-mist-damage-per-pulse
const VAMPIRE_MIST_DAMAGE_PER_PULSE := {1: 1, 2: 2, 3: 3}
const VAMPIRE_SKELETON_PROJECTILE_SCENE_PATH := "res://scenes/Projectiles/VampireSkeletonProjectile.tscn"
const VAMPIRE_SKELETON_PROJECTILE_SPEED_MULT := 3.0

## Controla os dois visuais do caixão elite: fechado e aberto.
## ver docs/notas/towers__vampire_tower.md#vampire-show-coffin
func _vampire_show_coffin(coffin_closed: CanvasItem, coffin_open: CanvasItem, state: String) -> void:
	if coffin_closed != null:
		coffin_closed.visible = state == "closed"
	if coffin_open != null:
		coffin_open.visible = state == "open"

func _vampire_cultist_ritual(cell: Vector2i, owner: String, enemies: Array[Dictionary], damage: int, ritual_beat: int = -1) -> void:
	if ritual_beat < 0:
		ritual_beat = int(game.beat)
	var guided_coffin_cycle: bool = VAMPIRE_MIST_VOLLEY.enabled()
	if guided_coffin_cycle:
		_vampire_coffin_cycles[cell] = true
	var level_node := core._tower_level_node(cell)
	var cultist := level_node.get_node_or_null("Cultista") as AnimatedSprite2D if level_node != null else null
	var coffin_closed := level_node.get_node_or_null("Caixao_Fechado") as CanvasItem if level_node != null else null
	var coffin_open := level_node.get_node_or_null("Caixao_Aberto") as CanvasItem if level_node != null else null
	var mist := level_node.get_node_or_null("NevoaVerde") as CPUParticles2D if level_node != null else null
	var muzzle := level_node.get_node_or_null("Tiro1") as Node2D if level_node != null else null
	var muzzle_pos: Vector2 = muzzle.global_position if muzzle != null else game._cell_to_pos(cell)
	if cultist != null and cultist.sprite_frames != null and cultist.sprite_frames.has_animation(VAMPIRE_CULTIST_PRAY_ANIMATION):
		cultist.frame = 0
		cultist.play(VAMPIRE_CULTIST_PRAY_ANIMATION)
		core._record_tower_attack_animation(cell, cultist, VAMPIRE_CULTIST_PRAY_ANIMATION, VAMPIRE_CULTIST_IDLE_ANIMATION)
	_vampire_show_coffin(coffin_closed, coffin_open, "open")
	if mist != null:
		mist.visible = true
		mist.emitting = true
	var pray_duration := 0.8
	if cultist != null and cultist.sprite_frames != null and cultist.sprite_frames.has_animation(VAMPIRE_CULTIST_PRAY_ANIMATION):
		var frame_count := cultist.sprite_frames.get_frame_count(VAMPIRE_CULTIST_PRAY_ANIMATION)
		var anim_speed := cultist.sprite_frames.get_animation_speed(VAMPIRE_CULTIST_PRAY_ANIMATION)
		if anim_speed > 0.0:
			pray_duration = float(frame_count) / anim_speed
	# NÉVOA GUIADA (2026-09-28): 1 fio por alvo sai da névoa do caixão, sem
	# mordida no caixão e sem esqueletos. O caixão fecha após o último disparo.
	# ver docs/notas/towers__vampire_tower.md#nevoa-guiada
	if guided_coffin_cycle:
		var from: Vector2 = mist.global_position if mist != null else muzzle_pos
		var last_launch: float = VAMPIRE_MIST_VOLLEY.launch(game, core, cell, owner, enemies, damage, from, ritual_beat)
		_vampire_schedule_coffin_cycle(cell, coffin_closed, coffin_open, mist, cultist, last_launch)
		return
	# NO INSTANTE em que o caixão abre, o baforão causa dano: TODO inimigo capturado no telegraph…
	# ver docs/notas/towers__vampire_tower.md#mist-bite
	var mist_bite := int(VAMPIRE_MIST_DAMAGE_PER_PULSE.get(core._tower_level(cell), 1))
	for enemy in enemies:
		if game.troop_system._group_count(enemy) > 0:
			enemy["hurt_started"] = game.animation_clock
			game.tower_system._apply_tower_hit(enemy, mist_bite, cell)
	var tween: Tween = game.create_tween()
	tween.tween_interval(pray_duration)
	tween.tween_callback(_vampire_unleash_cultist.bind(cell, owner, enemies, damage, muzzle_pos, coffin_closed, coffin_open, mist, cultist, ritual_beat))

## Segunda metade da rajada — o caixão continua ABERTO daqui em diante (não troca mais…
## ver docs/notas/towers__vampire_tower.md#vampire-unleash-cultist
func _vampire_unleash_cultist(cell: Vector2i, owner: String, enemies: Array[Dictionary], damage: int, muzzle_pos: Vector2, coffin_closed: CanvasItem, coffin_open: CanvasItem, mist: CPUParticles2D, cultist: AnimatedSprite2D, ritual_beat: int) -> void:
	if int(game.beat) != ritual_beat:
		if core._tower_level_node(cell) != null:
			_vampire_reset_cultist(cell, coffin_closed, coffin_open, mist, cultist)
		return
	# A torre pode ter sido destruída/capturada durante a reza (0.8s dá
	# tempo de sobra) — sem essa checagem a animação de uma torre que
	# já nem é mais do owner continuaria golpeando.
	if core._is_tower_disabled(cell) or str(game.towers.get(cell, "neutral")) != owner:
		return
	_vampire_launch_skeleton_wave(cell, owner, enemies, damage, muzzle_pos, coffin_closed, coffin_open, mist, cultist, ritual_beat)

## A leva inteira da rajada: até 2/4/6 projéteis-esqueleto por nível, sem unidades reais…
## ver docs/notas/towers__vampire_tower.md#vampire-launch-skeleton-wave
func _vampire_launch_skeleton_wave(cell: Vector2i, owner: String, enemies: Array[Dictionary], damage: int, muzzle_pos: Vector2, coffin_closed: CanvasItem, coffin_open: CanvasItem, mist: CPUParticles2D, cultist: AnimatedSprite2D, shot_beat: int) -> void:
	var live_enemies: Array[Dictionary] = []
	for enemy in enemies:
		if game.troop_system._group_count(enemy) > 0:
			live_enemies.append(enemy)
	var shot_count := 0
	var step := 0.0
	if not live_enemies.is_empty():
		TowerAim.sort_troops(game, cell, live_enemies, muzzle_pos)
	# UM ESQUELETO POR ALVO, igual às outras três elites (2026-09-18): era
	# o NÍVEL da torre (1/2/3), então o caixão mordia até 9 na névoa e só
	# perseguia 3. Agora o teto é o mesmo do leque.
	var skeleton_count := TowerDamage.BASELINE.elite_max_targets(core._tower_level(cell))
	var shots: Array = live_enemies.slice(0, skeleton_count) if skeleton_count > 0 else live_enemies.duplicate()
	# SALVA CHEIA (ver EliteVolley): o que sobra corre até um ponto do chão.
	shots = EliteVolley.fill(game, core, cell, shots)
	shot_count = shots.size()
	if shot_count > 0:
		step = EliteFanCadence.step_for(core, cell, shot_count)
		for index in range(shot_count):
			var target = shots[index]
			# A arte do esqueleto só tem 3 degraus — o 4º alvo em diante repete o 3.
			var skeleton_level := clampi(index + 1, 1, 3)
			var launch_delay := float(index) * step
			var launch := _vampire_launch_skeleton_at_point.bind(cell, owner, target, damage, muzzle_pos, skeleton_level, shot_beat) if target is Vector2 \
				else _vampire_launch_skeleton.bind(cell, owner, target, damage, muzzle_pos, skeleton_level, shot_beat)
			if is_zero_approx(launch_delay):
				launch.call()
			else:
				var launch_tween: Tween = game.create_tween()
				launch_tween.tween_interval(launch_delay)
				launch_tween.tween_callback(launch)
	var last_launch_delay := float(maxi(shot_count - 1, 0)) * step
	var finish_tween: Tween = game.create_tween()
	finish_tween.tween_interval(last_launch_delay)
	finish_tween.tween_callback(_vampire_finish_coffin_attack.bind(cell, coffin_closed, coffin_open, mist, cultist))

## Mantém o caixão aberto durante o respiro após o último disparo e então o fecha.
func _vampire_finish_coffin_attack(cell: Vector2i, coffin_closed: CanvasItem, coffin_open: CanvasItem, mist: CPUParticles2D, cultist: AnimatedSprite2D) -> void:
	var reset_tween: Tween = game.create_tween()
	reset_tween.tween_interval(VAMPIRE_COFFIN_RESET_DELAY)
	reset_tween.tween_callback(_vampire_reset_cultist.bind(cell, coffin_closed, coffin_open, mist, cultist))

## Abre junto do primeiro fio, fecha no último disparo e fica fechado pelo
## mesmo tempo que permaneceu aberto antes de aceitar outra salva.
func _vampire_schedule_coffin_cycle(cell: Vector2i, coffin_closed: CanvasItem, coffin_open: CanvasItem, mist: CPUParticles2D, cultist: AnimatedSprite2D, open_duration: float) -> void:
	var duration := maxf(open_duration, 0.01)
	var open_timer := game.get_tree().create_timer(duration)
	open_timer.timeout.connect(_vampire_close_coffin.bind(cell, coffin_closed, coffin_open, mist, cultist, duration))


func _vampire_close_coffin(cell: Vector2i, coffin_closed: CanvasItem, coffin_open: CanvasItem, mist: CPUParticles2D, cultist: AnimatedSprite2D, idle_duration: float) -> void:
	_vampire_reset_cultist(cell, coffin_closed, coffin_open, mist, cultist)
	var idle_timer := game.get_tree().create_timer(idle_duration)
	idle_timer.timeout.connect(_vampire_finish_coffin_idle.bind(cell))


func _vampire_finish_coffin_idle(cell: Vector2i) -> void:
	_vampire_coffin_cycles.erase(cell)

## Um esqueleto sai de "Tiro1" como projétil visual; não cria uma tropa real.
## ver docs/notas/towers__vampire_tower.md#vampire-launch-skeleton
func _vampire_launch_skeleton(cell: Vector2i, owner: String, target: Dictionary, damage: int, muzzle_pos: Vector2, level: int = 1, shot_beat: int = -1) -> void:
	if (shot_beat >= 0 and int(game.beat) != shot_beat) or game.troop_system._group_count(target) <= 0:
		return
	var projectile := _vampire_create_skeleton_projectile(muzzle_pos, level)
	if projectile != null:
		projectile.call("launch_troop", game, owner, target, damage, float(game.TROOP_SPEED) * VAMPIRE_SKELETON_PROJECTILE_SPEED_MULT, shot_beat)
	_vampire_play_skeleton_shot(cell)

## SALVA CHEIA (ver EliteVolley): projétil esqueleto que cai num ponto do chão.
func _vampire_launch_skeleton_at_point(cell: Vector2i, owner: String, point: Vector2, damage: int, muzzle_pos: Vector2, level: int = 1, shot_beat: int = -1) -> void:
	if (shot_beat >= 0 and int(game.beat) != shot_beat) or core._is_tower_disabled(cell) or str(game.towers.get(cell, "neutral")) != owner:
		return
	var projectile := _vampire_create_skeleton_projectile(muzzle_pos, level)
	if projectile != null:
		projectile.call("launch_ground", game, owner, point, damage, float(game.TROOP_SPEED) * VAMPIRE_SKELETON_PROJECTILE_SPEED_MULT, shot_beat)
	_vampire_play_skeleton_shot(cell)


func _vampire_create_skeleton_projectile(muzzle_pos: Vector2, level: int) -> Node2D:
	var scene := LAZY_ART.scene(VAMPIRE_SKELETON_PROJECTILE_SCENE_PATH)
	if scene == null:
		return null
	var projectile := scene.instantiate() as Node2D
	if projectile == null:
		return null
	projectile.set("level", clampi(level, 1, 3))
	game.add_child(projectile)
	projectile.global_position = muzzle_pos
	PROJECTILE_VISUAL_DEPTH.set_below_actors(projectile)
	return projectile


func _vampire_play_skeleton_shot(cell: Vector2i) -> void:
	var audio_manager := game.get_node_or_null("/root/AudioManager")
	var tower_node := game.tower_nodes.get(cell) as Node2D
	if audio_manager != null and tower_node != null and audio_manager.has_method("play_tower_shot"):
		audio_manager.call("play_tower_shot", str(tower_node.get("tower_audio_id")), core._tower_level(cell))

## Fecha o ciclo: caixão aberto -> fechado, névoa apaga, cultista volta a
## ficar parado (down_idle) até o próximo inimigo entrar no alcance.
func _vampire_reset_cultist(cell: Vector2i, coffin_closed: CanvasItem, coffin_open: CanvasItem, mist: CPUParticles2D, cultist: AnimatedSprite2D) -> void:
	_vampire_show_coffin(coffin_closed, coffin_open, "closed")
	if mist != null:
		mist.emitting = false
		mist.visible = false
	if cultist != null and cultist.sprite_frames != null and cultist.sprite_frames.has_animation(VAMPIRE_CULTIST_IDLE_ANIMATION):
		cultist.play(VAMPIRE_CULTIST_IDLE_ANIMATION)

## alcance do vampiro ("Caixão arremessado", ver game.VAMPIRE_RANGED_STATS)…
## ver docs/notas/towers__vampire_tower.md#vampire-coffin-tower-cap
const VAMPIRE_COFFIN_TOWER_CAP := 2
const VAMPIRE_COFFIN_TOWER_CAP_LEVEL_3 := 3
## Dano por tique da área do caixão.
## ver docs/notas/towers__vampire_tower.md#vampire-coffin-damage-per-tick
const VAMPIRE_COFFIN_DAMAGE_PER_TICK := 1
const VAMPIRE_COFFIN_DAMAGE_MULT_BY_LEVEL := {1: 1.0, 2: 1.5, 3: 2.0}

## Quadro (0-based) da estocada do Coveiro em que o caixão sai = o 7º.
const VAMPIRE_RANGED_RELEASE_FRAME := 6

func _vampire_ranged_fire(cell: Vector2i, owner: String) -> void:
	var origin: Vector2 = game._cell_to_pos(cell)
	var level := core._tower_level(cell)
	var candidates: Array[int] = []
	for index in game.troops.size():
		var troop: Dictionary = game.troops[index]
		if troop.team == owner or game.troop_system._group_count(troop) <= 0:
			continue
		if str(troop.get("outro", "")) != "":
			continue
		if not core._tower_reaches(cell, game.troop_system._troop_world_position(troop)):
			continue
		if not TowerVariantEffects.tower_can_target(troop, game.animation_clock):
			continue
		candidates.append(index)
	var best_index := -1
	var best_hp := -1
	for index in core.dmg.prefer_marching(candidates):
		var troop: Dictionary = game.troops[index]
		var hp: int = game.troop_system._group_total_hp(troop)
		if hp > best_hp:
			best_hp = hp
			best_index = index
	if best_index < 0:
		return
	var target: Dictionary = game.troops[best_index]
	var target_lane: int = int(target.lane)
	# O caixão só sai no 7º quadro da estocada (2026-09-24): sem sprite, sai já.
	var launch := _vampire_ranged_launch.bind(cell, owner, target, target_lane)
	var sprite := _vampire_ranged_play_attack(cell)
	if sprite == null:
		launch.call()
	else:
		var pending: Array = sprite.get_meta("coveiro_tiros", [])
		pending.append(launch)
		sprite.set_meta("coveiro_tiros", pending)

## Lança o caixão de fato — chamado no quadro VAMPIRE_RANGED_RELEASE_FRAME do
## Coveiro (ver _on_vampire_ranged_frame_changed).
func _vampire_ranged_launch(cell: Vector2i, owner: String, target: Dictionary, target_lane: int) -> void:
	if core._tower_level_node(cell) == null:
		return
	# O golpe leva ~6 quadros: o alvo pode ter morrido nesse meio-tempo.
	if game.troop_system._group_count(target) <= 0:
		return
	var level := core._tower_level(cell)

	# Teto de caixões vivos por TORRE (não por lane): o caixão agora fica plantado…
	# ver docs/notas/towers__vampire_tower.md#active
	var active: Array = []
	for entry in game.vampire_coffins_by_tower.get(cell, []):
		if is_instance_valid(entry.get("node")):
			active.append(entry)
	game.vampire_coffins_by_tower[cell] = active
	var tower_cap := VAMPIRE_COFFIN_TOWER_CAP_LEVEL_3 if level >= 3 else VAMPIRE_COFFIN_TOWER_CAP
	if active.size() >= tower_cap:
		return

	# TELEGUIADO (2026-09-24): o caixão persegue a tropa e cai NELA, não num grid
	# calculado no disparo (o alvo andava e o caixão caía longe). O grid só
	# alimenta o setup_coffin, que na torre não o consulta.
	var target_pos: Vector2 = game.troop_system._troop_world_position(target)
	var landing_x := clampf(float(target.x), 0.0, float(game.COLS - 1))

	# Sai do(s) marcador(es) "tiroN" que o usuário desenha na cena de cada nível (ver…
	# ver docs/notas/towers__vampire_tower.md#shot-positions
	var shot_positions := _vampire_marker_series(cell, "tiro")
	if shot_positions.is_empty():
		shot_positions = [game._cell_to_pos(cell)]
	var shot_index := int(game.vampire_ranged_shot_toggle.get(cell, 0)) % shot_positions.size()
	game.vampire_ranged_shot_toggle[cell] = shot_index + 1

	var projectile := core._fire_tower_projectile(cell, shot_positions[shot_index], target_pos, shot_index, null, Callable(), target)
	if projectile != null and projectile.has_method("setup_coffin"):
		var tick_count := _vampire_coffin_tick_count(level, shot_index)
		var mult: float = float(VAMPIRE_COFFIN_DAMAGE_MULT_BY_LEVEL.get(level, 1.0))
		# A pancada TODA na queda (2026-09-11): os tiques viraram só lentidão. O
		# número aqui é o antigo total em tique — só vale com a régua desligada,
		# senão quem manda é o arquétipo alcance (ver TowerDamage._tower_damage).
		## ver docs/notas/towers__vampire_tower.md#vampire-coffin-damage-per-tick
		var impact_damage := maxi(roundi(VAMPIRE_COFFIN_DAMAGE_PER_TICK * mult) * tick_count, 1)
		projectile.call("setup_coffin", owner, 0, landing_x, tick_count, level, 0.0, impact_damage, cell, target)
		active.append({"node": projectile, "x": landing_x})
		game.vampire_coffins_by_tower[cell] = active

## O Coveiro (2026-09-22, arte PixelLab): a torre de ALCANCE trocou o caixão
## estático por um corpo animado — MESMO AnimatedSprite2D com "idle" e
## "attack" no nó "Coveiro" de cada nível, igual ao braço da catapulta do
## Slime (ver slime_tower.gd._play_catapult_arm). Volta sozinho pro idle
## quando o golpe acaba.
## ver docs/notas/towers__vampire_tower.md#vampire-ranged-play-attack
func _vampire_ranged_play_attack(cell: Vector2i) -> AnimatedSprite2D:
	var level_node := core._tower_level_node(cell)
	if level_node == null:
		return null
	var sprite := level_node.get_node_or_null("Coveiro") as AnimatedSprite2D
	if sprite == null or sprite.sprite_frames == null:
		return null
	if not sprite.sprite_frames.has_animation("attack"):
		return null
	if not sprite.has_meta("coveiro_volta_idle"):
		sprite.set_meta("coveiro_volta_idle", true)
		sprite.frame_changed.connect(_on_vampire_ranged_frame_changed.bind(sprite))
		sprite.animation_finished.connect(_on_vampire_ranged_attack_finished.bind(sprite))
	sprite.play("attack")
	# play() com a animação JÁ tocando continua de onde estava — dois tiros
	# seguidos pulariam a estocada. Volta pro quadro 0 sempre.
	sprite.frame = 0
	core._record_tower_attack_animation(cell, sprite, "attack", "idle")
	return sprite

func _on_vampire_ranged_frame_changed(sprite: AnimatedSprite2D) -> void:
	if sprite == null or not is_instance_valid(sprite) or sprite.animation != &"attack":
		return
	if sprite.frame < VAMPIRE_RANGED_RELEASE_FRAME:
		return
	var pending: Array = sprite.get_meta("coveiro_tiros", [])
	if pending.is_empty():
		return
	sprite.set_meta("coveiro_tiros", [])
	for launch in pending:
		launch.call()

func _on_vampire_ranged_attack_finished(sprite: AnimatedSprite2D) -> void:
	if sprite == null or not is_instance_valid(sprite) or sprite.sprite_frames == null:
		return
	if sprite.sprite_frames.has_animation("idle"):
		sprite.play("idle")


## SEMPRE alterna entre 2 pousos por torre: o grid do alvo, ou 2 grids adiante dele…
## ver docs/notas/towers__vampire_tower.md#vampire-coffin-landing-x
func _vampire_coffin_landing_x(cell: Vector2i, target: Dictionary, owner: String, _target_lane: int) -> float:
	var direction := signf(float(target.x) - float(cell.x))
	if is_zero_approx(direction):
		direction = 1.0 if owner == "blue" else -1.0
	var base_x: float = round(float(target.x))
	var toggle := int(game.vampire_coffin_landing_toggle.get(cell, 0)) % 2
	game.vampire_coffin_landing_toggle[cell] = toggle + 1
	if toggle == 0:
		return clampf(base_x, 0.0, float(game.COLS - 1))
	var forward_x := base_x + 2.0 * direction
	# Mesma correção do pouso em _vampire_ranged_fire: a checagem de alcance do "+2…
	# ver docs/notas/towers__vampire_tower.md#forward-pos
	var forward_pos := Vector2(game.ORIGIN.x + forward_x * game.CELL, game.troop_system._troop_world_position(target).y)
	var landing_x := forward_x if core._tower_reaches(cell, forward_pos) else base_x - 2.0 * direction
	return clampf(landing_x, 0.0, float(game.COLS - 1))


## Quantos tiques de área cada caixão dá — varia por SCENE, não só por nível: nível 1…
## ver docs/notas/towers__vampire_tower.md#vampire-coffin-tick-count
func _vampire_coffin_tick_count(level: int, shot_index: int) -> int:
	if level >= 3:
		return 3 if shot_index == 1 else 4
	if level == 2:
		return 4
	return 3

## especial do infernal ("Núcleo de Runas", ver game.INFERNAL_SPECIAL_STATS): dispara…
## ver docs/notas/towers__vampire_tower.md#vampire-special-fire
func _infernal_special_fire(cell: Vector2i, owner: String) -> void:
	var level := core._tower_level(cell)
	var shot_positions := _vampire_marker_series(cell, "tiro")
	var origin: Vector2 = game._cell_to_pos(cell)
	var enemy_indices: Array[int] = []
	for index in game.troops.size():
		var troop: Dictionary = game.troops[index]
		if troop.team == owner or game.troop_system._group_count(troop) <= 0:
			continue
		if str(troop.get("outro", "")) != "":
			continue
		if core._tower_reaches(cell, game.troop_system._troop_world_position(troop)):
			if not TowerVariantEffects.tower_can_target(troop, game.animation_clock):
				continue
			enemy_indices.append(index)
	enemy_indices = core.dmg.prefer_marching(enemy_indices)
	if not enemy_indices.is_empty() and not shot_positions.is_empty():
		var shot_damage := int(core._tower_stats(cell).get("damage", 2))
		var shot_count := mini(shot_positions.size(), enemy_indices.size())
		# Pega os Dictionaries dos alvos JÁ AQUI, todos de uma vez, antes de qualquer tiro…
		# ver docs/notas/towers__vampire_tower.md#target-troops
		var target_troops: Array[Dictionary] = []
		for enemy_index in enemy_indices.slice(0, shot_count):
			target_troops.append(game.troops[enemy_index])
		for shot_index in range(shot_count):
			var target_troop: Dictionary = target_troops[shot_index]
			var source_pos: Vector2 = shot_positions[shot_index]
			var launch_delay: float = float(shot_index) * game.INFERNAL_SPECIAL_SHOT_STAGGER
			if is_zero_approx(launch_delay):
				_vampire_launch_special_shot(cell, source_pos, target_troop, shot_damage)
			else:
				var tween: Tween = game.create_tween()
				tween.tween_interval(launch_delay)
				tween.tween_callback(_vampire_launch_special_shot.bind(cell, source_pos, target_troop, shot_damage))

## Um "tiro" da rajada do núcleo de runas: dispara o projétil E aplica o dano juntos…
## ver docs/notas/towers__vampire_tower.md#vampire-launch-special-shot
func _vampire_launch_special_shot(cell: Vector2i, source_pos: Vector2, target_troop: Dictionary, damage: int) -> void:
	if game.troop_system._group_count(target_troop) <= 0:
		return
	# 2026-08-26: o dano deste tiro deixou de sair aqui e passou a viajar com o caixão…
	# ver docs/notas/towers__vampire_tower.md#bloco-38
	core._fire_tower_projectile(cell, source_pos, game.troop_system._troop_world_position(target_troop), 0, null, core._apply_tower_hit.bind(target_troop, damage, cell), target_troop)

## Called only when this tower's projectile kills an enemy. Select its corpse,
## preferring level 1, and convert at most tower_level bodies over its lifetime.
func _rune_core_on_kill(cell: Vector2i, owner: String) -> void:
	var limit := core._tower_level(cell)
	if core._is_tower_disabled(cell) or int(_rune_conversions_by_cell.get(cell, 0)) >= limit:
		return
	var corpse_index := -1
	for i in range(game.fallen_troops.size()):
		var body: Dictionary = game.fallen_troops[i]
		if body.get("rune_core_hit_cell", Vector2i(-1, -1)) != cell:
			continue
		if str(body.get("team", "")) == owner:
			continue
		if int(body.get("visual_level", 1)) > 2:
			continue
		if corpse_index < 0 or int(body.get("visual_level", 1)) < int(game.fallen_troops[corpse_index].get("visual_level", 1)):
			corpse_index = i
	if corpse_index < 0:
		return
	var corpse: Dictionary = game.fallen_troops[corpse_index]
	game.fallen_troops.remove_at(corpse_index)
	_rune_conversions_by_cell[cell] = int(_rune_conversions_by_cell.get(cell, 0)) + 1
	_rune_core_capture(cell, owner, corpse)

## The tentacle retrieves the dead body's type and level, then revives it.
func _rune_core_capture(cell: Vector2i, owner: String, corpse: Dictionary) -> void:
	var return_lane := float(corpse.get("lane", 0.0))
	var revive_pos := core._vampire_marker_position(cell, "revive")
	var troop: Dictionary = game.troop_system._make_troop(owner, int(round(return_lane)), float(corpse.get("x", 0.0)), str(corpse.get("type", "skeleton")), int(corpse.get("visual_level", 1)))
	troop["lane"] = return_lane
	troop["outro"] = "rune_captured"
	troop["outro_started"] = game.animation_clock
	troop["outro_from_x"] = float(corpse.get("x", 0.0))
	troop["outro_from_lane"] = return_lane
	troop["outro_target_x"] = clampf((revive_pos.x - game.ORIGIN.x) / game.CELL, 0.0, float(game.COLS))
	troop["outro_target_lane"] = (revive_pos.y - game.ORIGIN.y) / game.CELL
	troop["outro_duration"] = game.RUNE_DRAG_DUR
	troop["rune_cell"] = cell
	troop["rune_corrupted"] = true
	troop["rune_return_lane"] = return_lane
	game.troops.append(troop)
	var audio_manager := game.get_node_or_null("/root/AudioManager")
	var tower_node := game.tower_nodes.get(cell) as Node2D
	if audio_manager != null and tower_node != null and audio_manager.has_method("play_tower_shot"):
		audio_manager.call("play_tower_shot", str(tower_node.get("tower_audio_id")), core._tower_level(cell))
	var drag := game.RUNE_CORE_DRAG_EFFECT_SCENE.instantiate() as Node2D
	if drag != null:
		drag.anchor = revive_pos
		drag.grab = Vector2(game.ORIGIN.x + float(corpse.get("x", 0.0)) * game.CELL, game.ORIGIN.y + return_lane * game.CELL)
		drag.tint = game.RED if owner == "red" else game.BLUE
		drag.drag_time = game.RUNE_DRAG_DUR
		drag.hold_time = game.RUNE_HOLD_DUR
		drag.follow_troop = troop
		# Captura é a exceção: corrente e vítima passam por cima da face do cliff.
		drag.z_as_relative = false
		drag.z_index = 1
		game.add_child(drag)

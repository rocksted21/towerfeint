extends RefCounted
class_name TroopLich
const PROJECTILE_VISUAL_DEPTH := preload("res://scripts/rendering/projectile_visual_depth.gd")
const TOWER_PROJECTILE_FLIGHT := preload("res://scripts/towers/tower_projectile_flight.gd")
## troop_lich.gd — as magias do LICH (quebra de troop_abilities.gd,
## 2026-09-09). Míssil Arcano (anel de conjuração, a leva de tiros, o
## impacto), o Grimório (o altar que aparece e some, os projéteis do livro),
## o Pilar de Fogo (o feixe e a onda) e a Pira que fica queimando o chão.
## ver docs/notas/troops__troop_lich.md#cabecalho
var game: Node2D
var ts: TroopSystem
var core: TroopAbilities

func _init(match_node: Node2D, troop_system: TroopSystem, troop_abilities: TroopAbilities) -> void:
	game = match_node
	ts = troop_system
	core = troop_abilities

## Frame do swing em que o anel (ExplosaoFogo, ver ExplosaoFogo.tscn) estoura EM VOLTA…
## ver docs/notas/troops__troop_lich.md#lich-missile-ring-frame
const LICH_MISSILE_RING_FRAME := 6

## Estouro do anel em volta do Lich no 6º frame do swing do Míssil Arcano
## (ver LICH_MISSILE_RING_FRAME acima) — só visual, sem dano.
func _spawn_lich_missile_ring(troop: Dictionary) -> void:
	if ts._group_count(troop) <= 0:
		return
	_spawn_lich_cast_ring(ts._troop_world_position(troop))

## Golpe do Lich no 5º frame do swing (ver "lich_fire_at" acima).
## ver docs/notas/troops__troop_lich.md#resolve-pending-lich-fires
func _resolve_pending_lich_fires() -> void:
	for index in game.troops.size():
		var troop: Dictionary = game.troops[index]
		var fire_at := float(troop.get("lich_fire_at", -1.0))
		if fire_at < 0.0 or game.animation_clock < fire_at:
			continue
		troop["lich_fire_at"] = -1.0
		var skill := str(troop.get("lich_fire_skill", "missile"))
		var locked_target: Dictionary = troop.get("casting_locked_enemy", {})
		game.troops[index] = troop
		# O alvo foi escolhido quando o cast começou. Não podemos procurar o
		# mais próximo aqui: durante a conjuração outra tropa pode atravessar a
		# frente e fazer a skill mudar de vítima, inclusive puxando o combate
		# para trás. Se ele morreu, a skill continua até o fim usando o snapshot
		# da posição original — sem retarget e sem cancelar a animação.
		var enemy_index := _locked_cast_target_index(troop)
		var enemy: Dictionary = game.troops[enemy_index] if enemy_index >= 0 else locked_target
		troop.erase("casting_locked_enemy")
		game.troops[index] = troop
		# Pira (nível 3, ver "pyre_level"/"pyre_duration" em troop_registry.gd): independente…
		# ver docs/notas/troops__troop_lich.md#bloco-4
		if not enemy.is_empty() and int(troop.get("visual_level", 1)) >= int(ts._troop_stats(troop).get("pyre_level", 99)):
			_plant_lich_pyre(ts._troop_world_position(enemy), str(troop.team), float(ts._troop_stats(troop).get("pyre_duration", 2.0)), int(troop.get("visual_level", 1)))
		# Som dedicado por skill (ver "MissilArcano"/"Grimorio"/"FirePillar" em…
		# ver docs/notas/troops__troop_lich.md#bloco-5
		if skill == "book":
			AudioManager.play_lich_grimoire()
			_fire_lich_book_spell(troop, enemy, enemy_index)
		elif skill == "fire_pillar":
			AudioManager.play_lich_fire_pillar()
			_fire_lich_fire_pillar(troop, enemy, enemy_index)
		else:
			AudioManager.play_lich_missile()
			_fire_lich_missile(troop, enemy, enemy_index)


## O alvo principal reservado no início do cast. O Dictionary continua sendo a
## identidade do grupo, mas o índice precisa ser refeito porque a lista pode
## mudar enquanto a animação de conjuração acontece.
func _locked_cast_target_index(troop: Dictionary) -> int:
	var locked: Variant = troop.get("casting_locked_enemy", {})
	if not locked is Dictionary or locked.is_empty():
		return -1
	for index in game.troops.size():
		var candidate: Dictionary = game.troops[index]
		if candidate.team == troop.team or ts._group_count(candidate) <= 0:
			continue
		if is_same(candidate, locked):
			return index
		if candidate.has("combat_debug_id") and locked.has("combat_debug_id") and candidate.get("combat_debug_id") == locked.get("combat_debug_id"):
			return index
	return -1

## Tornado de Fogo do Lich — uma das 2 skills que ele alterna (ver…
## ver docs/notas/troops__troop_lich.md#lich-missile-shot-count
const LICH_MISSILE_SHOT_COUNT := 3
const LICH_MISSILE_SHOT_STAGGER := 1.0
## Era 0.5 — 4x mais lento (pedido do usuário 2026-08-27, "diminua a
## velocidade dele 4x": "ele" é a viagem do tornado, não a cadência dos
## tiros — essa é a LICH_MISSILE_SHOT_STAGGER acima).
const LICH_MISSILE_TRAVEL_TIME := 2.0
## Até onde cada tornado viaja (em grids) — mais curto que o feixe da
## outra skill (LICH_FIRE_BEAM_TRAVEL_TIME cruza a tela inteira): o
## tornado é o golpe "repetido", não o "grande e único".
const LICH_MISSILE_TRAVEL_GRIDS := 6.0

func _fire_lich_missile(troop: Dictionary, _target: Dictionary, _target_index: int) -> void:
	var projectile_scene := core.beholder._troop_projectile_scene(str(troop.get("type", "")))
	var source_position := core.projectiles._troop_marker_position(troop, "Tiro1")
	for shot_index in LICH_MISSILE_SHOT_COUNT:
		var launch_delay := float(shot_index) * LICH_MISSILE_SHOT_STAGGER
		var fire_call := _fire_lich_missile_shot.bind(troop, projectile_scene, source_position)
		if is_zero_approx(launch_delay):
			fire_call.call()
		else:
			var launch_tween := game.create_tween()
			launch_tween.tween_interval(launch_delay)
			launch_tween.tween_callback(fire_call)

## Um dos 4 tornados — viaja reto por LICH_MISSILE_TRAVEL_GRIDS SEMPRE (mesmo sem…
## ver docs/notas/troops__troop_lich.md#fire-lich-missile-shot
func _fire_lich_missile_shot(troop: Dictionary, projectile_scene: PackedScene, source_position: Vector2) -> void:
	if ts._group_count(troop) <= 0:
		return
	var direction_x := 1.0 if troop.team == "blue" else -1.0
	var travel_distance: float = game.CELL * LICH_MISSILE_TRAVEL_GRIDS
	var target_position := source_position + Vector2(travel_distance * direction_x, 0.0)
	var lich_team := str(troop.get("team", "blue"))
	var projectile := projectile_scene.instantiate() as Node2D
	if projectile != null:
		game.add_child(projectile)
		projectile.position = source_position
		if game.net_match != null:
			game.net_match.record_projectile(projectile_scene.resource_path, source_position, target_position)
		PROJECTILE_VISUAL_DEPTH.set_below_actors(projectile)
		var tween := game.create_tween()
		tween.tween_property(projectile, "position", target_position, LICH_MISSILE_TRAVEL_TIME)
		tween.tween_callback(projectile.queue_free)
	var speed: float = travel_distance / LICH_MISSILE_TRAVEL_TIME
	# Captura o Dictionary do alvo DIRETO (não o índice) — mesmo bug já documentado em…
	# ver docs/notas/troops__troop_lich.md#bloco-8
	for other_index in game.troops.size():
		var other: Dictionary = game.troops[other_index]
		if ts._group_count(other) <= 0 or other.team == troop.team or not ts._shares_combat_band(troop, other):
			continue
		var dist_from_source: float = absf(ts._troop_world_position(other).x - source_position.x)
		# Só quem está DENTRO do trajeto deste tornado — sem isto um
		# tornado curto acertaria alguém longe na hora (delay 0), em vez de
		# só quem ele realmente passa por cima.
		if dist_from_source > travel_distance:
			continue
		var hit_delay: float = clampf(dist_from_source / speed, 0.0, LICH_MISSILE_TRAVEL_TIME)
		var hit_position := ts._troop_world_position(other)
		var hit_call := _apply_lich_missile_hit.bind(troop, other, hit_position)
		if is_zero_approx(hit_delay):
			hit_call.call()
		else:
			var hit_tween := game.create_tween()
			hit_tween.tween_interval(hit_delay)
			hit_tween.tween_callback(hit_call)

## Um acerto do tornado (piercing) — `hit_troop` é o Dictionary capturado no disparo…
## ver docs/notas/troops__troop_lich.md#apply-lich-missile-hit
func _apply_lich_missile_hit(troop: Dictionary, hit_troop: Dictionary, hit_position: Vector2) -> void:
	# O alvo capturado pode ter morrido durante o voo. O tornado continua
	# visualmente, mas não converte o ponto em uma nova busca/novo alvo.
	if ts._group_count(hit_troop) <= 0:
		return
	var target := hit_troop
	AudioManager.play_lich_missile_impact()
	var damage := ts._troop_damage_roll(troop, target)
	ts._damage_group(target, damage, true, DamageNumbers.KIND_HIT, troop)
	ts._apply_lifesteal(troop, damage)
	ts._apply_burn(target, TroopCombatFire.zarak_burn_duration(int(troop.get("visual_level", 1))), TroopCombatFire.zarak_burn_damage(), true)
	_spawn_lich_cast_ring(ts._troop_world_position(target))

## Grimório do Lich — a outra skill que ele alterna (ideia original do usuário…
## ver docs/notas/troops__troop_lich.md#lich-book-shot-count
const LICH_BOOK_SHOT_COUNT := 5
const LICH_BOOK_SHOT_STAGGER := 0.12
const LICH_BOOK_SPLASH_RADIUS := 1.6
const LICH_BOOK_ALTAR_HIDE_DELAY := 0.6
## Some em alpha (não instantâneo) — pedido do usuário 2026-08-22.
const LICH_BOOK_ALTAR_FADE_OUT_DURATION := 0.35

func _fire_lich_book_spell(troop: Dictionary, target: Dictionary, target_index: int) -> void:
	var hide_tween := game.create_tween()
	hide_tween.tween_interval(LICH_BOOK_ALTAR_HIDE_DELAY)
	hide_tween.tween_callback(_fade_out_lich_altar_piece.bind(troop, "Pentagrama", LICH_BOOK_ALTAR_FADE_OUT_DURATION))
	hide_tween.tween_callback(_fade_out_lich_altar_piece.bind(troop, "Mesa", LICH_BOOK_ALTAR_FADE_OUT_DURATION))
	var source_position := core.projectiles._troop_marker_position(troop, "Tiro_Livro")
	# O alvo travado é sempre o primeiro impacto. Os demais livros só podem
	# escolher inimigos próximos dele, funcionando como efeito em área em vez de
	# uma nova busca independente que poderia puxar a luta para trás.
	var targets: Array[Dictionary] = []
	if not target.is_empty():
		targets.append(target)
		for candidate_index in ts._nearest_enemy_indices_in_range(troop, LICH_BOOK_SHOT_COUNT):
			if candidate_index == target_index or candidate_index < 0 or candidate_index >= game.troops.size():
				continue
			var candidate: Dictionary = game.troops[candidate_index]
			if ts._combat_distance(target, candidate) > LICH_BOOK_SPLASH_RADIUS:
				continue
			targets.append(candidate)
			if targets.size() >= LICH_BOOK_SHOT_COUNT:
				break
	if targets.is_empty():
		return
	for shot_index in LICH_BOOK_SHOT_COUNT:
		# Guarda o Dictionary, não o índice: a lista pode mudar durante o
		# intervalo entre os cinco livros e o alvo original pode já estar morto.
		var hit_troop: Dictionary = targets[shot_index % targets.size()]
		var launch_delay := float(shot_index) * LICH_BOOK_SHOT_STAGGER
		var fire_call := _fire_lich_book_hit.bind(troop, hit_troop, source_position)
		var launch_tween := game.create_tween()
		launch_tween.tween_interval(launch_delay)
		launch_tween.tween_callback(fire_call)

## Um dos golpes do Grimório — dano simples (sem empurrão) + projétil reto
## (ver Projectile_livro.tscn/LICH_BOOK_PROJECTILE_SCENE em
## arcane_feint_match.gd).
func _fire_lich_book_hit(troop: Dictionary, hit_troop: Dictionary, source_position: Vector2) -> void:
	if hit_troop.is_empty():
		return
	# Dano ROLADO aqui (com os buffs que o Lich tem agora) mas aplicado só
	# quando o livro pousa — 2026-08-26, ver `on_hit`.
	var damage := ts._troop_damage_roll(troop, hit_troop)
	var target_position := ts._troop_world_position(hit_troop)
	_launch_lich_book_projectile(source_position, target_position, _apply_book_hit.bind(troop, hit_troop, damage), str(troop.get("team", "blue")), hit_troop)

## Chegada de um livro do Grimório: dano simples + suga-vida.
func _apply_book_hit(troop: Dictionary, hit_troop: Dictionary, damage: int) -> void:
	if ts._group_count(hit_troop) <= 0:
		return
	ts._damage_group(hit_troop, damage, true, DamageNumbers.KIND_HIT, troop)
	ts._apply_lifesteal(troop, damage)

## Pilares de Fogo do Lich — a outra skill que ele alterna.
## Duração e dano do fogo: os únicos do Zarak (TroopCombatFire.zarak_burn_*).
## Tempo que o feixe leva pra atravessar a tela inteira — cobre uma distância BEM…
## ver docs/notas/troops__troop_lich.md#lich-fire-beam-travel-time
const LICH_FIRE_BEAM_TRAVEL_TIME := 1.6

func _fire_lich_fire_pillar(troop: Dictionary, _target: Dictionary, _target_index: int) -> void:
	var source_position := core.projectiles._troop_marker_position(troop, "Tiro1")
	var direction_x := 1.0 if troop.team == "blue" else -1.0
	# COLS*CELL cobre o tabuleiro inteiro; +2 grids de folga pra garantir
	# que o feixe visualmente SAI da tela em vez de sumir na última coluna.
	var travel_distance: float = (float(game.COLS) + 2.0) * game.CELL
	var target_position := source_position + Vector2(travel_distance * direction_x, 0.0)
	var beam_team := str(troop.get("team", "blue"))
	var projectile := game.LICH_FIRE_BEAM_SCENE.instantiate() as Node2D
	if projectile != null:
		game.add_child(projectile)
		# Luz de trajeto do feixe de fogo do Lich (elite).
		projectile.position = source_position
		PROJECTILE_VISUAL_DEPTH.set_below_actors(projectile)
		projectile.scale.x = absf(projectile.scale.x) * direction_x
		if game.net_match != null:
			game.net_match.record_projectile(game.LICH_FIRE_BEAM_SCENE.resource_path, source_position, target_position)
		var tween := game.create_tween()
		tween.tween_property(projectile, "position", target_position, LICH_FIRE_BEAM_TRAVEL_TIME)
		tween.tween_callback(projectile.queue_free)
	var speed: float = travel_distance / LICH_FIRE_BEAM_TRAVEL_TIME
	# Acerta TODO MUNDO na mesma lane (não só no alcance) — cada um leva o golpe no…
	# ver docs/notas/troops__troop_lich.md#bloco-13
	for other_index in game.troops.size():
		var other: Dictionary = game.troops[other_index]
		if ts._group_count(other) <= 0 or other.team == troop.team or not ts._shares_combat_band(troop, other):
			continue
		var hit_position := ts._troop_world_position(other)
		var hit_delay: float = clampf(absf(hit_position.x - source_position.x) / speed, 0.0, LICH_FIRE_BEAM_TRAVEL_TIME)
		var hit_call := _apply_lich_fire_beam_hit.bind(troop, other, hit_position)
		if is_zero_approx(hit_delay):
			hit_call.call()
		else:
			var hit_tween := game.create_tween()
			hit_tween.tween_interval(hit_delay)
			hit_tween.tween_callback(hit_call)

## Um acerto do feixe — `hit_troop` é o Dictionary capturado no disparo (ver…
## ver docs/notas/troops__troop_lich.md#apply-lich-fire-beam-hit
func _apply_lich_fire_beam_hit(troop: Dictionary, hit_troop: Dictionary, hit_position: Vector2) -> void:
	# O feixe já foi disparado para este ponto. Se a unidade capturada morreu,
	# o feixe termina seu trajeto sem redirecionar dano para outra tropa.
	if ts._group_count(hit_troop) <= 0:
		return
	var target := hit_troop
	var damage := ts._troop_damage_roll(troop, target)
	ts._damage_group(target, damage, true, DamageNumbers.KIND_HIT, troop)
	ts._apply_lifesteal(troop, damage)
	ts._apply_burn(target, TroopCombatFire.zarak_burn_duration(int(troop.get("visual_level", 1))), TroopCombatFire.zarak_burn_damage(), true)
	_spawn_fire_pillar_effect(ts._troop_world_position(target))

## --- Bloco movido de arcane_feint_match.gd (2026-08-24, ver REFACTOR_NOTES.md):
## VFX de habilidade especial (Lich, Gnoll de Pedra) que só este arquivo
## usava, mas tinham ficado esquecidos no arquivo grande.

## Anel em volta do próprio Lich (ver LICH_CAST_RING_SCENE) — só o Míssil
## Arcano usa isto, no 6º frame do swing (ver _spawn_lich_missile_ring). Se
## autodestrói sozinho.
func _spawn_lich_cast_ring(world_position: Vector2) -> void:
	var ring := game.LICH_CAST_RING_SCENE.instantiate() as Node2D
	if ring == null:
		return
	ring.position = world_position
	ring.z_index = 1
	game.add_child(ring)

## Some em alpha (era instantâneo, ver "visible = false" antigo) uma peça do altar do…
## ver docs/notas/troops__troop_lich.md#fade-out-lich-altar-piece
func _fade_out_lich_altar_piece(troop: Dictionary, node_name: String, fade_duration: float) -> void:
	var visual_nodes: Array = troop.get("visual_nodes", [])
	if visual_nodes.is_empty() or not is_instance_valid(visual_nodes[0]):
		return
	var body: Node2D = visual_nodes[0]
	var piece := body.get_node_or_null(node_name) as CanvasItem
	if piece == null:
		return
	var fade_tween := game.create_tween()
	fade_tween.tween_property(piece, "modulate:a", 0.0, fade_duration)
	fade_tween.tween_callback(_hide_lich_altar_piece.bind(piece))

func _hide_lich_altar_piece(piece: CanvasItem) -> void:
	if is_instance_valid(piece):
		piece.visible = false

## Livro do Grimório do Lich (ver LICH_BOOK_PROJECTILE_SCENE) — projétil
## reto simples, sem empurrão (isso é exclusivo do Míssil Arcano). Se
## autodestrói sozinho.
func _launch_lich_book_projectile(source_position: Vector2, target_position: Vector2, on_hit: Callable = Callable(), shooter_team: String = "blue", homing_troop: Dictionary = {}) -> void:
	var projectile := game.LICH_BOOK_PROJECTILE_SCENE.instantiate() as Node2D
	if projectile == null:
		if on_hit.is_valid():
			on_hit.call()
		return
	game.add_child(projectile)
	# Luz de trajeto do Grimório do Lich (elite).
	projectile.position = source_position
	PROJECTILE_VISUAL_DEPTH.set_below_actors(projectile)
	if game.net_match != null:
		game.net_match.record_projectile(game.LICH_BOOK_PROJECTILE_SCENE.resource_path, source_position, target_position, 1, int(homing_troop.get("net_id", 0)))
	var travel_direction := target_position - source_position
	if not travel_direction.is_zero_approx():
		projectile.rotation = travel_direction.angle()
	var tween := game.create_tween()
	if TowerProjectileFlight._should_home(projectile, homing_troop, game):
		tween.tween_method(TowerProjectileFlight._move_projectile_homing_lively.bind(projectile, source_position, target_position, homing_troop, game, 0.0, 0.0, 0.0), 0.0, 1.0, game.RANGED_PROJECTILE_TRAVEL_TIME)
	else:
		tween.tween_property(projectile, "position", target_position, game.RANGED_PROJECTILE_TRAVEL_TIME)
	if on_hit.is_valid():
		tween.tween_callback(on_hit)
	tween.tween_callback(func() -> void:
		var impact_position := projectile.global_position if is_instance_valid(projectile) else target_position
		game._spawn_missile_impact_effect(impact_position)
	)
	tween.tween_callback(AudioManager.play_lich_grimoire_impact)
	tween.tween_callback(projectile.queue_free)

## Flash de impacto do feixe (ver FIRE_PILLAR_EFFECT_SCENE) — nasce em cima de CADA…
## ver docs/notas/troops__troop_lich.md#spawn-fire-pillar-effect
func _spawn_fire_pillar_effect(world_position: Vector2) -> void:
	var effect := game.FIRE_PILLAR_EFFECT_SCENE.instantiate() as Node2D
	if effect == null:
		return
	effect.position = world_position
	effect.z_index = 1
	game.add_child(effect)

## Onda de Fogo em 3 passos (ver FIRE_PILLAR_WAVE_EFFECT_SCENE) — nasce na posição do…
## ver docs/notas/troops__troop_lich.md#spawn-fire-pillar-wave-effect
func _spawn_fire_pillar_wave_effect(world_position: Vector2, direction_x: float) -> void:
	var effect := game.FIRE_PILLAR_WAVE_EFFECT_SCENE.instantiate() as Node2D
	if effect == null:
		return
	effect.direction_x = direction_x
	effect.position = world_position
	effect.z_index = 1
	game.add_child(effect)

## Fileira de placas de terra da Onda Gama do Gnoll de Pedra (ver…
## ver docs/notas/troops__troop_lich.md#pyre-tick
const PYRE_TICK := 0.5
const PYRE_RADIUS_CELLS := 1.3

func _plant_lich_pyre(world_position: Vector2, team: String, duration: float, level: int = 3) -> void:
	var visual := game.BURNING_EFFECT_SCENE.instantiate() as Node2D
	if visual != null:
		visual.position = world_position
		visual.z_index = 0
		game.add_child(visual)
	var radius := PYRE_RADIUS_CELLS * float(game.CELL)
	var ticks := maxi(1, int(round(duration / PYRE_TICK)))
	var pyre_tween := game.create_tween()
	for i in ticks:
		pyre_tween.tween_interval(PYRE_TICK)
		pyre_tween.tween_callback(_lich_pyre_tick.bind(world_position, team, radius, TroopCombatFire.zarak_burn_duration(level)))
	pyre_tween.tween_callback(_end_lich_pyre.bind(visual))

func _end_lich_pyre(visual: Node) -> void:
	if not is_instance_valid(visual):
		return
	if visual.has_method("extinguish"):
		visual.call("extinguish")
	else:
		visual.queue_free()

func _lich_pyre_tick(world_position: Vector2, team: String, radius: float, burn_seconds: float) -> void:
	for index in game.troops.size():
		var other: Dictionary = game.troops[index]
		if ts._group_count(other) <= 0 or str(other.get("team", "")) == team:
			continue
		if ts._troop_world_position(other).distance_to(world_position) > radius:
			continue
		ts.combat._apply_burn(other, burn_seconds, TroopCombatFire.zarak_burn_damage(), true, false, false)
		game.troops[index] = other

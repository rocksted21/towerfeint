extends RefCounted
class_name TowerMarch
## tower_march.gd — ENVIAR TORRE (2026-09-17): a torre sai da zona e marcha na
## faixa dela atacando com o golpe de sempre. Uma tropa-sombra carrega vida e
## marcha; a torre fica em game.towers (mesma célula) e o corpo dela segue a
## sombra. NÃO PONTUA (2026-09-18): se chegar ao núcleo ela só para na borda;
## some pra sempre quando não sobra mais ninguém brigando além dela (ver
## _field_clear_besides_walkers), morrendo ou não no processo.
## ver docs/notas/towers__tower_march.md#cabecalho
const DEFAULT_TUNING: TowerMarchTuning = preload("res://tuning/tower_march_tuning.tres")

## Tipo da tropa-sombra em TroopRegistry.TROOP_TYPES.
const TROOP_TYPE := "torre_andante"
## Campos gravados na tropa-sombra. Os dois viajam no retrato.
const KEY_CELL := "tower_march_cell"
const KEY_OFFSET := "tower_march_offset"

var game: Node2D
var tuning: TowerMarchTuning

## célula -> time: o ritual fechou e ela sai junto com a próxima leva.
## Viaja no retrato (net_state).
var _leaving: Dictionary = {}
## célula -> tropa-sombra (a MESMA referência que está em game.troops).
var _walkers: Dictionary = {}
## célula -> {team, finish_at}: saiu da leva mas ainda não marcha — toca uma
## de RISING_ANIMS ("pernas surgindo"/"transform") e só então vira sombra.
## Só existe pra quem tem alguma delas na arte (hoje: Infernal, Slime, Orc e
## Vampiro). Viaja no retrato (net_state).
## ver docs/notas/towers__tower_march.md#pernas-surgindo
var _rising: Dictionary = {}
## Nomes possíveis da animação de transição tocada uma vez antes da torre
## marchar, se a arte tiver alguma delas; sem nenhuma o launch é imediato
## (comportamento de sempre). "legs_emerge" é a Infernal; "transform" é a
## que Slime, Orc (totem) e Vampiro (caixão) já tinham pronta na arte mas
## nenhum script tocava (2026-09-18).
## ver docs/notas/towers__tower_march.md#anuncio-de-envio
const RISING_ANIMS := ["legs_emerge", "transform"]
## célula -> motivo ("death"/"score"): fim pedido de dentro de um laço, fechado
## no próximo tick. Só host.
## ver docs/notas/towers__tower_march.md#fim-adiado
var _finish_pending: Dictionary = {}
## Posição do quadro anterior e sprite do nível, por célula (gingado).
var _last_pos: Dictionary = {}
var _sprites: Dictionary = {}
var _next_sweep_at := 0.0
## Célula -> resultado da busca de inimigo no alcance, limitado ao quadro.
var _attack_range_cache: Dictionary = {}


func _init(match_node: Node2D, custom_tuning: TowerMarchTuning = null) -> void:
	game = match_node
	tuning = custom_tuning if custom_tuning != null else DEFAULT_TUNING


static func is_walker(troop: Dictionary) -> bool:
	return troop.has(KEY_CELL)


## Fora do lugar (de saída, surgindo ou marchando): nenhum verbo mira nela.
func away(cell: Vector2i) -> bool:
	return _leaving.has(cell) or _rising.has(cell) or _walkers.has(cell)


func marching(cell: Vector2i) -> bool:
	return _walkers.has(cell)


## Sem walk_attack, a torre enviada estaciona enquanto houver alvo no alcance,
## e também termina de tocar qualquer ataque que já começou. Com walk_attack,
## ela pode manter a marcha enquanto golpeia.
func should_hold_for_attack(troop: Dictionary) -> bool:
	if not is_walker(troop):
		return false
	var raw_cell: Variant = troop.get(KEY_CELL)
	if not (raw_cell is Vector2i):
		return false
	var cell: Vector2i = raw_cell
	var sprite := _sprite_for(cell)
	if sprite != null and sprite.sprite_frames != null and sprite.is_playing():
		var anim := str(sprite.animation)
		if anim.begins_with("walk_attack"):
			return false
		if anim.begins_with("attack"):
			return true
	return not _has_walk_attack(cell) and _has_enemy_in_range(cell)


func _has_walk_attack(cell: Vector2i) -> bool:
	var sprite := _sprite_for(cell)
	if sprite == null or sprite.sprite_frames == null:
		return false
	var frames := sprite.sprite_frames
	var found_attack := false
	# Só libera marcha se toda animação de ataque que a torre pode escolher
	# tiver correspondente walk_attack_* ou puder cair no walk_attack genérico.
	# Assim uma arte com apenas walk_attack_left não avança golpeando sem parar
	# quando mira para cima.
	for raw_anim in frames.get_animation_names():
		var attack_anim := str(raw_anim)
		if not attack_anim.begins_with("attack"):
			continue
		found_attack = true
		if frames.has_animation("walk_" + attack_anim) or frames.has_animation("walk_attack"):
			continue
		return false
	return found_attack


func _has_enemy_in_range(cell: Vector2i) -> bool:
	var frame_id := Engine.get_process_frames()
	var cached: Dictionary = _attack_range_cache.get(cell, {})
	if int(cached.get("frame", -1)) == frame_id:
		return bool(cached.get("has_enemy", false))
	var has_enemy := false
	var owner := str(game.towers.get(cell, ""))
	for enemy in game.troops:
		if str(enemy.get("team", "")) == owner:
			continue
		if game.troop_system._group_count(enemy) <= 0 or str(enemy.get("outro", "")) != "":
			continue
		if not TowerVariantEffects.tower_can_target(enemy, game.animation_clock):
			continue
		if reaches(cell, game.troop_system._troop_world_position(enemy)):
			has_enemy = true
			break
	_attack_range_cache[cell] = {"frame": frame_id, "has_enemy": has_enemy}
	return has_enemy


## Quem pode ser enviada: a mesma torre que pode ser vendida (sua, construída,
## de pé), e só dos tipos liberados no tuning.
func can_send(cell: Vector2i, team: String) -> bool:
	if not tuning.enabled or away(cell):
		return false
	if not TowerSell.can_sell(game, cell, team, false):
		return false
	return game.tower_system._tower_slot(cell) in tuning.allowed_slots


## O custo do ritual ENVIAR acompanha o nível atual da torre.
func send_cost(cell: Vector2i) -> int:
	return clampi(game.tower_system._tower_level(cell), 1, 3) * 10


# ─────────────────────────── CICLO (host) ───────────────────────────

## O ritual ENVIAR fechou (RitualProgress._complete_project). Ela ainda não
## sai: espera a leva da virada, pra marchar junto com as tropas.
## ver docs/notas/towers__tower_march.md#quando-sai
func mark_leaving(cell: Vector2i, team: String) -> void:
	if str(game.towers.get(cell, "")) != team:
		return
	_leaving[cell] = team


## Chamado logo depois da leva das torres (BeatCycle.spawn_beat_wave).
func launch_leaving() -> void:
	var newly_rising: Array[Vector2i] = []
	var longest := 0.0
	for cell in _leaving.keys():
		var team := str(_leaving[cell])
		_leaving.erase(cell)
		if str(game.towers.get(cell, "")) != team:
			continue
		var rise_time := _rising_duration(cell)
		if rise_time > 0.0:
			# Piso de duração (ver tuning.min_rise_freeze_seconds): a torre
			# segura o último quadro da animação até o congelamento vencer,
			# senão o modal ENVIADA não teria tempo de aparecer inteiro.
			rise_time = maxf(rise_time, tuning.min_rise_freeze_seconds)
			_rising[cell] = {"team": team, "finish_at": float(game.animation_clock) + rise_time}
			_play_rising(cell)
			newly_rising.append(cell)
			longest = maxf(longest, rise_time)
		else:
			_launch(cell, team)
	# O EVENTO: o mundo inteiro para (exceto ela) pra mostrar "pernas
	# surgindo"/"transform" — descongela sozinho quando a animação acaba
	# (RitualFreeze.thaw chama finish_rising). Se já tem congelamento rolando
	# (raríssimo: duas torres na mesma virada, ou um freeze de outra origem
	# venceu a corrida), não empilha outro — a torre sobe muda mesmo, sem
	# destaque nem modal.
	# ver docs/notas/towers__tower_march.md#congelamento-de-saida
	if not newly_rising.is_empty() and tuning.rise_freeze_enabled and game.freeze_until_ms == 0:
		var focus: Vector2i = newly_rising[0]
		game.ritual_system._begin_dramatic_freeze(focus, false, "", longest, "tower_rise")
		_announce(focus, str(_rising[focus].team), longest)


## HOST: quem terminou de surgir vira sombra de verdade. Caminho normal (sem
## congelamento, ou tuning desligado) — com o congelamento ligado é
## finish_rising() que faz isso, no instante exato em que RitualFreeze.thaw
## roda (relógio de PAREDE, não animation_clock — ele fica parado junto com
## o resto do mundo enquanto o congelamento vale).
func _advance_rising(now: float) -> void:
	var done: Array = []
	for cell in _rising.keys():
		if now >= float(_rising[cell].finish_at):
			done.append(cell)
	for cell in done:
		var team := str(_rising[cell].team)
		_rising.erase(cell)
		if str(game.towers.get(cell, "")) == team:
			_launch(cell, team)


## RitualFreeze.thaw() (freeze_kind == "tower_rise"): o congelamento que
## segurava o mundo pra ela surgir venceu — todo mundo em _rising neste
## instante já terminou a animação (a duração do freeze foi calculada pra
## bater exatamente com ela). HOST only: o cliente nunca cria a sombra
## sozinho, só reflete o que chegar no retrato (ver adopt()).
func finish_rising() -> void:
	if game.net_match != null and game.net_match.is_client():
		return
	if _rising.is_empty():
		return
	var pending: Dictionary = _rising.duplicate()
	_rising.clear()
	for cell in pending.keys():
		var team := str(pending[cell].team)
		if str(game.towers.get(cell, "")) == team:
			_launch(cell, team)


## Qual das RISING_ANIMS a arte deste nível tem, se alguma ("" = nenhuma).
func _rising_anim_for(cell: Vector2i) -> String:
	var sprite := _sprite_for(cell)
	if sprite == null or sprite.sprite_frames == null:
		return ""
	for anim_name in RISING_ANIMS:
		if sprite.sprite_frames.has_animation(anim_name):
			return anim_name
	return ""


func _rising_duration(cell: Vector2i) -> float:
	var anim_name := _rising_anim_for(cell)
	if anim_name == "":
		return 0.0
	var sprite := _sprite_for(cell)
	var frames: int = sprite.sprite_frames.get_frame_count(anim_name)
	var speed: float = sprite.sprite_frames.get_animation_speed(anim_name)
	return float(frames) / maxf(speed, 0.01)


func _play_rising(cell: Vector2i) -> void:
	var anim_name := _rising_anim_for(cell)
	if anim_name != "":
		_sprite_for(cell).play(anim_name)


## O modal "TORRE ENVIADA" + destaque na torre, se ligado no tuning.
## ver docs/notas/towers__tower_march.md#anuncio-de-envio
func _announce(cell: Vector2i, team: String, seconds: float) -> void:
	if tuning.announce_enabled and game.tower_send_banner != null:
		game.tower_send_banner.announce(cell, team, seconds, tuning.announce_text)


func _launch(cell: Vector2i, team: String) -> void:
	_end_rising_sprite(cell)
	var node := game.tower_nodes.get(cell) as Node2D
	# O pé de sempre, não node.position: ela pode estar no meio do pulinho.
	var start: Vector2 = _foot_pos(cell)
	var level: int = game.tower_system._tower_level(cell)
	var x: float = (start.x - float(game.ORIGIN.x)) / float(game.CELL)
	var row: float = (start.y - float(game.ORIGIN.y)) / float(game.CELL)
	# A FAIXA DA ZONA dela (sul -> sul, norte -> norte). A faixa de virada
	# extra nunca entra: ela nasce direto na lane do campo.
	# ver docs/notas/towers__tower_march.md#faixa
	var band: float = MarchBand.for_tower(game, cell) if game.wide_central_lane else 0.0
	var troop: Dictionary = game.troop_system.movement._make_troop(team, int(game.FIELD_LANE), x, TROOP_TYPE, level, band)
	# Desce (ou sobe) do platô até a faixa andando, no lugar de nascer lá.
	var target_row: float = float(game.FIELD_LANE) + (float(game.FIELD_SPAN) * band if game.wide_central_lane else 0.0)
	var speed: float = maxf(float(game.TROOP_SPEED) * tuning.speed_mult, 0.01)
	troop.lane = row
	troop["intro"] = "walking_in"
	troop["intro_walk_started"] = game.animation_clock
	troop["intro_walk_from_lane"] = row
	troop["intro_target_lane"] = int(game.FIELD_LANE)
	troop["intro_target_wide_offset"] = band
	troop["intro_walk_duration"] = clampf(absf(target_row - row) / speed, tuning.walk_in_min_seconds, tuning.walk_in_max_seconds)
	troop["move_speed_scale"] = tuning.speed_mult
	troop[KEY_CELL] = cell
	# ESPAÇO DE VERDADE (ver TroopSeparation._radius_for/docs/notas/
	# towers__tower_march.md#body-radius-pixels): sem isto ela usava o raio
	# padrão (12px, do esqueleto) e todo mundo — aliado ou inimigo — andava
	# por cima do corpo bem maior da torre.
	troop["separation_radius_px"] = tuning.body_radius_pixels
	# Vida em PORRADAS do mesmo herói e nível; o variant_hp_scale faz a barra
	# de vida enxergar o mesmo máximo.
	var hp := _hp_for(team, level)
	var base_hp: int = game.troop_system._troop_max_hp({"type": TROOP_TYPE, "visual_level": level})
	troop["variant_hp_scale"] = float(hp) / float(maxi(base_hp, 1))
	troop["hp"] = hp
	troop[KEY_OFFSET] = start - game.troop_system._troop_world_position(troop)
	game.troops.append(troop)
	_walkers[cell] = troop
	if node != null:
		node.z_index = tuning.march_z_index
	if game.match_effects != null:
		game.match_effects.spawn_wave_release_shockwave(start, team)


func _hp_for(team: String, level: int) -> int:
	var roster: Dictionary = game.HERO_TROOP_ROSTER.get(team, {})
	var porrada := {"type": str(roster.get("melee_base", "skeleton")), "visual_level": level}
	var one: int = game.troop_system._troop_max_hp(porrada)
	return maxi(roundi(float(one) * tuning.hp_porradas(level)), 1)


## TroopSpawn._queue_troop_death: true = era a sombra, não deixa corpo caído.
func on_troop_death(troop: Dictionary) -> bool:
	if not is_walker(troop):
		return false
	var cell: Variant = troop.get(KEY_CELL)
	if cell is Vector2i:
		_finish_pending[cell] = "death"
	return true


## SEM USO desde 2026-09-18 (ver troop_movement._move_troops): a sombra não
## chega mais a pontuar, TroopMovement barra o "reached" antes de chamar aqui.
## Mantida porque _score_on_core chama o método pra toda tropa que pontua.
func on_scored(troop: Dictionary) -> int:
	return 0


func _finish(cell: Vector2i) -> void:
	_walkers.erase(cell)
	_last_pos.erase(cell)
	_sprites.erase(cell)
	var team := str(game.towers.get(cell, ""))
	if team != "blue" and team != "red":
		return
	var node := game.tower_nodes.get(cell) as Node2D
	var at: Vector2 = node.position if node != null else game._cell_to_pos(cell)
	if game.match_effects != null:
		game.match_effects.spawn_wave_release_shockwave(at, team)
	TowerSell.demolish(game, cell)


# ─────────────────────────── QUADRO (host e cliente) ───────────────────────────

## Roda todo quadro logo depois do _sync_troop_visuals, nos dois lados.
func tick(_delta: float) -> void:
	if not _finish_pending.is_empty():
		var pending := _finish_pending.duplicate()
		_finish_pending.clear()
		for cell in pending:
			_finish(cell)
	var now := float(game.animation_clock)
	var client: bool = game.net_match != null and game.net_match.is_client()
	# Só o HOST decide quando quem está surgindo vira sombra de verdade; o
	# cliente só reflete _rising via net_state (load_net_state) e o corpo da
	# sombra chega sozinho no retrato quando o host chamar _launch.
	if not client and not _rising.is_empty():
		_advance_rising(now)
	if now >= _next_sweep_at and (client or not _walkers.is_empty()):
		_next_sweep_at = now + tuning.sweep_seconds
		_sweep(client)
	if _walkers.is_empty() and _leaving.is_empty() and _rising.is_empty():
		return
	for cell in _walkers.keys():
		_place(cell, _walkers[cell], now)
	for cell in _leaving.keys():
		_fidget(cell, now)


## A cada meio segundo: sombra que sumiu sem avisar fecha a torre (host) ou
## só sai do registro (cliente — quem tira a torre é o retrato); sombra nova
## no retrato entra no registro.
func _sweep(client: bool) -> void:
	var alive := {}
	for troop in game.troops:
		if not is_walker(troop):
			continue
		var cell: Variant = troop.get(KEY_CELL)
		if not (cell is Vector2i):
			continue
		alive[cell] = true
		if client and not is_same(_walkers.get(cell), troop):
			adopt(troop)
	for cell in _walkers.keys():
		var troop: Dictionary = _walkers[cell]
		var gone: bool = not alive.has(cell) or game.troop_system._group_count(troop) <= 0
		if not gone and game.towers.has(cell):
			continue
		if client:
			_walkers.erase(cell)
			_last_pos.erase(cell)
			_sprites.erase(cell)
		else:
			_finish(cell)
	# FIM SEM PONTUAR (2026-09-18, pedido do usuário: ela morre "assim que o
	# último tropa morrer ou pontuar"): ela nunca chega ao núcleo sozinha (ver
	# troop_movement._move_troops) — só some quando não sobra mais ninguém
	# além dela brigando. HOST only, mesmo padrão de _advance_rising acima.
	# ver docs/notas/towers__tower_march.md#fim-sem-pontuar
	if not client and not _walkers.is_empty() and _field_clear_besides_walkers():
		for cell in _walkers.keys():
			var walker: Dictionary = _walkers[cell]
			if int(walker.get("hp", 1)) <= 0:
				continue
			walker["hp"] = 0
			game.troop_system._queue_troop_death(walker)


## Igual a CombatPhase.field_clear, mas sem contar as sombras — elas não
## fecham a própria virada, só o resto do campo decide isso por elas.
## ver docs/notas/towers__tower_march.md#fim-sem-pontuar
func _field_clear_besides_walkers() -> bool:
	if not game.pending_troop_spawns.is_empty():
		return false
	for troop in game.troops:
		if is_walker(troop):
			continue
		if game.troop_system._group_count(troop) > 0:
			return false
	return true


## CLIENTE: a sombra chegou no retrato (NetMatch._reconcile_troops).
func adopt(troop: Dictionary) -> void:
	var cell: Variant = troop.get(KEY_CELL)
	if not (cell is Vector2i):
		return
	_walkers[cell] = troop
	_leaving.erase(cell)
	var node := game.tower_nodes.get(cell) as Node2D
	if node != null:
		node.z_index = tuning.march_z_index


## O corpo da torre em cima da sombra. Com arte de "walk" de verdade ela só
## desliza (a animação já carrega o passo); sem arte, gingado de código
## (pulinho + balanço) disfarça a peça "andando" num tabuleiro.
## ver docs/notas/towers__tower_march.md#gingado
func _place(cell: Vector2i, troop: Dictionary, now: float) -> void:
	var node := game.tower_nodes.get(cell) as Node2D
	if node == null or not is_instance_valid(node):
		return
	var offset: Variant = troop.get(KEY_OFFSET, Vector2.ZERO)
	var pos: Vector2 = game.troop_system._troop_world_position(troop) + (offset if offset is Vector2 else Vector2.ZERO)
	var last: Vector2 = _last_pos.get(cell, pos)
	_last_pos[cell] = pos
	var moving: bool = last.distance_squared_to(pos) > 0.0004
	var hop := 0.0
	var sway := 0.0
	if moving and not _has_walk_art(cell):
		var phase := now * TAU * tuning.steps_per_second
		hop = absf(sin(phase)) * tuning.hop_pixels
		sway = sin(phase) * deg_to_rad(tuning.sway_degrees)
	node.position = pos - Vector2(0.0, hop)
	node.rotation = lerp_angle(node.rotation, sway, 0.35)
	_play_walk(cell, moving, pos.x - last.x)


## true = a arte já tem "walk"/"walk_left"/"walk_right"; o gingado de código
## fica pro que ainda não ganhou animação de marcha (hoje: Infernal).
func _has_walk_art(cell: Vector2i) -> bool:
	var sprite := _sprite_for(cell)
	if sprite == null or sprite.sprite_frames == null:
		return false
	var frames := sprite.sprite_frames
	return frames.has_animation("walk") or frames.has_animation("walk_left") or frames.has_animation("walk_right")


## Acha (e guarda em cache por célula) o AnimatedSprite2D do nível atual da
## torre. false = nunca procurou; null = já procurou e a cena não tem sprite.
func _sprite_for(cell: Vector2i) -> AnimatedSprite2D:
	var cached: Variant = _sprites.get(cell, false)
	if typeof(cached) == TYPE_OBJECT and is_instance_valid(cached):
		return cached as AnimatedSprite2D
	if typeof(cached) == TYPE_NIL:
		return null
	var sprite: AnimatedSprite2D = null
	var level_node: Node2D = game.tower_system._tower_level_node(cell)
	if level_node != null:
		for child in level_node.find_children("*", "AnimatedSprite2D", true, false):
			sprite = child as AnimatedSprite2D
			break
	_sprites[cell] = sprite
	return sprite


## Arte com "walk_left"/"walk_right" (a marcha é sempre lateral, nunca de
## frente) troca de lado sozinha pela direção real do passo; arte só com
## "walk" (Vampiro/Slime, herdada) troca pro mesmo nome de sempre. Sem
## nenhuma delas, só o gingado de código. Nunca pisa em cima de um ataque.
func _play_walk(cell: Vector2i, moving: bool, dx: float) -> void:
	var sprite := _sprite_for(cell)
	if sprite == null or sprite.sprite_frames == null:
		return
	var frames := sprite.sprite_frames
	var has_left := frames.has_animation("walk_left")
	var has_right := frames.has_animation("walk_right")
	var has_plain := frames.has_animation("walk")
	if not has_left and not has_right and not has_plain:
		return
	var current := str(sprite.animation)
	# Não interrompe ataque em curso. walk_attack segue a marcha; attack puro
	# segura o corpo até a animação terminar.
	if (current.begins_with("attack") or current.begins_with("walk_attack")) and sprite.is_playing():
		return
	if current != "default" and current != "walk" and current != "walk_left" and current != "walk_right":
		if not current.begins_with("attack") and not current.begins_with("walk_attack"):
			return
	if not moving:
		# Nem toda arte tem "default" (achado 2026-09-18: o Vampiro só tem
		# walk_left/walk_right/attack*, sem idle nomeada "default" — tentar
		# tocar ela dava SCRIPT ERROR e travava a marcha). Sem "default",
		# fica parada no último quadro do walk em vez de crashar.
		if current != "default" and frames.has_animation("default"):
			sprite.play("default")
		return
	var want := "walk"
	if has_left or has_right:
		want = "walk_left" if dx < 0.0 else "walk_right"
		if not frames.has_animation(want):
			want = "walk_left" if has_left else "walk_right"
	elif not has_plain:
		return
	if current != want:
		sprite.play(want)


## Ao terminar de surgir (ou se ninguém chamou _play_rising): volta pro idle
## normal da torre, senão ela fica presa no último quadro da animação.
func _end_rising_sprite(cell: Vector2i) -> void:
	var sprite := _sprite_for(cell)
	if sprite == null or sprite.sprite_frames == null or str(sprite.animation) not in RISING_ANIMS:
		return
	for anim_name in ["default", "idle"]:
		if sprite.sprite_frames.has_animation(anim_name):
			sprite.play(anim_name)
			return


## Torre de saída: pulinho no lugar enquanto a leva não sai.
func _fidget(cell: Vector2i, now: float) -> void:
	var node := game.tower_nodes.get(cell) as Node2D
	if node == null or not is_instance_valid(node) or not game.towers.has(cell):
		return
	var hop := absf(sin(now * TAU * tuning.leaving_hops_per_second)) * tuning.leaving_hop_pixels
	node.position = _foot_pos(cell) - Vector2(0.0, hop)


## Onde o corpo da torre parada fica (o mesmo cálculo de TowerNodes._sync_tower_node).
func _foot_pos(cell: Vector2i) -> Vector2:
	var slot: String = game.tower_system._tower_slot(cell)
	return game.tower_system._tower_visual_position(cell, slot, game.tower_system._tower_level(cell))


# ─────────────────────────── TIRO ───────────────────────────

## De onde a torre marchando mede o alvo (pé dela na lane).
func origin(cell: Vector2i) -> Vector2:
	var troop: Dictionary = _walkers.get(cell, {})
	if troop.is_empty():
		return game._cell_to_pos(cell)
	var offset: Variant = troop.get(KEY_OFFSET, Vector2.ZERO)
	return game.troop_system._troop_world_position(troop) + (offset if offset is Vector2 else Vector2.ZERO)


## Alcance andando: círculo em volta do pé (TowerGeometry._tower_reaches).
func reaches(cell: Vector2i, point: Vector2) -> bool:
	return origin(cell).distance_to(point) <= tuning.attack_range_cells * float(game.CELL)


# ─────────────────────────── RETRATO ───────────────────────────

func net_state() -> Dictionary:
	var rising := {}
	for cell in _rising.keys():
		rising[cell] = float(_rising[cell].finish_at)
	return {"tower_leaving": _leaving.keys(), "tower_rising": rising}


func load_net_state(snap: Dictionary) -> void:
	if snap.has("tower_leaving"):
		_leaving.clear()
		for cell in snap.get("tower_leaving", []):
			if cell is Vector2i and not _walkers.has(cell) and not _rising.has(cell):
				_leaving[cell] = str(game.towers.get(cell, ""))
	if not snap.has("tower_rising"):
		return
	var rising_snap: Dictionary = snap.get("tower_rising", {})
	for cell in _rising.keys():
		if not rising_snap.has(cell):
			_rising.erase(cell)
	for cell in rising_snap.keys():
		if not (cell is Vector2i) or _walkers.has(cell):
			continue
		var finish_at := float(rising_snap[cell])
		if _rising.has(cell):
			_rising[cell].finish_at = finish_at
		else:
			var team := str(game.towers.get(cell, ""))
			_rising[cell] = {"team": team, "finish_at": finish_at}
			_play_rising(cell)
			# CLIENTE: o host já decidiu e congelou por conta própria (o
			# freeze também viaja no retrato) — só falta o modal aparecer
			# aqui também, com a MESMA duração restante.
			_announce(cell, team, finish_at - float(game.animation_clock))

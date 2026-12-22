extends RefCounted
class_name TowerForge
const PROJECTILE_VISUAL_DEPTH := preload("res://scripts/rendering/projectile_visual_depth.gd")
const TOWER_PROJECTILE_FLIGHT := preload("res://scripts/towers/tower_projectile_flight.gd")
## tower_forge.gd — pedaço de tower_system.gd (quebra de 2026-09-09): a TORRE
## NEUTRA FORJA e só ela. Recarga, animação de martelada, alcance em grids,
## alvo mais perto, o golpe, a queimadura e a fagulha que voa.
## ver docs/notas/towers__tower_forge.md#cabecalho
var game: Node2D
var core: TowerSystem

func _init(match_node: Node2D, tower_system: TowerSystem) -> void:
	game = match_node
	core = tower_system

## TORRE NEUTRA FORJA (ver _update_forge_tower).
## ver docs/notas/towers__tower_forge.md#forge-cooldown-left
var _forge_cooldown_left := 0.0
var _forge_swing: Dictionary = {}
## Recarga entre marteladas e quanto dura a animação `martelando` (6 frames a speed 15…
## ver docs/notas/towers__tower_forge.md#forge-cooldown
const FORGE_COOLDOWN := 2.2
## O nível 4 martela quase 3x mais rápido que o nível 1 — ver o comentário de…
## ver docs/notas/towers__tower_forge.md#forge-cooldown-by-level
const FORGE_COOLDOWN_BY_LEVEL := {1: 2.6, 2: 2.2, 3: 1.8, 4: 1.0}
## Nível a partir do qual a Forja capturada martela.
## ver docs/notas/towers__tower_forge.md#forge-attack-min-level
const FORGE_ATTACK_MIN_LEVEL := 1
const FORGE_SWING_DURATION := 0.6
const FORGE_HIT_FRAME := 4
## Alcance da martelada, em GRIDS.
## ver docs/notas/towers__tower_forge.md#forge-damage-by-level
const FORGE_DAMAGE_BY_LEVEL := {1: 2, 2: 3, 3: 4, 4: 10}
const FORGE_BURN_SECONDS := 2.0
const FORGE_BURN_PER_TICK := 1
## Queimadura por nível — só o nv4 sai do padrão (2026-09-06): brasa que gruda
## mais tempo e arde o dobro por tique. Fallback pros FORGE_BURN_* de cima em
## qualquer outro nível.
const FORGE_BURN_SECONDS_BY_LEVEL := {4: 3.5}
const FORGE_BURN_PER_TICK_BY_LEVEL := {4: 2}

const FORGE_CINDER_SCENE := preload("res://scenes/Projectiles/Projectile_Forja.tscn")

## TORRE NEUTRA FORJA — ferreiro autômato.
## ver docs/notas/towers__tower_forge.md#update-forge-tower
func _update_forge_tower(delta: float) -> void:
	var cell: Vector2i = game.neutral_tower_cell
	if not game.towers.has(cell):
		return
	var node := game.tower_nodes.get(cell) as Node2D
	if node == null:
		return
	var smith := _forge_smith(node)
	if smith == null:
		return
	var owner: String = game.towers[cell]
	# Sem dono / selada / abaixo de FORGE_ATTACK_MIN_LEVEL: forja parada em idle, não…
	# ver docs/notas/towers__tower_forge.md#forge-level
	var forge_level := core.state._tower_level(cell)
	# APAGÃO do lado que a capturou (ver game.blackout_hits / blackout_shield.
	# ver docs/notas/towers__tower_forge.md#bloco-9
	if (owner != "blue" and owner != "red") or game.blackout_hits(owner) or core.state._is_tower_disabled(cell) or forge_level < FORGE_ATTACK_MIN_LEVEL:
		_forge_swing.clear()
		_forge_cooldown_left = _forge_cooldown_for_level(forge_level)
		_forge_play(smith, &"idle")
		return
	# --- capturada, nível >= FORGE_ATTACK_MIN_LEVEL ---
	if not _forge_swing.is_empty():
		var muzzle_now: Vector2 = _forge_swing.get("muzzle", smith.global_position)
		# Mantém a martelada tocando (ela loopa) durante toda a janela do golpe.
		_forge_play(smith, &"martelando")
		var elapsed := float(_forge_swing.get("elapsed", 0.0)) + delta
		_forge_swing["elapsed"] = elapsed
		# Golpe no 5º frame OU, se a anim não chegou lá, no meio da janela.
		var hit_now: bool = smith.frame >= FORGE_HIT_FRAME or elapsed >= FORGE_SWING_DURATION * 0.5
		if not bool(_forge_swing.get("fired", false)) and hit_now:
			_forge_strike(owner, muzzle_now)
			_forge_swing["fired"] = true
		if elapsed >= FORGE_SWING_DURATION:
			if not bool(_forge_swing.get("fired", false)):
				_forge_strike(owner, muzzle_now)
			_forge_swing.clear()
			_forge_cooldown_left = _forge_cooldown_for_level(forge_level)
			_forge_play(smith, &"idle")
		return
	_forge_cooldown_left -= delta
	if _forge_cooldown_left > 0.0:
		_forge_play(smith, &"idle")
		return
	# Recarga pronta: só martela se há inimigo no alcance (em GRIDS).
	# ver docs/notas/towers__tower_forge.md#muzzle
	var muzzle := _forge_muzzle_position(node)
	var nearest_g := _forge_nearest_enemy_grid_distance(owner)
	if nearest_g < 0.0 or nearest_g > _forge_range_grids():
		_forge_play(smith, &"idle")
		return
	_forge_swing = {"started": game.animation_clock, "fired": false, "muzzle": muzzle}
	_forge_play(smith, &"martelando")
	smith.frame = 0

## O ferreiro da cena da forja: tenta o caminho conhecido e, se a estrutura
## mudar, cai pra qualquer AnimatedSprite2D dentro do nó da torre.
func _forge_cooldown_for_level(level: int) -> float:
	return float(FORGE_COOLDOWN_BY_LEVEL.get(level, FORGE_COOLDOWN))

func _forge_smith(node: Node) -> AnimatedSprite2D:
	# Ferreiro do nível VISÍVEL agora (nivel1/2/3, ver _tower_level_node_at) —
	# cada nó de nível tem o seu Smith, então seguir só "nivel1/Smith" deixava
	# de animar assim que o Altar evoluía.
	var level_node := core.nodes._tower_level_node_at(node as Node2D, core.state._tower_level(game.neutral_tower_cell))
	if level_node != null:
		var leveled := level_node.get_node_or_null("Smith") as AnimatedSprite2D
		if leveled != null:
			return leveled
	var direct := node.get_node_or_null("nivel1/Smith") as AnimatedSprite2D
	if direct != null:
		return direct
	direct = node.get_node_or_null("Smith") as AnimatedSprite2D
	if direct != null:
		return direct
	for child in node.find_children("*", "AnimatedSprite2D", true, false):
		return child as AnimatedSprite2D
	return null

func _forge_play(smith: AnimatedSprite2D, anim: StringName) -> void:
	if smith.animation == anim and smith.is_playing():
		return
	if smith.sprite_frames != null and smith.sprite_frames.has_animation(anim):
		smith.play(anim)

## Alcance da forja em GRIDS, travado no MESMO valor que o overlay laranja desenha pra…
## ver docs/notas/towers__tower_forge.md#forge-range-grids
func _forge_range_grids() -> float:
	return game.NEUTRAL_TOWER_RANGE / game.CELL

## De onde a fagulha sai: o Area2D "Tiro1" que o usuário posicionou DENTRO de
## cada nó de nível da cena da forja (nivel1/2/3). Sem o marcador (nível sem
## Tiro1, ou estrutura mudou), cai no pé da torre um tico acima da base.
func _forge_muzzle_position(node: Node2D) -> Vector2:
	var level_node := core.nodes._tower_level_node_at(node, core.state._tower_level(game.neutral_tower_cell))
	if level_node != null:
		var marker := level_node.get_node_or_null("Tiro1") as Node2D
		if marker != null:
			return marker.global_position
	return node.global_position + Vector2(0.0, -18.0)

## Distância em GRIDS (coluna x fileira) da forja até uma tropa.
func _forge_grid_distance(troop: Dictionary) -> float:
	var dx := float(troop.get("x", 0.0)) - float(game.neutral_tower_cell.x)
	var dy := float(game._troop_visual_row(troop)) - float(game.neutral_tower_cell.y)
	return sqrt(dx * dx + dy * dy)

## Índice da tropa inimiga mais próxima DENTRO do alcance da forja, ou -1.
func _forge_nearest_enemy_index(owner: String) -> int:
	var best := -1
	var best_distance := _forge_range_grids()
	for index in game.troops.size():
		var troop: Dictionary = game.troops[index]
		if str(troop.get("team", "")) == owner or game.troop_system._group_count(troop) <= 0:
			continue
		var distance := _forge_grid_distance(troop)
		if distance <= best_distance:
			best_distance = distance
			best = index
	return best

## Distância em grids até a tropa inimiga mais próxima (ignora o alcance), ou -1.
func _forge_nearest_enemy_grid_distance(owner: String) -> float:
	var best := -1.0
	for troop in game.troops:
		if str(troop.get("team", "")) == owner or game.troop_system._group_count(troop) <= 0:
			continue
		var distance := _forge_grid_distance(troop)
		if best < 0.0 or distance < best:
			best = distance
	return best

func _forge_strike(owner: String, muzzle: Vector2) -> void:
	var index := _forge_nearest_enemy_index(owner)
	if index < 0:
		return
	var target: Dictionary = game.troops[index]
	var level := core.state._tower_level(game.neutral_tower_cell)
	var damage := int(FORGE_DAMAGE_BY_LEVEL.get(level, 2))
	# `muzzle` já é a posição do Area2D "Tiro1" (ver _forge_muzzle_position) —
	# sai exatamente dali, sem mais deslocamento chutado.
	var from_pos: Vector2 = muzzle
	var to_pos: Vector2 = game.troop_system._troop_world_position(target)
	_forge_launch_cinder(from_pos, to_pos, Callable(self, "_forge_on_hit").bind(target, damage), target)
	game.status = "A FORJA martela — fagulha em brasa!"
	var audio_manager := game.get_node_or_null("/root/AudioManager")
	if audio_manager != null and audio_manager.has_method("play_tower_shot"):
		audio_manager.call("play_tower_shot", "forja", level)

func _forge_on_hit(target: Dictionary, damage: int) -> void:
	if game.troop_system._group_count(target) <= 0:
		return
	game.troop_system._damage_group(target, core.dmg._tower_damage(damage, game.neutral_tower_cell))
	# Queimadura pelo nível ATUAL do Altar (a fagulha pode pousar um tico depois
	# de uma evolução na virada — ler agora é o valor certo). Só o nv4 sai do
	# padrão FORGE_BURN_*.
	var level := core.state._tower_level(game.neutral_tower_cell)
	var burn_seconds := float(FORGE_BURN_SECONDS_BY_LEVEL.get(level, FORGE_BURN_SECONDS))
	var burn_per_tick := int(FORGE_BURN_PER_TICK_BY_LEVEL.get(level, FORGE_BURN_PER_TICK))
	game.troop_system._apply_burn(target, burn_seconds, burn_per_tick)
	core.dmg._purge_dead_troops()

func _forge_launch_cinder(from_pos: Vector2, to_pos: Vector2, on_hit: Callable, target_troop: Dictionary = {}) -> void:
	var projectile := FORGE_CINDER_SCENE.instantiate() as Node2D
	if projectile == null:
		if on_hit.is_valid():
			on_hit.call()
		return
	projectile.position = from_pos
	PROJECTILE_VISUAL_DEPTH.set_below_actors(projectile)
	game.add_child(projectile)
	if game.net_match != null:
		game.net_match.record_projectile(FORGE_CINDER_SCENE.resource_path, from_pos, to_pos, 1, int(target_troop.get("net_id", 0)))
	var travel: float = game.RANGED_PROJECTILE_TRAVEL_TIME
	var arc_height := maxf(16.0, from_pos.distance_to(to_pos) * 0.16)
	var tween := game.create_tween()
	if TOWER_PROJECTILE_FLIGHT._should_home(projectile, target_troop, game):
		tween.tween_method(TOWER_PROJECTILE_FLIGHT._move_projectile_homing_lively.bind(projectile, from_pos, to_pos, target_troop, game, arc_height, 0.0, 0.0), 0.0, 1.0, travel)
	else:
		var arc := func(t: float) -> void: projectile.position = from_pos.lerp(to_pos, t) + Vector2(0.0, -arc_height * sin(t * PI))
		tween.tween_method(arc, 0.0, 1.0, travel)
	if on_hit.is_valid():
		tween.tween_callback(on_hit)
	if projectile.has_method("play_impact"):
		tween.tween_callback(Callable(projectile, "play_impact"))
	else:
		tween.tween_callback(projectile.queue_free)

## "blue"/"red" se esse time segura a Forja e ela JÁ acordou (nível >= 2) e não está…
## ver docs/notas/towers__tower_forge.md#forge-reinforcement-bonus-team
func _forge_reinforcement_bonus_team() -> String:
	var cell: Vector2i = game.neutral_tower_cell
	var owner := str(game.towers.get(cell, "neutral"))
	if owner != "blue" and owner != "red":
		return ""
	if core.state._is_tower_disabled(cell) or core.state._tower_level(cell) < 2:
		return ""
	return owner

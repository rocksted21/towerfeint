extends RefCounted
class_name TroopTower
## troop_tower.gd — torre "TROPA + PEÇA" (2026-10-02): a tropa CraftPix do slot em cima/na frente
## de peças de pack (tools/torre_craftpix.py). Natureza e Reino Humano usam; cada herói passa
## os 4 tunings de golpe. Golpe no quadro de contato, virado pro alvo; o projétil sai da tropa.
## BASE: o mais perto. ELITE: salva cheia em leque. ALCANCE: maior ameaça. ESPECIAL: todos.
## ver docs/notas/towers__troop_tower.md#cabecalho

const OrcBruteSwingRef := preload("res://scripts/towers/orc_brute_swing.gd")

var game: Node2D
var core: TowerSystem
## slot -> OrcBruteSwing (melee_base / melee_especial / alcance / especial).
var _swings := {}


func _init(match_node: Node2D, tower_system, tunings: Dictionary) -> void:
	game = match_node
	core = tower_system
	for slot in tunings:
		_swings[slot] = OrcBruteSwingRef.new(tunings[slot])


## Porrada e elite (calam no apagão — quem chama já filtrou).
func fire_melee(cell: Vector2i, owner: String, slot: String) -> void:
	if slot == "melee_especial":
		_volley_fire(cell, owner)
	else:
		_nearest_fire(cell, owner)


## Alcance e especial (dano da rajada já calculado pelo despacho genérico).
func fire_ranged(cell: Vector2i, owner: String, slot: String, damage: int) -> void:
	if slot == "especial":
		_all_fire(cell, owner, damage)
	else:
		_threat_fire(cell, owner, damage)


## Inimigos vivos que a torre alcança (mesma peneira do Campanário).
func _enemies_in_reach(cell: Vector2i, owner: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for troop in game.troops:
		if game.troop_system._group_count(troop) <= 0 or troop.team == owner:
			continue
		if str(troop.get("outro", "")) != "":
			continue
		if not core._tower_reaches(cell, game.troop_system._troop_world_position(troop)):
			continue
		if not TowerVariantEffects.tower_can_target(troop, game.animation_clock):
			continue
		out.append(troop)
	return out


## Ataque virado pro alvo; sem a direção na cena cai no "attack" de frente.
func _play_facing(swing: OrcBruteSwing, cell: Vector2i, level: int, target_position: Vector2) -> AnimatedSprite2D:
	var level_node := core._tower_level_node(cell)
	var anim := swing.anim_for_target(core._tower_origin(cell), target_position)
	var sprite := swing.play_attack(level_node, game, cell, level, false, anim)
	if sprite == null and anim != "attack":
		sprite = swing.play_attack(level_node, game, cell, level, false, "attack")
	return sprite


## De onde o projétil sai: o meio do quadro da tropa ("Torre"), não o chão.
func _shot_origin(cell: Vector2i) -> Vector2:
	var level_node := core._tower_level_node(cell)
	if level_node == null:
		return game._cell_to_pos(cell)
	var body := level_node.get_node_or_null("Torre") as Node2D
	return body.global_position if body != null else game._cell_to_pos(cell)


func _shoot(cell: Vector2i, enemy: Dictionary, damage: int) -> void:
	if game.troop_system._group_count(enemy) <= 0:
		return
	var target_position: Vector2 = game.troop_system._troop_world_position(enemy)
	core._fire_tower_projectile(cell, _shot_origin(cell), target_position, 0, null, core._apply_tower_hit.bind(enemy, damage, cell), enemy)


func _shoot_all(cell: Vector2i, targets: Array[Dictionary], damage: int) -> void:
	for enemy in targets:
		_shoot(cell, enemy, damage)


func _nearest(cell: Vector2i, targets: Array[Dictionary]) -> Dictionary:
	var origin: Vector2 = core._tower_origin(cell)
	var best: Dictionary = targets[0]
	for enemy in targets:
		if origin.distance_to(game.troop_system._troop_world_position(enemy)) < origin.distance_to(game.troop_system._troop_world_position(best)):
			best = enemy
	return best


## ─────────────── BASE: um tiro no inimigo mais perto ───────────────
func _nearest_fire(cell: Vector2i, owner: String) -> void:
	var targets := _enemies_in_reach(cell, owner)
	if targets.is_empty():
		return
	var enemy := _nearest(cell, targets)
	var swing: OrcBruteSwing = _swings["melee_base"]
	var level := core._tower_level(cell)
	var sprite := _play_facing(swing, cell, level, game.troop_system._troop_world_position(enemy))
	var damage := roundi(core._tower_damage(1.0, cell))
	swing.await_contact(sprite, _shoot.bind(cell, enemy, damage), game.get_tree(), level)


## ────────── ELITE: salva cheia em leque (como o Confessionário) ──────────
func _volley_fire(cell: Vector2i, owner: String) -> void:
	# SALVA CHEIA (ver EliteVolley): sem inimigo o tiro cai no chão mesmo.
	var targets: Array = EliteVolley.fill(game, core, cell, core._elite_targets(cell, owner))
	if targets.is_empty():
		return
	var swing: OrcBruteSwing = _swings["melee_especial"]
	var level := core._tower_level(cell)
	var first = targets[0]
	var first_position: Vector2 = first if first is Vector2 else game.troop_system._troop_world_position(first)
	var sprite := _play_facing(swing, cell, level, first_position)
	swing.await_contact(sprite, _volley_release.bind(cell, owner, targets), game.get_tree(), level)


func _volley_release(cell: Vector2i, owner: String, targets: Array) -> void:
	var origin := _shot_origin(cell)
	var damage := roundi(core._tower_damage(1.0, cell))
	EliteFanCadence.fire(game, core, cell, owner, targets, func(target) -> void:
		if target is Vector2:
			core._fire_tower_projectile(cell, origin, target, 0, null, func() -> void: EliteVolley.ground_hit(game, owner, target, func(troop: Dictionary) -> void: core._apply_tower_hit(troop, damage, cell)))
			return
		_shoot(cell, target, damage)
	)


## ────────────── ALCANCE: um tiro na maior ameaça do alcance ──────────────
func _threat_fire(cell: Vector2i, owner: String, damage: int) -> void:
	var targets := _enemies_in_reach(cell, owner)
	if targets.is_empty():
		return
	var best: Dictionary = targets[0]
	for enemy in targets:
		if game.troop_system._group_total_hp(enemy) > game.troop_system._group_total_hp(best):
			best = enemy
	var swing: OrcBruteSwing = _swings["alcance"]
	var level := core._tower_level(cell)
	var sprite := _play_facing(swing, cell, level, game.troop_system._troop_world_position(best))
	swing.await_contact(sprite, _shoot.bind(cell, best, damage), game.get_tree(), level)


## ────────────── ESPECIAL: um tiro em cada inimigo no alcance ──────────────
func _all_fire(cell: Vector2i, owner: String, damage: int) -> void:
	var targets := _enemies_in_reach(cell, owner)
	if targets.is_empty():
		return
	var swing: OrcBruteSwing = _swings["especial"]
	var level := core._tower_level(cell)
	var sprite := _play_facing(swing, cell, level, game.troop_system._troop_world_position(_nearest(cell, targets)))
	swing.await_contact(sprite, _shoot_all.bind(cell, targets, damage), game.get_tree(), level)

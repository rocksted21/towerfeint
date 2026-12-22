extends RefCounted
class_name VampireCoffin
## vampire_coffin.gd — o Caixão do Vampiro (Torre_Vampire_MeleeBase, arte
## PixelLab v3 "Vamp Base C" de 2026-09-16). Substitui Lápide + canhão: a torre
## é um sarcófago com bracinhos; no ataque a tampa abre e um MORCEGO sai de
## dentro (projétil, marcador "Tiro1") no quadro de contato. Nível 3 tem dois
## golpes ("attack" / "attack_b") que se intercalam a cada tiro.
## ver docs/notas/towers__vampire_coffin.md#cabecalho

const OrcBruteSwingRef := preload("res://scripts/towers/orc_brute_swing.gd")
const BAT_SWARM_TUNING := preload("res://tuning/vampire_bat_swarm.tres")
## O morcego volta com sangue (2026-09-21), ver vampire_bat_return.gd.
const VampireBatReturnRef := preload("res://scripts/towers/vampire_bat_return.gd")

var game: Node2D
var core: TowerSystem
## Toca o "attack" e segura o morcego até a tampa abrir (quadro de contato em
## tuning/vampire_coffin_tuning.tres).
var swing: OrcBruteSwing = OrcBruteSwingRef.new(preload("res://tuning/vampire_coffin_tuning.tres"))
## Célula -> true quando o PRÓXIMO tiro deve usar o "attack_b" (intercala).
var _next_b: Dictionary = {}
## VampireBatReturn — a cura que o morcego traz de volta.
var bat_return

func _init(match_node: Node2D, tower_system: TowerSystem) -> void:
	game = match_node
	core = tower_system
	bat_return = VampireBatReturnRef.new(match_node, tower_system)


## Um tiro do caixão: escolhe o alvo (quem ANDA primeiro, o mais perto), toca a
## animação e solta o morcego no contato. Nível sem o nó "Caixao" solta na hora.
func fire(cell: Vector2i, owner: String) -> void:
	var target_index := _pick_target(cell, owner)
	if target_index < 0:
		return
	var level := core._tower_level(cell)
	var level_node := core._tower_level_node(cell)
	# SENTIDO (GAMEDESIGN_torres §9): a tampa abre virada pro alvo. Só o sul
	# tem o segundo golpe do N3 — os outros lados usam a direção.
	var facing := swing.anim_for_target(core._tower_origin(cell), game.troop_system._troop_world_position(game.troops[target_index]))
	var anim := _pick_anim(cell, level_node) if facing == "attack" or facing.is_empty() else facing
	var sprite := swing.play_attack(level_node, game, cell, level, false, anim)
	if sprite == null and anim != "attack":
		sprite = swing.play_attack(level_node, game, cell, level, false, "attack")
	swing.await_contact(sprite, _release.bind(cell, owner, target_index), game.get_tree(), level)


## Intercala "attack" / "attack_b" quando o nível visível tem os dois.
func _pick_anim(cell: Vector2i, level_node: Node2D) -> String:
	if level_node == null or not is_instance_valid(level_node):
		return "attack"
	var sprite := level_node.get_node_or_null(swing.TUNING.sprite_node_name) as AnimatedSprite2D
	if sprite == null or sprite.sprite_frames == null or not sprite.sprite_frames.has_animation("attack_b"):
		_next_b.erase(cell)
		return "attack"
	var use_b: bool = bool(_next_b.get(cell, false))
	_next_b[cell] = not use_b
	return "attack_b" if use_b else "attack"


func _pick_target(cell: Vector2i, owner: String) -> int:
	# _tower_origin: a torre pode estar marchando (TowerMarch).
	var origin: Vector2 = core._tower_origin(cell)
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
	var best_distance := INF
	for index in core.dmg.prefer_marching(candidates):
		var distance := origin.distance_to(game.troop_system._troop_world_position(game.troops[index]))
		if distance < best_distance:
			best_distance = distance
			best_index = index
	return best_index


## Quadro de contato: solta a RAJADA de morcegos da boca do caixão ("Tiro1"),
## 2026-09-18 — mesmo padrão dos chicotes da Torre Infernal: nível 1 solta 1,
## nível 2 solta 2, nível 3 solta 3 (VampireBatSwarmTuning.bats_by_level).
## Cada morcego escolhe o alvo de novo na hora que sai (se o primeiro matou, o
## próximo já mira o seguinte); o dano da tabela reparte entre eles.
## ver docs/notas/towers__vampire_coffin.md#bat-swarm
func _release(cell: Vector2i, owner: String, target_index: int) -> void:
	if target_index < 0 or target_index >= game.troops.size():
		return
	var troop: Dictionary = game.troops[target_index]
	if troop.team == owner or game.troop_system._group_count(troop) <= 0:
		return
	var count := BAT_SWARM_TUNING.bats_for_level(core._tower_level(cell))
	var share := 1.0 / float(count) if BAT_SWARM_TUNING.split_damage_between_bats else 1.0
	_fire_bat(cell, owner, troop, share)
	for k in range(1, count):
		var timer := game.get_tree().create_timer(BAT_SWARM_TUNING.bat_stagger * float(k))
		timer.timeout.connect(_fire_next_bat.bind(cell, owner, share))


## Morcego adiado da rajada: escolhe alvo de novo (o primeiro pode ter matado
## o dele, ou a torre pode ter sido vendida/capturada nesse meio-tempo).
func _fire_next_bat(cell: Vector2i, owner: String, share: float) -> void:
	if not is_instance_valid(game) or str(game.towers.get(cell, "neutral")) != owner:
		return
	if core._is_tower_disabled(cell) or game.blackout_hits(owner):
		return
	var target_index := _pick_target(cell, owner)
	if target_index < 0:
		return
	_fire_bat(cell, owner, game.troops[target_index], share)


func _fire_bat(cell: Vector2i, owner: String, troop: Dictionary, share: float) -> void:
	var damage := int(core._tower_stats(cell).get("damage", 2))
	var origin: Vector2 = core._vampire_marker_position(cell, "Tiro1")
	var target_position: Vector2 = game.troop_system._troop_world_position(troop)
	core._fire_tower_projectile(cell, origin, target_position, 0, null, _bat_hit.bind(cell, owner, troop, damage, share), troop)


## A MORDIDA: o dano de sempre e, logo depois, a volta com o sangue. A posição
## é lida ANTES do golpe — se a mordida matar, a tropa já saiu de game.troops
## (_purge_dead_troops) e o morcego sairia do lugar errado.
func _bat_hit(cell: Vector2i, owner: String, troop: Dictionary, damage: int, share: float) -> void:
	var bite_position: Vector2 = game.troop_system._troop_world_position(troop)
	core._apply_tower_hit(troop, damage, cell, share)
	bat_return.try_return(cell, owner, bite_position)

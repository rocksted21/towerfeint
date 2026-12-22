extends RefCounted
class_name VampireBatReturn
## vampire_bat_return.gd — O MORCEGO VOLTA COM SANGUE (Caixão do Vampiro,
## melee_base, 2026-09-21). Até aqui a base do Vampiro era a única das quatro
## que só batia: o Totem do Orc veste o aliado, o Altar do Infernal amaldiçoa,
## o Pote do Slime engoma. Agora todo morcego que morde dá a volta e pousa no
## aliado MAIS FERIDO no alcance da torre, devolvendo vida.
## Sem varredura por quadro: roda só no acerto do morcego (evento) e sai na
## primeira linha quando não há ninguém machucado.
## ver docs/notas/towers__vampire_coffin.md#morcego-volta

const TUNING := preload("res://tuning/vampire_bat_return.tres")
const PROJECTILE_VISUAL_DEPTH := preload("res://scripts/rendering/projectile_visual_depth.gd")

var game: Node2D
var core: TowerSystem


func _init(match_node: Node2D, tower_system: TowerSystem) -> void:
	game = match_node
	core = tower_system


## Chamado no acerto de UM morcego (ver VampireCoffin._bat_hit). `from_position`
## é onde a mordida aconteceu — o sangue sai de lá, não da torre.
func try_return(cell: Vector2i, owner: String, from_position: Vector2) -> void:
	# A torre pode ter sido vendida/capturada entre o tiro e o impacto.
	if str(game.towers.get(cell, "neutral")) != owner:
		return
	var level := core._tower_level(cell)
	var heal := TUNING.heal_for_level(level)
	if heal <= 0:
		return
	var ally := _most_wounded_ally(cell, owner)
	if ally.is_empty():
		return
	var scene := _bat_scene(cell, level)
	if scene == null:
		_land(ally, heal)
		return
	_fly(from_position, ally, scene, heal)


## O aliado com mais vida FALTANDO dentro do alcance da torre. Ninguém
## machucado devolve vazio — e aí nenhum morcego volta (custo zero).
func _most_wounded_ally(cell: Vector2i, owner: String) -> Dictionary:
	var ts = game.troop_system
	var best: Dictionary = {}
	var best_missing := 0
	for troop in game.troops:
		if troop.team != owner or ts._group_count(troop) <= 0:
			continue
		if not core._tower_reaches(cell, ts._troop_world_position(troop)):
			continue
		var missing: int = ts._group_max_hp(troop) - ts._group_total_hp(troop)
		if missing > best_missing:
			best_missing = missing
			best = troop
	return best


## A MESMA cena de morcego que a torre atira (get_projectile_scene): o que
## volta é o bicho que foi, não um projétil novo.
func _bat_scene(cell: Vector2i, level: int) -> PackedScene:
	var tower_node := game.tower_nodes.get(cell) as Node2D
	if tower_node == null or not tower_node.has_method("get_projectile_scene"):
		return null
	return tower_node.call("get_projectile_scene", level) as PackedScene


## Voo de volta: teleguiado no aliado (ele está marchando), com um arco leve e
## SEM som — o tiro de ida já tocou o som da torre.
func _fly(from_position: Vector2, ally: Dictionary, scene: PackedScene, heal: int) -> void:
	var projectile := scene.instantiate() as Node2D
	if projectile == null:
		_land(ally, heal)
		return
	projectile.position = from_position
	PROJECTILE_VISUAL_DEPTH.set_below_actors(projectile)
	game.add_child(projectile)
	var target_position: Vector2 = game.troop_system._troop_world_position(ally)
	if game.net_match != null:
		game.net_match.record_projectile(scene.resource_path, from_position, target_position, 1, int(ally.get("net_id", 0)))
	var travel_time: float = maxf(TUNING.travel_time, 0.05)
	var tween := game.create_tween()
	tween.tween_method(TowerProjectileFlight._move_projectile_homing_lively.bind(projectile, from_position, target_position, ally, game, TUNING.arc_height, 0.0, 0.0), 0.0, 1.0, travel_time)
	tween.tween_callback(_land.bind(ally, heal))
	tween.tween_callback(projectile.queue_free)


## Pouso: devolve a vida, sobe o número de CURA e estoura o pulso vermelho de
## dreno dos Mortos-Vivos (o mesmo do suga-vida das tropas do Vampiro).
func _land(ally: Dictionary, heal: int) -> void:
	var ts = game.troop_system
	if ts._group_count(ally) <= 0:
		return
	var amount := heal * TroopCombatDamage.DAMAGE_SCALE
	if not ts._heal_group(ally, amount):
		return
	if game.damage_numbers != null:
		game.damage_numbers.push_troop(ally, amount, DamageNumbers.KIND_CURA)
	ts.combat._spawn_lifesteal_heal_effect(ts._troop_world_position(ally), game.VAMPIRE_DRAIN_HEAL_EFFECT_SCENE)

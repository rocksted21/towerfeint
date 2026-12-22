extends RefCounted
class_name OrcBastionGuard
## orc_bastion_guard.gd — BOLHA DO GUARDA-COSTAS do Totem (Orc melee_base,
## 2026-09-16). Substitui a armadura que ia em rodízio: UMA bolha por virada,
## na tropa aliada de mais vida no alcance. Vida extra, provoca as torres
## inimigas e, ao estourar, deixa redução (nv2+) e empurra (nv3).
## Sem varredura por quadro: busca só no disparo da torre, no máximo a cada
## TUNING.scan_interval, e para de buscar depois que arremessou na virada.
## ver docs/notas/towers__orc_bastion_guard.md

const TUNING := preload("res://tuning/orc_bastion_guard_tuning.tres")
const GUARD_ICON := "guard"

var game: Node2D
var core: TowerSystem
## cell -> game.beat em que a torre já arremessou.
var _thrown_beat: Dictionary = {}
## cell -> animation_clock liberado pra próxima busca.
var _next_scan: Dictionary = {}


func _init(match_node: Node2D, tower_system: TowerSystem) -> void:
	game = match_node
	core = tower_system


## Chamado no quadro de arremesso do Totem (e no apagão). Barato quando já jogou.
func try_throw(cell: Vector2i, owner: String, level: int) -> void:
	if not TowerSupport.PASSIVE_TOWER_BUFFS_ENABLED:
		return
	if int(_thrown_beat.get(cell, -1)) == int(game.beat):
		return
	var now := float(game.animation_clock)
	if now < float(_next_scan.get(cell, -1.0)):
		return
	_next_scan[cell] = now + TUNING.scan_interval
	var ts = game.troop_system
	var best: Dictionary = {}
	var best_hp := -1
	for troop in game.troops:
		if troop.team != owner or ts._group_count(troop) <= 0:
			continue
		if int(troop.get("guard_hp", 0)) > 0 or bool(troop.get("guard_incoming", false)):
			continue
		if not core._tower_reaches(cell, ts._troop_world_position(troop)):
			continue
		var hp: int = ts._group_total_hp(troop)
		if hp > best_hp:
			best_hp = hp
			best = troop
	if best.is_empty():
		return
	_thrown_beat[cell] = int(game.beat)
	best["guard_incoming"] = true
	var origin: Vector2 = core.orc._orc_bastion_node_origin(cell, level, "Armor")
	var target_position: Vector2 = ts._troop_world_position(best)
	core.support._fire_armor_toss_projectile(cell, origin, target_position, true, _land.bind(best, cell, level), game.SHIELD_AURA_SCENE, best)


func _land(troop: Dictionary, cell: Vector2i, level: int) -> void:
	troop.erase("guard_incoming")
	if not TowerSupport.PASSIVE_TOWER_BUFFS_ENABLED:
		return
	var ts = game.troop_system
	if ts._group_count(troop) <= 0:
		return
	var pct := int(TUNING.level_value(TUNING.hp_bonus_pct_by_level, level, 0))
	var hp := roundi(float(ts._group_max_hp(troop)) * float(pct) / 100.0)
	if hp <= 0:
		return
	troop["guard_hp"] = hp
	troop["guard_cell"] = cell
	troop["guard_level"] = level
	# Só pro visual: troop_visuals pendura a bolha (ShieldAuraEffect) enquanto
	# esta entrada existir.
	ts._troop_buff_entry(troop, GUARD_ICON)


## Funil de dano (TroopCombatDamage._damage_group): a bolha bebe primeiro.
## Recebe e devolve dano já em escala interna (x DAMAGE_SCALE).
func absorb(troop: Dictionary, damage: int) -> int:
	var hp := int(troop.get("guard_hp", 0))
	if hp <= 0 or damage <= 0:
		return damage
	var taken := mini(hp, damage)
	hp -= taken
	if hp <= 0:
		_break(troop)
	else:
		troop["guard_hp"] = hp
	return damage - taken


func _break(troop: Dictionary) -> void:
	var cell: Vector2i = troop.get("guard_cell", Vector2i(-1, -1))
	var level := int(troop.get("guard_level", 1))
	troop.erase("guard_hp")
	troop.erase("guard_cell")
	troop.erase("guard_level")
	var buffs: Array = troop.get("buffs", [])
	for index in buffs.size():
		if str(buffs[index].get("icon", "")) == GUARD_ICON:
			buffs.remove_at(index)
			break
	troop["buffs"] = buffs
	var ts = game.troop_system
	var position: Vector2 = ts._troop_world_position(troop)
	core.support._spawn_shield_impact_effect(position)
	var reduction := int(TUNING.level_value(TUNING.reduction_after_break_by_level, level, 0))
	if reduction > 0:
		core.support._apply_armor_buff(troop, {"reduction": reduction}, cell)
	var radius := float(TUNING.level_value(TUNING.push_radius_by_level, level, 0.0))
	if radius <= 0.0:
		return
	# Varredura só no estouro (evento), nunca por quadro.
	for enemy in game.troops:
		if enemy.team == troop.team or ts._group_count(enemy) <= 0:
			continue
		if position.distance_to(ts._troop_world_position(enemy)) <= radius:
			core.dmg._apply_tower_stagger(enemy)


static func is_taunting(troop: Dictionary) -> bool:
	return TUNING.taunt_enabled and int(troop.get("guard_hp", 0)) > 0


## PROVOCAÇÃO: se algum alvo da lista tem bolha viva, a torre só enxerga ele(s).
static func taunt_filter(troops: Array, indices: Array[int]) -> Array[int]:
	if not TUNING.taunt_enabled:
		return indices
	var taunters: Array[int] = []
	for index in indices:
		if int(troops[index].get("guard_hp", 0)) > 0:
			taunters.append(index)
	return taunters if not taunters.is_empty() else indices


static func taunt_filter_troops(troops: Array[Dictionary]) -> Array[Dictionary]:
	if not TUNING.taunt_enabled:
		return troops
	var taunters: Array[Dictionary] = []
	for troop in troops:
		if int(troop.get("guard_hp", 0)) > 0:
			taunters.append(troop)
	return taunters if not taunters.is_empty() else troops

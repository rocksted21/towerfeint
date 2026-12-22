extends RefCounted
class_name SlimeBossSpit
## slime_boss_spit.gd — a NINHADA do Slime Chefe (slot especial do Lumali):
## ele deixou de cuspir bolotas de partícula e passou a ARREMESSAR SLIMES
## VIVAS, uma por tiro no nível 1 e até três no nível 3 (pedido do usuário
## 2026-09-05, transcrito em slime_boss_spit_tuning.gd junto dos números).
## ver docs/notas/troops__slime_boss_spit.md#cabecalho

const TUNING: SlimeBossSpitTuning = preload("res://tuning/slime_boss_spit_tuning.tres")
const BOSS_TYPE := "slime_boss"
const SPAWNLING_SCENE := preload("res://scenes/Projectiles/Projectile_Slime_Filhote.tscn")

var game: Node2D
var ts: TroopSystem


func _init(match_node: Node2D, troop_system: TroopSystem) -> void:
	game = match_node
	ts = troop_system


## A cena do tiro do Chefe, nos TRÊS níveis — a skin de dentro dela é que muda (ver…
## ver docs/notas/troops__slime_boss_spit.md#projectile-scene-for
func projectile_scene_for(troop: Dictionary) -> PackedScene:
	if str(troop.get("type", "")) != BOSS_TYPE:
		return null
	return SPAWNLING_SCENE


## Os filhotes ALÉM do primeiro.
## ver docs/notas/troops__slime_boss_spit.md#fire-extra-spawnlings
func fire_extra_spawnlings(attacker: Dictionary, primary_enemy: Dictionary, damage: float) -> void:
	if str(attacker.get("type", "")) != BOSS_TYPE or ts._group_count(attacker) <= 0:
		return
	var level := clampi(int(attacker.get("visual_level", 1)), 1, 3)
	var extras := 0
	if level - 1 < TUNING.extra_spawnlings_by_level.size():
		extras = int(TUNING.extra_spawnlings_by_level[level - 1])
	if extras <= 0:
		return
	var already_aimed: Array = [primary_enemy]
	var extra_damage := maxf(damage * TUNING.extra_damage_ratio, 1.0)
	for index in extras:
		var target := _next_target(attacker, already_aimed)
		if target.is_empty():
			target = primary_enemy
		else:
			already_aimed.append(target)
		var delay := float(index + 1) * TUNING.spawnling_stagger
		var throw := game.create_tween()
		throw.tween_interval(delay)
		throw.tween_callback(_throw_one.bind(attacker, target, extra_damage, level))


## Um arremesso. Revalida os dois lados: entre o agendamento e o disparo (uma
## fração de segundo) o Chefe pode ter morrido e o alvo também — mesmo cuidado
## do sopro do Diabrete (ver InfernalTower._infernal_imp_land).
func _throw_one(attacker: Dictionary, target: Dictionary, damage: float, level: int) -> void:
	# O Chefe vivo conclui a ninhada mesmo se o alvo reservado morrer entre
	# o agendamento e o lançamento. O filhote ainda percorre o ponto salvo e
	# apenas não aplica dano no corpo que já saiu — nunca retargeta.
	if ts._group_count(attacker) <= 0 or target.is_empty():
		return
	var on_hit := func() -> void:
		if ts._group_count(target) <= 0:
			return
		ts._damage_group(target, damage, true, DamageNumbers.KIND_HIT, attacker)
	ts.abilities._launch_beholder_projectile(
		SPAWNLING_SCENE,
		ts._troop_world_position(attacker),
		ts._troop_world_position(target),
		level,
		target,
		on_hit,
		str(attacker.get("team", "neutral")),
	)


## O inimigo vivo mais próximo do Chefe que ainda não foi mirado nesta rajada,
## dentro do alcance de ataque dele + extra_target_reach_bonus. {} quando não
## sobrou ninguém — o chamador dobra no alvo principal.
func _next_target(attacker: Dictionary, already_aimed: Array) -> Dictionary:
	var reach := ts._troop_attack_reach(attacker) + TUNING.extra_target_reach_bonus
	var best: Dictionary = {}
	var best_distance := reach
	for index in game.troops.size():
		var other: Dictionary = game.troops[index]
		if other.team == attacker.team or ts._group_count(other) <= 0:
			continue
		# Quem está sendo arrastado pra fora de cena por um "outro" (a Entrada
		# da Caverna do Orc) já não briga — mesmo filtro do alvo das torres,
		# ver SlimeTower._troop_indices_in_range.
		if str(other.get("outro", "")) != "":
			continue
		var repeated := false
		for aimed in already_aimed:
			if is_same(aimed, other):
				repeated = true
				break
		if repeated:
			continue
		var distance := ts._combat_distance(attacker, other)
		if distance > best_distance:
			continue
		best_distance = distance
		best = other
	return best

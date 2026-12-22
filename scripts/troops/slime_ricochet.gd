extends RefCounted
class_name SlimeRicochet
## slime_ricochet.gd — o QUIQUE do Slime à Distância (slot alcance do Lumali),
## módulo próprio pendurado em TroopAbilities (ver troop_abilities.gd/_init e
## o encaminhamento ts._slime_ricochet_from), no mesmo naipe do
## skeleton_reanimate.gd do Infernal.
## ver docs/notas/troops__slime_ricochet.md#cabecalho

const TUNING: SlimeRicochetTuning = preload("res://tuning/slime_ricochet_tuning.tres")
const RANGED_TYPE := "slime_ranged"

var game: Node2D
var ts: TroopSystem


func _init(match_node: Node2D, troop_system: TroopSystem) -> void:
	game = match_node
	ts = troop_system


## Começa a cadeia. Chamado de TroopRangedFire._resolve_ranged_impact, no frame em que…
## ver docs/notas/troops__slime_ricochet.md#start-chain
func start_chain(attacker: Dictionary, first_target: Dictionary, damage: float, projectile_scene: PackedScene) -> void:
	if str(attacker.get("type", "")) != RANGED_TYPE:
		return
	var level := clampi(int(attacker.get("visual_level", 1)), 1, 3)
	var bounces := 0
	if level - 1 < TUNING.bounces_by_level.size():
		bounces = int(TUNING.bounces_by_level[level - 1])
	if bounces <= 0:
		return
	# Nível 1 não tem cena por nível (ver TroopRangedFire.
	# ver docs/notas/troops__slime_ricochet.md#scene
	var scene := projectile_scene
	if scene == null:
		scene = ts.abilities._troop_projectile_scene(RANGED_TYPE)
	if scene == null:
		return
	# O alvo mirado entra na lista de "já acertados" antes do primeiro salto:
	# a bola não pode quicar de volta em quem ela acabou de acertar.
	_bounce_step(attacker, first_target, [first_target], damage * TUNING.damage_falloff, bounces, scene)


## Um salto. Procura o vizinho, lança a bola, e agenda o PRÓXIMO salto pro
## `on_hit` dela — a cadeia inteira é encadeada pela chegada de cada projétil,
## nunca por timer solto, então ela morre sozinha se o campo esvaziar no meio.
func _bounce_step(attacker: Dictionary, from_troop: Dictionary, already_hit: Array, damage: float, bounces_left: int, projectile_scene: PackedScene) -> void:
	if bounces_left <= 0 or damage < 1.0:
		return
	# O corpo de onde a bola sai pode ter morrido com o próprio golpe que ela
	# entregou — nesse caso o ponto de partida ainda vale (é onde ele caiu),
	# mas ele já está fora de game.troops e não vai aparecer na busca abaixo.
	var origin: Vector2 = ts._troop_world_position(from_troop)
	var next_target := _nearest_unhit_enemy(attacker, from_troop, already_hit)
	if next_target.is_empty():
		return
	already_hit.append(next_target)
	var landing := damage
	var remaining := bounces_left - 1
	var on_hit := func() -> void:
		if ts._group_count(next_target) <= 0:
			return
		ts._damage_group(next_target, landing, true, DamageNumbers.KIND_HIT, attacker)
		_bounce_step(attacker, next_target, already_hit, landing * TUNING.damage_falloff, remaining, projectile_scene)
	ts.abilities._launch_beholder_projectile(
		projectile_scene,
		origin,
		ts._troop_world_position(next_target),
		int(attacker.get("visual_level", 1)),
		next_target,
		on_hit,
		str(attacker.get("team", "neutral")),
		TUNING.bounce_travel_time,
	)


## O inimigo vivo mais próximo de `center`, dentro de bounce_radius, que ainda não foi…
## ver docs/notas/troops__slime_ricochet.md#nearest-unhit-enemy
func _nearest_unhit_enemy(attacker: Dictionary, center: Dictionary, already_hit: Array) -> Dictionary:
	var best: Dictionary = {}
	var best_distance := TUNING.bounce_radius
	for index in game.troops.size():
		var other: Dictionary = game.troops[index]
		if other.team == attacker.team or ts._group_count(other) <= 0:
			continue
		# Grupo saindo de cena por um "outro" (a Entrada da Caverna do Orc
		# arrastando alguém, ver orc_tower.gd) já não briga — mesmo filtro do
		# alvo das torres, ver SlimeTower._troop_indices_in_range.
		if str(other.get("outro", "")) != "":
			continue
		var repeated := false
		for hit in already_hit:
			if is_same(hit, other):
				repeated = true
				break
		if repeated:
			continue
		var distance := ts._combat_distance(center, other)
		if distance > best_distance:
			continue
		best_distance = distance
		best = other
	return best

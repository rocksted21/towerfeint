extends RefCounted
## infernal_altar_whips.gd — a RAJADA CADENCIADA dos chicotes da Torre
## Infernal MeleeBase (2026-09-16). Nível 1 tem 1 chicote, nível 2 tem 2,
## nível 3 tem 3 (ver DemonTailLeashTuning.whips_by_level).
##
## Os chicotes NUNCA batem juntos: numa recarga, o golpe k sai em
## k * (recarga * whip_spread_of_cooldown / N). Cada golpe escolhe o alvo de
## novo na hora que sai (se o primeiro matou, o segundo pega o próximo).
##
## Dano: com `split_damage_between_whips` ligado, a pancada da régua é
## repartida em N fatias — o nível continua valendo o número da tabela, os
## chicotes são SABOR. Desligado, cada chicote bate a pancada inteira.

const TUNING := preload("res://tuning/demon_tail_leash.tres")


## Quantos chicotes a torre em `cell` tem agora (1 se a cena não tem o nó).
static func whip_count(game: Node2D, cell: Vector2i) -> int:
	var tower_node := game.tower_nodes.get(cell) as Node2D
	if tower_node == null:
		return 1
	# find_children: logo depois do upgrade o nível velho ainda está na árvore
	# (queue_free), e o primeiro "AtaqueProprio" achado pode ser o dele.
	for own_attack in tower_node.find_children("AtaqueProprio", "", true, false):
		if own_attack.is_queued_for_deletion() or not own_attack.has_method("whip_count"):
			continue
		return maxi(int(own_attack.call("whip_count")), 1)
	return 1


## Solta a rajada inteira. `lash` é chamado com (share) por golpe.
static func fire(game: Node2D, core: TowerSystem, cell: Vector2i, owner: String, lash: Callable) -> void:
	var count := 1 if game.captured_towers.has(cell) else whip_count(game, cell)
	var share := 1.0 / float(count) if TUNING.split_damage_between_whips else 1.0
	lash.call(share)
	if count <= 1:
		return
	var cooldown := float(core._tower_stats(cell).get("cooldown", 1.0))
	var step := cooldown * TUNING.whip_spread_of_cooldown / float(count)
	for k in range(1, count):
		var timer := game.get_tree().create_timer(step * float(k))
		timer.timeout.connect(func() -> void: _delayed_lash(game, core, cell, owner, lash, share))


static func _delayed_lash(game: Node2D, core: TowerSystem, cell: Vector2i, owner: String, lash: Callable, share: float) -> void:
	if not is_instance_valid(game) or game.towers.get(cell, "neutral") != owner:
		return
	if core._is_tower_disabled(cell) or game.blackout_hits(owner):
		return
	lash.call(share)

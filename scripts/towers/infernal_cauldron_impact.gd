extends RefCounted
## infernal_cauldron_impact.gd — a pancada da borbulha da Fornalha (elite
## infernal) NO POUSO: régua inteira em cada inimigo perto do ponto de queda.
## A poça virou só enfeite de 1s (ver infernal_cauldron_pool_tuning.tres).

static func hit(game: Node2D, core: TowerSystem, tower_cell: Vector2i, owner: String, target_cell: Vector2i, radius: float) -> void:
	if radius <= 0.0:
		return
	var victims: Array[Dictionary] = []
	for troop in game.troops:
		if str(troop.team) == owner or game.troop_system._group_count(troop) <= 0:
			continue
		if str(troop.get("outro", "")) != "":
			continue
		if bool(game.troop_system.combat._troop_stats(troop).get("ground_immune", false)):
			continue
		var dx: float = float(troop.get("x", 0.0)) - float(target_cell.x)
		var dy: float = game._troop_visual_row(troop) - float(target_cell.y)
		if dx * dx + dy * dy <= radius * radius:
			victims.append(troop)
	for troop in victims:
		core._apply_tower_hit(troop, 1, tower_cell)

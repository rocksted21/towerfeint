extends "res://scripts/rituals/hero_ai/hero_ai_policy.gd"
## Gorlas: mais corpos juntos, cobertura e tambor na hora da colisão.
## ver docs/notas/rituals__hero_ai.md#gorlas


func build_plan(_board) -> Dictionary:
	return {"goal": 5 if style == 2 else 4,
		"weights": {"melee_base": 23.0, "melee_especial": 6.0, "alcance": 14.0, "especial": 12.0},
		"levels": {"melee_base": 3, "melee_especial": 2, "alcance": 3, "especial": 2},
		"variants": {"melee_base": "gemeos" if style == 2 else ("ariete" if style == 1 else "muralha"),
			"melee_especial": "rouba_posto", "alcance": "cobertura" if style == 0 else "vigia_cruzado", "especial": "falange"}}


func skill_options(board) -> Array:
	var out := []
	for lane in board.lanes:
		var count := int(lane.buff_count)
		if count < 2 or lane.enemies.is_empty():
			continue
		var score := 52.0 + 13.0 * float(mini(count, 5)) + 24.0 * float(lane.danger)
		score += 10.0 if style == 1 and float(lane.push) > 0.35 else 0.0
		out.append(option(score, lane))
	return out

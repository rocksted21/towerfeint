extends "res://scripts/rituals/hero_ai/hero_ai_policy.gd"
## Vossan: investe em tropas valiosas e abençoa antes da luta que pode matá-las.
## ver docs/notas/rituals__hero_ai.md#vossan


func build_plan(_board) -> Dictionary:
	return {"goal": 3 if style != 2 else 4,
		"weights": {"melee_base": 9.0, "melee_especial": 27.0, "alcance": 15.0, "especial": 20.0},
		"levels": {"melee_base": 2, "melee_especial": 3, "alcance": 3, "especial": 3},
		"variants": {"melee_base": "muralha", "melee_especial": "gume" if style != 1 else "sombra",
			"alcance": "cobertura" if style == 0 else "certeiro", "especial": "fortaleza" if style != 1 else "avanco"}}


func skill_options(board) -> Array:
	var out := []
	for lane in board.lanes:
		var target := strongest(lane, false)
		if target.is_empty() or float(target.ratio) < 0.22 or lane.enemies.is_empty():
			continue
		if float(target.progress) > 0.88 and float(lane.enemy_power) < float(lane.friend_power) * 0.3:
			continue
		var score := 61.0 + 9.0 * float(target.level) + 15.0 * float(lane.danger)
		score += 18.0 if bool(target.special) else 0.0
		score += 10.0 if float(lane.enemy_power) >= float(lane.friend_power) * 0.7 else 0.0
		if board.hero_level >= 4:
			score += 8.0
		out.append(option(score, lane))
	return out

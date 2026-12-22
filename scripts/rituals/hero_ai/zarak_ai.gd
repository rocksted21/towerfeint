extends "res://scripts/rituals/hero_ai/hero_ai_policy.gd"
## Zarak: concentra evolução numa fonte forte de reforços, sem nerfar o chamado.
## ver docs/notas/rituals__hero_ai.md#zarak


func build_plan(board) -> Dictionary:
	return {"goal": 2 if style == 1 else 3,
		"weights": {"melee_base": 28.0 if style != 2 else 13.0, "melee_especial": 8.0, "alcance": 10.0 if style != 2 else 28.0, "especial": 4.0},
		"levels": {"melee_base": 3, "melee_especial": 2 if board.hero_level < 4 else 3, "alcance": 3, "especial": 2},
		"variants": {"melee_base": "polvora" if style == 1 else ("gemeos" if style == 2 and board.hero_level >= 4 else "muralha"),
			"melee_especial": "gume", "alcance": "ricochete" if style == 2 else "cobertura", "especial": "avanco" if style == 1 else "fortaleza"}}


func skill_options(board) -> Array:
	var out := []
	for lane in board.lanes:
		if int(lane.call_level) <= 0:
			continue
		var score := 48.0 + 9.0 * float(lane.call_level) + 24.0 * float(lane.danger)
		if board.hero_level >= 4:
			score += 7.0 * float(mini(int(lane.call_wave), 6))
		if float(lane.friend_power) > float(lane.enemy_power) * 2.0 + 3.0:
			score -= 18.0
		else:
			score += 10.0
		score += 10.0 if style == 1 and float(lane.push) > 0.35 else 0.0
		out.append(option(score, lane))
	return out

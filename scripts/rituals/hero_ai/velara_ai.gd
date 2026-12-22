extends "res://scripts/rituals/hero_ai/hero_ai_policy.gd"
## Velara: sustenta a linha e transforma a melhor ameaça em contra-ataque.
## ver docs/notas/rituals__hero_ai.md#velara


func build_plan(board) -> Dictionary:
	return {"goal": 4 if style != 1 else 3,
		"weights": {"melee_base": 14.0, "melee_especial": 7.0 if style != 1 else 19.0, "alcance": 17.0, "especial": 8.0},
		"levels": {"melee_base": 2 if style == 0 else 3, "melee_especial": 3, "alcance": 3, "especial": 2},
		"variants": {"melee_base": "muralha" if style != 1 else "ariete", "melee_especial": "sombra" if style == 1 else "gume",
			"alcance": "cobertura" if style == 0 else ("ricochete" if style == 2 else "certeiro"), "especial": "falange"}}


func skill_options(board) -> Array:
	var out := []
	for lane in board.lanes:
		var target := strongest(lane, true, "charmable")
		if target.is_empty() or (float(target.ratio) < 0.18 and float(lane.danger) < 0.8):
			continue
		var score := 60.0 + 7.0 * float(target.level) + 12.0 * float(target.ratio)
		score += 16.0 if bool(target.special) else 0.0
		score += 32.0 * float(lane.danger)
		score += 9.0 if style == 0 and float(lane.enemy_power) > float(lane.friend_power) else 0.0
		out.append(option(score, lane))
	return out

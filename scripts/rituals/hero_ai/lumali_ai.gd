extends "res://scripts/rituals/hero_ai/hero_ai_policy.gd"
## Lumali: fontes de slimes pequenas; promoção cedo e cura de nv3 ferida.
## ver docs/notas/rituals__hero_ai.md#lumali


func build_plan(board) -> Dictionary:
	return {"goal": 4 if style == 2 else 3,
		"weights": {"melee_base": 24.0, "melee_especial": 14.0, "alcance": 8.0, "especial": 10.0},
		"levels": {"melee_base": 2 if style != 1 else 3, "melee_especial": 2 if board.hero_level < 3 else 3, "alcance": 3, "especial": 2},
		"variants": {"melee_base": "muralha" if style != 2 else "gemeos", "melee_especial": "gume" if style != 1 else "sombra",
			"alcance": "cobertura" if style == 0 else "ricochete", "especial": "fortaleza" if style == 0 else "eco_guerra"}}


func skill_options(board) -> Array:
	var out := []
	for lane in board.lanes:
		var source := {}
		var key := Vector2(INF, INF)
		for troop in lane.allies:
			if not bool(troop.eligible) or not bool(troop.fusion) or bool(troop.charmed):
				continue
			var next := Vector2(float(troop.level), float(troop.distance))
			if next < key:
				key = next
				source = troop
		if source.is_empty():
			continue
		if float(source.ratio) < 0.22 and not lane.enemies.is_empty():
			continue
		if int(source.level) >= 3 and float(source.ratio) > 0.72:
			continue
		var score := 67.0 + 6.0 * float(source.level) + 12.0 * float(lane.danger)
		score += 24.0 * (1.0 - float(source.ratio)) if int(source.level) >= 3 else 8.0
		if board.hero_level >= 4:
			score += 10.0
		out.append(option(score, lane))
	return out

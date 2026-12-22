extends RefCounted
## Contrato dos cinco planos: build e valor da skill. ver docs/notas/rituals__hero_ai.md
var style := 0


func _init(match_style: int = 0) -> void:
	style = match_style


func build_plan(board) -> Dictionary:
	return {"goal": 4, "weights": {"melee_base": 12.0, "melee_especial": 8.0, "alcance": 6.0, "especial": 0.0},
		"levels": {"melee_base": 3, "melee_especial": 3, "alcance": 3, "especial": 3},
		"variants": {"melee_base": "muralha", "melee_especial": "gume", "alcance": "certeiro", "especial": "fortaleza"}}


func skill_options(_board) -> Array:
	return []


func strongest(lane: Dictionary, enemy: bool, required: String = "") -> Dictionary:
	var best := {}
	var key := Vector3(-INF, -INF, -INF)
	var troops: Array = lane.enemies if enemy else lane.allies
	for troop in troops:
		if not bool(troop.eligible) or bool(troop.charmed) or (not enemy and bool(troop.blessed)):
			continue
		if required != "" and not bool(troop.get(required, false)):
			continue
		var next := Vector3(float(troop.hp), float(troop.progress), 0.0) if enemy else Vector3(float(troop.level), float(troop.hp), float(troop.progress))
		if next > key:
			key = next
			best = troop
	return best


func option(score: float, lane: Dictionary) -> Dictionary:
	return {"score": score, "cost": 0, "order": {"type": "hero_skill", "band": float(lane.band), "cost": 0}}

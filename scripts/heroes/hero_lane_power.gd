extends RefCounted
class_name HeroLanePower
## hero_lane_power.gd — a FORÇA do herói em campo (2026-09-23). Com o nível
## pela virada ele virava uma tropa comum no nv1 e apanhava de uma PORRADA;
## aqui vida e ataque saem da escada PRÓPRIA dele (HeroLaneUnitTuning).
## ver docs/notas/heroes__hero_lane_unit.md#forca-do-heroi


## Grava vida (`hp` + `variant_hp_scale`) e ataque (`variant_attack_mult`) na tropa do herói.
static func apply(game: Node2D, troop: Dictionary, troop_type: String, level: int, tuning: HeroLaneUnitTuning) -> void:
	var level_hp: int = game.troop_system._troop_max_hp({"type": troop_type, "visual_level": level})
	var hp := level_hp
	if tuning.hero_power_enabled:
		var base_hp: int = game.troop_system._troop_max_hp({"type": troop_type, "visual_level": 1})
		hp = roundi(float(base_hp) * float(tuning.hero_hp_points(level)) / TroopLevelTuning.REFERENCE_HP)
		troop["variant_attack_mult"] = _attack_mult(game, troop_type, level, tuning.hero_attack_points(level))
	hp = maxi(roundi(float(hp) * tuning.hp_mult), 1)
	troop["variant_hp_scale"] = float(hp) / float(maxi(level_hp, 1))
	troop["hp"] = hp


## Troca o degrau de uma tropa-herói JÁ em campo (XP, 10-01): vida na mesma %, e o que o
## modo de loja multiplicou na vida (ATIRADOR/MAESTRO/SAQUE) continua multiplicado.
## ver docs/notas/match__hero_xp.md#ult-ao-vivo
static func relevel(game: Node2D, troop: Dictionary, level: int, tuning: HeroLaneUnitTuning) -> void:
	var old_level: int = int(troop.get("visual_level", 1))
	level = clampi(level, 1, 4)
	if troop.is_empty() or level <= old_level:
		return
	var troop_type := str(troop.get("type", "skeleton"))
	var frac: float = clampf(float(troop.get("hp", 0)) / float(maxi(game.troop_system._troop_max_hp(troop), 1)), 0.0, 1.0)
	# O que sobra da vida além da escada do herói = multiplicador do modo de loja.
	var probe := {"type": troop_type, "visual_level": old_level}
	apply(game, probe, troop_type, old_level, tuning)
	var extra: float = float(troop.get("variant_hp_scale", 1.0)) / maxf(float(probe.get("variant_hp_scale", 1.0)), 0.0001)
	troop["visual_level"] = level
	apply(game, troop, troop_type, level, tuning)
	troop["variant_hp_scale"] = float(troop.get("variant_hp_scale", 1.0)) * extra
	troop["hp"] = maxi(roundi(float(game.troop_system._troop_max_hp(troop)) * frac), 1)


## Quanto multiplicar o ataque que a tropa já tem no nível pra ela bater `points`
## (mesma conta do modo PONTOS: base + pontos acima da régua).
static func _attack_mult(game: Node2D, troop_type: String, level: int, points: int) -> float:
	var base_attack := int(game.TROOP_TYPES.get(troop_type, {}).get("attack", 1))
	var stats: Dictionary = game.TROOP_LEVEL_STATS.get(level, game.TROOP_LEVEL_STATS[1])
	var level_attack := maxi(roundi(float(base_attack) * float(stats.get("attack_mult", 1.0))) + int(stats.get("attack_bonus", 0)), 1)
	var wanted := maxi(base_attack - TroopLevelTuning.REFERENCE_ATTACK + points, 1)
	return float(wanted) / float(level_attack)

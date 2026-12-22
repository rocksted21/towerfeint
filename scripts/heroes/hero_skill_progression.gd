extends Resource
## Degraus compartilhados pelas skills; números em hero_skill_progression.tres.
## ver docs/notas/heroes__hero_skill_progression.md
const SKILL_TUNING = preload("res://tuning/hero_skill_tuning.tres")

@export_range(2, 4, 1) var special_level: int = 4
@export_range(2, 4, 1) var call_wave_level: int = 4
@export_range(0.0, 4.0, 0.25) var drum_radius_bonus: float = 1.0
@export_range(0.05, 1.0, 0.05) var fuse_promoted_hp: float = 0.75
@export_range(0.05, 1.0, 0.05) var martyr_final_hp: float = 0.75
@export_range(0.5, 6.0, 0.5, "suffix:s") var fuse_retarget_wait: float = 3.0
@export_range(0.5, 2.0, 0.1, "suffix:s") var target_scan_seconds: float = 0.5


func max_troop_level(level: int) -> int:
	return clampi(level, 1, 3)


func allows(level: int, troop_level: int, special: bool) -> bool:
	if special:
		return level >= special_level
	return troop_level >= 1 and troop_level <= max_troop_level(level)


## Escudo Real: nv1; nv2+1; nv3+2+1; nv3+2+1+1.
func royal_targets(level: int) -> Array[int]:
	return [2 if level >= 4 else 1, 1 if level >= 2 else 0, 1 if level >= 3 else 0]


func royal_levels_text(level: int) -> String:
	return "3 + 2 + 1 + 1" if level >= 4 else ("3 + 2 + 1" if level >= 3 else ("2 + 1" if level >= 2 else "1"))


func call_single(level: int) -> bool:
	return level < call_wave_level


func drum_radius(level: int, base_radius: float) -> float:
	return base_radius + (drum_radius_bonus if level >= special_level else 0.0)


func fuse_hp_ratio(level: int, source_level: int) -> float:
	return 1.0 if level >= special_level or source_level >= 3 else fuse_promoted_hp


func martyr_hp_ratio(level: int, base_ratio: float) -> float:
	return martyr_final_hp if level >= special_level else base_ratio


func card_hint(skill: String, level: int) -> String:
	if skill == "royal":
		return Lang.t("%d ALVOS") % clampi(level, 1, 4)
	if level >= special_level:
		if skill == "martyr":
			return "%d%%" % roundi(martyr_final_hp * 100.0)
		return Lang.t({"charm": "ESP.", "call": "LEVA", "drum": "ÁREA+", "fuse": "100%", "bark": "ESP.", "royal": "ESP."}.get(skill, ""))
	if skill == "fuse":
		return "1→2" if level == 1 else ("2→3" if level == 2 else Lang.t("CURA"))
	return Lang.t("ATÉ%d") % max_troop_level(level)


func description(skill: String, level: int) -> String:
	var cap := max_troop_level(level)
	var special := level >= special_level
	match skill:
		"charm":
			return (Lang.t("Encanta uma inimiga até nv%d%s.") % [cap, Lang.t(" e a especial") if special else ""]) \
				+ "\n" + (Lang.t("Só após avançar %d grids desde o spawn.") % int(SKILL_TUNING.charm_min_advance_cells))
		"call":
			return Lang.t("Chama a leva inteira da torre, incluindo especial.") if not call_single(level) else Lang.t("Chama uma tropa até nv%d da torre.") % cap
		"drum":
			return Lang.t("Buff até nv%d%s: aceleração e %d%% DEF. Raio %d.") % [cap, Lang.t(" e a especial") if special else "", int(SKILL_TUNING.drum_defense_pct), roundi(drum_radius(level, float(SKILL_TUNING.drum_radius_cells)))]
		"fuse":
			if special:
				return Lang.t("Promove uma slime até nv3, cura 100% e aceita especial.")
			if level < 3:
				return Lang.t("Funde uma slime até nv%d: +1 nível (teto 3), %d%% HP.") % [cap, roundi(fuse_promoted_hp * 100.0)]
			return Lang.t("Slime nv1/2 sobe com %d%% HP. Nv3 cura 100%%.") % roundi(fuse_promoted_hp * 100.0)
		"bark":
			return Lang.t("Casca na aliada da frente até nv%d%s, prioriza combate: escudo de %d%% HP e devolve %d por ataque.") % [cap, Lang.t(" e a especial") if special else "", int(SKILL_TUNING.bark_shield_pct), int(SKILL_TUNING.bark_reflect)]
		"royal":
			return Lang.t("Escudo em aliadas nv%s: %d%% da vida de cada.") % [royal_levels_text(level), int(SKILL_TUNING.royal_shield_pct)]
		"martyr":
			return Lang.t("Abençoa uma aliada até nv%d%s: revive uma vez com %d%% HP.") % [cap, Lang.t(" e a especial") if special else "", roundi(martyr_hp_ratio(level, float(SKILL_TUNING.martyr_rise_hp_ratio)) * 100.0)]
	return ""


func unlock_text(skill: String, level: int) -> String:
	if skill == "royal":
		return Lang.t("ESCUDO: %d ALVOS!") % clampi(level, 1, 4)
	if level >= special_level:
		return Lang.t({"charm": "ENCANTO: ESPECIAL!", "call": "CHAMADO: LEVA!", "drum": "TAMBOR: ÁREA+ / ESP.!", "fuse": "FUSÃO: 100% / ESP.!", "martyr": "MÁRTIR: 75% / ESP.!", "bark": "CASCA: ESPECIAL!", "royal": "ESCUDO: ESPECIAL!"}.get(skill, ""))
	if skill == "fuse":
		return Lang.t("FUSÃO: 2→3!") if level == 2 else Lang.t("FUSÃO: CURA NV3!")
	var name: String = Lang.t({"charm": "ENCANTO", "call": "CHAMADO", "drum": "TAMBOR", "martyr": "MÁRTIR", "bark": "CASCA", "royal": "ESCUDO"}.get(skill, ""))
	return Lang.t("%s: NV%d!") % [name, level] if name != "" else ""

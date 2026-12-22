extends RefCounted
## ult_strike_divisao.gd — DIVISÃO (Lumali, 2026-10-05): ela estufa, ESTOURA e solta slimes
## pequenas que saltam em volta e brigam junto — tropas de verdade do exército dela (filhote
## da Divisão: metade do tamanho). Também guarda o amassa-e-estica dela na entrada, porque a
## arte do PixelLab quase não deforma. ver docs/notas/heroes__ult_strikes.md#divisao

const Kit = preload("res://scripts/heroes/ult_strikes/ult_strike_kit.gd")
const TUNING = preload("res://tuning/hero_ult_entry_tuning.tres")
const LazyArt := preload("res://scripts/data/lazy_art.gd")
const POP_PATH := "res://scenes/Projectiles/ImpactoSlime.tscn"
## O salto das pequenas, do corpo dela até o lugar de cada uma.
const HOP_SECONDS := 0.3


## Nos dois lados, no golpe: o estouro de geleia. No host, as pequenas nascem.
static func cast(game: Node2D, team: String, hero: Dictionary, at: Vector2, host: bool) -> void:
	Kit.spawn_local(game, LazyArt.scene(POP_PATH), at + Vector2(0.0, -10.0), 3, 2.2)
	if host:
		_spawn_minis(game, team, hero)


static func _spawn_minis(game: Node2D, team: String, hero: Dictionary) -> void:
	var roster: Dictionary = game.HERO_TROOP_ROSTER.get(team, {})
	var kind := str(roster.get("melee_base", "slime_padrao"))
	var count: int = TUNING.divisao_count
	var lane := int(game.FIELD_LANE)
	var wide: bool = game.wide_central_lane
	var band: float = MarchBand.nearest_band(Kit.hero_band(hero)) if wide else -1.0
	var from_x := float(hero.get("x", 0.0))
	var from_row := float(hero.get("lane", lane))
	for i in count:
		# Leque em volta dela: metade pra trás, metade pra frente.
		var t := (float(i) / float(count - 1)) * 2.0 - 1.0 if count > 1 else 0.0
		var target_x := clampf(from_x + t * TUNING.divisao_spread_cells, 0.2, float(game.COLS) - 0.2)
		var child: Dictionary = game.troop_system._make_troop(team, lane, from_x, kind, TUNING.divisao_level, maxf(band, 0.0))
		# Filhote da Divisão: metade do tamanho e não se divide de novo no nível 1.
		child["slime_generation"] = 1
		child["variant_hp_scale"] = TUNING.divisao_hp_ratio
		child["hp"] = game.troop_system._troop_max_hp(child)
		# Sai saltando do corpo dela (mesma marcha de entrada do herói).
		child["x"] = from_x
		child["lane"] = from_row
		child["intro"] = "walking_in"
		child["intro_walk_started"] = game.animation_clock
		child["intro_walk_from_lane"] = from_row
		child["intro_walk_from_x"] = from_x
		child["intro_walk_target_x"] = target_x
		child["intro_walk_arc_x"] = 0.0
		child["intro_target_lane"] = lane
		child["intro_target_wide_offset"] = band
		child["intro_walk_duration"] = HOP_SECONDS
		game.troops.append(child)
		var nodes: Array = child.get("visual_nodes", [])
		if not nodes.is_empty() and is_instance_valid(nodes[0]):
			game.troop_system._update_troop_visual_node(nodes[0], child)


## Amassa-e-estica da entrada (escala do corpo, pé no chão). `e` = segundos desde o começo;
## `hit` = instante do estouro. Agacha, estica no voo, achata no pouso, estufa e estoura.
static func squash(e: float, crouch: float, air: float, land: float, hit: float) -> Vector2:
	var q: float = TUNING.divisao_squash
	if q <= 0.0:
		return Vector2.ONE
	if e < crouch:
		var u := e / maxf(crouch, 0.01)
		return Vector2(1.0 + q * 0.7 * u, 1.0 - q * u)
	var air_end := crouch + air
	if e < air_end:
		var k := maxf(0.0, 1.0 - (e - crouch) / maxf(air, 0.01) * 2.0)
		return Vector2(1.0 - q * 0.5 * k, 1.0 + q * k)
	var land_end := air_end + land
	if e < land_end:
		var u := (e - air_end) / maxf(land, 0.01)
		var k := maxf(0.0, 1.0 - u * 1.6)
		var wob := sin(u * TAU * 1.5) * q * 0.25 * (1.0 - u)
		return Vector2(1.0 + q * 1.1 * k + wob, 1.0 - q * 1.1 * k - wob)
	if e < hit:
		var u := clampf((e - land_end) / maxf(hit - land_end, 0.01), 0.0, 1.0)
		var wob := sin(u * TAU * 3.0) * q * 0.15 * u
		var grow := 1.0 + q * 1.2 * u
		return Vector2(grow + wob, grow - wob)
	var back := 1.0 - clampf((e - hit) / 0.3, 0.0, 1.0)
	return Vector2(1.0 + q * 0.6 * back, 1.0 - q * 0.6 * back)

extends RefCounted
class_name WarHeroCrown
## war_hero_crown.gd — a COROA do herói de guerra, desenhada acima da cabeça da
## tropa. Roda nas duas pontas: lê só o campo "war_hero" da tropa (ver WarHero).
## Chamada pela camada das barras de vida (troop_hp_bar_layer.gd, z 8).
## ver docs/notas/match__war_hero.md#coroa
const TUNING: WarHeroTuning = preload("res://tuning/war_hero_tuning.tres")


static func draw_all(game: Node2D, canvas: CanvasItem) -> void:
	for troop in game.troops:
		if not WarHero.is_hero(troop) or game.troop_system._group_count(troop) <= 0:
			continue
		_draw_one(game, canvas, troop)


static func _draw_one(game: Node2D, canvas: CanvasItem, troop: Dictionary) -> void:
	var alpha: float = TroopEntryFade.alpha(game, troop)
	if alpha <= 0.01:
		return
	var body := _body_scale(game, troop)
	var clock: float = float(game.animation_clock)
	var foot: Vector2 = Vector2(game.ORIGIN.x + troop.x * game.CELL, game.ORIGIN.y + game._troop_visual_row(troop) * game.CELL) \
		+ game.troop_system._group_formation_offset(troop) \
		+ Vector2(0.0, float(TroopVisuals.GIANT_BODY_LIFT.get(str(troop.type), 0.0)))
	var bob := sin(clock * TUNING.bob_speed) * TUNING.bob_amplitude
	var anchor := (foot + Vector2(TUNING.offset_x, -TUNING.lift * body + bob + TUNING.offset_y)).round()
	var size_mult := lerpf(1.0, body, TUNING.scale_with_body) * _pop(clock - float(troop.get(WarHero.KEY_AT, -999.0)))
	var w := TUNING.crown_width * size_mult
	var h := TUNING.crown_height * size_mult
	# Início do pulo: polígono de área zero quebra a triangulação.
	if w < 2.0 or h < 2.0:
		return
	if TUNING.crown_texture != null:
		canvas.draw_texture_rect(TUNING.crown_texture, Rect2(anchor + Vector2(-w / 2.0, -h), Vector2(w, h)), false, Color(1, 1, 1, alpha))
		return
	var half := w / 2.0
	# Três pontas em cima de uma faixa: base no anchor, pontas em -h.
	var points := PackedVector2Array([
		anchor + Vector2(-half, 0.0),
		anchor + Vector2(-half, -h),
		anchor + Vector2(-half * 0.5, -h * 0.5),
		anchor + Vector2(0.0, -h),
		anchor + Vector2(half * 0.5, -h * 0.5),
		anchor + Vector2(half, -h),
		anchor + Vector2(half, 0.0),
	])
	var gold := TUNING.gold
	gold.a *= alpha
	var line := TUNING.outline
	line.a *= alpha
	canvas.draw_colored_polygon(points, gold)
	var closed := points.duplicate()
	closed.append(points[0])
	canvas.draw_polyline(closed, line, TUNING.outline_width)
	var gem: Color = (game.BLUE if str(troop.team) == "blue" else game.RED) if TUNING.gem_uses_team_color else Color("d83a3a")
	gem.a *= alpha
	var gem_size := maxf(round(h * 0.3), 2.0)
	canvas.draw_rect(Rect2(anchor + Vector2(-gem_size / 2.0, -h * 0.42 - gem_size / 2.0), Vector2(gem_size, gem_size)), gem, true)


## Mesma escala do corpo que TroopVisuals._update_troop_visual_node aplica.
static func _body_scale(game: Node2D, troop: Dictionary) -> float:
	var vt: TroopVisualTuning = TroopVisuals.VISUAL_TUNING
	var level := int(troop.get("visual_level", 1))
	var base: float
	if game.troop_system._troop_slot_of_type(str(troop.type)) == "especial":
		base = vt.especial_scale
	elif level >= 3:
		base = vt.level_3_base_scale
	elif level >= 2:
		base = vt.level_2_base_scale
	else:
		base = vt.level_1_base_scale
	return base * float(TroopVisuals.GIANT_BODY_SCALE.get(str(troop.type), 1.0))


## 0 -> overshoot -> 1 nos primeiros pop_seconds depois da coroação.
static func _pop(elapsed: float) -> float:
	if TUNING.pop_seconds <= 0.0 or elapsed >= TUNING.pop_seconds:
		return 1.0
	var t := clampf(elapsed / TUNING.pop_seconds, 0.0, 1.0)
	if t < 0.6:
		return lerpf(0.0, TUNING.pop_overshoot, t / 0.6)
	return lerpf(TUNING.pop_overshoot, 1.0, (t - 0.6) / 0.4)

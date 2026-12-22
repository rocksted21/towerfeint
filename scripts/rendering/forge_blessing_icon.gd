extends RefCounted
class_name ForgeBlessingIcon
## forge_blessing_icon.gd — a BIGORNA em brasa acima da tropa que ganhou o +1
## nível da Forja. Irmã da coroa (WarHeroCrown): mesma camada, mesmo cálculo de
## cabeça. Lê só o campo de ForgeBlessing, então roda nas duas pontas.
## ver docs/notas/towers__forge_blessing.md
const TUNING: ForgeBlessingTuning = preload("res://tuning/forge_blessing_tuning.tres")


static func draw_all(game: Node2D, canvas: CanvasItem) -> void:
	if not TUNING.enabled:
		return
	for troop in game.troops:
		if not ForgeBlessing.is_blessed(troop) or game.troop_system._group_count(troop) <= 0:
			continue
		_draw_one(game, canvas, troop)


static func _draw_one(game: Node2D, canvas: CanvasItem, troop: Dictionary) -> void:
	var alpha: float = TroopEntryFade.alpha(game, troop)
	if alpha <= 0.01:
		return
	var body := WarHeroCrown._body_scale(game, troop)
	var clock: float = float(game.animation_clock)
	var foot: Vector2 = Vector2(game.ORIGIN.x + troop.x * game.CELL, game.ORIGIN.y + game._troop_visual_row(troop) * game.CELL) \
		+ game.troop_system._group_formation_offset(troop) \
		+ Vector2(0.0, float(TroopVisuals.GIANT_BODY_LIFT.get(str(troop.type), 0.0)))
	var bob := sin(clock * TUNING.bob_speed + PI) * TUNING.bob_amplitude
	var side := TUNING.beside_crown_offset_x if WarHero.is_hero(troop) else 0.0
	var anchor := (foot + Vector2(TUNING.offset_x + side, -TUNING.lift * body + bob + TUNING.offset_y)).round()
	var size_mult := lerpf(1.0, body, TUNING.scale_with_body)
	var w := TUNING.icon_width * size_mult
	var h := TUNING.icon_height * size_mult
	if w < 2.0 or h < 2.0:
		return
	var rect := Rect2(anchor + Vector2(-w / 2.0, -h), Vector2(w, h))
	if TUNING.icon_texture != null:
		canvas.draw_texture_rect(TUNING.icon_texture, rect, false, Color(1, 1, 1, alpha))
		return
	# Sem PNG: tampo largo + pé estreito + base.
	var iron := TUNING.hot_iron
	iron.a *= alpha
	var line := TUNING.outline
	line.a *= alpha
	var top := Rect2(rect.position, Vector2(w, h * 0.35))
	var neck := Rect2(rect.position + Vector2(w * 0.35, h * 0.35), Vector2(w * 0.3, h * 0.4))
	var foot_rect := Rect2(rect.position + Vector2(w * 0.2, h * 0.75), Vector2(w * 0.6, h * 0.25))
	for r in [top, neck, foot_rect]:
		canvas.draw_rect(r, iron, true)
		canvas.draw_rect(r, line, false, 1.0)

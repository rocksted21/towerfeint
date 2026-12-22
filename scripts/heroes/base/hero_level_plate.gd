extends RefCounted
## hero_level_plate.gd — o QUADRO DO HERÓI na base (2026-10-01): o selo dourado do nível (o mesmo
## do herói em campo, HeroLevelBadge) à esquerda, a barra de MANA e, colada embaixo dela, a barra
## de XP — um bloco só, como o quadro de unidade de um MOBA. Quem desenha é a casa
## (hero_house_layer.gd; a mana usa o desenho dela). Só desenho e geometria, nada de regra.
## ver docs/notas/heroes__base__hero_level_plate.md
const HomeBase = preload("res://scripts/heroes/base/hero_base.gd")


## Geometria do quadro de `team` (mundo): {"badge": centro do selo, "mana": Rect2, "xp": Rect2,
## "back": Rect2 da moldura escura atrás das duas barras}. `mana_size` = a barra da casa.
static func layout(game: Node2D, team: String, xt: Resource, mana_size: Vector2) -> Dictionary:
	var off: Vector2 = xt.frame_offset if team == "blue" else xt.frame_offset_red
	var anchor: Vector2 = game._cell_to_pos(HomeBase.home_cell(game, team)) + off
	var mana := Rect2((anchor - mana_size * 0.5).round(), mana_size)
	var xp := Rect2(mana.position.x, mana.end.y + 1.0 + float(xt.xp_bar_gap), mana.size.x, float(xt.xp_bar_height))
	var back := Rect2(mana.position - Vector2.ONE, Vector2(mana.size.x + 2.0, xp.end.y - mana.position.y + 2.0))
	var side: float = HeroLevelBadge.side_for(int(xt.plate_font_size))
	var badge := Vector2(back.position.x - float(xt.bar_gap) - side / 2.0, roundf(back.get_center().y))
	return {"badge": badge, "mana": mana, "xp": xp, "back": back}


## Onde a bolinha de XP pousa: a ponta do enchimento da barra de XP.
static func xp_landing(frame: Dictionary, have: int, need: int) -> Vector2:
	var row: Rect2 = frame.xp
	var k: float = 1.0 if need <= 0 else clampf(float(have) / float(need), 0.0, 1.0)
	return Vector2(row.position.x + row.size.x * k, row.get_center().y)


## O selo do nível. Incha por TRANSFORM quando sobe (corpo da fonte fixo: corpo animado vaza
## atlas de glifo, ver ScaledText); parado, sem transform, pra cair no pixel inteiro.
static func draw_badge(canvas: CanvasItem, center: Vector2, level: int, xt: Resource, swell: float) -> void:
	var size_px: int = int(xt.plate_font_size)
	var frame: Color = Color(xt.frame_color).lerp(Color.WHITE, swell * 0.7)
	if swell > 0.001:
		var grow: float = 1.0 + float(xt.level_up_swell) * swell
		canvas.draw_set_transform(center, 0.0, Vector2(grow, grow))
		HeroLevelBadge.draw_centered(canvas, Vector2.ZERO, level, size_px, frame, xt.fill_color)
		canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	else:
		HeroLevelBadge.draw_centered(canvas, center, level, size_px, frame, xt.fill_color)


## A barra de XP: trilho cinza OPACO e enchimento dourado (`flash` = clarão do XP que chegou).
## `need` 0 = nível máximo: cheia.
static func draw_xp(canvas: CanvasItem, row: Rect2, have: int, need: int, xt: Resource, flash: float) -> void:
	var gold: Color = Color(xt.frame_color).lerp(Color.WHITE, flash)
	if need <= 0:
		canvas.draw_rect(row, gold)
		return
	canvas.draw_rect(row, xt.pip_empty_color)
	var w: float = roundf(row.size.x * clampf(float(have) / float(need), 0.0, 1.0))
	if w > 0.0:
		canvas.draw_rect(Rect2(row.position, Vector2(w, row.size.y)), gold)

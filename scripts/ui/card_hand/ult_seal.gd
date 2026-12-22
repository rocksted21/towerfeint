extends "res://scripts/ui/card_hand/card_view.gd"
## ult_seal.gd — O ULT NA BARRA DE MANA (2026-10-03). A vaga da carta do ULTIMATE virou
## SABOTAGEM; o ULT mora num selo colado no fim da barra de mana do quadro do herói, que
## acende e pulsa com a mana cheia. É uma carta pequena: mesmo toque, mesma escolha de lane,
## mesmo cinza apagado (a mão mexe nele igual às outras). ver docs/notas/ui__card_hand__ult_seal.md

const HOUSE = preload("res://tuning/hero_house_tuning.tres")
const LevelPlate = preload("res://scripts/heroes/base/hero_level_plate.gd")


## Canto de cima-esquerda do selo em TELA, logo depois do quadro do herói local.
## INF = sem quadro nesta partida (a mão põe o selo em cima das cartas da direita).
static func screen_target(game: Node2D, full: Vector2) -> Vector2:
	var xp = game.hero_xp
	if xp == null or not bool(xp.tuning.plate_enabled):
		return Vector2.INF
	var frame: Dictionary = LevelPlate.layout(game, game._local_build_team(), xp.tuning, HOUSE.bar_size)
	var back: Rect2 = frame.back
	var at: Vector2 = game.get_global_transform_with_canvas() * Vector2(back.end.x, back.get_center().y)
	return (Vector2(at.x + float(TUNING.ult_seal_gap), at.y - full.y * 0.5) + TUNING.ult_seal_nudge).round()


func _draw() -> void:
	var s := float(TUNING.pixel_scale)
	var face: Color = TUNING.dim_tint if dim else tint
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(s, s))
	frame(self, float(_px().x), float(_px().y), face, dim)
	draw_set_transform(Vector2.ZERO)
	# A palavra no meio: dourada pronta, verde no ULT GRÁTIS do nv4, cinza apagada.
	var tone: Color = TUNING.ult_gem
	if free_ult:
		tone = TUNING.ultimate_free_color
	if dim:
		tone = TUNING.dim_parchment
	_centered(UIKit.fold_accents(Lang.t(str(TUNING.ult_seal_text))), size * 0.5, int(TUNING.ult_seal_font), tone, 5)

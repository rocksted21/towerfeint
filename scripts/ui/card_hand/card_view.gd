extends Button
## card_view.gd — UMA CARTA inteira, estilo Arena (2026-09-29): moldura pixel na
## cor do tipo, nome no pergaminho e, embaixo, o ícone e o CUSTO DENTRO da carta
## (pips de mana que acendem conforme a mana enche, a recarga ou o 1/1 do ULTIMATE).
## Um toque usa. Desenha só quando muda; o pulso é modulate/escala, mexido pela mão.
## ver docs/notas/ui__card_hand__card_view.md

const TUNING = preload("res://tuning/card_hand_tuning.tres")
const GameLogo = preload("res://scripts/ui/kit/game_logo.gd")
## A fileira de mana é a MESMA do painel de ouro/mana (09-29: "tem que manter um padrão").
const SideHud = preload("res://scripts/ui/side_resources_hud.gd")
const PROGRESSION = preload("res://tuning/hero_skill_progression.tres")
const COIN = preload("res://ui/icones/moeda.png")

var id := ""
var tint := Color.WHITE
var art: Texture2D = null
## > 0 = custo em mana (pips); -1 = ULTIMATE (mostra usos/total); 0 = sem custo (skill).
var cost := 0
## Mana agora, com a fração (acende da esquerda pra direita até o custo).
var have := 0.0
var uses := 1
## Recarga ("" sem): escrita no lugar do custo.
var count := ""
var title := ""
var glow: Control = null
var full_size := Vector2.ZERO
## DEFESA ARMADA: a carta fica acesa e escreve ARMADA no lugar do custo.
var armed := false
## ULT GRÁTIS do nv4 (10-01): escreve GRÁTIS no lugar dos pips de mana.
var free_ult := false
## Apagada no jeito CINZA (`dim_grey`): moldura/arte cinzas, pips acesos.
var dim := false
var _grey_art: Texture2D = null
## Tamanho próprio em pixels de arte (ZERO = o da mão). As cartas dos cantos de cima são menores.
var px := Vector2i.ZERO
## O que a carta promete ("x2", "+10"), no lugar do custo quando ela não tem custo.
var note := ""
## Custo em OURO (moeda + número) no lugar dos pips; 0 = sem (+MANA com `meditate_gold_cost`).
var gold_cost := 0
var _tooltip_level := 0
var _skill_kind := ""


func set_skill_tooltip(skill: String, level: int) -> void:
	if _tooltip_level == level and _skill_kind == skill:
		return
	_tooltip_level = level
	_skill_kind = skill
	tooltip_text = PROGRESSION.description(skill, level)


func setup(card_id: String, card_title: String, color: Color, texture: Texture2D, mana_cost: int) -> void:
	id = card_id
	title = UIKit.fold_accents(Lang.t(card_title))
	# Nome que não cabe nem em 13 (GIRO DE GUERRA) vira o nome do tipo.
	if NameplateText.measure(title, 13) > _title_room():
		title = UIKit.fold_accents(Lang.t(TUNING.ultimate_name if card_id == "ultimate" else "SKILL"))
	tint = color
	art = texture
	cost = mana_cost
	flat = true
	focus_mode = Control.FOCUS_NONE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	full_size = Vector2(_px()) * float(TUNING.pixel_scale)
	custom_minimum_size = full_size
	size = full_size
	pivot_offset = full_size * 0.5
	glow = _Glow.new()
	glow.card = self
	glow.show_behind_parent = true
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	glow.size = full_size
	add_child(glow)


func _title_room() -> float:
	return float(_px().x * TUNING.pixel_scale) - 10.0


func _px() -> Vector2i:
	return TUNING.card_pixels if px == Vector2i.ZERO else px


func set_note(text: String) -> void:
	if text != note:
		note = text
		queue_redraw()


func set_count(text: String) -> void:
	if text != count:
		count = text
		queue_redraw()


func set_uses(value: int) -> void:
	if value != uses:
		uses = value
		queue_redraw()


func set_have(value: float) -> void:
	if value != have:
		have = value
		queue_redraw()


func set_armed(value: bool) -> void:
	if value != armed:
		armed = value
		queue_redraw()


func set_dim(value: bool) -> void:
	if value != dim:
		dim = value
		queue_redraw()


func set_free_ult(value: bool) -> void:
	if value != free_ult:
		free_ult = value
		queue_redraw()


func _draw() -> void:
	var s := float(TUNING.pixel_scale)
	var w := float(_px().x)
	var h := float(_px().y)
	var dark := Color("0d0a12")
	var face: Color = TUNING.dim_tint if dim else tint
	var paper: Color = TUNING.dim_parchment if dim else TUNING.parchment
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(s, s))
	frame(self, w, h, face, dim)
	# Pergaminho do nome.
	draw_rect(Rect2(4, 4, w - 8, 12), dark)
	draw_rect(Rect2(5, 5, w - 10, 10), paper)
	draw_rect(Rect2(5, 5, w - 10, 1), paper.lightened(0.15 if dim else 0.5))
	# Janela da arte (Arena): degradê na cor do tipo, arte no meio. Carta alta: a
	# janela ocupa a largura e o custo desce pra fileira de baixo (rascunho 09-29).
	var tall: bool = TUNING.cost_below_art and px == Vector2i.ZERO
	var art_top := 18.0
	var art_h: float = h - art_top - (12.0 if tall else 4.0)
	draw_rect(Rect2(5, art_top, w - 10, art_h), dark)
	for row in int(art_h - 2.0):
		var t: float = float(row) / maxf(art_h - 3.0, 1.0)
		draw_rect(Rect2(6, art_top + 1.0 + float(row), w - 12, 1), face.darkened(0.65 - 0.55 * (1.0 - t)))
	var pic: Texture2D = _picture()
	if pic != null:
		var box: float = art_h - 2.0
		var ratio: float = float(pic.get_width()) / maxf(float(pic.get_height()), 1.0)
		var size_px := Vector2(box * minf(ratio, 1.0), box / maxf(ratio, 1.0))
		var left: float = (w - size_px.x) * 0.5 if tall else 9.0
		var top: float = art_top + (art_h - size_px.y) * 0.5
		draw_texture_rect(pic, Rect2(Vector2(left, top).round(), size_px), false)
	draw_set_transform(Vector2.ZERO)
	_draw_title(s)
	# Custo DENTRO da carta: embaixo da janela (alta) ou do lado direito dela (baixa).
	var cost_box: Rect2
	if tall:
		var row_top: float = art_top + art_h
		cost_box = Rect2(Vector2(5.0 * s, row_top * s), Vector2((w - 10.0) * s, (h - 4.0 - row_top) * s))
	else:
		var cost_left: float = 9.0 + art_h + 1.0
		cost_box = Rect2(Vector2(cost_left * s, art_top * s), Vector2((w - 6.0 - cost_left) * s, art_h * s))
	_draw_cost(cost_box)


## A arte do jeito que a carta está: cinza quando apagada (feita uma vez só).
func _picture() -> Texture2D:
	if art == null or not dim:
		return art
	if _grey_art == null:
		_grey_art = grey(art, TUNING.dim_art)
	return _grey_art


## Cópia CINZA de `tex` (luminância × `mul`), feita uma vez por carta, no desenho.
static func grey(tex: Texture2D, mul: Color) -> Texture2D:
	var img: Image = tex.get_image()
	if img == null:
		return tex
	if img.is_compressed() and img.decompress() != OK:
		return tex
	img.convert(Image.FORMAT_RGBA8)
	for y in img.get_height():
		for x in img.get_width():
			var c: Color = img.get_pixel(x, y)
			var l: float = c.r * 0.299 + c.g * 0.587 + c.b * 0.114
			img.set_pixel(x, y, Color(l * mul.r, l * mul.g, l * mul.b, c.a))
	return ImageTexture.create_from_image(img)


## Contorno com canto cortado (pixel), moldura na cor do tipo e filete claro. Estático:
## a barra do ROMPER usa a mesma moldura (ver romper_bar.gd).
static func frame(canvas: CanvasItem, w: float, h: float, face: Color, dimmed: bool) -> void:
	var dark := Color("0d0a12")
	canvas.draw_rect(Rect2(1, 0, w - 2, h), dark)
	canvas.draw_rect(Rect2(0, 1, w, h - 2), dark)
	canvas.draw_rect(Rect2(2, 1, w - 4, h - 2), face)
	canvas.draw_rect(Rect2(1, 2, w - 2, h - 4), face)
	var light := face.lightened(0.1 if dimmed else 0.3)
	canvas.draw_rect(Rect2(2, 2, w - 4, 1), light)
	canvas.draw_rect(Rect2(2, h - 3, w - 4, 1), light)
	canvas.draw_rect(Rect2(2, 2, 1, h - 4), light)
	canvas.draw_rect(Rect2(w - 3, 2, 1, h - 4), light)
	canvas.draw_rect(Rect2(3, 3, w - 6, h - 6), face.darkened(0.45))


func _draw_title(s: float) -> void:
	var font := GameLogo.pixel_font()
	var fs: int = TUNING.name_size
	while fs > 13 and NameplateText.measure(title, fs) > _title_room():
		fs -= 1
	var top: float = 5.0 * s + (10.0 * s - float(fs)) * 0.5
	# Centrado no pergaminho (o minf(9, ...) antigo colava o nome na esquerda).
	var x: float = roundf((size.x - NameplateText.measure(title, fs)) * 0.5)
	draw_string(font, Vector2(x, top + font.get_ascent(fs)), title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, TUNING.ink)


## O CUSTO dentro da carta: pips (acesos até a mana que já tem), recarga ou "1/1".
func _draw_cost(box: Rect2) -> void:
	if armed:
		_centered(UIKit.fold_accents(Lang.t("ARMADA")), box.get_center(), 16, TUNING.ult_gem, 5)
		return
	if count != "":
		_centered(count + str(TUNING.count_suffix), box.get_center(), 16, Color.WHITE, 5)
		return
	if free_ult:
		var word: Variant = TUNING.get("ultimate_free_text")
		var tone: Variant = TUNING.get("ultimate_free_color")
		_centered(UIKit.fold_accents(Lang.t(str(word) if word != null else "GRÁTIS")), box.get_center(), 16,
			tone if tone is Color else Color("afe3a0"), 5)
		return
	if cost < 0:
		_centered("%d/%d" % [uses, maxi(uses, 1)], box.get_center(), 16, TUNING.ult_gem, 5)
		return
	if cost == 0 and gold_cost > 0:
		_draw_gold_cost(box)
		return
	if cost == 0:
		if note != "":
			_centered(note, box.get_center(), 16, Color.WHITE, 5)
		return
	draw_mana_cost(self, box, have, cost)


## Os pips do custo no desenho da BARRA DE MANA do painel (mesmas cores, pip enchendo
## pela metade, claro quando já paga). A barra do ROMPER usa também.
static func draw_mana_cost(canvas: CanvasItem, box: Rect2, mana: float, slots: int) -> void:
	var gap := 3.0
	var pip_w := 15.0
	var pip_h := 10.0
	var total: float = pip_w * float(slots) + gap * float(slots - 1)
	var row := Rect2(Vector2(roundf(box.get_center().x - total * 0.5), roundf(box.get_center().y - pip_h * 0.5)), Vector2(total, pip_h))
	SideHud.draw_mana_row(canvas, row, clampf(mana, 0.0, float(slots)), slots, mana >= float(slots) - 0.0001)


## Moeda + número no meio da caixa do custo (o ouro que a carta cobra).
func _draw_gold_cost(box: Rect2) -> void:
	var font := GameLogo.pixel_font()
	var text := str(gold_cost)
	var coin := 14.0
	var w: float = coin + 3.0 + font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
	var left: float = roundf(box.get_center().x - w * 0.5)
	draw_texture_rect(COIN, Rect2(Vector2(left, roundf(box.get_center().y - coin * 0.5)), Vector2(coin, coin)), false)
	_centered(text, Vector2(left + coin + 3.0 + (w - coin - 3.0) * 0.5, box.get_center().y), 16, TUNING.ult_gem, 5)


func _centered(text: String, center: Vector2, font_size: int, color: Color, outline: int) -> void:
	var font := GameLogo.pixel_font()
	var width: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var at := Vector2(roundf(center.x - width * 0.5), roundf(center.y - float(font_size) * 0.5) + font.get_ascent(font_size))
	draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, outline, Color("0d0a12"))
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)


## O BRILHO atrás da carta: anéis cada vez mais fracos em volta; pulsa por modulate.
class _Glow:
	extends Control
	const TUNING = preload("res://tuning/card_hand_tuning.tres")
	var card: Control

	func _draw() -> void:
		var reach: float = TUNING.glow_px
		var steps := 5
		for i in steps:
			var grow: float = reach * float(steps - i) / float(steps)
			var c: Color = TUNING.glow_color
			c.a = 0.12 + 0.5 * float(i) / float(steps)
			var style := StyleBoxFlat.new()
			style.bg_color = c
			style.set_corner_radius_all(int(8.0 + grow))
			draw_style_box(style, Rect2(Vector2.ZERO, size).grow(grow))

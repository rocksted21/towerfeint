extends Button
## romper_bar.gd — o ROMPER NA OBRA (2026-09-29): enquanto o rival constrói ou evolui,
## a barra de vida embaixo da obra vira esta barra, nome + pips de mana. Aparece em
## TODA obra (sem mana fica cinza e os pips vão acendendo); acesa, fica roxa e pulsa.
## Mora no lugar da barra de vida: não tampa o tile da obra nem entra na lane.
## A mão (card_hand.gd) cuida dela como carta: mesmo estado, mesmo toque, mesmos avisos.
## ver docs/notas/ui__card_hand__romper_bar.md

const TUNING = preload("res://tuning/card_hand_tuning.tres")
const CardView = preload("res://scripts/ui/card_hand/card_view.gd")
const Rules = preload("res://scripts/ui/card_hand/card_rules.gd")
const HealthLayer = preload("res://scripts/rendering/tower_health_layer.gd")
const GameLogo = preload("res://scripts/ui/kit/game_logo.gd")
const SideHud = preload("res://scripts/ui/side_resources_hud.gd")
const NONE := Vector2i(-1, -1)

var id := ""
var title := ""
var tint := Color.WHITE
var cost := 5
## Mana agora, com a fração (acende da esquerda pra direita até o custo).
var have := 0.0
var dim := false
var glow: Control = null
var full_size := Vector2.ZERO


func setup(card_id: String, card_title: String, color: Color, _art: Texture2D, mana_cost: int) -> void:
	id = card_id
	title = UIKit.fold_accents(Lang.t(card_title))
	tint = color
	cost = maxi(mana_cost, 1)
	flat = true
	focus_mode = Control.FOCUS_NONE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	full_size = Vector2(TUNING.site_bar_pixels) * float(TUNING.pixel_scale)
	custom_minimum_size = full_size
	size = full_size
	pivot_offset = full_size * 0.5
	glow = CardView._Glow.new()
	glow.card = self
	glow.show_behind_parent = true
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	glow.size = full_size
	add_child(glow)


## A mão chama estes em toda carta; a barra só usa a mana.
func set_count(_text: String) -> void:
	pass


func set_uses(_value: int) -> void:
	pass


func set_have(value: float) -> void:
	if value != have:
		have = value
		queue_redraw()


func set_dim(value: bool) -> void:
	if value != dim:
		dim = value
		queue_redraw()


## Centro da barra na tela = centro da barra de vida da torre da obra (a mesma conta
## da camada de vida). Vector2.INF = o rival não tem obra.
static func screen_center(game: Node2D) -> Vector2:
	var team: String = game._local_build_team()
	var project: Dictionary = Rules.obra(game, team)
	if project.is_empty():
		return Vector2.INF
	var foe := "red" if team == "blue" else "blue"
	var cell: Vector2i = project.target
	var ts = game.tower_system
	var point: Vector2
	if str(project.type) == "upgrade":
		point = HealthLayer.bar_point(game, cell, ts._tower_slot(cell), ts._tower_level(cell), foe)
	else:
		point = HealthLayer.bar_point(game, cell, str(project.get("slot", "")), 1, foe)
	return game.get_global_transform_with_canvas() * point


## A torre EVOLUINDO cuja barra de vida esta barra cobre (construção nova ainda não tem).
static func covered_cell(game: Node2D) -> Vector2i:
	var project: Dictionary = Rules.obra(game, game._local_build_team())
	if project.is_empty() or str(project.type) != "upgrade":
		return NONE
	return project.target


## O toque caiu na casa da obra do rival? (a obra também rompe, ver `site_bar_taps_obra`)
static func hits_obra(game: Node2D, screen: Vector2) -> bool:
	var project: Dictionary = Rules.obra(game, game._local_build_team())
	if project.is_empty():
		return false
	var world: Vector2 = game.get_global_transform_with_canvas().affine_inverse() * screen
	var cell: Vector2i = game._world_to_cell(world)
	return cell in game.ritual_system._footprint_cells_for_target(project.target, str(project.get("slot", "")))


## Moldura da carta (roxa acesa, cinza apagada), poço escuro, nome em cima e os
## pips embaixo dele.
func _draw() -> void:
	var s := float(TUNING.pixel_scale)
	var w := float(TUNING.site_bar_pixels.x)
	var h := float(TUNING.site_bar_pixels.y)
	var dark := Color("0d0a12")
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(s, s))
	CardView.frame(self, w, h, TUNING.dim_tint if dim else tint, dim)
	draw_rect(Rect2(3, 3, w - 6, h - 6), dark)
	draw_set_transform(Vector2.ZERO)
	var well := Rect2(Vector2(3.0, 3.0) * s, Vector2(w - 6.0, h - 6.0) * s)
	var pip_h := 5.0
	var gap := 2.0
	var pip_w: float = floorf((well.size.x - 8.0 - gap * float(cost - 1)) / float(cost))
	var total: float = pip_w * float(cost) + gap * float(cost - 1)
	var x: float = roundf(well.position.x + (well.size.x - total) * 0.5)
	var y: float = well.end.y - 2.0 - pip_h
	# Mesmo desenho da BARRA DE MANA do painel (09-29, padrão único de mana).
	SideHud.draw_mana_row(self, Rect2(x, y, total, pip_h), clampf(have, 0.0, float(cost)), cost, have >= float(cost) - 0.0001)
	var font := GameLogo.pixel_font()
	var fs: int = TUNING.site_bar_font
	while fs > 13 and NameplateText.measure(title, fs) > well.size.x - 4.0:
		fs -= 1
	var text_w: float = NameplateText.measure(title, fs)
	var center_y: float = well.position.y + (y - well.position.y) * 0.5
	var at := Vector2(roundf(well.get_center().x - text_w * 0.5), roundf(center_y - float(fs) * 0.5) + font.get_ascent(fs))
	draw_string(font, at, title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color("b9b8c4") if dim else Color.WHITE)

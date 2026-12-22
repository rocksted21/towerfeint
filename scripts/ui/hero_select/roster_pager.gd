extends HBoxContainer
class_name RosterPager
## roster_pager.gd — as setas `<` `>` e os pontinhos de página da fileira de
## heróis (2026-09-22). Só existe na tela quando o elenco passa de uma página;
## a seta é desenhada em _draw() (símbolo na fonte pixel vira tofu no celular).
## ver docs/notas/ui__hero_select__roster_pager.md#cabecalho

signal page_changed(page: int)

## Mesmo alvo de dedo das setas de rolagem do BUILDS (ScrollKit.ARROW_BOX).
const ARROW_BOX := Vector2(56, 48)
const DOT_RADIUS := 5.0
const DOT_GAP := 18.0

## Triângulo apontando pro lado. Peça muda; o botão em volta é _arrow().
class Glyph extends Control:
	var to_right := true
	var glyph_color := Color.WHITE

	func _draw() -> void:
		var w := size.x
		var h := size.y
		var tip := Vector2(w if to_right else 0.0, h * 0.5)
		var base_x := 0.0 if to_right else w
		draw_colored_polygon(PackedVector2Array([
			tip, Vector2(base_x, h * 0.1), Vector2(base_x, h * 0.9)]), glyph_color)


## Um círculo por página; o cheio é a página aberta.
class Dots extends Control:
	var count := 1
	var current := 0
	var radius := 5.0
	var gap := 18.0
	var color := Color.WHITE

	func refresh(pages: int, at: int) -> void:
		count = pages
		current = at
		custom_minimum_size = Vector2(float(count) * radius * 2.0 + float(count - 1) * gap, radius * 2.0)
		queue_redraw()

	func _draw() -> void:
		var y := size.y * 0.5
		for i in count:
			var x := radius + float(i) * (radius * 2.0 + gap)
			if i == current:
				draw_circle(Vector2(x, y), radius, color)
			else:
				draw_arc(Vector2(x, y), radius - 1.0, 0.0, TAU, 24, color, 2.0)


var page := 0
var page_count := 1
var _dots: Dots


func _ready() -> void:
	alignment = BoxContainer.ALIGNMENT_CENTER
	add_theme_constant_override("separation", 16)
	add_child(_arrow(false))
	_dots = Dots.new()
	_dots.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dots.color = UIKit.TINT_IDLE
	_dots.radius = DOT_RADIUS
	_dots.gap = DOT_GAP
	_dots.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	add_child(_dots)
	add_child(_arrow(true))
	_refresh()

## Quantas páginas existem. Com uma só, o pager some inteiro.
func setup(pages: int) -> void:
	page_count = maxi(pages, 1)
	page = clampi(page, 0, page_count - 1)
	visible = page_count > 1
	_refresh()

func go_to(target: int) -> void:
	target = clampi(target, 0, page_count - 1)
	if target == page:
		return
	page = target
	_refresh()
	page_changed.emit(page)

## As setas DÃO A VOLTA: da última página o `>` cai na primeira. Assim nunca
## existe seta apagada — no celular botão cinza parece botão quebrado.
func _step(delta: int) -> void:
	go_to(posmod(page + delta, page_count))

func _refresh() -> void:
	if _dots != null:
		_dots.refresh(page_count, page)

func _arrow(to_right: bool) -> Button:
	var button := UIKit.ghost_button(ARROW_BOX, "Selecionar")
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.075, 0.06, 0.13, 0.85)
	bg.border_color = UIKit.TINT_IDLE
	bg.set_border_width_all(2)
	bg.set_corner_radius_all(10)
	var panel := Panel.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	panel.add_theme_stylebox_override("panel", bg)
	button.add_child(panel)

	var glyph := Glyph.new()
	glyph.to_right = to_right
	glyph.glyph_color = UIKit.TINT_IDLE
	glyph.mouse_filter = Control.MOUSE_FILTER_IGNORE
	glyph.set_anchors_preset(Control.PRESET_FULL_RECT)
	glyph.offset_left = 18.0
	glyph.offset_right = -18.0
	glyph.offset_top = 12.0
	glyph.offset_bottom = -12.0
	button.add_child(glyph)
	button.pressed.connect(_step.bind(1 if to_right else -1))
	return button

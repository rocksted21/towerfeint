extends RefCounted
class_name EventIntroModal
## event_intro_modal.gd — A JANELA DE CHEGADA DE EVENTO (2026-09-07).
## ver docs/notas/ui__event_intro_modal.md#cabecalho

## JOGO DE CELULAR: texto grande (2026-09-07, 2ª passada; 3ª em 2026-09-09 — "está…
## ver docs/notas/ui__event_intro_modal.md#panel-rect
const PANEL_RECT := Rect2(105.0, 70.0, 750.0, 400.0)
const MARGIN_X := 24.0
const OK_SIZE := Vector2(300.0, 68.0)
const TIMER_BAR_HEIGHT := 8.0
const TIMER_BAR_TOP := 262.0
## A FONTE DO JOGO (Press Start 2P) — a mesma da HUD. Ela é MONOESPAÇADA e cada
## letra ocupa uma "em" inteira, então o texto ficou muito mais largo que na
## fonte padrão do Godot: é por isso que a janela cresceu 50% junto (2026-09-09).
const FONT_PATH := "res://ui/fonts/PressStart2P-Regular.ttf"


static func build(game: Node2D, hud: CanvasLayer, sibling: Panel) -> Panel:
	var panel := Panel.new()
	panel.name = "EventIntroModal"
	panel.visible = false
	panel.position = PANEL_RECT.position
	panel.size = PANEL_RECT.size
	var style: StyleBox = sibling.get_theme_stylebox("panel") if sibling != null else null
	if style != null:
		panel.add_theme_stylebox_override("panel", style)
	hud.add_child(panel)

	var label_theme: Theme = _sibling_theme(sibling)

	# Os textos são escritos na hora de mostrar (MatchUI._fill_event_modal),
	# não aqui: o painel nasce junto com a HUD, muito antes de existir evento.
	var title := _make_label(panel, label_theme, 34.0, 48.0, 30, game.GOLD)
	title.name = "TitleLabel"

	var line := _make_label(panel, label_theme, 110.0, 46.0, 24, Color("fff5e6"))
	line.name = "Line1"

	var call_to_action := _make_label(panel, label_theme, 184.0, 44.0, 22, game.GOLD)
	call_to_action.name = "Line2"
	call_to_action.text = EventStage.CALL_TO_ACTION

	# TimerBarBg/TimerBarFill: os nomes são contrato com
	# MatchUI._update_dual_confirm_timer, que acha o Fill por nome.
	var bar_w: float = PANEL_RECT.size.x - MARGIN_X * 2.0
	var bar_bg := ColorRect.new()
	bar_bg.name = "TimerBarBg"
	bar_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar_bg.position = Vector2(MARGIN_X, TIMER_BAR_TOP)
	bar_bg.size = Vector2(bar_w, TIMER_BAR_HEIGHT)
	bar_bg.color = Color(0.12, 0.09, 0.18, 1.0)
	panel.add_child(bar_bg)
	var bar_fill := ColorRect.new()
	bar_fill.name = "TimerBarFill"
	bar_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar_fill.position = Vector2(MARGIN_X, TIMER_BAR_TOP)
	bar_fill.size = Vector2(bar_w, TIMER_BAR_HEIGHT)
	bar_fill.color = game.GOLD
	panel.add_child(bar_fill)

	var ok := Button.new()
	ok.name = "OkButton"
	ok.text = "OK"
	if label_theme != null:
		ok.theme = label_theme
	ok.add_theme_font_override("font", load(FONT_PATH))
	ok.add_theme_font_size_override("font_size", 26)
	ok.position = Vector2((PANEL_RECT.size.x - OK_SIZE.x) * 0.5, 292.0)
	ok.size = OK_SIZE
	panel.add_child(ok)
	return panel


static func _sibling_theme(sibling: Panel) -> Theme:
	if sibling == null:
		return null
	var label := sibling.get_node_or_null("TitleRow/TitleLabel") as Label
	return label.theme if label != null else null


static func _make_label(panel: Panel, label_theme: Theme, top: float, height: float, font_size: int, color: Color) -> Label:
	var label := Label.new()
	if label_theme != null:
		label.theme = label_theme
	label.add_theme_font_override("font", load(FONT_PATH))
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_constant_override("outline_size", 5)
	label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.95))
	label.add_theme_color_override("font_color", color)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.position = Vector2(MARGIN_X, top)
	label.size = Vector2(PANEL_RECT.size.x - MARGIN_X * 2.0, height)
	panel.add_child(label)
	return label

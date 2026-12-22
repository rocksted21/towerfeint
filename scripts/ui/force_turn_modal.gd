extends RefCounted
class_name ForceTurnModal
## force_turn_modal.gd — janela de confirmacao dupla para encerrar a virada
## atual. O host guarda a decisao; no online o cliente apenas reflete o
## retrato e envia OK/CANCELAR.

const PANEL_RECT := Rect2(140.0, 105.0, 680.0, 330.0)
const MARGIN_X := 24.0
const BUTTON_SIZE := Vector2(250.0, 58.0)
const FONT_PATH := "res://ui/fonts/PressStart2P-Regular.ttf"


static func build(game: Node2D, hud: CanvasLayer, sibling: Panel) -> Panel:
	var panel := Panel.new()
	panel.name = "ForceTurnModal"
	panel.visible = false
	panel.position = PANEL_RECT.position
	panel.size = PANEL_RECT.size
	var style: StyleBox = sibling.get_theme_stylebox("panel") if sibling != null else null
	if style != null:
		panel.add_theme_stylebox_override("panel", style)
	hud.add_child(panel)

	var label_theme: Theme = _sibling_theme(sibling)
	var title := _make_label(panel, label_theme, 24.0, 48.0, 28, game.GOLD)
	title.name = "TitleLabel"
	title.text = "FORCAR TURNO?"
	var line1 := _make_label(panel, label_theme, 92.0, 56.0, 20, Color("fff5e6"))
	line1.name = "Line1"
	var line2 := _make_label(panel, label_theme, 158.0, 64.0, 18, Color("cbbfe8"))
	line2.name = "Line2"

	var cancel := _make_button(label_theme, "CANCELAR")
	cancel.name = "CancelButton"
	cancel.position = Vector2(52.0, 242.0)
	cancel.size = BUTTON_SIZE
	panel.add_child(cancel)
	var ok := _make_button(label_theme, "OK")
	ok.name = "OkButton"
	ok.position = Vector2(PANEL_RECT.size.x - 52.0 - BUTTON_SIZE.x, 242.0)
	ok.size = BUTTON_SIZE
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


static func _make_button(label_theme: Theme, text: String) -> Button:
	var button := Button.new()
	button.text = text
	if label_theme != null:
		button.theme = label_theme
	button.add_theme_font_override("font", load(FONT_PATH))
	button.add_theme_font_size_override("font_size", 20)
	return button

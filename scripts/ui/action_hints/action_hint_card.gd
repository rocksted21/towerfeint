extends RefCounted
## action_hint_card.gd — caixa escura com verbo e custo, posicionada ao lado do botão.
const SideHud = preload("res://scripts/ui/side_resources_hud.gd")
const NameplateText = preload("res://scripts/ui/nameplate_text.gd")
const COIN = preload("res://ui/icones/moeda.png")
const PIP_GAP := 3.0
const LINE_GAP := 6.0
const INK := Color("09080c")

static var _panel: StyleBoxFlat = null


## `button` = retângulo do botão ao lado do qual a dica aparece.
static func draw(canvas: CanvasItem, t, button: Rect2, text: String, color: Color, cost: Dictionary, have: float) -> void:
	var size_px: int = t.font_size
	var text_w: float = NameplateText.measure(text, size_px)
	var row := _row_size(t, cost)
	var width: float = maxf(text_w, row.x) + t.pad * 2.0
	var height: float = t.pad * 2.0 + float(size_px) + (LINE_GAP + row.y if row.y > 0.0 else 0.0)
	var view: Vector2 = canvas.get_viewport_rect().size
	var gap := 10.0
	var left_of_button: bool = button.get_center().x > view.x * 0.5
	var x: float = button.position.x - gap - width if left_of_button else button.end.x + gap
	if x < 8.0 or x + width > view.x - 8.0:
		left_of_button = not left_of_button
		x = button.position.x - gap - width if left_of_button else button.end.x + gap
	var y: float = button.get_center().y - height * 0.5
	var box := Rect2(Vector2(x, y), Vector2(width, height))
	box.position = box.position.clamp(Vector2(8.0, 8.0), Vector2(maxf(view.x - width - 8.0, 8.0), maxf(view.y - height - 8.0, 8.0)))
	if _panel == null:
		_panel = StyleBoxFlat.new()
		_panel.set_border_width_all(2)
		_panel.set_corner_radius_all(8)
	_panel.bg_color = SideHud.TUNING.background
	_panel.border_color = color
	canvas.draw_style_box(_panel, box)
	var text_at := Vector2(roundf(box.get_center().x - text_w * 0.5), box.position.y + t.pad)
	NameplateText.draw(canvas, text, size_px, text_at + Vector2(1, 2), INK)
	NameplateText.draw(canvas, text, size_px, text_at, color)
	if row.y <= 0.0:
		return
	var row_at := Vector2(roundf(box.get_center().x - row.x * 0.5), text_at.y + float(size_px) + LINE_GAP)
	if cost.has("mana"):
		var n: int = int(cost["mana"])
		SideHud.draw_mana_row(canvas, Rect2(row_at, row), minf(have, float(n)), n, have >= float(n))
	else:
		var price: String = "%d" % int(cost["gold"])
		canvas.draw_texture_rect(COIN, Rect2(row_at, Vector2(t.coin_size, t.coin_size)), false)
		var num_at := row_at + Vector2(t.coin_size + 4.0, roundf((t.coin_size - float(size_px)) * 0.5))
		var tint: Color = SideHud.TUNING.gold_color if have >= float(cost["gold"]) else SideHud.TUNING.life_color
		NameplateText.draw(canvas, price, size_px, num_at + Vector2(1, 2), INK)
		NameplateText.draw(canvas, price, size_px, num_at, tint)


static func _row_size(t, cost: Dictionary) -> Vector2:
	if cost.has("mana"):
		var n: int = int(cost["mana"])
		return Vector2(float(n) * t.pip_width + float(maxi(n - 1, 0)) * PIP_GAP, t.pip_height) if n > 0 else Vector2.ZERO
	if cost.has("gold"):
		var num_w: float = NameplateText.measure("%d" % int(cost["gold"]), t.font_size)
		return Vector2(t.coin_size + 4.0 + num_w, maxf(t.coin_size, float(t.font_size)))
	return Vector2.ZERO

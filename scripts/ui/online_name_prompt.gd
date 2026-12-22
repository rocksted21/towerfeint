extends RefCounted
class_name OnlineNamePrompt
## Formulário curto de nome para entrar nas salas online.

const WebTextField = preload("res://scripts/ui/kit/web_text_field.gd")

static func build(root: Control, saved_name: String, submit: Callable, cancel: Callable) -> Control:
	var overlay := ColorRect.new()
	overlay.name = "OnlineNamePrompt"
	overlay.color = Color(0, 0, 0, 0.78)
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(overlay)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size.x = 440
	panel.add_theme_stylebox_override("panel", _panel_style())
	center.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	panel.add_child(box)

	var title := _label("SEU NOME", 26, UIKit.TINT_SELECTED)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	var prompt := _label("COMO VOCÊ APARECE NAS SALAS?", 18, Color(0.74, 0.72, 0.84))
	prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(prompt)

	var field := LineEdit.new()
	field.custom_minimum_size = Vector2(0, 52)
	field.max_length = PlayerProfile.NAME_MAX_LENGTH
	field.alignment = HORIZONTAL_ALIGNMENT_CENTER
	field.placeholder_text = "Digite seu nome"
	field.text = saved_name
	field.add_theme_font_override("font", GameLogo.pixel_font())
	field.add_theme_font_size_override("font_size", 18)
	field.add_theme_stylebox_override("normal", _field_style(false))
	field.add_theme_stylebox_override("focus", _field_style(true))
	field.add_theme_color_override("font_color", Color(0.96, 0.94, 0.99))
	field.add_theme_color_override("font_placeholder_color", Color(0.6, 0.56, 0.75))
	WebTextField.wire(field, "SEU NOME")
	box.add_child(field)

	var error := _label("DIGITE SEU NOME", 18, UIKit.TINT_GOLD)
	error.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	error.visible = false
	box.add_child(error)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var close_button := _button("CANCELAR", UIKit.TINT_IDLE, func():
		overlay.queue_free()
		cancel.call())
	close_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(close_button)
	var continue_button := _button("CONTINUAR", UIKit.TINT_SELECTED, func():
		var entered_name := field.text.strip_edges()
		if entered_name.is_empty():
			error.visible = true
			field.grab_focus()
			return
		overlay.queue_free()
		submit.call(entered_name))
	continue_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(continue_button)
	box.add_child(row)
	field.text_submitted.connect(func(_text: String): continue_button.pressed.emit())
	field.call_deferred("grab_focus")
	return overlay

static func _label(text: String, size: int, color: Color) -> Label:
	var label := UIKit.label(text, size, color)
	label.add_theme_font_override("font", GameLogo.pixel_font())
	return label

static func _button(text: String, tint: Color, pressed: Callable) -> Button:
	var button := UIKit.pill_button(text, tint, Vector2(0, 52), 18, pressed)
	UIKit.pixel_button_font(button, 18)
	return button

static func _panel_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.055, 0.035, 0.12, 0.98)
	style.border_color = UIKit.TINT_SELECTED
	style.set_border_width_all(2)
	style.set_corner_radius_all(UIKit.BLOCK_CORNER)
	style.content_margin_left = 20.0
	style.content_margin_right = 20.0
	style.content_margin_top = 18.0
	style.content_margin_bottom = 18.0
	return style

static func _field_style(focused: bool) -> StyleBoxFlat:
	var style := UIKit.chip_style(UIKit.TINT_SELECTED)
	style.content_margin_left = 12.0
	style.content_margin_right = 12.0
	style.content_margin_top = 8.0
	style.content_margin_bottom = 8.0
	if focused:
		style.border_color = Color.WHITE
	return style

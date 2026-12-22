class_name UISound
## Liga um Button aos efeitos de UI que já existem no AudioManager (nós em
## AudioManager.tscn/UI/*) — nada de som novo, só reaproveitar o que já foi
## gravado e ligado (Clique/Selecionar/Hover/Sucesso/Erro).

static func wire_button(button: Button, click_event: String = "Clique") -> void:
	button.mouse_entered.connect(_on_hover)
	button.pressed.connect(_on_click.bind(click_event))

static func _on_hover() -> void:
	AudioManager.play_ui("Hover")

static func _on_click(event_name: String) -> void:
	AudioManager.play_ui(event_name)

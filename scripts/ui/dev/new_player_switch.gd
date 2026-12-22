extends RefCounted
class_name NewPlayerSwitch
## new_player_switch.gd — o interruptor de TESTE "MODO NOVATO", 2026-09-03.
## ver docs/notas/ui__dev__new_player_switch.md#cabecalho

const LABEL_ON := "✓ TESTE: SOU NOVATO (sem evento/variante)"
const LABEL_OFF := "TESTE: jogar como conta nova"
const SIZE := Vector2(420, 44)

## `column` é a VBox central da tela de herói. O interruptor entra no fim dela;
## quem chama posiciona (move_child) se quiser outro lugar.
static func install(column: BoxContainer) -> Control:
	if not OS.is_debug_build() or column == null:
		return null
	var holder := CenterContainer.new()
	holder.name = "NewPlayerSwitch"
	column.add_child(holder)

	# Pílula do UIKit, igual ao resto da tela — o CheckButton do tema sumia no
	# fundo escuro. Aqui ela ACENDE quando ligada (dourado cheio), que é o que
	# faz dar pra ver do outro lado da sala em que modo o teste está.
	var button := UIKit.pill_button(
		LABEL_OFF, UIKit.TINT_LOCKED, SIZE, 15, Callable(), "Selecionar")
	button.name = "Toggle"
	button.pressed.connect(_on_pressed.bind(button))
	holder.add_child(button)
	_paint(button)
	return holder


static func _on_pressed(button: Button) -> void:
	Progression.force_new_player = not Progression.force_new_player
	_paint(button)
	# No console fica o rastro pra quando o teste der resultado estranho e a
	# primeira pergunta for "em que modo essa janela estava?".
	print("[teste] modo novato: %s" % ("LIGADO" if Progression.force_new_player else "desligado"))


static func _paint(button: Button) -> void:
	var on: bool = Progression.force_new_player
	button.text = LABEL_ON if on else LABEL_OFF
	var tint: Color = UIKit.TINT_GOLD if on else UIKit.TINT_LOCKED
	UIKit.wire_pill(button, tint, SIZE)
	button.add_theme_color_override("font_color", tint)
	button.add_theme_color_override("font_hover_color", tint.lerp(Color.WHITE, 0.5))



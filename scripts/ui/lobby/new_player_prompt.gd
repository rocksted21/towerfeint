extends RefCounted
class_name NewPlayerPrompt
## new_player_prompt.gd — o aviso "NOVO JOGADOR" do lobby, 2026-09-03.
## ver docs/notas/ui__lobby__new_player_prompt.md#cabecalho

## Painel e botões grandes: alvo de toque de dedo, não de mouse. A altura caiu
## junto com o texto (era 300 com 55 palavras dentro).
const PANEL_SIZE := Vector2(560, 280)
const BUTTON_SIZE := Vector2(230, 56)

## Monta o aviso dentro de `root` (a tela do lobby) e devolve o nó, pra quem
## chamou poder fechá-lo. `on_accept` / `on_refuse` recebem a resposta.
static func build(root: Control, gold_handicap: int, on_accept: Callable, on_refuse: Callable) -> Control:
	var veil := ColorRect.new()
	veil.name = "NewPlayerPrompt"
	veil.color = Color(0.02, 0.015, 0.05, 0.82)
	veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	# STOP: enquanto a pergunta está no ar, nada atrás dela é clicável — o
	# COMEÇAR inclusive, que é o botão que esta resposta destrava.
	veil.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(veil)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	veil.add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = PANEL_SIZE
	var style := UIKit.chip_style(UIKit.TINT_GOLD)
	style.content_margin_left = 26.0
	style.content_margin_right = 26.0
	style.content_margin_top = 22.0
	style.content_margin_bottom = 22.0
	panel.add_theme_stylebox_override("panel", style)
	center.add_child(panel)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 18)
	panel.add_child(column)

	# Fonte da marca no título, igual ao cabeçalho das telas de menu.
	var title := UIKit.label("NOVO JOGADOR", 24, UIKit.TINT_GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	title.add_theme_font_override("font", GameLogo.pixel_font())
	column.add_child(title)

	# TEXTO DE CELULAR (2026-09-03, o usuário vendo o 1º print: "tem que ser 4x menos…
	# ver docs/notas/ui__lobby__new_player_prompt.md#bloco-2
	column.add_child(UIKit.label(
		"Este jogador está aprendendo.", 19, Color(0.9, 0.88, 0.95),
		HORIZONTAL_ALIGNMENT_CENTER))

	var cost := "Sem evento · sem variante"
	if gold_handicap > 0:
		cost += "\nVocê começa com −%d de ouro" % gold_handicap
	var cost_label := UIKit.label(cost, 22, UIKit.TINT_GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	cost_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cost_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	column.add_child(cost_label)

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 14)
	column.add_child(row)
	row.add_child(SolidButton.pill(
		"ACEITAR", UIKit.TINT_GOLD, BUTTON_SIZE, 20, _answer.bind(veil, on_accept)))
	row.add_child(UIKit.pill_button(
		"RECUSAR", UIKit.TINT_IDLE, BUTTON_SIZE, 20, _answer.bind(veil, on_refuse)))
	return veil


## Fecha ANTES de avisar quem perguntou: a resposta troca o estado do lobby (e
## pode mandar RPC), e um aviso ainda no ar por cima disso lê como travado.
static func _answer(veil: Control, callback: Callable) -> void:
	if is_instance_valid(veil):
		veil.queue_free()
	if callback.is_valid():
		callback.call()

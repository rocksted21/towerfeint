extends RefCounted
## confirm_prompt.gd — a janelinha de "tem certeza?" do jogo, em UIKit.
## ver docs/notas/ui__confirm_prompt.md#cabecalho

const PANEL_SIZE := Vector2(560, 260)
const BUTTON_SIZE := Vector2(230, 56)

## Monta a pergunta dentro de `root` (qualquer Control ou CanvasLayer) e devolve o…
## ver docs/notas/ui__confirm_prompt.md#build
static func build(
	root: Node,
	title_text: String,
	body_text: String,
	confirm_text: String,
	cancel_text: String,
	on_confirm: Callable,
	on_cancel: Callable = Callable(),
	tint: Color = UIKit.TINT_GOLD
) -> Control:
	var veil := ColorRect.new()
	veil.name = "ConfirmPrompt"
	veil.color = Color(0.02, 0.015, 0.05, 0.82)
	veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	# STOP: enquanto a pergunta está no ar, nada atrás dela é clicável.
	veil.mouse_filter = Control.MOUSE_FILTER_STOP
	# Ver o cabeçalho — a pergunta tem que responder com a árvore parada.
	veil.process_mode = Node.PROCESS_MODE_ALWAYS
	root.add_child(veil)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	veil.add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = PANEL_SIZE
	var style := UIKit.chip_style(tint)
	style.content_margin_left = 26.0
	style.content_margin_right = 26.0
	style.content_margin_top = 22.0
	style.content_margin_bottom = 22.0
	panel.add_theme_stylebox_override("panel", style)
	center.add_child(panel)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 18)
	panel.add_child(column)

	# Fonte da marca no título, igual ao cabeçalho das telas de menu e ao
	# aviso NOVO JOGADOR.
	var title := UIKit.label(title_text, 24, tint, HORIZONTAL_ALIGNMENT_CENTER)
	title.add_theme_font_override("font", GameLogo.pixel_font())
	column.add_child(title)

	# Corpo grande e curto: o jogo é de celular (ver o padrão de layout das
	# telas) e esta é uma decisão que não dá pra desfazer.
	var body := UIKit.label(body_text, 20, Color(0.9, 0.88, 0.95), HORIZONTAL_ALIGNMENT_CENTER)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	column.add_child(body)

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 14)
	column.add_child(row)
	# CANCELAR vem PRIMEIRO (esquerda) de propósito: a resposta segura é a que
	# o dedo encontra sem mirar, e a que confirma a derrota fica do outro lado.
	row.add_child(UIKit.pill_button(
		cancel_text, UIKit.TINT_IDLE, BUTTON_SIZE, 20, _answer.bind(veil, on_cancel)))
	row.add_child(UIKit.pill_button(
		confirm_text, tint, BUTTON_SIZE, 20, _answer.bind(veil, on_confirm)))
	return veil

## Fecha ANTES de avisar quem perguntou: a resposta costuma trocar de cena ou
## mandar RPC, e uma pergunta ainda no ar por cima disso lê como travada.
static func _answer(veil: Control, callback: Callable) -> void:
	if is_instance_valid(veil):
		veil.queue_free()
	if callback.is_valid():
		callback.call()

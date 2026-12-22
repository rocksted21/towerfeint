extends RefCounted
class_name ComebackLaneModal
## comeback_lane_modal.gd — a janela de aviso do evento FAIXA DE VIRADA (ver
## scripts/match/comeback_lane_system.gd, 2026-09-01).
## ver docs/notas/ui__comeback_lane_modal.md#cabecalho

## Um pouco menor que os outros avisos (380x180): três linhas curtas, barra de
## tempo e botão.
const PANEL_RECT := Rect2(180.0, 120.0, 600.0, 300.0)
const MARGIN_X := 24.0
const OK_SIZE := Vector2(220.0, 52.0)
const TIMER_BAR_HEIGHT := 8.0
## A fonte do jogo, igual à do EventIntroModal — ver o comentário lá.
const FONT_PATH := "res://ui/fonts/PressStart2P-Regular.ttf"
## Corpo da palavra NORTE/SUL — a linha tem 24, a direção salta pra 32.
const SIDE_FONT_SIZE := 32


## Monta o painel e devolve. `hud` é o CanvasLayer da HUD (game.hud); `sibling`
## é o modal já existente de onde a aparência é copiada (ContestIntroModal).
static func build(game: Node2D, hud: CanvasLayer, sibling: Panel) -> Panel:
	var panel := Panel.new()
	panel.name = "ComebackLaneIntroModal"
	panel.visible = false
	panel.position = PANEL_RECT.position
	panel.size = PANEL_RECT.size
	var style: StyleBox = sibling.get_theme_stylebox("panel") if sibling != null else null
	if style != null:
		panel.add_theme_stylebox_override("panel", style)
	hud.add_child(panel)

	var label_theme: Theme = _sibling_theme(sibling)

	var title := _make_label(panel, label_theme, 24.0, 42.0, 32, game.GOLD)
	title.text = "NOVA FRENTE!"

	# A direção sorteada é a informação que faz o jogador saber pra onde olhar quando a…
	# ver docs/notas/ui__comeback_lane_modal.md#line1
	# RichText: só pra pintar NORTE/SUL de azul e maior (pedido 2026-09-17);
	# o texto é escrito por MatchUIModals._fill_comeback_lane_modal.
	var line1 := _make_rich_line(panel, label_theme, 84.0, 42.0, 24, Color("fff5e6"))
	line1.name = "Line1"

	var line2 := _make_label(panel, label_theme, 132.0, 32.0, 22, Color("cbbfe8"))
	line2.text = "REFORÇOS DA ZONA DUPLICAM."

	# Consequência em dourado: as torres dessa zona passam a pressionar pelas
	# duas rotas, acelerando o fim da partida.
	var tip := _make_label(panel, label_theme, 170.0, 32.0, 22, game.GOLD)
	tip.text = "CAMPO E FAIXA RECEBEM TROPAS."

	# Barra dos 7s — os nomes TimerBarBg/TimerBarFill são contrato com
	# MatchUI._update_dual_confirm_timer, que acha o Fill por nome.
	var bar_w: float = PANEL_RECT.size.x - MARGIN_X * 2.0
	var bar_bg := ColorRect.new()
	bar_bg.name = "TimerBarBg"
	bar_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar_bg.position = Vector2(MARGIN_X, 214.0)
	bar_bg.size = Vector2(bar_w, TIMER_BAR_HEIGHT)
	bar_bg.color = Color(0.12, 0.09, 0.18, 1.0)
	panel.add_child(bar_bg)
	var bar_fill := ColorRect.new()
	bar_fill.name = "TimerBarFill"
	bar_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar_fill.position = Vector2(MARGIN_X, 214.0)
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
	ok.position = Vector2((PANEL_RECT.size.x - OK_SIZE.x) * 0.5, 232.0)
	ok.size = OK_SIZE
	panel.add_child(ok)
	return panel


## O Theme dos outros avisos (fonte pixel do jogo). Lido do TitleLabel deles,
## que é onde a cena o aplica.
static func _sibling_theme(sibling: Panel) -> Theme:
	if sibling == null:
		return null
	var label := sibling.get_node_or_null("TitleRow/TitleLabel") as Label
	return label.theme if label != null else null


## A mesma cara de _make_label, em RichTextLabel (BBCode ligado).
static func _make_rich_line(panel: Panel, label_theme: Theme, top: float, height: float, font_size: int, color: Color) -> RichTextLabel:
	var label := RichTextLabel.new()
	if label_theme != null:
		label.theme = label_theme
	label.bbcode_enabled = true
	label.scroll_active = false
	label.fit_content = false
	label.add_theme_font_override("normal_font", load(FONT_PATH))
	label.add_theme_font_size_override("normal_font_size", font_size)
	label.add_theme_constant_override("outline_size", 5)
	label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.95))
	label.add_theme_color_override("default_color", color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.position = Vector2(MARGIN_X, top)
	label.size = Vector2(PANEL_RECT.size.x - MARGIN_X * 2.0, height)
	panel.add_child(label)
	return label


## Escreve a linha da direção: a palavra NORTE/SUL em AZUL e maior.
static func write_side(panel: Panel, north: bool, blue: Color) -> void:
	var line1 := panel.get_node_or_null("Line1") as RichTextLabel
	if line1 == null:
		return
	var side: String = "NORTE" if north else "SUL"
	# A frase inteira é que se traduz ("Faixa nova ao SUL." cabe; "SOUTH" sozinho
	# não caberia no lugar de "SUL"); a última palavra continua a pintada.
	var sentence := Lang.t("Faixa nova ao %s." % side)
	var word := sentence.get_slice(" ", sentence.get_slice_count(" ") - 1).trim_suffix(".")
	var lead := sentence.substr(0, sentence.rfind(word))
	line1.text = "[center]%s[color=#%s][font_size=%d]%s[/font_size][/color].[/center]" % [lead, blue.to_html(false), SIDE_FONT_SIZE, word]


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

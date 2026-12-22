extends Control
## Manual de regras do jogo. BUILDS mostra o que desbloquear; esta tela mostra
## como ler o campo e quais decisões cada ação realmente produz.

const TEXT := Color("ded9ee")
const MUTED := Color("a9a2c2")
const PANEL := Color("0d0a26")
const PANEL_ALT := Color("14102f")

func _ready() -> void:
	MusicManager.preparar_menu()
	MusicManager.play("Menu")
	var page := MarginContainer.new()
	page.set_anchors_preset(Control.PRESET_FULL_RECT)
	page.add_theme_constant_override("margin_left", 18)
	page.add_theme_constant_override("margin_right", 18)
	page.add_theme_constant_override("margin_top", 14)
	page.add_theme_constant_override("margin_bottom", 14)
	add_child(page)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	page.add_child(column)
	column.add_child(_header())

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(scroll)
	var content := VBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 12)
	scroll.add_child(content)

	content.add_child(_intro())
	content.add_child(_section("01  INTERROMPER", "A resposta que mantém qualquer ritual sob risco."))
	content.add_child(_interrupt_card())
	content.add_child(_section("02  FINGIR / FEINT = BLEFAR", ""))
	content.add_child(_feint_card())
	content.add_child(_section("03  ALCANCE DAS TORRES", ""))
	content.add_child(_range_table())
	content.add_child(_section("04  TORRE NEUTRA E CAPTURAR", "O objetivo do centro não é uma construção comum."))
	content.add_child(_capture_card())
	content.add_child(_section("05  A FORJA", "A torre neutra central tem regras próprias."))
	content.add_child(_forge_card())
	content.add_child(_section("06  SABOTAR", "Uma resposta temporária para desligar uma defesa inimiga."))
	content.add_child(_sabotage_card())
	content.add_child(_section("07  O QUE CADA TORRE GERA", "Nível da torre é nível da tropa que ela envia."))
	content.add_child(_generation_card())
	content.add_child(_section("08  EVENTOS", "A partida sorteia uma regra extra para disputar."))
	content.add_child(_events_card())
	content.add_child(_section("09  BUILDS", "A janela de preparação que muda sua forma de jogar."))
	content.add_child(_builds_card())

func _header() -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	row.add_child(UIKit.pixel_pill_button("← VOLTAR", UIKit.TINT_IDLE, Vector2(136, 46), 18, _on_back_pressed))
	var title := UIKit.label("CODEX", 28, UIKit.TINT_SELECTED)
	title.add_theme_font_override("font", GameLogo.pixel_font())
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(title)
	var tag := UIKit.pixel_label("MANUAL DE CAMPO", 16, UIKit.TINT_GOLD)
	tag.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(tag)
	return row

func _intro() -> Control:
	return _panel("COMO FUNCIONA A PARTIDA", "O jogo acontece em turnos, divididos em duas fases: NOITE e DIA.", UIKit.TINT_SELECTED, "Na NOITE, você escolhe uma ação e canaliza sua magia. Erguer uma torre é um ritual: leva 1 turno para ficar pronta. No DIA, as tropas avançam e os rituais se resolvem.")

func _interrupt_card() -> Control:
	return _panel("INTERROMPER = CANCELAR", "Viu um ritual rival? Use o botão INTERROMPER. Ele cancela o ritual inimigo.", UIKit.TINT_SELECTED, "É a única resposta imediata. Há 2 cargas por herói; recarrega 1 a cada 5 viradas. Com carga, não gasta ouro. Sem carga, precisa esperar.")

func _feint_card() -> Control:
	return _panel("", "O Feint imita um ritual qualquer. Parece real, mas não aplica o efeito.", UIKit.TINT_GOLD, "Se o rival gasta Interromper no blefe, fica atordoado no turno seguinte. Você ganha uma janela para fazer qualquer ritual sem ser interrompido. Esse é o coração do jogo. Custa zero de ouro.")

func _section(title: String, subtitle: String) -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 2)
	box.add_child(UIKit.pixel_label(title, 19, UIKit.TINT_GOLD))
	if subtitle != "":
		var subtitle_label := UIKit.label(subtitle, 18, MUTED)
		subtitle_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		subtitle_label.custom_minimum_size.x = 1
		box.add_child(subtitle_label)
	return box

func _range_table() -> Control:
	var grid := VBoxContainer.new()
	grid.add_theme_constant_override("separation", 8)
	grid.add_child(_range_row("RAPIDA", "2 grids", "sem ponto cego", "Ataca uma unidade inimiga.", UIKit.TINT_SELECTED))
	grid.add_child(_range_row("AREA", "1 grid", "curto alcance", "Ataca todas as unidades inimigas dentro do range.", Color("f29bff")))
	grid.add_child(_range_row("ALCANCE", "3 → 6 grids", "ponto cego nos 1–2 grids", "Ataque forte em uma unidade.", Color("8fd97a")))
	grid.add_child(_range_row("ESPECIAL", "2 → 3 grids", "ponto cego no grid 1", "Cada herói tem uma torre especial com habilidades diferentes.", Color("ff826b")))
	return grid

func _range_row(name: String, distance: String, blind: String, description: String, tint: Color) -> Control:
	var panel := _base_panel(PANEL_ALT, tint)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	row.set_anchors_preset(Control.PRESET_FULL_RECT)
	row.offset_left = 14
	row.offset_top = 10
	row.offset_right = -14
	row.offset_bottom = -10
	panel.add_child(row)
	var left := VBoxContainer.new()
	left.custom_minimum_size = Vector2(132, 0)
	left.add_child(UIKit.pixel_label(name, 18, tint))
	left.add_child(UIKit.label(distance, 17, TEXT))
	left.add_child(UIKit.label(blind, 15, UIKit.TINT_GOLD))
	row.add_child(left)
	var body := UIKit.label(description, 19, TEXT)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.custom_minimum_size.x = 1
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(body)
	return panel

func _capture_card() -> Control:
	return _panel("CAPTURAR = TOMAR", "A torre central nasce NEUTRA: não tem dono, mas já ataca e gera reforços.", UIKit.TINT_GOLD, "Fique nela durante o ritual. Ao terminar, ela ataca pelo seu time e pode ser capturada de volta. Torres construídas não podem ser tomadas. Custa 40 ouro.")

func _forge_card() -> Control:
	return _panel("FORJA / ALTAR CENTRAL", "Ataca a tropa inimiga mais próxima e evolui sozinha até o nível 4.", Color("ff9f5a"), "Capturá-la gera 1 tropa a mais do nível da torre e faz com que uma torre sua gere uma tropa com 1 nível acima.")

func _sabotage_card() -> Control:
	return _panel("", "Sabotar desliga uma torre inimiga construída por 4 turnos.", Color("ff826b"), "Ela não muda de dono e volta a funcionar depois. Não serve contra a Forja capturada: ali, use Capturar. Custa 30 ouro.")

func _generation_card() -> Control:
	return _panel("REFORÇOS POR NÍVEL", "Uma torre ativa gera 1 tropa por batida, sem custo.", UIKit.TINT_SELECTED, "Torre NV1 → tropa NV1\nTorre NV2 → tropa NV2\nTorre NV3 → tropa NV3\n\nA Forja NV4 gera 2 tropas NV3. Uma torre sabotada não atira nem gera reforços.")

func _events_card() -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	box.add_child(_panel("CÉLULAS DE FORÇA", "Dispute uma célula e ganhe um buff permanente: Força, Defesa ou Velocidade.", UIKit.TINT_GOLD))
	box.add_child(_panel("WAVE EXTRA", "Ganha uma wave grátis, em duas sub-waves. Pressão sem gastar ouro.", UIKit.TINT_SELECTED))
	box.add_child(_panel("APAGÃO", "As torres desligam por 2 turnos. O Gerador protege o lado que o conquistar.", Color("9f9bc8")))
	return box

func _builds_card() -> Control:
	return _panel("O QUE MUDA EM BUILDS", "É sua tela de progressão: arquétipos, hinos e ultimates.", UIKit.TINT_GOLD, "As escolhas mudam quais tropas, suportes e poderes você leva para a partida. A coleção fica em BUILDS; as regras ficam no CODEX.")

func _quick_rules() -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 7)
	box.add_child(_bullet("Ponto cego", "Especial e Alcance precisam de espaço; proteja o pé delas com outra torre ou tropa."))
	box.add_child(_bullet("Torre neutra", "Capturar cria uma defesa real, mas também cria um alvo que pode ser tomado de volta."))
	box.add_child(_bullet("Sabotar", "Desliga por pouco tempo. É pressão e janela de avanço, não destruição."))
	box.add_child(_bullet("Feint", "Custa 10 ouro e imita a intenção mais natural do alvo, sem aplicar o efeito."))
	return box

func _bullet(label_text: String, text: String) -> Control:
	var panel := _base_panel(PANEL, UIKit.TINT_IDLE)
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 10)
	line.set_anchors_preset(Control.PRESET_FULL_RECT)
	line.offset_left = 14
	line.offset_top = 9
	line.offset_right = -14
	line.offset_bottom = -9
	panel.add_child(line)
	line.add_child(UIKit.pixel_label(label_text.to_upper(), 13, UIKit.TINT_GOLD))
	var body := UIKit.label(text, 16, TEXT)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.custom_minimum_size.x = 1
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(body)
	return panel

func _tip(title: String, text: String) -> Control:
	return _panel(title.to_upper(), text, UIKit.TINT_IDLE)

func _panel(title: String, text: String, tint: Color, extra: String = "") -> Control:
	var panel := _base_panel(PANEL, tint)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 5)
	col.set_anchors_preset(Control.PRESET_FULL_RECT)
	col.offset_left = 16
	col.offset_top = 12
	col.offset_right = -16
	col.offset_bottom = -12
	panel.add_child(col)
	if title != "":
		col.add_child(UIKit.pixel_label(title, 18, tint))
	var body := UIKit.label(text, 20, TEXT)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.custom_minimum_size.x = 1
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_child(body)
	if extra != "":
		var detail := UIKit.label(extra, 19, MUTED)
		detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		detail.custom_minimum_size.x = 1
		detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.add_child(detail)
	return panel

func _base_panel(color: Color, tint: Color) -> PanelContainer:
	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.border_color = Color(tint, 0.55)
	style.set_border_width_all(1)
	style.set_corner_radius_all(10)
	style.content_margin_left = 8
	style.content_margin_right = 8
	style.content_margin_top = 8
	style.content_margin_bottom = 8
	panel.add_theme_stylebox_override("panel", style)
	return panel

func _on_back_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/ui/Title.tscn")

extends Control
class_name LoadoutModal
## loadout_modal.gd — a janela de LOADOUT, aberta pelo botão LOADOUT de um card
## da tela de escolha de herói (ver hero_card.gd / hero_select._open_loadout).
## ver docs/notas/ui__hero_select__loadout_modal.md#cabecalho

## Quase do tamanho da TELA (o viewport lógico é 960×540, ver project.godot),
## com 15px de folga de cada lado — a janela precisa mostrar que É uma janela,
## mas o conteúdo precisa da largura toda pras duas colunas.
const PANEL_SIZE := Vector2(900.0, 496.0)
## A cor do painel num lugar só: a moldura pinta com ela, e o herói do fundo
## (LoadoutHeroBackdrop) dissolve PARA ela. Se as duas divergirem, aparece uma
## faixa de cor diferente onde o herói some.
const PANEL_BG := Color(0.055, 0.042, 0.10, 0.985)
const CLOSE_BUTTON_SIZE := Vector2(170.0, 42.0)
const PAD_H := 24.0
const PAD_V := 18.0
## Respiro entre a trilha e a coluna de conteúdo.
const COLUMN_GAP := 16
## Folga à direita da coluna, pra a barra de rolagem (que só aparece em
## EMOTES) não passar por cima do selo "EQUIPADA" dos cartões.
const SCROLLBAR_GUTTER := 12
## O esmaecer-e-acender da coluna quando a categoria muda.
## ver docs/notas/ui__hero_select__loadout_modal.md#swap-fade
const SWAP_FADE := 0.13

var _header: LoadoutHeroHeader
var _backdrop: LoadoutHeroBackdrop
var _rail: LoadoutRail
var _pane: VBoxContainer
var _pane_title: Control
var _pane_title_holder: MarginContainer
var _ultimate_row: UltimateLoadoutRow
var _anthem_row: AnthemLoadoutRow
var _tower_row: TowerLoadoutRow
var _tower_aim_row: TowerAimLoadoutRow
var _emote_row: EmoteLoadoutRow
var _panel: Control
var _build_scroll: ScrollContainer
var _touch_scroll_index := -1
## Categoria -> nó de conteúdo. Todos existem o tempo todo; só um fica visível.
var _content := {}
## Sobrevive ao fechar/abrir: quem estava mexendo nos emotes e fechou sem
## querer volta neles. Nasce em TROPAS, que é a categoria que muda como a
## partida é jogada — e agora abrir nela não esconde mais nada.
var _category := "tropas"
## O herói aberto agora — o selo NOVO é por herói nas páginas de ultimate e
## de hino (ver LoadoutNews).
var _hero_id := ""
var _swap_tween: Tween

## O título de cada categoria.
## ver docs/notas/ui__hero_select__loadout_modal.md#pane-titles
## A legenda à direita do título, quando a página tem uma segunda escolha que
## o cartão sozinho não explica.
const PANE_NOTES := {
	"hino": "ULT = TOCA NO ULTIMATE",
}

## TROPAS e TORRES sem título desde 2026-09-26: quem nomeia a página é o
## rótulo em cima de cada aba (RAPIDA/AREA/SNIPER/ESPECIAL, ver TowerLoadoutRow).
const PANE_TITLES := {
	"ultimates": "ULTIMATES",
	"hino": "HINO",
	"emotes": "EMOTES",
}

func _ready() -> void:
	visible = false
	# set_anchors_and_offsets_preset, NÃO set_anchors_preset (bug encontrado 2026-09-03…
	# ver docs/notas/ui__hero_select__loadout_modal.md#bloco-4
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP

	var dim := ColorRect.new()
	dim.name = "Dim"
	# 0.90: com 0.78 a grade de heróis continuava legível POR BAIXO do
	# conteúdo, e eram duas telas disputando o mesmo espaço.
	dim.color = Color(0.02, 0.01, 0.05, 0.90)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(dim)
	dim.gui_input.connect(_on_dim_input)

	# CenterContainer, não anchor manual 0.5+offset (2026-09-02, bug com print: a janela…
	# ver docs/notas/ui__hero_select__loadout_modal.md#center
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(center)

	_panel = Control.new()
	_panel.name = "Panel"
	_panel.custom_minimum_size = PANEL_SIZE
	_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	center.add_child(_panel)
	_panel.add_child(_build_frame())
	# O herói grande do fundo entra AQUI, entre a moldura e o conteúdo: ele tem que ficar…
	# ver docs/notas/ui__hero_select__loadout_modal.md#bloco-6
	_backdrop = LoadoutHeroBackdrop.create(PANEL_BG)
	_panel.add_child(_backdrop)

	var content := VBoxContainer.new()
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	content.offset_left = PAD_H
	content.offset_top = PAD_V
	content.offset_right = -PAD_H
	content.offset_bottom = -PAD_V
	content.add_theme_constant_override("separation", 12)
	_panel.add_child(content)

	_header = LoadoutHeroHeader.new()
	content.add_child(_header)
	content.add_child(_build_rule())
	content.add_child(_build_body())

	var close_row := CenterContainer.new()
	close_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Pílula, não card(): a moldura 9-patch foi desenhada pra formato quase
	# quadrado e distorce numa faixa comprida e baixa (ver UIKit.pill_button).
	var close_button := UIKit.pill_button("FECHAR", UIKit.TINT_IDLE, CLOSE_BUTTON_SIZE, 16, close)
	# Fonte do jogo também aqui (2026-09-10): era o único botão da janela que
	# tinha sobrado na fonte proporcional.
	UIKit.pixel_button_font(close_button, 15)
	close_row.add_child(close_button)
	content.add_child(close_row)

## Fundo PRÓPRIO e opaco, não UIKit.card() (2026-09-03): a moldura 9-patch do pack…
## ver docs/notas/ui__hero_select__loadout_modal.md#build-frame
func _build_frame() -> Control:
	var frame := Panel.new()
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var sb := StyleBoxFlat.new()
	sb.bg_color = PANEL_BG
	sb.border_color = Color(UIKit.TINT_IDLE.r, UIKit.TINT_IDLE.g, UIKit.TINT_IDLE.b, 0.75)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(20)
	sb.shadow_color = Color(0, 0, 0, 0.55)
	sb.shadow_size = 16
	frame.add_theme_stylebox_override("panel", sb)
	return frame

## O fio entre o cabeçalho do herói e a página.
## ver docs/notas/ui__hero_select__loadout_modal.md#build-rule
func _build_rule() -> Control:
	var rule := Panel.new()
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rule.custom_minimum_size = Vector2(0.0, 2.0)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(UIKit.TINT_IDLE.r, UIKit.TINT_IDLE.g, UIKit.TINT_IDLE.b, 0.28)
	sb.set_corner_radius_all(1)
	rule.add_theme_stylebox_override("panel", sb)
	return rule

## As duas colunas: trilha fixa à esquerda, conteúdo elástico à direita.
func _build_body() -> Control:
	var body := HBoxContainer.new()
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", COLUMN_GAP)

	_rail = LoadoutRail.new()
	_rail.picked.connect(_on_category_picked)
	body.add_child(_rail)

	var right := VBoxContainer.new()
	right.mouse_filter = Control.MOUSE_FILTER_IGNORE
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 10)
	body.add_child(right)

	# O título da coluna vive num MarginContainer só pra reservar a mesma
	# folga da barra de rolagem que o conteúdo tem — sem isto o título fica
	# uns pixels à direita do conteúdo que ele nomeia.
	_pane_title_holder = MarginContainer.new()
	_pane_title_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pane_title_holder.add_theme_constant_override("margin_right", SCROLLBAR_GUTTER)
	right.add_child(_pane_title_holder)

	var scroll := ScrollContainer.new()
	_build_scroll = scroll
	scroll.mouse_filter = Control.MOUSE_FILTER_PASS
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	right.add_child(scroll)
	var gutter := MarginContainer.new()
	gutter.mouse_filter = Control.MOUSE_FILTER_PASS
	gutter.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gutter.add_theme_constant_override("margin_right", SCROLLBAR_GUTTER)
	scroll.add_child(gutter)

	_pane = VBoxContainer.new()
	_pane.mouse_filter = Control.MOUSE_FILTER_PASS
	_pane.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_pane.add_theme_constant_override("separation", 10)
	gutter.add_child(_pane)

	_tower_row = TowerLoadoutRow.new()
	_ultimate_row = UltimateLoadoutRow.new()
	_anthem_row = AnthemLoadoutRow.new()
	# TORRES: a mira PADRÃO por arquétipo (ver tower_aim_loadout_row.gd).
	# Passou a ter conteúdo em 2026-09-18 — ver
	# docs/notas/ui__hero_select__loadout_modal.md#soon
	# A skin de torre morou aqui embaixo por um dia (2026-09-18) e foi pra
	# janela SKINS (ver skins/skins_modal.gd): BUILDS é o que muda a partida.
	_tower_aim_row = TowerAimLoadoutRow.new()
	_emote_row = EmoteLoadoutRow.new()
	_content = {
		"tropas": _tower_row,
		"torres": _tower_aim_row,
		"ultimates": _ultimate_row,
		"hino": _anthem_row,
		"emotes": _emote_row,
	}
	for key in LoadoutRail.CATEGORIES:
		var node := _content[str(key.get("id", ""))] as Control
		node.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_pane.add_child(node)
	return body

## ScrollContainer desta versão do Godot não possui `drag_to_scroll`. A janela
## recebe o gesto antes dos cartões internos e converte o arraste do dedo em
## scroll_vertical, sem interferir nos cliques quando o dedo apenas toca.
func _input(event: InputEvent) -> void:
	if not visible or _build_scroll == null:
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			if _build_scroll.get_global_rect().has_point(event.position):
				_touch_scroll_index = event.index
		else:
			if event.index == _touch_scroll_index:
				_touch_scroll_index = -1
	elif event is InputEventScreenDrag and event.index == _touch_scroll_index:
		var bar := _build_scroll.get_v_scroll_bar()
		var ceiling: float = maxf(bar.max_value - bar.page, 0.0)
		_build_scroll.scroll_vertical = clampf(
			_build_scroll.scroll_vertical - event.relative.y, 0.0, ceiling)

func _on_dim_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		close()

## Chamado pelo botão LOADOUT de um card (ver hero_select._open_loadout).
## ver docs/notas/ui__hero_select__loadout_modal.md#open
func open(hero_id: String) -> void:
	_hero_id = hero_id
	_header.show_hero(hero_id)
	_backdrop.show_hero(hero_id)
	_ultimate_row.show_hero(hero_id)
	_anthem_row.show_hero(hero_id)
	_tower_row.show_hero(hero_id)
	_tower_aim_row.refresh()
	_emote_row.refresh()
	# Uma categoria some quando a linha dela não tem nada a mostrar (herói sem 2º hino…
	# ver docs/notas/ui__hero_select__loadout_modal.md#bloco-11
	_rail.set_available("ultimates", _ultimate_row.visible)
	_rail.set_available("hino", _anthem_row.visible)
	if not _rail.is_available(_category):
		_category = _rail.first_available()
	_show_category(_category, false)
	_refresh_news()
	# Último filho da tela, sempre (2026-09-03): a janela nasce no _ready() do
	# hero_select ANTES do botão "← Voltar", e quem nasce depois desenha por
	# cima — o Voltar ficava flutuando sobre a janela aberta, clicável.
	move_to_front()
	visible = true
	AudioManager.play_ui("Clique")

## Abre direto numa página (e aba de TROPAS) — o VER BUILDS da janela de
## desbloqueio (ver BuildsJump). Página que o herói não tem cai na primeira.
func open_on(hero_id: String, category: String, slot: String = "") -> void:
	if category != "":
		_category = category
	if slot != "":
		_tower_row.focus_slot(slot)
	open(hero_id)

func _on_category_picked(id: String) -> void:
	if id == _category:
		return
	_category = id
	_show_category(id, true)

## Mostra UMA categoria: acende a trilha, troca o título e deixa visível só o nó de…
## ver docs/notas/ui__hero_select__loadout_modal.md#show-category
func _show_category(id: String, animate: bool) -> void:
	if id == "":
		return
	_rail.set_current(id)
	var title := str(PANE_TITLES.get(id, ""))
	var note := str(PANE_NOTES.get(id, ""))
	_swap(_pane_title_holder, MetaCard.header(title, note) if title != "" or note != "" else null)
	for key in _content:
		(_content[key] as Control).visible = str(key) == id
	# A página FICOU VISÍVEL: o que ela mostra deixa de ser novidade. O selo
	# desenhado agora continua na tela — o "visto" só vale da próxima abertura.
	var shown := _content.get(id) as Control
	if shown != null and shown.has_method("mark_news_seen"):
		shown.mark_news_seen()
		_refresh_news()
	if not animate:
		_pane.modulate.a = 1.0
		return
	if _swap_tween != null and _swap_tween.is_valid():
		_swap_tween.kill()
	_pane.modulate.a = 0.0
	_swap_tween = create_tween()
	_swap_tween.tween_property(_pane, "modulate:a", 1.0, SWAP_FADE)

## Acende o pontinho das categorias que têm algo que este jogador ainda não
## foi ver (ver LoadoutNews / NewDot).
func _refresh_news() -> void:
	if _rail == null:
		return
	for key in LoadoutRail.CATEGORIES:
		var id := str(key.get("id", ""))
		_rail.set_new(id, LoadoutNews.has_new(id, _hero_id))

func _swap(holder: Control, node: Control) -> void:
	for child in holder.get_children():
		holder.remove_child(child)
		child.queue_free()
	if node != null:
		holder.add_child(node)

signal closed

func close() -> void:
	visible = false
	AudioManager.play_ui("Clique")
	# A tela de escolha repinta o pontinho do botão BUILDS: o que o jogador
	# acabou de ver aqui dentro não pode continuar avisando lá fora.
	closed.emit()

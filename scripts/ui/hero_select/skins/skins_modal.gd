extends Control
class_name SkinsModal
## skins_modal.gd — a janela de SKINS, aberta pelo botão SKINS de um card da
## tela de herói (2026-09-19). Irmã da janela de BUILDS (LoadoutModal): mesma
## moldura, mesmo cabeçalho de herói, mesma trilha à esquerda — só que aqui
## tudo é COSMÉTICO e comprado com cristais: HERÓI, TORRES, NÚCLEO, ULTIMATE.
## A skin de torre saiu de BUILDS > TORRES pra cá.
## ver docs/notas/ui__hero_select__skins__skins_modal.md#cabecalho

const PANEL_SIZE := LoadoutModal.PANEL_SIZE
const PANEL_BG := LoadoutModal.PANEL_BG
const CLOSE_BUTTON_SIZE := LoadoutModal.CLOSE_BUTTON_SIZE
const PAD_H := LoadoutModal.PAD_H
const PAD_V := LoadoutModal.PAD_V
const COLUMN_GAP := LoadoutModal.COLUMN_GAP
const SCROLLBAR_GUTTER := LoadoutModal.SCROLLBAR_GUTTER
const SWAP_FADE := LoadoutModal.SWAP_FADE
const WALLET_FONT := 18
## O "+" da carteira abre a LOJA na aba CRISTAIS (2026-09-25).
const PLUS_SIZE := Vector2(48.0, 40.0)
const StoreScreenScript = preload("res://scripts/ui/store/store_screen.gd")

## Mesmo formato de LoadoutRail.CATEGORIES (ícones do mesmo conjunto).
const CATEGORIES := [
	{"id": "heroi", "label": "HERÓI", "icon": "Profile.png"},
	{"id": "torres", "label": "TORRES", "icon": "Hammer.png"},
	{"id": "nucleo", "label": "NÚCLEO", "icon": "Shield.png"},
	{"id": "ultimate", "label": "ULTIMATE", "icon": "Lightning.png"},
]
const PANE_TITLES := {
	"heroi": "HERÓI",
	"torres": "TORRES",
	"nucleo": "NÚCLEO",
	"ultimate": "ULTIMATE",
}

signal closed

var _header: LoadoutHeroHeader
var _backdrop: LoadoutHeroBackdrop
var _rail: LoadoutRail
var _pane: VBoxContainer
var _pane_title_holder: MarginContainer
var _wallet_holder: Control
var _panel: Control
var _build_scroll: ScrollContainer
var _touch_scroll_index := -1
var _pages := {}
## Sobrevive ao fechar/abrir, como em BUILDS. Nasce em TORRES: é a única
## categoria com skin de verdade hoje.
var _category := "torres"
var _hero_id := ""
var _swap_tween: Tween

func _ready() -> void:
	visible = false
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP

	var dim := ColorRect.new()
	dim.name = "Dim"
	dim.color = Color(0.02, 0.01, 0.05, 0.90)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(dim)
	dim.gui_input.connect(_on_dim_input)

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
	content.add_child(_build_title_row())
	content.add_child(_build_body())

	var close_row := CenterContainer.new()
	close_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var close_button := UIKit.pill_button("FECHAR", UIKit.TINT_IDLE, CLOSE_BUTTON_SIZE, 16, close)
	UIKit.pixel_button_font(close_button, 15)
	close_row.add_child(close_button)
	content.add_child(close_row)

## Mesma moldura da janela de BUILDS (ver LoadoutModal._build_frame).
func _build_frame() -> Control:
	var frame := Panel.new()
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var sb := StyleBoxFlat.new()
	sb.bg_color = PANEL_BG
	sb.border_color = Color(UIKit.TINT_GOLD.r, UIKit.TINT_GOLD.g, UIKit.TINT_GOLD.b, 0.65)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(20)
	sb.shadow_color = Color(0, 0, 0, 0.55)
	sb.shadow_size = 16
	frame.add_theme_stylebox_override("panel", sb)
	return frame

func _build_rule() -> Control:
	var rule := Panel.new()
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rule.custom_minimum_size = Vector2(0.0, 2.0)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(UIKit.TINT_GOLD.r, UIKit.TINT_GOLD.g, UIKit.TINT_GOLD.b, 0.28)
	sb.set_corner_radius_all(1)
	rule.add_theme_stylebox_override("panel", sb)
	return rule

## O título da página + a CARTEIRA (cristal + quantos), ACIMA da trilha e da
## página (2026-09-19, pedido do usuário olhando o print): assim a coluna da
## vitrine começa na mesma linha da trilha e o botão de ação termina rente ao
## último botão dela (ULTIMATE) — simetria. O título fica recuado pra cair
## sobre a página, não sobre a trilha.
func _build_title_row() -> Control:
	var title_row := HBoxContainer.new()
	title_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_row.add_theme_constant_override("separation", 10)
	_pane_title_holder = MarginContainer.new()
	_pane_title_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pane_title_holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_pane_title_holder.add_theme_constant_override("margin_left", int(LoadoutRail.ITEM_SIZE.x) + COLUMN_GAP)
	title_row.add_child(_pane_title_holder)
	_wallet_holder = MarginContainer.new()
	_wallet_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_wallet_holder.add_theme_constant_override("margin_right", SCROLLBAR_GUTTER)
	title_row.add_child(_wallet_holder)
	return title_row

## Trilha à esquerda, página à direita.
func _build_body() -> Control:
	var body := HBoxContainer.new()
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", COLUMN_GAP)

	_rail = LoadoutRail.with_categories(CATEGORIES)
	_rail.picked.connect(_on_category_picked)
	body.add_child(_rail)

	var right := VBoxContainer.new()
	right.mouse_filter = Control.MOUSE_FILTER_IGNORE
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 10)
	body.add_child(right)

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
	gutter.add_child(_pane)

	_pages = {
		"heroi": HeroSkinsPage.new(),
		"torres": TowerSkinsPage.new(),
		"nucleo": CoreSkinsPage.new(),
		"ultimate": UltimateSkinsPage.new(),
	}
	for entry in CATEGORIES:
		var page := _pages[str(entry.get("id", ""))] as SkinShopPage
		page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		page.wallet_changed.connect(_refresh_wallet)
		page.wants_crystals.connect(_open_store)
		page.visible = false
		_pane.add_child(page)
	return body

## Arraste do dedo vira rolagem (mesma regra da janela de BUILDS).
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

## Chamado pelo botão SKINS de um card (ver hero_select._open_skins).
func open(hero_id: String) -> void:
	_hero_id = hero_id
	_header.show_hero(hero_id)
	_backdrop.show_hero(hero_id)
	for key in _pages:
		(_pages[key] as SkinShopPage).show_hero(hero_id)
	_show_category(_category, false)
	_refresh_wallet()
	move_to_front()
	visible = true
	AudioManager.play_ui("Clique")

func _on_category_picked(id: String) -> void:
	if id == _category:
		return
	_category = id
	_show_category(id, true)

func _show_category(id: String, animate: bool) -> void:
	if id == "":
		return
	_rail.set_current(id)
	_swap(_pane_title_holder, MetaCard.header(str(PANE_TITLES.get(id, ""))))
	for key in _pages:
		(_pages[key] as Control).visible = str(key) == id
	if not animate:
		_pane.modulate.a = 1.0
		return
	if _swap_tween != null and _swap_tween.is_valid():
		_swap_tween.kill()
	_pane.modulate.a = 0.0
	_swap_tween = create_tween()
	_swap_tween.tween_property(_pane, "modulate:a", 1.0, SWAP_FADE)

## A carteira no canto de cima: cristal + quantos tem + o "+" que leva pra
## LOJA. Repintada a cada compra (wallet_changed das páginas).
func _refresh_wallet() -> void:
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 10)
	row.add_child(MetaCard.price_tag(Progression.crystals(), WALLET_FONT, UIKit.TINT_GOLD, "", true))
	var plus := UIKit.pixel_pill_button("+", UIKit.TINT_GOLD, PLUS_SIZE, 20, _open_store)
	for pair in [["normal", UIKit.PILL_NORMAL], ["hover", UIKit.PILL_HOVER],
			["pressed", UIKit.PILL_PRESSED], ["disabled", UIKit.PILL_DISABLED]]:
		var sb := UIKit.pill_style(UIKit.TINT_GOLD, PLUS_SIZE, int(pair[1]))
		sb.set_corner_radius_all(UIKit.BLOCK_CORNER)
		plus.add_theme_stylebox_override(str(pair[0]), sb)
	row.add_child(plus)
	_swap(_wallet_holder, row)

## LOJA na aba CRISTAIS, por cima desta janela; na volta repinta saldo e página.
func _open_store() -> void:
	var store = StoreScreenScript.open(self, "cristais")
	store.closed.connect(_on_store_closed)

func _on_store_closed() -> void:
	_refresh_wallet()
	for key in _pages:
		(_pages[key] as SkinShopPage).refresh()

func _swap(holder: Control, node: Control) -> void:
	for child in holder.get_children():
		holder.remove_child(child)
		child.queue_free()
	if node != null:
		holder.add_child(node)

func close() -> void:
	visible = false
	AudioManager.play_ui("Clique")
	closed.emit()

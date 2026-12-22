extends Control
## store_screen.gd — a LOJA (2026-09-25), no molde da loja do MTG Arena: abas
## embaixo (DESTAQUES, CRISTAIS, PACOTES, OFERTAS), cartões no meio, carteira em
## cima. Abre POR CIMA de qualquer tela (StoreScreen.open) e VOLTAR devolve o
## jogador pra onde ele estava — escolha de herói ou janela SKINS.
## ver docs/notas/ui__store__store_screen.md#cabecalho

const SELF_PATH := "res://scripts/ui/store/store_screen.gd"
const StorePages := preload("res://scripts/ui/store/store_pages.gd")
const StoreCards := preload("res://scripts/ui/store/store_cards.gd")
const StoreItems := preload("res://scripts/shop/store_items.gd")
const BundleCatalog := preload("res://scripts/shop/bundle_catalog.gd")
const DailyDeals := preload("res://scripts/shop/daily_deals.gd")
const BACKDROP := "res://ui/MenuBackdrop.tscn"
const ICON_DIR := "res://ui/mobile-ui/Textures/Buttons/Icons/Medium/"
## Acima das janelas da seleção de herói (e abaixo do painel de Opções).
const LAYER := 40
const TABS := [
	{"id": "destaques", "label": "DESTAQUES", "icon": "Star.png"},
	{"id": "cristais", "label": "CRISTAIS", "icon": "Crystal.png"},
	{"id": "pacotes", "label": "PACOTES", "icon": "Chest.png"},
	{"id": "ofertas", "label": "OFERTAS", "icon": "Timer.png"},
]
const MARGIN_H := 18
const MARGIN_V := 10
const TAB_H := 56.0
const BACK_SIZE := Vector2(150.0, 48.0)
const PLUS_SIZE := Vector2(52.0, 48.0)
## A nota "RENOVA EM" e a virada do dia são conferidas nesse ritmo, nunca por quadro.
const TICK_SECONDS := 30.0
const MUTED := Color(0.66, 0.62, 0.8)
const ERROR_COLOR := Color(1.0, 0.45, 0.45)

## Fechou (VOLTAR/ESC). Quem abriu repinta o que a compra mudou.
signal closed

var _tab := StorePages.FEATURED
var _strip: HBoxContainer
var _title: Label
var _note: Label
var _status: Label
var _wallet_holder: HBoxContainer
var _tabs := {}
var _detail: Control
var _built_day := -1

## Abre a LOJA por cima de `host`, já na aba `tab`. Devolve a tela (sinal `closed`).
static func open(host: Node, tab: String = "destaques") -> Control:
	var layer := CanvasLayer.new()
	layer.layer = LAYER
	host.add_child(layer)
	var screen = load(SELF_PATH).new()
	screen._tab = tab
	layer.add_child(screen)
	return screen

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var backdrop := load(BACKDROP) as PackedScene
	if backdrop != null:
		add_child(backdrop.instantiate())
	var dim := ColorRect.new()
	dim.color = Color(UIKit.INK, 0.72)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)

	var page := MarginContainer.new()
	page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side in ["left", "right"]:
		page.add_theme_constant_override("margin_" + side, MARGIN_H)
	for side in ["top", "bottom"]:
		page.add_theme_constant_override("margin_" + side, MARGIN_V)
	add_child(page)
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_theme_constant_override("separation", 8)
	page.add_child(col)
	col.add_child(_build_header())
	col.add_child(_build_rule())
	col.add_child(_build_title_row())
	_strip = HBoxContainer.new()
	_strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_strip.alignment = BoxContainer.ALIGNMENT_CENTER
	_strip.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_strip.add_theme_constant_override("separation", 12)
	col.add_child(_strip)
	_status = UIKit.pixel_label("", 18, UIKit.TINT_GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	_status.custom_minimum_size = Vector2(0.0, 22.0)
	col.add_child(_status)
	col.add_child(_build_tabs())

	var shop = Progression.shop
	shop.changed.connect(_on_shop_changed)
	shop.bought.connect(_on_bought)
	shop.failed.connect(_on_failed)
	Account.changed.connect(_refresh)
	shop.refresh()
	var timer := Timer.new()
	timer.wait_time = TICK_SECONDS
	timer.timeout.connect(_on_tick)
	add_child(timer)
	timer.start()
	show_tab(_tab)
	AudioManager.play_ui("Clique")

## ─────────────────────────────── MONTAGEM ───────────────────────────────

func _build_header() -> Control:
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 14)
	row.add_child(UIKit.pixel_pill_button("← VOLTAR", UIKit.TINT_IDLE, BACK_SIZE, 18, close))
	var title := UIKit.pixel_label("LOJA", 26, UIKit.TINT_GOLD)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(title)
	_wallet_holder = HBoxContainer.new()
	_wallet_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_wallet_holder.alignment = BoxContainer.ALIGNMENT_END
	_wallet_holder.add_theme_constant_override("separation", 10)
	row.add_child(_wallet_holder)
	var plus := UIKit.pixel_pill_button("+", UIKit.TINT_GOLD, PLUS_SIZE, 22, show_tab.bind(StorePages.CRYSTALS))
	for pair in [["normal", UIKit.PILL_NORMAL], ["hover", UIKit.PILL_HOVER],
			["pressed", UIKit.PILL_PRESSED], ["disabled", UIKit.PILL_DISABLED]]:
		var sb := UIKit.pill_style(UIKit.TINT_GOLD, PLUS_SIZE, int(pair[1]))
		sb.set_corner_radius_all(UIKit.BLOCK_CORNER)
		plus.add_theme_stylebox_override(str(pair[0]), sb)
	row.add_child(plus)
	return row

func _build_rule() -> Control:
	var rule := ColorRect.new()
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rule.custom_minimum_size = Vector2(0.0, 2.0)
	rule.color = Color(UIKit.TINT_IDLE, 0.28)
	return rule

func _build_title_row() -> Control:
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 12)
	_title = UIKit.pixel_label("", 22, UIKit.TINT_SELECTED)
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(_title)
	_note = UIKit.pixel_label("", 18, MUTED, HORIZONTAL_ALIGNMENT_RIGHT)
	row.add_child(_note)
	return row

func _build_tabs() -> Control:
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 12)
	for entry in TABS:
		var id := str(entry["id"])
		var button := RailButton.build({
			"text": str(entry["label"]), "icon_path": ICON_DIR + str(entry["icon"]),
			"size": Vector2(0.0, TAB_H), "font_size": 18, "icon_box": 30.0,
		})
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.pressed.connect(show_tab.bind(id))
		_tabs[id] = button
		row.add_child(button)
	return row

## ─────────────────────────────── ABAS ───────────────────────────────

func show_tab(tab: String) -> void:
	_tab = tab
	for id in _tabs:
		(_tabs[id] as RailButton).set_selected(str(id) == tab)
	_status.text = ""
	_refresh()

## Remonta a aba atual e a carteira (compra, preço novo, conta, virada do dia).
func _refresh() -> void:
	if _strip == null:
		return
	_built_day = DailyDeals.day_index()
	var content := StorePages.build(_tab, self)
	_title.text = UIKit.fold_accents(str(content.get("title", "")))
	_note.text = UIKit.fold_accents(str(content.get("note", "")))
	for child in _strip.get_children():
		_strip.remove_child(child)
		child.queue_free()
	for card in content.get("cards", []):
		_strip.add_child(card)
	_refresh_wallet()

func _refresh_wallet() -> void:
	for child in _wallet_holder.get_children():
		_wallet_holder.remove_child(child)
		child.queue_free()
	_wallet_holder.add_child(MetaCard.price_tag(Progression.crystals(), 22, UIKit.TINT_GOLD, "", true))

func _on_tick() -> void:
	if DailyDeals.day_index() != _built_day:
		_refresh()
	elif _tab == StorePages.DEALS:
		_note.text = UIKit.fold_accents("RENOVA EM %s" % DailyDeals.time_left_text())

## ─────────────────────────────── COMPRAS ───────────────────────────────

## Pacote de CRISTAIS: dinheiro de verdade, pela Play (ver crystal_shop.gd).
func buy_pack(product_id: String) -> void:
	if not Account.is_registered():
		_need_account()
		return
	_say("")
	Progression.shop.buy(product_id)

## PACOTE DE HERÓI: cristais. Um toque compra e equipa (igual à janela SKINS).
func buy_bundle(bundle: Dictionary) -> void:
	if BundleCatalog.owned(bundle):
		return
	var price := BundleCatalog.price_now(bundle)
	if Progression.crystals() < price:
		_short(price - Progression.crystals())
		return
	if Progression.buy_offer(BundleCatalog.deliverable(bundle), price, BundleCatalog.marker(bundle)):
		_close_detail()
		_done("PACOTE %s EQUIPADO!" % str(bundle.get("label", "")))
	else:
		AudioManager.play_ui("Erro")

## OFERTA DO DIA: cristais, com o desconto do dia.
func buy_deal(item: Dictionary) -> void:
	if StoreItems.owned(item):
		return
	var price := DailyDeals.price(item)
	if Progression.crystals() < price:
		_short(price - Progression.crystals())
		return
	if Progression.buy_offer([item], price):
		_done("%s EQUIPADA!" % StoreItems.label(item))
	else:
		AudioManager.play_ui("Erro")

func _done(message: String) -> void:
	AudioManager.play_ui("Sucesso")
	_refresh()
	_say(message, UIKit.TINT_GOLD)

## Faltou cristal: leva pra aba CRISTAIS dizendo quanto falta.
func _short(missing: int) -> void:
	AudioManager.play_ui("Erro")
	show_tab(StorePages.CRYSTALS)
	_say("FALTAM %d CRISTAIS" % missing, UIKit.TINT_GOLD)

## Compra de dinheiro exige conta: abre a tela de conta, como a ranqueada.
func _need_account() -> void:
	AudioManager.play_ui("Erro")
	_say("COMPRA PRECISA DE CONTA", UIKit.TINT_GOLD)
	if EmailPrompt.maybe_open(self, true) == null:
		GooglePrompt.maybe_open(self, true)

func _on_shop_changed() -> void:
	if _tab == StorePages.CRYSTALS or _tab == StorePages.FEATURED:
		_refresh()

func _on_bought(crystals: int) -> void:
	AudioManager.play_ui("Sucesso")
	_refresh()
	_say("+%d CRISTAIS" % crystals, UIKit.TINT_GOLD)

func _on_failed(reason: String) -> void:
	if reason == "":
		_say("")
		return
	if reason == "CONTA":
		_need_account()
		return
	AudioManager.play_ui("Erro")
	_say(reason, ERROR_COLOR)

func _say(text: String, color: Color = UIKit.TINT_GOLD) -> void:
	_status.text = UIKit.fold_accents(text)
	_status.add_theme_color_override("font_color", color)

## ─────────────────────────────── DETALHE ───────────────────────────────

## Tocar na arte de um pacote: o cartão largo com a lista inteira, por cima.
func open_bundle(bundle: Dictionary) -> void:
	_close_detail()
	_detail = Control.new()
	_detail.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_detail.mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.01, 0.05, 0.82)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed:
			_close_detail())
	_detail.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_detail.add_child(center)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 12)
	center.add_child(col)
	var card := StoreCards.bundle_wide(bundle, "PACOTE DE HERÓI", StorePages.bundle_badge(), buy_bundle.bind(bundle))
	card.custom_minimum_size.y = 330.0
	col.add_child(card)
	var close_row := CenterContainer.new()
	close_row.add_child(UIKit.pixel_pill_button("FECHAR", UIKit.TINT_IDLE, Vector2(190.0, 50.0), 18, _close_detail))
	col.add_child(close_row)
	add_child(_detail)
	AudioManager.play_ui("Clique")

func _close_detail() -> void:
	if _detail != null and is_instance_valid(_detail):
		_detail.queue_free()
	_detail = null

## ─────────────────────────────── SAIR ───────────────────────────────

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		if _detail != null and is_instance_valid(_detail):
			_close_detail()
		else:
			close()

func close() -> void:
	AudioManager.play_ui("Clique")
	closed.emit()
	var layer := get_parent()
	if layer is CanvasLayer:
		layer.queue_free()
	else:
		queue_free()

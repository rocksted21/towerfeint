extends RefCounted
## store_cards.gd — os CARTÕES da LOJA, um desenho só pra todas as abas: selo em
## cima, arte no meio, nome, e embaixo o preço (cristais ou dinheiro de verdade).
## REGRA ZERO do CLAUDE.md: nada abaixo de 17px — não cabe = texto mais curto.
## ver docs/notas/ui__store__store_cards.md#cabecalho

const StoreItems := preload("res://scripts/shop/store_items.gd")
const BundleCatalog := preload("res://scripts/shop/bundle_catalog.gd")
const ItemArt := preload("res://scripts/ui/store/store_item_art.gd")

const CARD_W := 246.0
const WIDE_W := 510.0
const PAD := 10
const GAP := 6
const ART_MIN_H := 96.0
const TITLE_FONT := 22
const BIG_FONT := 26
const BODY_FONT := 18
const BADGE_FONT := 17
const BUTTON_H := 50.0
const RIBBON_H := 32.0
const PANEL := Color(0.05, 0.04, 0.11, 0.94)
const MUTED := Color(0.66, 0.62, 0.8)
const STRIKE := Color(1.0, 0.38, 0.38)
const OWNED := Color("54c9ff")
const ICON_DIR := "res://ui/mobile-ui/Textures/Buttons/Icons/Medium/"
const KIND_ICONS := {"heroi": "Profile.png", "nucleo": "Shield.png", "torre": "Hammer.png", "aura": "Planet.png", "hino": "Star.png"}
## A cena do pacote largo: largura que sobra pra lista de conteúdo caber em 18px.
const WIDE_ART := Vector2(208.0, 190.0)

## ─────────────────────────────── CARTÕES ───────────────────────────────

## Pacote de CRISTAIS (dinheiro de verdade). `money` = texto do botão já decidido
## pela tela ("R$ 9,99", "..." ou o motivo de não vender), `enabled` se compra.
static func crystal_pack(pack: Dictionary, index: int, money: String, enabled: bool, highlight: bool, on_buy: Callable) -> Control:
	var card := _panel(CARD_W, UIKit.TINT_GOLD, highlight)
	var col := _column(card)
	col.add_child(_ribbon(str(pack.get("badge", "")), UIKit.TINT_GOLD))
	var art := ItemArt.crystal_pile(index, Vector2(CARD_W - PAD * 2, ART_MIN_H + 20.0))
	art.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(art)
	col.add_child(_text(str(int(pack.get("crystals", 0))), BIG_FONT, UIKit.TINT_GOLD))
	col.add_child(_text("CRISTAIS", BODY_FONT, MUTED))
	col.add_child(money_button(money, enabled, on_buy))
	return card

## Um item da janela SKINS em OFERTA DO DIA (preço cheio riscado ao lado).
static func deal(item: Dictionary, price: int, badge: String, on_buy: Callable) -> Control:
	var owned := StoreItems.owned(item)
	var tint := StoreItems.color(item)
	var card := _panel(CARD_W, tint, false)
	var col := _column(card)
	col.add_child(_ribbon("" if owned else badge, STRIKE))
	var art := ItemArt.deal_scene(item, Vector2(CARD_W - PAD * 2, ART_MIN_H))
	art.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(art)
	col.add_child(_text(StoreItems.label(item), TITLE_FONT, tint))
	col.add_child(_kind_line(item))
	col.add_child(_price_row(StoreItems.price(item), price, owned, on_buy))
	return card

## PACOTE DE HERÓI compacto (aba PACOTES). Tocar na arte abre o detalhe.
static func bundle_card(bundle: Dictionary, badge: String, on_buy: Callable, on_open: Callable) -> Control:
	var tint: Color = bundle.get("color", UIKit.TINT_GOLD)
	var owned := BundleCatalog.owned(bundle)
	var card := _panel(CARD_W, tint, false)
	var col := _column(card)
	col.add_child(_ribbon("" if owned else badge, STRIKE))
	var art := _tappable(_bundle_art(bundle, Vector2(CARD_W - PAD * 2, ART_MIN_H)), on_open)
	art.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(art)
	col.add_child(_text(str(bundle.get("label", "")), TITLE_FONT, tint))
	col.add_child(_text(ProgressionCatalog.hero_label(str(bundle.get("hero", ""))), BODY_FONT, MUTED))
	col.add_child(_icon_row(BundleCatalog.items(bundle)))
	col.add_child(_price_row(_missing_value(bundle), BundleCatalog.price_now(bundle), owned, on_buy))
	return card

## PACOTE DE HERÓI largo (DESTAQUES e o detalhe da aba PACOTES): a lista inteira.
static func bundle_wide(bundle: Dictionary, ribbon: String, badge: String, on_buy: Callable) -> Control:
	var tint: Color = bundle.get("color", UIKit.TINT_GOLD)
	var hero := str(bundle.get("hero", ""))
	var owned := BundleCatalog.owned(bundle)
	var card := _panel(WIDE_W, tint, not owned)
	var col := _column(card)
	col.add_child(_ribbon(ribbon, tint))
	var body := HBoxContainer.new()
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 12)
	col.add_child(body)
	var art := _bundle_art(bundle, WIDE_ART)
	art.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(art)
	var info := VBoxContainer.new()
	info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.alignment = BoxContainer.ALIGNMENT_CENTER
	info.add_theme_constant_override("separation", 4)
	body.add_child(info)
	info.add_child(_text(str(bundle.get("label", "")), BIG_FONT, tint, HORIZONTAL_ALIGNMENT_LEFT))
	info.add_child(_text(ProgressionCatalog.hero_label(hero), BODY_FONT, MUTED, HORIZONTAL_ALIGNMENT_LEFT))
	for line in _content_lines(bundle):
		info.add_child(line)
	var bottom := HBoxContainer.new()
	bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bottom.add_theme_constant_override("separation", 10)
	col.add_child(bottom)
	if not owned:
		bottom.add_child(_ribbon(badge, STRIKE))
	var filler := Control.new()
	filler.mouse_filter = Control.MOUSE_FILTER_IGNORE
	filler.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bottom.add_child(filler)
	var row := _price_row(_missing_value(bundle), BundleCatalog.price_now(bundle), owned, on_buy)
	row.custom_minimum_size.x = 300.0
	bottom.add_child(row)
	return card

## ─────────────────────────────── BOTÕES ───────────────────────────────

## Botão de DINHEIRO: o texto é o preço do Google ou o motivo de não vender.
static func money_button(text: String, enabled: bool, on_buy: Callable) -> Button:
	var nothing := func() -> void: pass
	var button := UIKit.pixel_pill_button(text, UIKit.TINT_GOLD, Vector2(0.0, BUTTON_H), BODY_FONT,
		on_buy if enabled else nothing)
	button.disabled = not enabled
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return button

## Botão de CRISTAIS: preço + cristal; COMPRADO quando já é dele.
static func crystal_button(price: int, owned: bool, on_buy: Callable) -> Button:
	var nothing := func() -> void: pass
	var button: Button
	if owned:
		button = UIKit.pixel_pill_button("COMPRADO", OWNED, Vector2(0.0, BUTTON_H), BODY_FONT, nothing)
		button.disabled = true
	else:
		button = UIKit.pixel_pill_button(str(price), UIKit.TINT_GOLD, Vector2(0.0, BUTTON_H), BODY_FONT, on_buy)
		button.icon = load(MetaCard.CRYSTAL_ICON) as Texture2D
		button.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.expand_icon = false
		button.add_theme_constant_override("icon_max_width", 26)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return button

## Preço cheio riscado + o botão de compra, lado a lado.
static func _price_row(full: int, price: int, owned: bool, on_buy: Callable) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 8)
	if not owned and full > price:
		row.add_child(struck(str(full)))
	row.add_child(crystal_button(price, owned, on_buy))
	return row

## Número riscado (o preço de antes).
static func struck(text: String) -> Label:
	var label := UIKit.pixel_label(text, BODY_FONT, MUTED, HORIZONTAL_ALIGNMENT_CENTER)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.draw.connect(func() -> void:
		var font := label.get_theme_font("font")
		var width := font.get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, BODY_FONT).x
		var x0 := (label.size.x - width) * 0.5
		var y := label.size.y * 0.5
		label.draw_line(Vector2(x0 - 3.0, y), Vector2(x0 + width + 3.0, y), STRIKE, 3.0))
	return label

## ─────────────────────────────── PEÇAS ───────────────────────────────

static func _panel(width: float, tint: Color, highlight: bool) -> PanelContainer:
	var card := PanelContainer.new()
	card.mouse_filter = Control.MOUSE_FILTER_PASS
	card.custom_minimum_size = Vector2(width, 0.0)
	card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var sb := StyleBoxFlat.new()
	sb.bg_color = PANEL
	sb.border_color = UIKit.TINT_GOLD if highlight else Color(tint, 0.6)
	sb.set_border_width_all(3 if highlight else 2)
	sb.set_corner_radius_all(UIKit.BLOCK_CORNER)
	if highlight:
		sb.shadow_color = Color(UIKit.TINT_GOLD, 0.45)
		sb.shadow_size = 12
	for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		sb.set_content_margin(side, PAD)
	card.add_theme_stylebox_override("panel", sb)
	return card

static func _column(card: PanelContainer) -> VBoxContainer:
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_theme_constant_override("separation", GAP)
	card.add_child(col)
	return col

## Selo do topo. Vazio ainda ocupa a altura: os cartões ficam alinhados.
static func _ribbon(text: String, tint: Color) -> Control:
	var holder := CenterContainer.new()
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.custom_minimum_size = Vector2(0.0, RIBBON_H)
	if text != "":
		holder.add_child(UIKit.chip(text, BADGE_FONT, Color.WHITE, tint, true))
	return holder

static func _text(text: String, size: int, color: Color, align: int = HORIZONTAL_ALIGNMENT_CENTER) -> Label:
	var label := UIKit.pixel_label(text, size, color, align)
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	label.clip_text = true
	return label

## Ícone do tipo + nome do herói ("[martelo] ZARAK") — oferta do dia.
static func _kind_line(item: Dictionary) -> Control:
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 8)
	row.add_child(_kind_icon(str(item.get("kind", "")), 24.0, 1.0))
	row.add_child(UIKit.pixel_label(ProgressionCatalog.hero_label(str(item.get("hero", ""))), BODY_FONT, MUTED))
	return row

## A fileira de ícones do que vem no pacote (hino ainda EM BREVE sai apagado).
static func _icon_row(items: Array) -> Control:
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 10)
	for item in items:
		row.add_child(_kind_icon(str(item.get("kind", "")), 28.0, 0.35 if StoreItems.soon(item) else 1.0))
	return row

## A lista do pacote largo por TIPO (2026-09-25, pedido dele): o nome da skin do
## herói ("GELO"), NÚCLEO, TORRE/TORRES, e o que ainda vem (AURA, HINO).
static func _content_lines(bundle: Dictionary) -> Array:
	var lines := []
	var towers := []
	for item in BundleCatalog.items(bundle):
		var kind := str(item.get("kind", ""))
		if kind == StoreItems.TOWER:
			towers.append(item)
		elif kind == StoreItems.HERO:
			lines.append(_content_line(kind, StoreItems.label(item), [item]))
		elif kind == StoreItems.CORE:
			lines.append(_content_line(kind, "NÚCLEO", [item]))
	if not towers.is_empty():
		lines.append(_content_line(StoreItems.TOWER, "TORRES" if towers.size() > 1 else "TORRE", towers))
	for item in BundleCatalog.items(bundle):
		if StoreItems.soon(item):
			lines.append(_content_line(str(item.get("kind", "")),
				"%s EM BREVE" % StoreItems.kind_label(item), [item]))
	return lines

## Uma linha: ícone do tipo + nome; tudo já seu = azul com o check; EM BREVE apagado.
static func _content_line(kind: String, text: String, items: Array) -> Control:
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 8)
	var soon := false
	var owned := true
	for item in items:
		soon = soon or StoreItems.soon(item)
		owned = owned and StoreItems.owned(item)
	owned = owned and not soon
	var icon: TextureRect = UIKit.pixel_icon(ICON_DIR + "Accept.png", 24.0) if owned else _kind_icon(kind, 24.0, 0.45 if soon else 1.0)
	row.add_child(icon)
	var color: Color = OWNED if owned else (MUTED if soon else Color.WHITE)
	var label := UIKit.pixel_label(text, BODY_FONT, color)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(label)
	return row

static func _kind_icon(kind: String, box: float, alpha: float) -> TextureRect:
	var icon := UIKit.pixel_icon(ICON_DIR + str(KIND_ICONS.get(kind, "Star.png")), box)
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	icon.modulate.a = alpha
	return icon

## A arte vira botão (sem pintura) — tocar abre o detalhe do pacote.
static func _tappable(art: Control, on_pressed: Callable) -> Control:
	var tap := UIKit.ghost_button(art.custom_minimum_size)
	tap.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tap.pressed.connect(on_pressed)
	art.mouse_filter = Control.MOUSE_FILTER_PASS
	art.add_child(tap)
	return art

## O que o jogador ainda NÃO tem, a preço de janela SKINS (o riscado do pacote).
static func _missing_value(bundle: Dictionary) -> int:
	var total := 0
	for item in BundleCatalog.deliverable(bundle):
		if not StoreItems.owned(item):
			total += StoreItems.price(item)
	return total

static func _hero_skin_id(bundle: Dictionary) -> String:
	return str(_first_of(bundle, StoreItems.HERO).get("id", "padrao"))

## A cena do pacote: núcleo atrás à esquerda, a 1ª torre atrás à direita, herói na frente.
static func _bundle_art(bundle: Dictionary, box: Vector2) -> Control:
	return ItemArt.bundle_scene(str(bundle.get("hero", "")), _hero_skin_id(bundle),
		str(_first_of(bundle, StoreItems.CORE).get("id", "")), _first_of(bundle, StoreItems.TOWER), box)

static func _first_of(bundle: Dictionary, kind: String) -> Dictionary:
	for item in BundleCatalog.items(bundle):
		if str(item.get("kind", "")) == kind:
			return item
	return {}

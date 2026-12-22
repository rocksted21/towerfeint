extends RefCounted
class_name SeasonLayout
## Desenho da tela TEMPORADA: relógio, onde você está, o que já garantiu e
## quem está na frente. ver docs/notas/ui__season_screen.md#cabecalho

const PAGE_MARGIN := 18
const GAP := 12
const PANEL := Color("0d0a26")
const PANEL_ME := Color("1c1540")
const MUTED := Color("a9a2c2")
const ROW_HEIGHT := 52.0

static func build(root: Control, on: Dictionary) -> Dictionary:
	var refs := {}
	var page := MarginContainer.new()
	page.set_anchors_preset(Control.PRESET_FULL_RECT)
	for lado in ["left", "right", "top", "bottom"]:
		page.add_theme_constant_override("margin_" + lado, PAGE_MARGIN)
	root.add_child(page)

	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	ScrollKit.thicken_v_scrollbar(scroll)
	page.add_child(scroll)

	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation", GAP)
	scroll.add_child(column)

	column.add_child(_head(on))
	column.add_child(_clock())
	column.add_child(_me())
	column.add_child(UIKit.pixel_label("PREMIO PELO SEU PICO", 20, UIKit.TINT_SELECTED, HORIZONTAL_ALIGNMENT_CENTER))
	column.add_child(_prizes())
	column.add_child(UIKit.pixel_label("TOP 3", 20, UIKit.TINT_SELECTED, HORIZONTAL_ALIGNMENT_CENTER))
	refs["top"] = VBoxContainer.new()
	refs["top"].add_theme_constant_override("separation", 6)
	column.add_child(refs["top"])
	return refs

static func _head(on: Dictionary) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	row.add_child(UIKit.pixel_pill_button("← VOLTAR", UIKit.TINT_IDLE, Vector2(136, 50), 18, on.get("back", Callable())))
	var title := UIKit.pixel_label(RankedSeason.label(), 26, UIKit.TINT_GOLD)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(title)
	return row

## O relógio é a primeira coisa da tela: temporada é prazo, e prazo é o que
## faz voltar. ver docs/notas/ui__season_screen.md#relogio
static func _clock() -> Control:
	var box := _panel()
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 2)
	box.add_child(col)
	var urgente := RankedSeason.urgent()
	col.add_child(UIKit.pixel_label(RankedSeason.days_text(), 34,
		UIKit.TINT_GOLD if urgente else Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER))
	col.add_child(UIKit.pixel_label("DEPOIS TODO MUNDO CAI 600", 17, MUTED, HORIZONTAL_ALIGNMENT_CENTER))
	return box

## Faixa, pontos e o quanto falta pro próximo degrau — o "quase lá".
## ver docs/notas/ui__season_screen.md#quase-la
static func _me() -> Control:
	var box := _panel(PANEL_ME)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	box.add_child(col)

	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", 12)
	var faixa := UIKit.pixel_label(Ranking.tier_name(), 30, UIKit.TINT_GOLD)
	faixa.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	linha.add_child(faixa)
	linha.add_child(UIKit.pixel_label("%d PTS" % Ranking.points, 24, Color.WHITE, HORIZONTAL_ALIGNMENT_RIGHT))
	col.add_child(linha)

	var alvo := Ranking.next_tier_points()
	if alvo > 0:
		var piso := Ranking.tier_floor()
		var vao := maxi(1, alvo - piso)
		col.add_child(UIKit.bar(clampf(float(Ranking.points - piso) / float(vao), 0.0, 1.0), 14.0))
		col.add_child(UIKit.pixel_label("+%d PTS PRA %s" % [alvo - Ranking.points, Ranking.tier_label(Ranking.tier_index() + 1)],
			18, UIKit.TINT_SELECTED, HORIZONTAL_ALIGNMENT_CENTER))
	else:
		col.add_child(UIKit.pixel_label("NO TOPO DA ESCADA", 18, UIKit.TINT_SELECTED, HORIZONTAL_ALIGNMENT_CENTER))

	var derrotas := maxi(0, Ranking.season_matches - Ranking.season_wins)
	col.add_child(UIKit.pixel_label("PICO %d   %dV %dD" % [Ranking.peak, Ranking.season_wins, derrotas],
		18, MUTED, HORIZONTAL_ALIGNMENT_CENTER))
	return box

## A tabela de prêmios. Tudo até o PICO já é dele — é o ponto da tela inteira.
## ver docs/notas/ui__season_screen.md#garantido
static func _prizes() -> Control:
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	var pico := Ranking.tier_index(Ranking.peak)
	for i in range(Ranking.tier_count()):
		var ganho := i <= pico and Ranking.season_matches > 0
		var box := _panel(PANEL_ME if ganho else PANEL, UIKit.TINT_GOLD if ganho else UIKit.TINT_IDLE)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		box.add_child(row)
		var nome := UIKit.pixel_label(Ranking.tier_label(i), 20, Color.WHITE if ganho else MUTED)
		nome.custom_minimum_size.x = 140
		nome.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		row.add_child(nome)
		var preco := MetaCard.price_tag(RankedSeason.prize_for_tier(i), 20,
			UIKit.TINT_GOLD if ganho else MUTED)
		preco.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(preco)
		if ganho:
			row.add_child(UIKit.chip("SEU", 17, UIKit.TINT_GOLD, UIKit.TINT_GOLD, true))
		col.add_child(box)
	return col

## Cada linha do pódio. `entry` vem do Ranking.top_received.
static func top_row(entry: Dictionary) -> Control:
	var me := bool(entry.get("me", false))
	var box := _panel(PANEL_ME if me else PANEL, UIKit.TINT_GOLD if me else UIKit.TINT_IDLE)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	box.add_child(row)
	var pos := UIKit.pixel_label("#%d" % int(entry.get("rank", 0)), 20, UIKit.TINT_GOLD)
	pos.custom_minimum_size.x = 70
	pos.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(pos)
	var nome := UIKit.pixel_label(str(entry.get("name", "???")).to_upper(), 20, Color.WHITE)
	nome.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nome.clip_text = true
	nome.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(nome)
	var pts := UIKit.pixel_label("%d" % int(entry.get("points", 0)), 20, UIKit.TINT_GOLD, HORIZONTAL_ALIGNMENT_RIGHT)
	pts.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(pts)
	return box

static func note(text: String) -> Control:
	return UIKit.pixel_label(text, 18, MUTED, HORIZONTAL_ALIGNMENT_CENTER)

static func _panel(fundo: Color = PANEL, borda: Color = UIKit.TINT_IDLE) -> PanelContainer:
	var box := PanelContainer.new()
	box.custom_minimum_size = Vector2(0, ROW_HEIGHT)
	var style := StyleBoxFlat.new()
	style.bg_color = fundo
	style.border_color = Color(borda, 0.55)
	style.set_border_width_all(2)
	style.set_corner_radius_all(UIKit.BLOCK_CORNER)
	style.content_margin_left = 14
	style.content_margin_right = 14
	style.content_margin_top = 10
	style.content_margin_bottom = 10
	box.add_theme_stylebox_override("panel", style)
	return box

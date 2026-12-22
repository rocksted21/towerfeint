extends Control
## ranking_screen.gd — tela RANKING (botão no ONLINE, debaixo das salas): minha linha fixa no
## topo e a lista do LootLocker embaixo. Dados: autoload Ranking.
## ver docs/notas/ranking__ranking.md#tela

const PANEL := Color("0d0a26")
const PANEL_ME := Color("1c1540")
const MUTED := Color("a9a2c2")
const GAIN := Color("7dff9a")
const LOSS := Color("ff7a7a")
const ROW_HEIGHT := 54.0

var _mine: Control
var _list: VBoxContainer
var _status: Label

func _ready() -> void:
	MusicManager.preparar_menu()
	MusicManager.play("Menu")
	var page := MarginContainer.new()
	page.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side in ["margin_left", "margin_right"]:
		page.add_theme_constant_override(side, 18)
	for side in ["margin_top", "margin_bottom"]:
		page.add_theme_constant_override(side, 14)
	add_child(page)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	page.add_child(column)
	column.add_child(_header())
	# O PICO aparece aqui porque é ele que paga o prêmio da virada, não o
	# ponto de agora. ver docs/notas/ranking__season.md#pico
	Ranking.refresh_season()
	column.add_child(_season_line())

	_mine = VBoxContainer.new()
	column.add_child(_mine)

	_status = UIKit.pixel_label("CARREGANDO", 18, MUTED, HORIZONTAL_ALIGNMENT_CENTER)
	column.add_child(_status)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	ScrollKit.thicken_v_scrollbar(scroll)
	column.add_child(scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 6)
	scroll.add_child(_list)

	Ranking.changed.connect(_refresh_mine)
	Ranking.top_received.connect(_on_top_received)
	_refresh_mine()
	Ranking.request_top()

func _header() -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	row.add_child(UIKit.pixel_pill_button("← VOLTAR", UIKit.TINT_IDLE, Vector2(136, 50), 18, _on_back_pressed))
	var title := UIKit.label("RANKING", 28, UIKit.TINT_GOLD)
	title.add_theme_font_override("font", GameLogo.pixel_font())
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(title)
	return row

## Uma linha só: qual temporada, qual o pico, e o aviso de virada quando ele
## existir. Sem contagem, a segunda metade nem aparece.
func _season_line() -> Control:
	var texto := "%s   PICO %d" % [RankedSeason.label(), Ranking.peak]
	var contagem := RankedSeason.days_text()
	var label := UIKit.pixel_label(texto, 18, MUTED, HORIZONTAL_ALIGNMENT_CENTER)
	if contagem.is_empty():
		return label
	var coluna := VBoxContainer.new()
	coluna.add_theme_constant_override("separation", 4)
	coluna.add_child(label)
	coluna.add_child(UIKit.pixel_label(contagem, 18,
		UIKit.TINT_GOLD if RankedSeason.urgent() else MUTED, HORIZONTAL_ALIGNMENT_CENTER))
	return coluna

func _refresh_mine() -> void:
	for child in _mine.get_children():
		child.queue_free()
	var name_text := PlayerProfile.player_name if not PlayerProfile.player_name.is_empty() else "VOCE"
	_mine.add_child(_row({"rank": Ranking.rank, "name": name_text,
		"level": Progression.account_level(), "points": Ranking.points,
		"wins": Ranking.wins, "losses": Ranking.losses, "me": true}))

func _on_top_received(entries: Array) -> void:
	for child in _list.get_children():
		child.queue_free()
	if entries.is_empty():
		_status.text = RankingEmptyText.para_lista()
		_status.visible = true
		return
	_status.visible = false
	for entry in entries:
		_list.add_child(_row(entry))

func _row(entry: Dictionary) -> Control:
	var me := bool(entry.get("me", false))
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(0, ROW_HEIGHT)
	var style := StyleBoxFlat.new()
	style.bg_color = PANEL_ME if me else PANEL
	style.border_color = Color(UIKit.TINT_GOLD if me else UIKit.TINT_IDLE, 0.55)
	style.set_border_width_all(2 if me else 1)
	style.set_corner_radius_all(UIKit.BLOCK_CORNER)
	style.content_margin_left = 14
	style.content_margin_right = 14
	panel.add_theme_stylebox_override("panel", style)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	panel.add_child(row)
	var rank := int(entry.get("rank", 0))
	var rank_label := UIKit.pixel_label(("#%d" % rank) if rank > 0 else "-", 20, UIKit.TINT_GOLD if me else MUTED)
	rank_label.custom_minimum_size.x = 90
	rank_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(rank_label)
	var name_label := UIKit.pixel_label(str(entry.get("name", "???")).to_upper(), 20, Color.WHITE)
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_label.clip_text = true
	name_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(name_label)
	var level := int(entry.get("level", 0))
	if level > 0:
		var level_label := UIKit.pixel_label("NV%d" % level, 18, UIKit.TINT_SELECTED)
		level_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		row.add_child(level_label)
	var wins_label := UIKit.pixel_label("%dV" % int(entry.get("wins", 0)), 18, GAIN)
	wins_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(wins_label)
	var losses_label := UIKit.pixel_label("%dD" % int(entry.get("losses", 0)), 18, LOSS)
	losses_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(losses_label)
	var points_label := UIKit.pixel_label("%d" % int(entry.get("points", 0)), 22, UIKit.TINT_GOLD, HORIZONTAL_ALIGNMENT_RIGHT)
	points_label.custom_minimum_size.x = 120
	points_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(points_label)
	return panel

func _on_back_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/ui/Lobby.tscn")

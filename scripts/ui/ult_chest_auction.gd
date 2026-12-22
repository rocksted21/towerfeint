extends Panel
class_name UltChestAuction
## ult_chest_auction.gd — a janela do LEILÃO DO BAÚ (ver scripts/events/ult_chest.gd).
## Abre com o combate PARADO por trás: cada um ajusta o próprio lance (secreto) e
## aperta OK, ou a barra embaixo do OK zera e valem os lances da tela. Quem fecha
## é a confirmação dupla de sempre (MatchUIModals, kind "ult_chest").
## ver docs/notas/events__ult_chest.md#leilao

const GameLogo := preload("res://scripts/ui/kit/game_logo.gd")
const UIKit := preload("res://scripts/ui/kit/ui_kit.gd")
## O cifrão dourado dos botões do dock (VENDER), ao lado do ouro de cada um.
const GOLD_ICON_PATH := "res://ui/icones/botoes_ui/acao_vender.png"
const PANEL_RECT := Rect2(130.0, 22.0, 700.0, 500.0)
const STEP_SIZE := Vector2(140.0, 64.0)
const OK_SIZE := Vector2(300.0, 64.0)
const ICON_SIZE := 56.0
const GOLD_ICON_SIZE := 40.0
const TIMER_BAR_HEIGHT := 10.0

var game: Node2D
var _bid_label: Label
var _mine_label: Label
var _rival_label: Label
var _shown_bid := -1
var _shown_gold := Vector2i(-99999, -99999)


static func build(match_node: Node2D, tuning: UltChestTuning) -> UltChestAuction:
	var panel := UltChestAuction.new()
	panel.game = match_node
	panel.name = "UltChestAuction"
	panel.visible = false
	panel.position = PANEL_RECT.position
	panel.size = PANEL_RECT.size
	panel.z_index = 30
	var sibling: Panel = match_node.contest_intro_modal
	var style: StyleBox = sibling.get_theme_stylebox("panel") if sibling != null else null
	if style != null:
		panel.add_theme_stylebox_override("panel", style)
	panel._make(tuning)
	match_node.hud.add_child(panel)
	return panel


func _make(tuning: UltChestTuning) -> void:
	var w: float = PANEL_RECT.size.x
	var title := UIKit.pixel_label(tuning.auction_title, tuning.auction_title_size, game.GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	title.position = Vector2(0.0, 16.0)
	title.size = Vector2(w, 44.0)
	add_child(title)
	# A REGRA, sempre à vista (era o modal "O Perdedor recebe o Gold que o outro apostou!!").
	var rule := UIKit.pixel_label(tuning.auction_rule_text, tuning.auction_caption_size, Color("fff5e6"), HORIZONTAL_ALIGNMENT_CENTER)
	rule.position = Vector2(0.0, 68.0)
	rule.size = Vector2(w, 32.0)
	add_child(rule)
	# O OURO DOS DOIS, com o cifrão do dock: sem isso não dá pra apostar.
	var mine_color: Color = game.BLUE if game._local_build_team() == "blue" else game.RED
	var rival_color: Color = game.RED if game._local_build_team() == "blue" else game.BLUE
	_mine_label = _gold_row(tuning, 0.0, mine_color.lerp(Color.WHITE, 0.3))
	_rival_label = _gold_row(tuning, w * 0.5, rival_color.lerp(Color.WHITE, 0.3))
	# O baú fechado, a mesma arte do tabuleiro.
	var sheet := load(UltChestNode.SHEET_PATH) as Texture2D
	if sheet != null:
		var atlas := AtlasTexture.new()
		atlas.atlas = sheet
		atlas.region = Rect2(float(tuning.chest_column * UltChestNode.CELL), 0.0, float(UltChestNode.CELL), float(UltChestNode.CELL))
		var icon := TextureRect.new()
		icon.texture = atlas
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		icon.position = Vector2((w - ICON_SIZE) * 0.5, 158.0)
		icon.size = Vector2(ICON_SIZE, ICON_SIZE)
		add_child(icon)
	var caption := UIKit.pixel_label("SEU LANCE", tuning.auction_caption_size, Color("fff5e6"), HORIZONTAL_ALIGNMENT_CENTER)
	caption.position = Vector2(0.0, 222.0)
	caption.size = Vector2(w, 32.0)
	add_child(caption)
	_bid_label = UIKit.pixel_label("0", tuning.auction_bid_size, game.GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	_bid_label.position = Vector2(0.0, 256.0)
	_bid_label.size = Vector2(w, 64.0)
	add_child(_bid_label)
	var steps := [-10, -5, 5, 10]
	var row_w: float = STEP_SIZE.x * steps.size() + 12.0 * (steps.size() - 1)
	var x: float = (w - row_w) * 0.5
	for amount in steps:
		var b := Button.new()
		b.text = ("+%d" % amount) if amount > 0 else ("%d" % amount)
		b.focus_mode = Control.FOCUS_NONE
		b.position = Vector2(x, 330.0)
		b.size = STEP_SIZE
		UIKit.pixel_button_font(b, tuning.auction_button_size)
		b.pressed.connect(_on_step.bind(int(amount)))
		add_child(b)
		x += STEP_SIZE.x + 12.0
	# "OkButton": contrato com MatchUIModals._update_dual_confirm_ok_button
	# (ele escreve OK / AGUARDANDO... e desliga depois do meu OK).
	var ok := Button.new()
	ok.name = "OkButton"
	ok.text = "OK"
	ok.focus_mode = Control.FOCUS_NONE
	ok.position = Vector2((w - OK_SIZE.x) * 0.5, 408.0)
	ok.size = OK_SIZE
	UIKit.pixel_button_font(ok, 32)
	ok.pressed.connect(_on_ok)
	add_child(ok)
	# TimerBarBg/TimerBarFill: contrato com MatchUIModals._update_dual_confirm_timer,
	# que acha a barra pelo nome e encolhe o Fill até o prazo (auction_seconds).
	var bar_w: float = w - 48.0
	var bar_bg := ColorRect.new()
	bar_bg.name = "TimerBarBg"
	bar_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar_bg.position = Vector2(24.0, 480.0)
	bar_bg.size = Vector2(bar_w, TIMER_BAR_HEIGHT)
	bar_bg.color = Color(0.12, 0.09, 0.18, 1.0)
	add_child(bar_bg)
	var bar_fill := ColorRect.new()
	bar_fill.name = "TimerBarFill"
	bar_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar_fill.position = Vector2(24.0, 480.0)
	bar_fill.size = Vector2(bar_w, TIMER_BAR_HEIGHT)
	bar_fill.color = game.GOLD
	add_child(bar_fill)


## Metade da fileira do ouro: cifrão + "VOCÊ: N" (ou "RIVAL: N"), centralizados.
func _gold_row(tuning: UltChestTuning, left: float, color: Color) -> Label:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 8)
	row.position = Vector2(left, 108.0)
	row.size = Vector2(PANEL_RECT.size.x * 0.5, GOLD_ICON_SIZE)
	var icon := TextureRect.new()
	icon.texture = load(GOLD_ICON_PATH) as Texture2D
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.custom_minimum_size = Vector2(GOLD_ICON_SIZE, GOLD_ICON_SIZE)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(icon)
	var label := UIKit.pixel_label("", tuning.auction_gold_size, color, HORIZONTAL_ALIGNMENT_LEFT)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(label)
	add_child(row)
	return label


func _on_step(amount: int) -> void:
	if game.ult_chest != null:
		game.ult_chest.adjust_local_bid(amount)


func _on_ok() -> void:
	game.match_ui._confirm_dual_ok("ult_chest", self)


## Só mexe no texto quando o número muda (regra 2 do CLAUDE.md).
func _process(_delta: float) -> void:
	if not visible or game == null:
		return
	var team: String = game._local_build_team()
	var bid: int = game.blue_contest_bid if team == "blue" else game.red_contest_bid
	if bid != _shown_bid:
		_shown_bid = bid
		_bid_label.text = "%d" % bid
	var gold := Vector2i(int(game.blue_gold), int(game.red_gold)) if team == "blue" else Vector2i(int(game.red_gold), int(game.blue_gold))
	if gold != _shown_gold:
		_shown_gold = gold
		_mine_label.text = UIKit.fold_accents("VOCÊ: %d" % gold.x)
		_rival_label.text = "RIVAL: %d" % gold.y

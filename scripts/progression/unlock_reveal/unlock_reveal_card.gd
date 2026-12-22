extends RefCounted
class_name UnlockRevealCard
## unlock_reveal_card.gd — um cartão da janela de DESBLOQUEIO: ícone grande,
## nome na fonte do jogo e a linha de "onde apareceu" (ProgressionCatalog).

const CARD_H := 84.0
const ICON_BOX := 60.0
const TITLE_SIZE := 20
const BODY_SIZE := 20
const BODY_COLOR := Color(0.9, 0.88, 0.98)
const BG := Color(0.10, 0.075, 0.18, 0.98)

## `null` quando o id não tem nome (save de outra versão) — quem chama pula.
static func build(unlock_id: String) -> Control:
	var title := ProgressionCatalog.label_of(unlock_id)
	if title == "":
		return null
	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(0, CARD_H)
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_theme_stylebox_override("panel", _style())

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	card.add_child(row)
	var icon := _icon(unlock_id)
	if icon != null:
		row.add_child(icon)

	var col := VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 4)
	row.add_child(col)
	var name_label := UIKit.pixel_label(title, TITLE_SIZE, UIKit.TINT_GOLD)
	name_label.custom_minimum_size = Vector2(60, 0)
	name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	col.add_child(name_label)
	var where := ProgressionCatalog.where_of(unlock_id)
	if where != "":
		var line := UIKit.label(where, BODY_SIZE, BODY_COLOR)
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		line.custom_minimum_size = Vector2(80, 0)
		col.add_child(line)
	return card

static func _style() -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = BG
	sb.border_color = UIKit.TINT_GOLD
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(UIKit.BLOCK_CORNER)
	sb.shadow_color = Color(UIKit.TINT_GOLD, 0.3)
	sb.shadow_size = 8
	sb.content_margin_left = 14.0
	sb.content_margin_right = 16.0
	sb.content_margin_top = 10.0
	sb.content_margin_bottom = 10.0
	return sb

## Variante mostra a arte da torre; o resto usa o ícone da página do BUILDS
## (mesmo da trilha), pintado de ouro.
static func _icon(unlock_id: String) -> Control:
	var parts := unlock_id.split(":")
	var path := ""
	var painted := false
	match str(parts[0]):
		ProgressionCatalog.KIND_VARIANT:
			if parts.size() >= 3:
				path = ProgressionCatalog.variant_icon_path(str(parts[1]), str(parts[2]))
				if path == "":
					path = ProgressionCatalog.archetype_hero_icon_path(str(parts[1]), str(MatchConfig.player_hero))
				painted = true
		ProgressionCatalog.KIND_ULTIMATE:
			path = LoadoutRail.ICON_DIR + "Lightning.png"
		ProgressionCatalog.KIND_ANTHEM:
			path = LoadoutRail.ICON_DIR + "Bulls.png"
		ProgressionCatalog.KIND_EMOTE:
			path = LoadoutRail.ICON_DIR + "Chat.png"
		ProgressionCatalog.KIND_HERO:
			path = LoadoutRail.ICON_DIR + "Profile.png"
		ProgressionCatalog.KIND_EVENT:
			path = LoadoutRail.ICON_DIR + "Cup.png"
	if path == "" or not ResourceLoader.exists(path):
		return null
	var holder := CenterContainer.new()
	holder.custom_minimum_size = Vector2(ICON_BOX, ICON_BOX)
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var art := UIKit.pixel_icon(path, ICON_BOX)
	if not painted:
		art.material = UIKit.tint_material(UIKit.TINT_GOLD, 0.15)
	holder.add_child(art)
	return holder

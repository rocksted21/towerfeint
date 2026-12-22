extends RefCounted
class_name HeroTile
## hero_tile.gd — UM retrato pequeno da FILEIRA de heróis (2026-09-22). No
## redesenho "palco + fileira" o card grande virou o palco (hero_stage.gd) e
## a lista virou esta peça, que só ESCOLHE — nada de BUILDS/SKINS aqui.
## ver docs/notas/ui__hero_select__hero_tile.md#cabecalho

## 3 por linha, 2 linhas: 3×160 + 2×12 de vão = 504 de fileira, que cabe ao
## lado do palco (340) nos 960 da tela.
const TILE_SIZE := Vector2(160, 144)
## Buraco do medalhão = 72% do quadro -> ~72px de sprite (o card antigo dava 95).
const PORTRAIT_BOX := 100.0
const NAME_FONT_SIZE := 16
const REST := Color(0.72, 0.7, 0.78, 1.0)

## Trancado continua TOCÁVEL (diferente do card antigo): o toque leva a
## silhueta pro palco, que é onde a META de abrir aparece.
static func build(hero_id: String, on_pressed: Callable) -> Button:
	var tint: Color = HeroUltimates.color_for(hero_id)
	var locked: bool = HeroCardLock.is_locked(hero_id)
	var button := UIKit.ghost_button(TILE_SIZE)
	button.set_meta("hero_id", hero_id)
	button.pressed.connect(on_pressed.bind(hero_id))

	var frame := UIKit.card(tint, TILE_SIZE)
	frame.set_anchors_preset(Control.PRESET_FULL_RECT)
	button.add_child(frame)
	UIKit.wire_interaction(button, frame, tint)

	var ring := UIKit.selection_ring(UIKit.TINT_SELECTED, TILE_SIZE)
	ring.name = "SelectionRing"
	ring.set_anchors_preset(Control.PRESET_FULL_RECT)
	ring.visible = false
	button.add_child(ring)

	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.set_anchors_preset(Control.PRESET_FULL_RECT)
	column.offset_left = 8
	column.offset_top = 8
	column.offset_right = -8
	column.offset_bottom = -8
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 4)
	button.add_child(column)

	var preview := HeroSelectCard.build_preview(hero_id)
	if HeroCardLock.hides_face(hero_id):
		preview.modulate = HeroCardLock.SILHOUETTE
	var portrait_row := CenterContainer.new()
	portrait_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	portrait_row.add_child(UIKit.portrait(null, PORTRAIT_BOX, tint, preview))
	column.add_child(portrait_row)

	var name_text := HeroCardLock.HIDDEN_NAME if HeroCardLock.hides_face(hero_id) \
		else str(MatchConfig.HERO_DISPLAY_NAMES.get(hero_id, hero_id)).to_upper()
	var name_label := UIKit.pixel_label(name_text, NAME_FONT_SIZE, tint, HORIZONTAL_ALIGNMENT_CENTER)
	var name_row := Control.new()
	name_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	name_row.custom_minimum_size = name_label.get_combined_minimum_size()
	column.add_child(name_row)
	name_row.add_child(name_label)
	name_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	name_label.offset_top = -3
	name_label.offset_bottom = -3

	set_selected(button, false)
	return button

## O pontinho de "tem coisa nova no BUILDS deste herói" (ver NewDot).
static func set_new(tile: Button, value: bool) -> void:
	if tile != null:
		NewDot.attach(tile, value)

## Aro + luz no escolhido; o resto recua (trancado recua mais fundo).
static func set_selected(tile: Button, selected: bool) -> void:
	var ring := tile.get_node_or_null("SelectionRing") as Control
	if ring != null:
		ring.visible = selected
	var locked: bool = HeroCardLock.is_locked(str(tile.get_meta("hero_id", "")))
	var rest := Color.WHITE if selected else (HeroCardLock.REST if locked else REST)
	tile.modulate = rest
	tile.set_meta("_kit_rest_modulate", rest)
	UIKit.set_selected_glow(tile, selected)

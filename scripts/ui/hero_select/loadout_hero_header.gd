extends HBoxContainer
class_name LoadoutHeroHeader
## loadout_hero_header.gd — o topo da janela de LOADOUT: retrato + nome do
## herói + a tag dele (2026-09-08).
## ver docs/notas/ui__hero_select__loadout_hero_header.md#cabecalho

const PORTRAIT_BOX := 72.0
## Mesmo corpo do título da tela de herói (ver hero_select._style_title): a janela…
## ver docs/notas/ui__hero_select__loadout_hero_header.md#name-font-size
const NAME_FONT_SIZE := 26
const FLAVOR_FONT_SIZE := 18
const FLAVOR_WIDTH := 420.0

var _portrait_holder: CenterContainer
var _name: Label
var _flavor: Label

func _ready() -> void:
	add_theme_constant_override("separation", 16)
	alignment = BoxContainer.ALIGNMENT_BEGIN
	custom_minimum_size = Vector2(0.0, PORTRAIT_BOX)

	_portrait_holder = CenterContainer.new()
	_portrait_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_portrait_holder)

	_name = UIKit.label("", NAME_FONT_SIZE, UIKit.TINT_SELECTED)
	_name.add_theme_font_override("font", GameLogo.pixel_font())
	_name.add_theme_constant_override("outline_size", 6)
	_name.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(_name)

	# Sabor do herói: onde ficava a tag, colado à direita, até 3 linhas, fonte do jogo.
	_flavor = UIKit.label("", FLAVOR_FONT_SIZE, Color(1, 0.95, 0.86), HORIZONTAL_ALIGNMENT_RIGHT)
	_flavor.add_theme_font_override("font", GameLogo.pixel_font())
	_flavor.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_flavor.max_lines_visible = 3
	_flavor.custom_minimum_size = Vector2(FLAVOR_WIDTH, 0.0)
	_flavor.size_flags_horizontal = Control.SIZE_SHRINK_END
	_flavor.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	add_child(_flavor)

## Redesenha o cabeçalho pro herói dado.
## ver docs/notas/ui__hero_select__loadout_hero_header.md#show-hero
func show_hero(hero_id: String) -> void:
	if _name == null:
		return
	var tint: Color = HeroUltimates.color_for(hero_id)
	_name.text = str(MatchConfig.HERO_DISPLAY_NAMES.get(hero_id, hero_id)).to_upper()
	_name.add_theme_color_override("font_color", tint)
	_swap(_portrait_holder, UIKit.portrait(null, PORTRAIT_BOX, tint, HeroSelectCard.build_preview(hero_id)))
	_flavor.text = HeroFlavor.text(hero_id)

func _swap(holder: CenterContainer, node: Control) -> void:
	for child in holder.get_children():
		holder.remove_child(child)
		child.queue_free()
	if node != null:
		holder.add_child(node)

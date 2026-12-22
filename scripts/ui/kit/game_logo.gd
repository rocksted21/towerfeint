extends RefCounted
class_name GameLogo
## game_logo.gd — a marca do jogo ("Sigilo Pixel", 2026-09-02). Saiu de dentro
## de title_screen.gd pra não inchar aquele arquivo e pra poder nascer em
## qualquer outra tela que precisar dela (splash, loading) sem repetir código.
## ver docs/notas/ui__kit__game_logo.md#cabecalho

const ICON_PATH := "res://ui/logo/tower_feint_icon_16.png"
const FONT_PATH := "res://ui/fonts/PressStart2P-Regular.ttf"

static var _font: FontFile = null

static func release_cache() -> void:
	_font = null

## Pública (2026-09-02): outras telas (hero_select, codex) também usam essa fonte nos…
## ver docs/notas/ui__kit__game_logo.md#pixel-font
static func pixel_font() -> FontFile:
	if _font == null:
		_font = load(FONT_PATH) as FontFile
	return _font

## Monta a marca inteira: ícone (nearest-neighbor, sem borrar pixel) + as duas…
## ver docs/notas/ui__kit__game_logo.md#build
static func build(icon_box: float = 84.0, font_size: int = 26) -> Control:
	var column := VBoxContainer.new()
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 10)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var icon_holder := CenterContainer.new()
	icon_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var icon := TextureRect.new()
	icon.texture = load(ICON_PATH) as Texture2D
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.custom_minimum_size = Vector2(icon_box, icon_box)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon_holder.add_child(icon)
	column.add_child(icon_holder)

	var words := VBoxContainer.new()
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	words.add_theme_constant_override("separation", 6)
	words.add_child(_word("TOWER", font_size, UIKit.TINT_IDLE))
	words.add_child(_word("FEINT", font_size, UIKit.TINT_SELECTED))
	column.add_child(words)

	return column

static func _word(text: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_override("font", pixel_font())
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	# Contorno mais grosso que o normal (Press Start 2P é bem fina em traço,
	# some no fundo escuro sem isto — mesmo motivo do outline em UIKit.label).
	label.add_theme_constant_override("outline_size", 6)
	label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.95))
	return label

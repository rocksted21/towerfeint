extends RefCounted
class_name VerbBarCaption
## verb_bar_caption.gd — a LEGENDA DO TIPO acima da barra (2026-09-25).
## Sem a dock os nomes das torres sumiram da tela: o anel só mostra ícone e
## ninguém sabia o que cada uma faz. A frase sai de TUNING.tower_captions —
## por arquétipo no CONSTRUIR, e "capture" pra Forja no CAPTURAR. Espelha a
## frase de baixo (mesmo corpo, mesma folga, tela inteira centralizada); a
## palavra entre *asteriscos* sai na cor de destaque.
## Só UI local: roda no host e no cliente pelo mesmo MatchUIHud._update_ui.
## ver docs/notas/ui__verb_bar.md#legenda-do-tipo
const TUNING: TouchAimTuning = preload("res://tuning/touch_aim_tuning.tres")
const UIKit := preload("res://scripts/ui/kit/ui_kit.gd")
const GameLogo := preload("res://scripts/ui/kit/game_logo.gd")

var label: RichTextLabel = null


func build(hud: Node) -> void:
	label = RichTextLabel.new()
	label.name = "VerbBarCaption"
	label.bbcode_enabled = true
	label.scroll_active = false
	label.autowrap_mode = TextServer.AUTOWRAP_OFF
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_override("normal_font", GameLogo.pixel_font())
	label.add_theme_font_size_override("normal_font_size", TUNING.hint_font_size)
	label.add_theme_color_override("default_color", TUNING.caption_color)
	label.add_theme_constant_override("outline_size", 6)
	label.add_theme_color_override("font_outline_color", Color("17151a"))
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.z_index = 20
	label.visible = false
	hud.add_child(label)


## Frase já traduzida e sem acento (ainda com os *asteriscos*); vazia = nada.
static func text_for(state: Dictionary) -> String:
	var key: String = str(state.get("slot", "")) if str(state.get("mode", "")) == "build" else str(state.get("verb", ""))
	return UIKit.fold_accents(Lang.t(str(TUNING.tower_captions.get(key, ""))))


func show_text(text: String) -> void:
	var hex: String = TUNING.caption_highlight_color.to_html(false)
	var parts: PackedStringArray = text.replace("[", "[lb]").split("*")
	var out := ""
	for i in parts.size():
		out += ("[color=#%s]%s[/color]" % [hex, parts[i]]) if i % 2 == 1 else parts[i]
	label.text = out
	label.visible = text != ""


## Espelho da frase de baixo: tela inteira, mesma folga acima do botão.
func place_above(bar_top: float, view_w: float) -> void:
	var h: float = float(TUNING.hint_font_size) + 16.0
	label.size = Vector2(view_w, h)
	label.position = Vector2(0.0, bar_top - h - TUNING.hint_gap)


## Topo da legenda quando visível (o aviso SEM ESPAÇO pendura acima dela).
func top_or(fallback: float) -> float:
	return label.position.y if label != null and label.visible else fallback

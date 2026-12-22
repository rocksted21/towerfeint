extends VBoxContainer
class_name OptionsMenuPage
## options_menu_page.gd — a PRIMEIRA tela das Opções: uma coluna de blocos
## grandes (SOM / VIDA / DEBUG), as duas chaves soltas de TELA, e embaixo as
## duas ações da partida.
## Cada bloco abre a sua sub-tela (ver options_layout.gd), que volta pra cá.

const ICON_DIR := "res://ui/mobile-ui/Textures/Buttons/Icons/Medium/"
const ITEM_H := 64.0
const FONT_SIZE := 22
const ICON_BOX := 34.0
## Clareia a arte do pack ao retingir — ver _repaint_icons.
const ICON_BOOST := 2.1
const ACTION_SIZE := Vector2(0.0, 56.0)
const ACTION_FONT_SIZE := 16

signal picked(page_id: String)
signal restart_pressed()
signal exit_pressed()
signal force_turn_pressed()

## `exit_label` é o botão que devolve pra seleção de personagens — existe nos
## dois modos, e no online o clique passa pela pergunta de DESISTIR (ver
## options_screen._on_back_pressed). Vazio esconde o botão.
static func build(show_restart: bool, exit_label: String, show_force_turn: bool = false) -> OptionsMenuPage:
	var page := OptionsMenuPage.new()
	page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	page.add_theme_constant_override("separation", 10)

	# A ordem da tela: SOM, a chave solta TELA CHEIA e o resto das páginas.
	# CELULAR FRACO foi pra página VISUAL em 2026-09-17 (limpar o menu).
	for entry in OptionsPages.pages():
		var id := str(entry.get("id", ""))
		var button := RailButton.build({
			"text": str(entry.get("label", "")),
			"icon_path": ICON_DIR + str(entry.get("icon", "")),
			"tint": UIKit.TINT_IDLE,
			"size": Vector2(0.0, ITEM_H),
			"font_size": FONT_SIZE,
			"icon_box": ICON_BOX,
			"pad_h": 16.0,
		})
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.pressed.connect(page.picked.emit.bind(id))
		page.add_child(button)
		if id == "som":
			page.add_child(OptionsPages.fullscreen_row())

	# As ações lado a lado: são palavras curtas, e empilhadas empurravam a
	# última pra fora do painel.
	var actions := HBoxContainer.new()
	actions.mouse_filter = Control.MOUSE_FILTER_IGNORE
	actions.add_theme_constant_override("separation", 10)
	page.add_child(actions)

	# REINICIAR não existe em partida ONLINE: recarregar a cena aqui é 100%
	# local e deixaria o outro lado numa partida que não existe mais.
	if show_restart:
		var restart := UIKit.pixel_pill_button("REINICIAR", UIKit.TINT_IDLE, ACTION_SIZE, ACTION_FONT_SIZE, page.restart_pressed.emit)
		restart.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		actions.add_child(restart)

	if show_force_turn:
		var force_turn := UIKit.pixel_pill_button("FORCAR TURNO", UIKit.TINT_GOLD, ACTION_SIZE, ACTION_FONT_SIZE, page.force_turn_pressed.emit)
		force_turn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		actions.add_child(force_turn)

	if exit_label != "":
		var exit_button := UIKit.pixel_pill_button(exit_label, UIKit.TINT_GOLD, ACTION_SIZE, ACTION_FONT_SIZE, page.exit_pressed.emit)
		exit_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		actions.add_child(exit_button)
	return page

## Ícone do pack RETINGIDO NA IMAGEM (ver OptionIcon): o shader de tinta do
## kit não pinta nesta janela — o material está no nó, com os parâmetros
## certos, e a arte continua saindo no vermelho cru do pack (medido
## 2026-09-09). Aqui a cor já vem na textura, sem material nenhum.
func _ready() -> void:
	_repaint_icons(self)

func _repaint_icons(node: Node) -> void:
	for child in node.get_children():
		if child is TextureRect and child.material is ShaderMaterial:
			var texture_rect := child as TextureRect
			var tint: Color = (child.material as ShaderMaterial).get_shader_parameter("tint")
			texture_rect.material = null
			# boost alto de propósito: a arte do pack é escura e, retingida no
			# roxo, sumia no painel ("tá muito escuro" — usuário, 2026-09-09).
			texture_rect.texture = OptionIcon.tinted(
				texture_rect.texture.resource_path, tint, ICON_BOX * 2.0, ICON_BOOST)
		_repaint_icons(child)

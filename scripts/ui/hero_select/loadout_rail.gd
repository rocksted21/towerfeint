extends VBoxContainer
class_name LoadoutRail
## loadout_rail.gd — a TRILHA de categorias da janela de LOADOUT: a coluna da
## esquerda com TROPAS / TORRES / ULTIMATES / HINO / EMOTES (2026-09-08).
## ver docs/notas/ui__hero_select__loadout_rail.md#cabecalho

## Ícones: todos do MESMO conjunto de linha do pack de UI…
## ver docs/notas/ui__hero_select__loadout_rail.md#icon-dir
const ICON_DIR := "res://ui/mobile-ui/Textures/Buttons/Icons/Medium/"
## A ordem é a da tela. TROPAS primeiro porque é a única categoria que muda
## como a partida é JOGADA (ver o cabeçalho de tower_loadout_row.gd).
const CATEGORIES := [
	# "Layout" é uma grade de 4 quadrados — os 4 arquétipos, que é exatamente
	# o que a categoria abre.
	{"id": "tropas", "label": "TROPAS", "icon": "Layout.png"},
	# "Tune" são sliders: a categoria é o ajuste da TORRE em si (alcance,
	# cadência, alvo).
	{"id": "torres", "label": "TORRES", "icon": "Tune.png"},
	{"id": "ultimates", "label": "ULTIMATES", "icon": "Lightning.png"},
	# "Bulls" são círculos concêntricos — o mais perto de uma onda de som que
	# existe no pack (não há nota musical em pack nenhum do projeto).
	{"id": "hino", "label": "HINO", "icon": "Bulls.png"},
	{"id": "emotes", "label": "EMOTES", "icon": "Chat.png"},
]

const ITEM_SIZE := Vector2(206.0, 54.0)
## 14 na fonte do jogo (quadrada) tem a MESMA mancha que os 19 da
## proporcional de antes — ver UIKit.pixel_label. "ULTIMATES" é o rótulo mais
## comprido e é ele quem define o teto aqui.
const FONT_SIZE := 14
const ICON_BOX := 32.0

signal picked(category_id: String)

var _buttons := {}
## As categorias DESTA trilha. Nasce com CATEGORIES (a janela de BUILDS); a
## janela SKINS passa a lista dela por `with_categories` (2026-09-19).
var _categories: Array = CATEGORIES

## Uma trilha com outra lista de categorias (mesmo formato de CATEGORIES:
## id / label / icon). Chamar ANTES de entrar na árvore.
static func with_categories(categories: Array) -> LoadoutRail:
	var rail := LoadoutRail.new()
	rail._categories = categories
	return rail

func categories() -> Array:
	return _categories

func _ready() -> void:
	add_theme_constant_override("separation", 8)
	custom_minimum_size = Vector2(ITEM_SIZE.x, 0.0)
	for entry in _categories:
		var id := str(entry.get("id", ""))
		var button := RailButton.build({
			"text": str(entry.get("label", "")),
			"icon_path": ICON_DIR + str(entry.get("icon", "")),
			"tint": UIKit.TINT_IDLE,
			"size": ITEM_SIZE,
			"font_size": FONT_SIZE,
			"icon_box": ICON_BOX,
			"pad_h": 14.0,
		})
		button.pressed.connect(_on_pressed.bind(id))
		add_child(button)
		_buttons[id] = button

func _on_pressed(id: String) -> void:
	picked.emit(id)

## Acende SÓ a categoria dada. Quem manda no estado é o dono da janela (ver
## LoadoutModal._show_category) — a trilha não decide sozinha, senão o botão
## acenderia antes de o conteúdo do outro lado existir.
func set_current(id: String) -> void:
	for key in _buttons:
		(_buttons[key] as RailButton).set_selected(str(key) == id)

## Categoria sem nada a mostrar (herói que só tem o hino padrão, por exemplo)
## some da trilha inteira, em vez de virar um botão que abre pro vazio.
func set_available(id: String, value: bool) -> void:
	var button := _buttons.get(id) as RailButton
	if button != null:
		button.visible = value

## O pontinho de NOVIDADE no canto do botão (ver NewDot). Quem calcula é o
## dono da janela (LoadoutModal._refresh_news) — a trilha só acende.
func set_new(id: String, value: bool) -> void:
	var button := _buttons.get(id) as RailButton
	if button != null:
		NewDot.attach(button, value)

func is_available(id: String) -> bool:
	var button := _buttons.get(id) as RailButton
	return button != null and button.visible

## A primeira categoria visível, na ordem da tela. Serve de rede quando a
## categoria escolhida some (o jogador estava em HINO e trocou pra um herói
## que não tem segundo hino).
func first_available() -> String:
	for entry in _categories:
		var id := str(entry.get("id", ""))
		if is_available(id):
			return id
	return ""

extends Control
class_name OptionsLayout
## options_layout.gd — o DESENHO da janela de Opções (2026-09-09), no mesmo
## padrão da janela de BUILDS: fundo escurecido, painel de canto redondo,
## cabeçalho com o nome da tela, fio, e o conteúdo embaixo.
##
## A diferença pra BUILDS é a navegação: aqui não há trilha fixa, e sim
## PÁGINAS — o menu abre uma sub-tela e a sub-tela volta pelo VOLTAR. Foi
## pedido do usuário pra caber MENOS coisa por tela e a fonte/o botão poderem
## ser maiores (o painel antigo empilhava 11 linhas de fonte 13).
##
## Quem cuida do comportamento (pausa, rede, reiniciar, desistir) é
## scripts/ui/options_screen.gd — esta peça só desenha e avisa.

## Menor que o de BUILDS (900×496): esta janela mostra 4 linhas por vez.
const PANEL_SIZE := Vector2(560.0, 500.0)
const PANEL_BG := Color(0.055, 0.042, 0.10, 0.985)
const PAD_H := 22.0
const PAD_V := 18.0
## Pixel: 18 aqui já é o corpo de uns 26 da fonte padrão.
const TITLE_FONT_SIZE := 18
const CLOSE_SIZE := Vector2(48.0, 48.0)
const BACK_SIZE := Vector2(200.0, 52.0)
const SWAP_FADE := 0.13
const THEME_PATH := "res://themes/arcane_feint_theme.tres"

signal restart_pressed()
signal exit_pressed()
signal close_pressed()
signal force_turn_pressed()

var _title: Label
var _host: MarginContainer
var _back_row: CenterContainer
var _menu: OptionsMenuPage
var _swap_tween: Tween

static func build(show_restart: bool, exit_label: String, show_force_turn: bool = false) -> OptionsLayout:
	var root := OptionsLayout.new()
	root._assemble(show_restart, exit_label, show_force_turn)
	return root

func _assemble(show_restart: bool, exit_label: String, show_force_turn: bool) -> void:
	# set_anchors_and_offsets_preset (e não set_anchors_preset): sem os offsets
	# o Control nasce com tamanho zero e o CenterContainer centraliza no canto.
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	# A FONTE DO JOGO (2026-09-09, cobrança do usuário olhando o print): esta
	# janela é um CanvasLayer solto, não filha de uma cena com tema — sem esta
	# linha tudo aqui dentro saía na fonte padrão do Godot. O tema desce por
	# herança pra todo rótulo, botão e slider da janela.
	theme = load(THEME_PATH) as Theme

	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.01, 0.05, 0.90)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(center)

	var panel := Control.new()
	panel.custom_minimum_size = PANEL_SIZE
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	center.add_child(panel)
	panel.add_child(_frame())

	var content := VBoxContainer.new()
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	content.offset_left = PAD_H
	content.offset_top = PAD_V
	content.offset_right = -PAD_H
	content.offset_bottom = -PAD_V
	content.add_theme_constant_override("separation", 12)
	panel.add_child(content)

	content.add_child(_header())
	content.add_child(_rule())

	var scroll := ScrollContainer.new()
	scroll.mouse_filter = Control.MOUSE_FILTER_PASS
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	content.add_child(scroll)

	_host = MarginContainer.new()
	_host.mouse_filter = Control.MOUSE_FILTER_PASS
	_host.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_host.size_flags_vertical = Control.SIZE_EXPAND_FILL
	# Folga pra barra de rolagem não passar por cima da chave On/Off.
	_host.add_theme_constant_override("margin_right", 10)
	scroll.add_child(_host)
	TouchDragScroll.attach(scroll, self)

	_back_row = CenterContainer.new()
	_back_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# "<" e não "←": a PressStart2P não tem a seta e ela sairia como tofu no
	# celular (ver feedback_no_unicode_symbols_in_pixel_font).
	_back_row.add_child(UIKit.pixel_pill_button("< VOLTAR", UIKit.TINT_IDLE, BACK_SIZE, 14, show_menu))
	content.add_child(_back_row)

	_menu = OptionsMenuPage.build(show_restart, exit_label, show_force_turn)
	_menu.picked.connect(_open_page)
	_menu.restart_pressed.connect(restart_pressed.emit)
	_menu.exit_pressed.connect(exit_pressed.emit)
	_menu.force_turn_pressed.connect(force_turn_pressed.emit)
	show_menu()

## O menu raiz. Também é pra onde o VOLTAR de uma sub-tela devolve.
func show_menu() -> void:
	_title.text = UIKit.fold_accents("OPÇÕES")
	_back_row.visible = false
	_swap(_menu)

func _open_page(id: String) -> void:
	for entry in OptionsPages.pages():
		if str(entry.get("id", "")) == id:
			_title.text = UIKit.fold_accents(str(entry.get("label", "")))
	_back_row.visible = true
	_swap(OptionsPages.build(id))

## Troca o conteúdo da janela com um esmaecer curto — sem ele a tela pisca e
## parece que nada mudou (a queixa que matou a sanfona do loadout).
## O menu é REAPROVEITADO (nunca liberado); as sub-telas são descartáveis.
##
## O ESMAECER SÓ EXISTE COM O NÓ NA ÁRVORE (bug 2026-09-09, com print: a janela
## abria VAZIA dentro da partida — só título e fio). A primeira troca acontece
## no _assemble, antes de a janela ser adicionada: ali `create_tween()` não
## nasce, e o `modulate.a = 0` que já tinha sido escrito ficava pra sempre,
## engolindo o conteúdo. Fora da árvore a troca é seca.
func _swap(node: Control) -> void:
	for child in _host.get_children():
		_host.remove_child(child)
		if child != _menu:
			child.queue_free()
	_host.add_child(node)
	if _swap_tween != null and _swap_tween.is_valid():
		_swap_tween.kill()
	if not is_inside_tree():
		_host.modulate.a = 1.0
		return
	_host.modulate.a = 0.0
	_swap_tween = create_tween()
	# A partida fica PAUSADA com este menu aberto (ver options_screen): sem
	# ALWAYS o esmaecer nunca roda e o conteúdo fica invisível.
	_swap_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	# E com o menu aberto DENTRO de um congelamento (Engine.time_scale = 0,
	# fase de decisão/evento) o delta do tween é zero: o esmaecer nunca anda e
	# a sub-tela fica invisível — "os botões do DEBUG sumiram" (2026-09-10).
	_swap_tween.set_ignore_time_scale(true)
	_swap_tween.tween_property(_host, "modulate:a", 1.0, SWAP_FADE)

## Nome da tela à esquerda, o X à direita.
func _header() -> Control:
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 10)
	# A JANELA INTEIRA EM PIXEL (2026-09-12, pedido do usuário: "coloque todas
	# as letras do menu de opções na fonte do jogo"). Antes era só o título.
	# Continua de fora só a NOTA de rodapé das sub-telas (OptionsPages._note),
	# que é frase corrida — é onde a fonte proporcional ganha, e a REGRA ZERO
	# não é violada porque ninguém precisa ler a nota pra usar a tela.
	_title = UIKit.pixel_label("OPÇÕES", TITLE_FONT_SIZE, UIKit.TINT_SELECTED)
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(_title)
	var close := UIKit.pixel_pill_button("X", UIKit.TINT_IDLE, CLOSE_SIZE, 18, close_pressed.emit)
	close.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(close)
	return row

## A mesma moldura opaca da janela de BUILDS (ver loadout_modal._build_frame).
func _frame() -> Control:
	var frame := Panel.new()
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var sb := StyleBoxFlat.new()
	sb.bg_color = PANEL_BG
	sb.border_color = Color(UIKit.TINT_IDLE.r, UIKit.TINT_IDLE.g, UIKit.TINT_IDLE.b, 0.75)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(20)
	sb.shadow_color = Color(0, 0, 0, 0.55)
	sb.shadow_size = 16
	frame.add_theme_stylebox_override("panel", sb)
	return frame

## O fio entre o cabeçalho e a página.
func _rule() -> Control:
	var rule := Panel.new()
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rule.custom_minimum_size = Vector2(0.0, 2.0)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(UIKit.TINT_IDLE.r, UIKit.TINT_IDLE.g, UIKit.TINT_IDLE.b, 0.28)
	sb.set_corner_radius_all(1)
	rule.add_theme_stylebox_override("panel", sb)
	return rule

## O menu vive fora da árvore enquanto uma sub-tela está aberta — liberar
## explicitamente, senão ele vaza ao fechar a janela.
func _exit_tree() -> void:
	if _menu != null and is_instance_valid(_menu) and _menu.get_parent() == null:
		_menu.queue_free()

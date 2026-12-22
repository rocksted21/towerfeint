extends Button
class_name LangFlagButton
## lang_flag_button.gd — bandeirinha do idioma no canto da tela de título.
## Mostra a língua ATUAL; um toque troca PT <-> EN e grava (Lang.set_language).
## Desenhada em pixel no _draw (emoji de bandeira vira tofu na fonte pixel).
## Discreta de propósito: meio apagada, acende no toque/hover.
## ver docs/notas/ui__lang__lang_flag_button.md#cabecalho

const NOME := "LangFlag"
## Grade da bandeira em "pixels de arte" e o tamanho de cada um na tela.
const GRID := Vector2i(16, 11)
const CELL := 3.0
const PAD := 8.0
const IDLE_ALPHA := 0.75
const OUTLINE := Color(0.035, 0.025, 0.085)

static func attach(root: Control) -> void:
	if root == null or root.get_node_or_null(NOME) != null:
		return
	var b := LangFlagButton.new()
	b.name = NOME
	root.add_child(b)
	b.set_anchors_preset(Control.PRESET_TOP_LEFT, true)
	b.position = Vector2(14.0, 14.0)

func _ready() -> void:
	var box := Vector2(GRID) * CELL + Vector2(PAD, PAD) * 2.0
	custom_minimum_size = box
	size = box
	pivot_offset = box / 2.0
	focus_mode = Control.FOCUS_NONE
	flat = true
	for s in ["normal", "hover", "pressed", "focus", "disabled"]:
		add_theme_stylebox_override(s, StyleBoxEmpty.new())
	UISound.wire_button(self, "Selecionar")
	modulate.a = IDLE_ALPHA
	pressed.connect(_on_pressed)
	mouse_entered.connect(func() -> void: modulate.a = 1.0)
	mouse_exited.connect(func() -> void: modulate.a = IDLE_ALPHA)

func _on_pressed() -> void:
	Lang.set_language(Lang.PT if Lang.is_english() else Lang.EN)
	var tw := create_tween()
	scale = Vector2(0.85, 0.85)
	tw.tween_property(self, "scale", Vector2.ONE, 0.12)
	queue_redraw()

func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED:
		queue_redraw()

func _draw() -> void:
	var o := Vector2(PAD, PAD)
	# Contorno de 1 pixel de arte na cor tinta do fundo.
	draw_rect(Rect2(o - Vector2(CELL, CELL), (Vector2(GRID) + Vector2(2, 2)) * CELL), OUTLINE)
	if Lang.is_english():
		_draw_us(o)
	else:
		_draw_br(o)

func _px(o: Vector2, x: int, y: int, c: Color, w: int = 1, h: int = 1) -> void:
	draw_rect(Rect2(o + Vector2(x, y) * CELL, Vector2(w, h) * CELL), c)

## Brasil: verde, losango amarelo, círculo azul com faixa branca.
func _draw_br(o: Vector2) -> void:
	var green := Color("1f9e4a")
	var yellow := Color("ffd23f")
	var blue := Color("233f9e")
	var white := Color("f4f1ea")
	_px(o, 0, 0, green, GRID.x, GRID.y)
	# Losango: meia-largura por linha, centro em x=8, linhas 1..9.
	var half := [2, 4, 6, 7, 7, 7, 6, 4, 2]
	for i in half.size():
		var hw: int = half[i]
		_px(o, 8 - hw, 1 + i, yellow, hw * 2, 1)
	# Círculo 6x5 no meio.
	_px(o, 6, 3, blue, 4, 1)
	_px(o, 5, 4, blue, 6, 3)
	_px(o, 6, 7, blue, 4, 1)
	# Faixa branca atravessando.
	_px(o, 5, 5, white, 2, 1)
	_px(o, 7, 5, white, 4, 1)

## EUA: 11 listras (vermelha nas pontas) e cantão azul 7x6 com estrelas em xadrez.
func _draw_us(o: Vector2) -> void:
	var blue := Color("233f9e")
	var red := Color("d8303a")
	var white := Color("f4f1ea")
	for y in GRID.y:
		_px(o, 0, y, red if y % 2 == 0 else white, GRID.x, 1)
	_px(o, 0, 0, blue, 7, 6)
	for star in [Vector2i(1, 1), Vector2i(3, 1), Vector2i(5, 1), Vector2i(2, 2), Vector2i(4, 2),
			Vector2i(1, 3), Vector2i(3, 3), Vector2i(5, 3), Vector2i(2, 4), Vector2i(4, 4)]:
		_px(o, star.x, star.y, white)

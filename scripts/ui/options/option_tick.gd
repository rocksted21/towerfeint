extends Control
class_name OptionTick
## option_tick.gd — a CAIXINHA DE TIQUE das Opções (2026-09-12): um quadrado
## vazio quando desligado, um "V" ciano desenhado dentro quando ligado.
##
## Substituiu o chip LIGADO/DESLIGADO que a linha usava antes (pedido do
## usuário: "remova o botão ligado/desligado da TELA CHEIA, coloca esse
## tique"). Ganho real: a palavra comprida sumiu e sobrou largura pro rótulo,
## que agora é PIXEL (mais largo por letra) — e o estado continua legível de
## longe, que era a queixa original contra a chave On/Off do pack.
##
## O "V" é DESENHADO em _draw(), não é o caractere ✓: a PressStart2P não tem
## glifo de símbolo e no celular ele sairia como tofu (ver
## feedback_no_unicode_symbols_in_pixel_font). Nada de fonte aqui.

const BOX := 44.0
const BORDER := 3.0
## Grossura do traço do "V" — combina com o traço do pixel da fonte.
const STROKE := 6.0

var _on := false

static func build(value: bool) -> OptionTick:
	var tick := OptionTick.new()
	tick.custom_minimum_size = Vector2(BOX, BOX)
	tick.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	tick.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tick._on = value
	return tick

func set_on(value: bool) -> void:
	if _on == value:
		return
	_on = value
	queue_redraw()

func _draw() -> void:
	var box := Rect2(Vector2.ZERO, Vector2(BOX, BOX))
	var tint: Color = UIKit.TINT_SELECTED if _on else UIKit.TINT_IDLE
	# Miolo escuro sempre: a caixa tem que se ler como um vazio a ser
	# preenchido, senão o estado ligado vira "os dois estão acesos".
	draw_rect(box, Color(0.06, 0.05, 0.12, 0.92), true)
	draw_rect(box.grow(-BORDER * 0.5), tint, false, BORDER)
	if not _on:
		return
	# O "V" em duas pernas, em fração da caixa pra acompanhar BOX.
	var a := Vector2(BOX * 0.24, BOX * 0.52)
	var b := Vector2(BOX * 0.43, BOX * 0.72)
	var c := Vector2(BOX * 0.78, BOX * 0.28)
	draw_line(a, b, Color.WHITE, STROKE)
	draw_line(b, c, Color.WHITE, STROKE)

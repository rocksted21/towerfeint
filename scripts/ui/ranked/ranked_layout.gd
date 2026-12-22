extends RefCounted
class_name RankedLayout
## Desenho da tela da FILA: estado grande, relógio grande, um botão. Texto
## mínimo — quem está esperando não lê, olha.

const PAGE_MARGIN := 18
const GAP := 14

static func build(root: Control, on: Dictionary) -> Dictionary:
	var refs := {}
	var page := MarginContainer.new()
	page.set_anchors_preset(Control.PRESET_FULL_RECT)
	for lado in ["left", "right", "top", "bottom"]:
		page.add_theme_constant_override("margin_" + lado, PAGE_MARGIN)
	root.add_child(page)

	var column := VBoxContainer.new()
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", GAP)
	page.add_child(column)

	column.add_child(_centro(UIKit.pixel_label("RANQUEADA", 30, UIKit.TINT_GOLD)))
	refs["points"] = _centro(UIKit.pixel_label("", 20, UIKit.TINT_IDLE))
	column.add_child(refs["points"])
	# Qual temporada é, e — só nos últimos dias — quanto falta pra ela virar.
	# ver docs/notas/ranking__season.md#contagem
	refs["season"] = _centro(UIKit.pixel_label("", 18, UIKit.TINT_IDLE))
	column.add_child(refs["season"])
	refs["countdown"] = _centro(UIKit.pixel_label("", 18, UIKit.TINT_GOLD))
	refs["countdown"].visible = false
	column.add_child(refs["countdown"])

	var espaco := Control.new()
	espaco.custom_minimum_size = Vector2(0, 18)
	column.add_child(espaco)

	refs["state"] = _centro(UIKit.pixel_label("PROCURANDO", 34, UIKit.TINT_SELECTED))
	column.add_child(refs["state"])
	refs["clock"] = _centro(UIKit.pixel_label("0:00", 44, UIKit.TINT_IDLE))
	column.add_child(refs["clock"])
	refs["rival"] = _centro(UIKit.pixel_label("", 22, UIKit.TINT_GOLD))
	column.add_child(refs["rival"])
	# Estado da conexão, miúdo. É o que permite entender "não achou ninguém"
	# num celular, onde não existe console.
	refs["rede"] = _centro(UIKit.pixel_label("", 20, UIKit.TINT_IDLE))
	column.add_child(refs["rede"])

	var espaco2 := Control.new()
	espaco2.custom_minimum_size = Vector2(0, 24)
	column.add_child(espaco2)

	var cancelar := UIKit.pixel_pill_button("CANCELAR", UIKit.TINT_LOCKED, Vector2(0, 62), 24,
		on.get("cancel", Callable()))
	cancelar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	refs["cancel"] = cancelar
	column.add_child(cancelar)
	return refs

static func set_state(refs: Dictionary, text: String, cor: Color) -> void:
	var label: Label = refs.get("state")
	if is_instance_valid(label):
		label.text = text
		label.add_theme_color_override("font_color", cor)

static func set_clock(refs: Dictionary, segundos: float) -> void:
	var label: Label = refs.get("clock")
	if is_instance_valid(label):
		label.text = "%d:%02d" % [int(segundos) / 60, int(segundos) % 60]

## Sem símbolo entre os dois: acento e sinal grafico viram tofu na fonte pixel.
static func set_points(refs: Dictionary, faixa: String, pontos: int) -> void:
	var label: Label = refs.get("points")
	if is_instance_valid(label):
		label.text = ("%s   %d PTS" % [faixa, pontos]) if not faixa.is_empty() else ("%d PTS" % pontos)

## As duas linhas da temporada. `contagem` vazia some; `urgente` pinta de
## dourado a reta final. ver docs/notas/ranking__season.md#contagem
static func set_season(refs: Dictionary, nome: String, contagem: String, urgente: bool = false) -> void:
	var label: Label = refs.get("season")
	if is_instance_valid(label):
		label.text = nome
	var aviso: Label = refs.get("countdown")
	if is_instance_valid(aviso):
		aviso.text = contagem
		aviso.add_theme_color_override("font_color", UIKit.TINT_GOLD if urgente else UIKit.TINT_IDLE)
		aviso.visible = not contagem.is_empty()

static func set_rede(refs: Dictionary, texto: String) -> void:
	var label: Label = refs.get("rede")
	if is_instance_valid(label):
		label.text = texto

static func set_rival(refs: Dictionary, nome: String) -> void:
	var label: Label = refs.get("rival")
	if is_instance_valid(label):
		label.text = nome.to_upper()

## O rótulo ocupa a largura toda e se centra sozinho — sem isso ele encosta na
## esquerda e o relógio "pula" a cada dígito que entra.
static func _centro(label: Label) -> Label:
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return label

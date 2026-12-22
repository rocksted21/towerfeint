extends Control
class_name LoadingPanel
## loading_panel.gd — o VISUAL da tela de loading: título pulsando e as duas
## barras (JOGO e JOGADOR). Não sabe carregar nada nem falar com a rede; quem
## manda nele é scripts/ui/match_loading.gd, que chama set_job/set_peer a cada
## passo e tick(dt) a cada quadro (dt de PAREDE — ver o cabeçalho de lá).
## ver docs/notas/ui__loading__loading_panel.md#cabecalho

const TUNING: LoadingScreenTuning = preload("res://tuning/loading_screen_tuning.tres")

const INK := Color(0.035, 0.025, 0.085, 1.0)
const TEXT := Color(0.96, 0.94, 0.90, 1.0)
## COR DAS DUAS BARRAS: a MESMA (2026-09-12). A textura de barra do kit é
## laranja e, medido na bancada tools/LoadShot.tscn, ela sai da tela como
## textura × tint — cor fria vira marrom morto (o "JOGO" em ciano ficou cor de
## oliva). Quem separa as duas linhas é o RÓTULO e a cor do RECADO (texto, que
## pinta certo), não o corpo da barra.
const TINT_BAR := Color("ffd36b")
const NOTE_JOB := Color("8fe3ff")
const NOTE_PEER := Color("ffd36b")
const BOOT_RANK_BADGES := [
	"res://ui/icones/faixas/pedra-v2.png",
	"res://ui/icones/faixas/bronze-v2.png",
	"res://ui/icones/faixas/ferro-v2.png",
	"res://ui/icones/faixas/ouro-v2.png",
	"res://ui/icones/faixas/rubi-v2.png",
	"res://ui/icones/faixas/mestre-v2.png",
]
const BOOT_VISUAL_PATHS := [
	"res://ui/MenuBackdrop.tscn",
	"res://ui/title_screen_background.png",
	"res://ui/icones/faixas/pedra-v2.png",
	"res://ui/icones/faixas/bronze-v2.png",
	"res://ui/icones/faixas/ferro-v2.png",
	"res://ui/icones/faixas/ouro-v2.png",
	"res://ui/icones/faixas/rubi-v2.png",
	"res://ui/icones/faixas/mestre-v2.png",
]

var _title: Label
var _center: VBoxContainer
var _cancel: Button
var _job := {}
var _peer := {}
var _clock := 0.0
var _title_text := "CARREGANDO"
var _title_dots := true

## `online` decide se a segunda barra nasce (em partida solo não existe jogador
## nenhum pra esperar). `brand` põe o nome do jogo por cima — é o que a tela de
## abertura usa no lugar da logomarca da Godot.
func build(online: bool, brand: bool = false) -> void:
	# ANCHORS **E** OFFSETS (2026-09-12): só o preset de âncora deixava este
	# Control com size 0 até um resize acontecer — o fundo sumia e as barras
	# encolhiam pro tamanho mínimo no canto de cima. Medido na bancada
	# tools/LoadShot.tscn, que imprime o size de cada casca.
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

	if brand:
		var backdrop := load("res://ui/MenuBackdrop.tscn").instantiate() as Control
		backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(backdrop)

	var bg := ColorRect.new()
	bg.color = Color(INK.r, INK.g, INK.b, 0.30 if brand else 1.0)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["margin_left", "margin_right"]:
		margin.add_theme_constant_override(side, 44)
	add_child(margin)

	var center := VBoxContainer.new()
	center.alignment = BoxContainer.ALIGNMENT_CENTER
	center.add_theme_constant_override("separation", 26)
	margin.add_child(center)
	_center = center

	if brand:
		center.add_child(_brand())

	_title = UIKit.pixel_label(_title_text, 30, TEXT, HORIZONTAL_ALIGNMENT_CENTER)
	center.add_child(_title)

	_job = _row(center, "JOGO", NOTE_JOB)
	if brand:
		# Abertura: só o nome do jogo, CARREGANDO e a barra (pedido do usuário).
		# Com uma barra só na tela, "JOGO" não separa nada de nada.
		(_job["name"] as Label).visible = false
	if online:
		_peer = _row(center, "JOGADOR", NOTE_PEER)
		_set_row_awake(_peer, false)

## O nome do jogo em duas cores e a fileira dos seis elos, na arte do jogo.
func _brand() -> Control:
	var brand := VBoxContainer.new()
	brand.alignment = BoxContainer.ALIGNMENT_CENTER
	brand.add_theme_constant_override("separation", 16)

	var title := HBoxContainer.new()
	title.alignment = BoxContainer.ALIGNMENT_CENTER
	title.add_theme_constant_override("separation", 16)
	title.add_child(UIKit.pixel_label("TOWER", 34, UIKit.TINT_IDLE))
	title.add_child(UIKit.pixel_label("FEINT", 34, UIKit.TINT_SELECTED))
	brand.add_child(title)
	brand.add_child(_rank_badges())
	return brand

func _rank_badges() -> Control:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 4)
	for path in BOOT_RANK_BADGES:
		var badge := TextureRect.new()
		badge.texture = load(path) as Texture2D
		badge.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		badge.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		badge.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		badge.custom_minimum_size = Vector2(64, 64)
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(badge)
	return row

static func boot_visual_paths() -> PackedStringArray:
	return PackedStringArray(BOOT_VISUAL_PATHS)


## Uma linha = rótulo curto à esquerda, recado curto à direita, barra embaixo.
## Rótulo e recado são PIXEL e grandes (REGRA ZERO do CLAUDE.md) — por isso as
## duas palavras são as mais curtas possíveis.
func _row(parent: Control, title: String, note_color: Color) -> Dictionary:
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 8)
	parent.add_child(root)

	var head := HBoxContainer.new()
	root.add_child(head)

	var name_label := UIKit.pixel_label(title, 18, TEXT)
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(name_label)

	var note := UIKit.pixel_label("", 18, note_color, HORIZONTAL_ALIGNMENT_RIGHT)
	head.add_child(note)

	var bar := UIKit.bar(0.0, 24.0, TINT_BAR)
	root.add_child(bar)

	return {
		"root": root, "name": name_label, "note": note, "bar": bar,
		"value": 0.0, "target": 0.0,
	}

## Botão CANCELAR embaixo da barra (atualização direta). null = tira.
func set_cancel(on_pressed: Callable) -> void:
	if _cancel != null:
		_cancel.queue_free()
		_cancel = null
	if on_pressed.is_valid():
		_cancel = UIKit.pixel_pill_button("CANCELAR", UIKit.TINT_IDLE, Vector2(260, 64), 16, on_pressed)
		_cancel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		_center.add_child(_cancel)


## `dots` false pro estado FINAL ("VAI"): as reticências são o sinal de "ainda
## estou esperando", e mantê-las no fim faz a placa de liberação parecer mais
## uma espera.
func set_title(text: String, dots: bool = true) -> void:
	_title_text = text
	_title_dots = dots
	if _title != null:
		_title.text = UIKit.fold_accents(text)

## ratio 0..1 e um recado de no máximo uma palavra.
func set_job(ratio: float, note: String = "") -> void:
	_set_row(_job, ratio, note)

func set_peer(ratio: float, note: String = "") -> void:
	if _peer.is_empty():
		return
	_set_row_awake(_peer, true)
	_set_row(_peer, ratio, note)

func _set_row(row: Dictionary, ratio: float, note: String) -> void:
	row["target"] = clampf(ratio, 0.0, 1.0)
	var label := row["note"] as Label
	label.text = UIKit.fold_accents(note)

## Linha ainda não começou: rótulo apagado, pra ficar claro que a etapa 2 só
## acende quando a 1 termina.
func _set_row_awake(row: Dictionary, awake: bool) -> void:
	var root := row["root"] as Control
	root.modulate = Color(1, 1, 1, 1.0 if awake else 0.35)

## dt vem de RELÓGIO DE PAREDE: a tela de loading pode nascer com
## Engine.time_scale em 0, herdado de um congelamento dramático da partida
## anterior — aí o delta do _process seria zero e nada se mexeria.
func tick(dt: float) -> void:
	_clock += dt
	_animate_title()
	_advance(_job, dt)
	if not _peer.is_empty():
		_advance(_peer, dt)

func _animate_title() -> void:
	if _title == null:
		return
	var dots := (int(_clock * 2.0) % 4) if _title_dots else 0
	_title.text = UIKit.fold_accents(_title_text) + ".".repeat(dots)
	var pulse: float = 0.78 + 0.22 * (0.5 + 0.5 * sin(_clock * TUNING.pulse_speed))
	_title.modulate = Color(1, 1, 1, pulse)

func _advance(row: Dictionary, dt: float) -> void:
	var value: float = row["value"]
	var target: float = row["target"]
	if is_equal_approx(value, target):
		return
	var step: float = TUNING.bar_speed * dt
	value = move_toward(value, target, step)
	row["value"] = value
	UIKit.set_bar_ratio(row["bar"] as Control, value)

## A barra já ALCANÇOU o alvo na tela? A troca de cena espera por isto, senão a
## barra some no 80% e o jogador acha que o jogo pulou etapa.
func settled() -> bool:
	if not is_equal_approx(float(_job["value"]), float(_job["target"])):
		return false
	if not _peer.is_empty() and not is_equal_approx(float(_peer["value"]), float(_peer["target"])):
		return false
	return true

extends Control
## watch_crowd.gd — a TORCIDA na partida online (2026-09-25). Nos dois vãos do
## alto da tela (embaixo da engrenagem e embaixo do relógio) aparecem os nomes
## de quem está assistindo: à esquerda a torcida do AZUL, à direita a do
## VERMELHO. Quando alguém da plateia reage a um lance, a palavra dele pula num
## balãozinho do lado do nome. Todo mundo da sala vê igual (os dois jogadores e
## a plateia). Só redesenha por evento (lista mudou / reação chegou).
## ver docs/notas/ui__watch_crowd.md#cabecalho

const NetSpectators = preload("res://scripts/net/net_spectators.gd")
const SpectateMatch = preload("res://scripts/net/spectate_match.gd")
const VisualTheme = preload("res://scripts/data/visual_theme.gd")

## Nomes por lado antes de virar "+N".
const ROWS := 3
## Letras do nome: a faixa tem ~100px e a fonte pixel não encolhe (REGRA ZERO).
const NAME_LETTERS := 5
const FONT_SIZE := 17
const ROW_HEIGHT := 26.0
const STRIP_WIDTH := 100.0
const EDGE := 6.0
## Topo das faixas: logo abaixo da engrenagem (esq.) e do relógio (dir.).
const TOP := 68.0
const BUBBLE_SECONDS := 2.2

var _strips := {}
## id do espectador -> [Label do nome, time] (só quem está na tela).
var _rows := {}
var _bubbles := {}

## net_match chama (adiado, com a HUD pronta) em toda partida online.
static func attach(game: Node) -> void:
	if not is_instance_valid(game) or MatchConfig.ranked:
		return
	var host: Node = game.get("hud")
	if host == null:
		host = game
	var crowd = load("res://scripts/ui/watch_crowd.gd").new()
	crowd.name = "WatchCrowd"
	host.add_child(crowd)

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_strips["blue"] = _strip(false)
	_strips["red"] = _strip(true)
	NetManager.roster_changed.connect(_paint)
	NetManager.watch_reaction.connect(_on_reaction)
	_paint(NetManager.spectators.roster)

func _exit_tree() -> void:
	for pair in [[NetManager.roster_changed, _paint], [NetManager.watch_reaction, _on_reaction]]:
		var sig: Signal = pair[0]
		if sig.is_connected(pair[1]):
			sig.disconnect(pair[1])

func _strip(right: bool) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 0)
	if right:
		box.set_anchors_preset(Control.PRESET_TOP_RIGHT)
		box.offset_left = -STRIP_WIDTH - EDGE
		box.offset_right = -EDGE
	else:
		box.set_anchors_preset(Control.PRESET_TOP_LEFT)
		box.offset_left = EDGE
		box.offset_right = EDGE + STRIP_WIDTH
	box.offset_top = TOP
	add_child(box)
	return box

## Time do DONO da sala nesta partida (na aula quem simula é o convidado).
func _host_team() -> String:
	var swapped: bool = SpectateMatch.host_swapped if SpectateMatch.watching() else NetManager.sim_roles_swapped
	return "red" if swapped else "blue"

func _paint(roster: Dictionary) -> void:
	var fans: Dictionary = NetSpectators.fans(roster, _host_team())
	_rows.clear()
	for team in ["blue", "red"]:
		var box: VBoxContainer = _strips[team]
		for child in box.get_children():
			child.queue_free()
		var list: Array = fans[team]
		var color: Color = VisualTheme.BLUE if team == "blue" else VisualTheme.RED
		var align := HORIZONTAL_ALIGNMENT_LEFT if team == "blue" else HORIZONTAL_ALIGNMENT_RIGHT
		for i in range(mini(list.size(), ROWS)):
			var fan: Array = list[i]
			var label := _name_label(str(fan[1]), color, align)
			box.add_child(label)
			_rows[int(fan[0])] = [label, team]
		if list.size() > ROWS:
			box.add_child(_name_label("+%d" % (list.size() - ROWS), color, align))

func _name_label(text: String, color: Color, align: int) -> Label:
	var clean := UIKit.fold_accents(text.to_upper()).substr(0, NAME_LETTERS)
	var label := UIKit.pixel_label(clean, FONT_SIZE, color, align)
	label.custom_minimum_size = Vector2(STRIP_WIDTH, ROW_HEIGHT)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.clip_text = true
	label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED  # nome não se traduz
	return label

## Balãozinho do lado do nome, virado pro tabuleiro. Um por espectador.
func _on_reaction(spectator_id: int, reaction_id: String) -> void:
	var row: Array = _rows.get(spectator_id, [])
	var text := str(NetSpectators.REACTIONS.get(reaction_id, ""))
	if row.is_empty() or text.is_empty() or not is_instance_valid(row[0]):
		return
	var old: Node = _bubbles.get(spectator_id)
	if old != null and is_instance_valid(old):
		old.queue_free()
	var label: Label = row[0]
	var team: String = row[1]
	var bubble := UIKit.chip(text, FONT_SIZE, UIKit.TINT_GOLD, UIKit.TINT_GOLD, true)
	bubble.top_level = true
	add_child(bubble)
	_bubbles[spectator_id] = bubble
	var rect := label.get_global_rect()
	var size := bubble.get_combined_minimum_size()
	var x := rect.end.x + 4.0 if team == "blue" else rect.position.x - size.x - 4.0
	bubble.position = Vector2(x, rect.position.y + (rect.size.y - size.y) * 0.5)
	bubble.pivot_offset = size * 0.5
	bubble.scale = Vector2(0.4, 0.4)
	var tween := bubble.create_tween()
	tween.tween_property(bubble, "scale", Vector2.ONE, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_interval(BUBBLE_SECONDS)
	tween.tween_property(bubble, "modulate:a", 0.0, 0.25)
	tween.tween_callback(bubble.queue_free)

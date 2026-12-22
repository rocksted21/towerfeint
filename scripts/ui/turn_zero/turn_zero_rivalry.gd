extends RefCounted
class_name TurnZeroRivalry
## turn_zero_rivalry.gd — no VS do online: o nome de cada jogador embaixo do
## herói dele e o placar entre os dois ("3 x 2") embaixo do VS. Azul sempre à
## esquerda, então os dois aparelhos leem o mesmo placar. Dados: Rivalry.
## ver docs/notas/ranking__rivalry.md#vs

const PLAYER_NAME_SIZE := 18
const SCORE_SIZE := 30
const BONE := Color(0.96, 0.94, 0.90, 1.0)
const GOLD := Color("ffd36b")

## Nome do jogador no grupo do herói (acende e entra junto com ele).
static func add_player_name(group: Control, team: String, at: Vector2, align: int) -> void:
	if not Rivalry.has_score():
		return
	var text := str(Rivalry.match_names.get(team, "")).strip_edges().to_upper()
	if text.is_empty():
		return
	var label := UIKit.pixel_label(text, PLAYER_NAME_SIZE, BONE, align)
	label.name = "PlayerName"
	label.position = at
	label.size = Vector2(500.0, 26.0)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	group.add_child(label)

## Placar embaixo do VS, no mesmo nó "Center" (some junto com o VS).
static func add_score(center: Control, center_box: Vector2) -> void:
	if not Rivalry.has_score():
		return
	var text := "%d x %d" % [int(Rivalry.match_score.get("blue", 0)), int(Rivalry.match_score.get("red", 0))]
	var label := UIKit.pixel_label(text, SCORE_SIZE, GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	label.name = "RivalScore"
	label.position = Vector2(-80.0, center_box.y * 0.5 + 44.0)
	label.size = Vector2(center_box.x + 160.0, 44.0)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.add_child(label)

## A cada update: o placar segue o alpha do VS.
static func update(center: Control, vs: Label) -> void:
	var label := center.get_node_or_null("RivalScore") as Label
	if label != null and vs != null:
		label.modulate = Color(1, 1, 1, vs.modulate.a)

extends RefCounted
class_name RankingResultLine
## ranking_result_line.gd — a linha "OURO 1025 PTS +25" da tela de fim de partida.
## null quando a partida não conta pro ranking (solo, aula, guiada).

const GAIN := Color("7dff9a")
const LOSS := Color("ff7a7a")

static func build() -> Control:
	if not Ranking.counts_this_match():
		return null
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 16)
	var faixa := Ranking.tier_name()
	if not faixa.is_empty():
		row.add_child(UIKit.pixel_label(faixa, 18, UIKit.TINT_SELECTED))
	row.add_child(UIKit.pixel_label("%d PTS" % Ranking.points, 18, UIKit.TINT_GOLD))
	var delta := Ranking.last_delta
	if delta != 0:
		var text := ("+%d" % delta) if delta > 0 else str(delta)
		row.add_child(UIKit.pixel_label(text, 18, GAIN if delta > 0 else LOSS))
	return row

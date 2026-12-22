extends Control
class_name SeasonPrizeModal
## season_prize_modal.gd — o anúncio da virada de temporada: a faixa de PICO e
## os cristais que ela pagou. Os cristais já estão na conta quando isto abre
## (ver Ranking._roll_season) — esta tela só conta a novidade.
## ver docs/notas/ranking__season.md#anuncio

var _prize := {}

## Abre se houver prêmio esperando. Devolve null quando não há nada a dizer.
static func maybe_open(root: Control) -> Control:
	Ranking.refresh_season()
	if Ranking.pending_prize.is_empty():
		return null
	var painel := SeasonPrizeModal.new()
	painel._prize = Ranking.pending_prize.duplicate()
	root.add_child(painel)
	return painel

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var fundo := ColorRect.new()
	fundo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fundo.color = Color(0.02, 0.015, 0.05, 0.92)
	add_child(fundo)

	var margem := MarginContainer.new()
	margem.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for lado in ["left", "right", "top", "bottom"]:
		margem.add_theme_constant_override("margin_" + lado, 22)
	add_child(margem)

	var centro := CenterContainer.new()
	margem.add_child(centro)

	var coluna := VBoxContainer.new()
	coluna.alignment = BoxContainer.ALIGNMENT_CENTER
	coluna.custom_minimum_size = Vector2(420, 0)
	coluna.add_theme_constant_override("separation", 14)
	centro.add_child(coluna)

	# Quatro linhas e um botão: qual temporada acabou, onde ele chegou, o que
	# ganhou. Nada de explicar o reset — a tela de RANQUEADA já mostra o ponto novo.
	coluna.add_child(_centro(UIKit.pixel_label(
		RankedSeason.label(int(_prize.get("season", 0))), 24, UIKit.TINT_IDLE)))
	coluna.add_child(_centro(UIKit.pixel_label("ACABOU", 34, UIKit.TINT_GOLD)))

	var espaco := Control.new()
	espaco.custom_minimum_size = Vector2(0, 10)
	coluna.add_child(espaco)

	coluna.add_child(_centro(UIKit.pixel_label("SEU PICO", 20, UIKit.TINT_IDLE)))
	coluna.add_child(_centro(UIKit.pixel_label(
		str(_prize.get("tier_name", "")), 40, UIKit.TINT_SELECTED)))
	coluna.add_child(_centro(UIKit.pixel_label(
		"+%d CRISTAIS" % int(_prize.get("crystals", 0)), 26, UIKit.TINT_GOLD)))

	var espaco2 := Control.new()
	espaco2.custom_minimum_size = Vector2(0, 16)
	coluna.add_child(espaco2)

	var ok := SolidButton.pill("OK", UIKit.TINT_GOLD, Vector2(0, 68), 24, _on_ok)
	ok.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	coluna.add_child(ok)

func _on_ok() -> void:
	Ranking.claim_prize()
	queue_free()

static func _centro(label: Label) -> Label:
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return label

extends RefCounted
class_name ProgressionResultPanel
## progression_result_panel.gd — o bloco de METAPROGRESSÃO da tela de fim de
## partida: XP ganho, cristais e barra do nível de conta. O que DESBLOQUEOU
## tem janela própria (ver scripts/progression/unlock_reveal/).
## ver docs/notas/progression__progression_result_panel.md#cabecalho

## Monta o bloco. Devolve `null` quando não há nada a dizer — partida que não
## conta (tutorial) não ganha um "+0 XP" pendurado na tela.
static func build(blue_won: bool, is_draw: bool) -> Control:
	if not Progression.counts_this_match():
		return null
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 8)

	var rule := ColorRect.new()
	rule.color = Color(1, 1, 1, 0.12)
	rule.custom_minimum_size = Vector2(0, 2)
	root.add_child(rule)

	var progress: Dictionary = Progression.level_progress()
	var level := int(progress.get("level", 1))
	var have := int(progress.get("have", 0))
	var need := maxi(int(progress.get("need", 1)), 1)

	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 10)
	root.add_child(top)
	var level_label := UIKit.pixel_label("NÍVEL %d" % level, 14, UIKit.TINT_SELECTED)
	level_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(level_label)
	top.add_child(UIKit.pixel_label("+%d XP" % Progression.xp_for_result(blue_won, is_draw), 14, UIKit.TINT_GOLD, HORIZONTAL_ALIGNMENT_RIGHT))
	# CRISTAIS (2026-09-19, pedido do usuário: "com anúncio de ganhou moeda no
	# final da partida"): linha própria, grande, no ouro, com o ícone — o que
	# a partida rendeu pra loja de SKINS.
	var crystals := Progression.crystals_for_result(blue_won, is_draw)
	if crystals > 0:
		var crystal_row := CenterContainer.new()
		crystal_row.add_child(MetaCard.price_tag(crystals, 18, UIKit.TINT_GOLD, "+", true))
		root.add_child(crystal_row)

	var bar := UIKit.bar(float(have) / float(need), 18.0)
	root.add_child(bar)
	root.add_child(UIKit.pixel_label("%d / %d PARA O NIVEL %d" % [have, need, level + 1], 10, Color(0.78, 0.75, 0.86), HORIZONTAL_ALIGNMENT_CENTER))
	return root

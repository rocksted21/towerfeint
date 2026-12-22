extends RefCounted
class_name LobbyRankedBanner
## ranked_banner.gd — o cartaz da RANQUEADA na tela ONLINE: emblema da faixa,
## seus pontos, o quanto falta pro próximo degrau e o botão JOGAR.
##
## É a peça que dá PESO à fila: um bloco grande e UM botão preenchido, em vez
## de mais uma pílula vazia igual às outras.
## ver docs/notas/ui__lobby__ranked_banner.md#cabecalho

const BADGE_BOX := 128.0
const PLAY_SIZE := Vector2(0, 88)

## Monta o cartaz e guarda os nós em `refs` (as chaves `banner_*`).
## `on` é o mesmo dicionário de callbacks do lobby: usa `ranked`.
static func build(refs: Dictionary, on: Dictionary) -> Control:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _panel_style())
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	panel.add_child(row)
	row.add_child(_badge_column(refs))
	row.add_child(_points_column(refs, on))
	refs["banner"] = panel
	refresh(refs)
	return panel

## A coluna do emblema. O badge é trocado inteiro no refresh (a faixa muda).
static func _badge_column(refs: Dictionary) -> Control:
	var col := VBoxContainer.new()
	col.custom_minimum_size = Vector2(BADGE_BOX + 8.0, 0)
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 4)
	var slot := CenterContainer.new()
	slot.custom_minimum_size = Vector2(BADGE_BOX, BADGE_BOX)
	refs["banner_badge_slot"] = slot
	col.add_child(slot)
	var name := UIKit.pixel_label("", 22, UIKit.TINT_IDLE, HORIZONTAL_ALIGNMENT_CENTER)
	refs["banner_tier"] = name
	col.add_child(name)
	return col

static func _points_column(refs: Dictionary, on: Dictionary) -> Control:
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 12)

	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", 8)
	var pontos := UIKit.pixel_label("", 48, UIKit.TINT_GOLD)
	refs["banner_points"] = pontos
	linha.add_child(pontos)
	var unidade := UIKit.pixel_label("", 18, Color(0.74, 0.72, 0.84))
	unidade.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	unidade.size_flags_vertical = Control.SIZE_SHRINK_END
	refs["banner_points_unit"] = unidade
	linha.add_child(unidade)
	col.add_child(linha)

	var bar := UIKit.bar(0.0, 20.0)
	refs["banner_bar"] = bar
	col.add_child(bar)

	var nota := UIKit.pixel_label("", 18, UIKit.TINT_SELECTED)
	refs["banner_note"] = nota
	col.add_child(nota)

	var play := SolidButton.build("JOGAR", UIKit.TINT_GOLD, PLAY_SIZE, 38, on.get("ranked", Callable()))
	play.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	refs["ranked_button"] = play
	col.add_child(play)
	return col

## Repinta com o estado de agora (chamado no build e a cada `Ranking.changed`).
static func refresh(refs: Dictionary) -> void:
	var slot: Control = refs.get("banner_badge_slot")
	var tier_label: Label = refs.get("banner_tier")
	var pontos: Label = refs.get("banner_points")
	var unidade: Label = refs.get("banner_points_unit")
	var bar: Control = refs.get("banner_bar")
	var nota: Label = refs.get("banner_note")
	if slot == null or tier_label == null or pontos == null or nota == null:
		return

	# SEM CONTA a escada não existe ainda: o cartaz mostra a porta, não números
	# zerados. O próprio JOGAR abre a tela de conta (ver lobby_screen).
	var tem_conta := Account.is_registered()
	var tier := Ranking.tier_index() if tem_conta else 0
	for child in slot.get_children():
		slot.remove_child(child)
		child.queue_free()
	slot.add_child(TierBadge.build(tier, BADGE_BOX, not tem_conta))
	tier_label.text = UIKit.fold_accents(Ranking.tier_name() if tem_conta else "SEM CONTA")
	tier_label.add_theme_color_override("font_color", _tier_tint(tier) if tem_conta else UIKit.TINT_LOCKED)

	if not tem_conta:
		pontos.text = ""
		if unidade != null:
			unidade.text = ""
		if bar != null:
			bar.visible = false
		nota.text = UIKit.fold_accents("ENTRE PRA VALER PONTO")
		nota.add_theme_color_override("font_color", UIKit.TINT_GOLD)
		return

	pontos.text = str(Ranking.points)
	if unidade != null:
		unidade.text = "PTS"
	var alvo := Ranking.next_tier_points()
	if alvo > 0:
		var piso := Ranking.tier_floor()
		var vao := maxi(1, alvo - piso)
		if bar != null:
			bar.visible = true
			UIKit.set_bar_ratio(bar, clampf(float(Ranking.points - piso) / float(vao), 0.0, 1.0))
		nota.text = UIKit.fold_accents("+%d PRA %s" % [alvo - Ranking.points, Ranking.tier_label(Ranking.tier_index() + 1)])
		nota.add_theme_color_override("font_color", UIKit.TINT_SELECTED)
	else:
		if bar != null:
			bar.visible = true
			UIKit.set_bar_ratio(bar, 1.0)
		nota.text = UIKit.fold_accents("NO TOPO DA ESCADA")
		nota.add_theme_color_override("font_color", UIKit.TINT_GOLD)

## A cor do NOME da faixa acompanha o miolo do emblema.
static func _tier_tint(tier: int) -> Color:
	var cores: Array = TierBadge.TIER_COLORS[clampi(tier, 0, TierBadge.TIER_COLORS.size() - 1)]
	return cores[1]

static func _panel_style() -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	# A arte ilustrada do lobby aparece através do cartaz, mas a tinta mantém
	# contraste suficiente pros pontos, barra e CTA continuarem claros.
	sb.bg_color = Color(0.055, 0.03, 0.12, 0.58)
	sb.border_color = Color(UIKit.TINT_GOLD.r, UIKit.TINT_GOLD.g, UIKit.TINT_GOLD.b, 0.82)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(UIKit.BLOCK_CORNER + 6)
	sb.content_margin_left = 20.0
	sb.content_margin_right = 20.0
	sb.content_margin_top = 16.0
	sb.content_margin_bottom = 16.0
	sb.shadow_color = Color(UIKit.TINT_GOLD.r, UIKit.TINT_GOLD.g, UIKit.TINT_GOLD.b, 0.22)
	sb.shadow_size = 12
	return sb

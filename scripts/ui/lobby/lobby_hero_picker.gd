extends RefCounted
class_name LobbyHeroPicker
## lobby_hero_picker.gd — botão HERÓI da sala de amigo (2026-09-24): troca o
## herói SEM largar a sala. A janela é a MESMA tela de seleção (palco com
## BUILDS/SKINS + fileira), montada com HeroStage + HeroRoster por cima do lobby.
## ver docs/notas/ui__lobby__lobby_hero_picker.md#cabecalho

## Mesma tinta de fundo da HeroSelect.tscn.
const INK := Color(0.035, 0.025, 0.085, 1)
const GAP := 20
const PLAY_SIZE := Vector2(200, 56)
const PLAY_FONT_SIZE := 22

## Abre a tela por cima de `root`. `on_changed()` é chamado quando o herói
## muda ou quando BUILDS/SKINS fecham (ultimate e tropas podem ter mudado).
## `on_pick` (RANQUEADA, 2026-09-29): troca o ESCOLHER por `pick_label` e é
## chamado SEMPRE no toque, com o herói já gravado — mesmo sem troca.
static func open(root: Control, on_changed: Callable, pick_label := "ESCOLHER", on_pick := Callable()) -> Control:
	var overlay := ColorRect.new()
	overlay.color = INK
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(overlay)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(center)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", GAP)
	center.add_child(row)

	var stage := HeroStage.new()
	row.add_child(stage)
	var right := VBoxContainer.new()
	right.add_theme_constant_override("separation", 12)
	right.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(right)
	var roster := HeroRoster.new()
	right.add_child(roster)

	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 12)
	var back := UIKit.pixel_pill_button("← VOLTAR", UIKit.TINT_IDLE, PLAY_SIZE, PLAY_FONT_SIZE, overlay.queue_free)
	back.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	buttons.add_child(back)
	var pick := SolidButton.pill(pick_label, UIKit.TINT_GOLD, PLAY_SIZE, PLAY_FONT_SIZE, func():
		overlay.queue_free()
		if on_pick.is_valid():
			apply(stage.hero_id)
			on_pick.call()
		elif stage.hero_id != str(MatchConfig.player_hero):
			apply(stage.hero_id)
			on_changed.call())
	pick.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	buttons.add_child(pick)
	right.add_child(buttons)

	# Tocar num retrato só sobe ele pro palco; quem sela é o ESCOLHER. Trancado
	# sobe como silhueta (com a meta) e apaga o ESCOLHER, igual à seleção.
	var on_tile := func(hero_id: String):
		stage.show_hero(hero_id)
		stage.set_new(LoadoutNews.has_new_for_hero(hero_id))
		roster.set_selected(hero_id)
		pick.disabled = HeroCardLock.is_locked(hero_id)
	roster.build(MatchConfig.HERO_IDS, on_tile)
	for id in MatchConfig.HERO_IDS:
		roster.set_new(str(id), LoadoutNews.has_new_for_hero(str(id)))
	stage.builds_pressed.connect(func(hero_id: String):
		_open_sub(root, LoadoutModal.new(), hero_id, on_changed))
	stage.skins_pressed.connect(func(hero_id: String):
		_open_sub(root, SkinsModal.new(), hero_id, on_changed))
	var current := str(MatchConfig.player_hero)
	on_tile.call(current)
	roster.reveal(current)
	return overlay

## LoadoutModal/SkinsModal só se ESCONDEM ao fechar; aqui cada abertura nasce
## e morre. Ao fechar, regrava a build do herói atual e avisa a sala.
static func _open_sub(root: Control, modal: Control, hero_id: String, on_changed: Callable) -> void:
	root.add_child(modal)
	modal.closed.connect(func():
		HeroSkinCatalog.apply_equipped()
		apply(str(MatchConfig.player_hero))
		on_changed.call()
		modal.queue_free())
	modal.open(hero_id)

## O mesmo que a seleção grava ao escolher (hero_select._select): herói +
## ultimate, hino e build de tropas DELE.
static func apply(hero_id: String) -> void:
	MatchConfig.player_hero = hero_id
	MatchConfig.player_ultimate_index = Progression.selected_ultimate_index(hero_id)
	MatchConfig.player_anthem_index = Progression.selected_anthem_index(hero_id)
	MatchConfig.player_tower_variants = Progression.selected_variants(hero_id)

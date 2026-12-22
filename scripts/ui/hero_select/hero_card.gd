extends RefCounted
class_name HeroSelectCard
## hero_card.gd — UM card de herói da tela de escolha. Saiu de dentro de
## hero_select.gd em 2026-09-02, no redesenho pedido pelo usuário ("está feia
## e o boneco do herói dentro do card está pequeno demais").
## Desde 2026-09-22 a tela usa PALCO + FILEIRA (hero_stage.gd / hero_tile.gd);
## build() é o card antigo, e daqui só build_preview/HERO_TAGS seguem em uso.
## ver docs/notas/ui__hero_select__hero_card.md#cabecalho

## Altura +34px em 2026-09-02 (pedido do usuário) pra caber o botão LOADOUT
## embaixo do chip — ver build() abaixo. Era 252 antes dele existir.
## +26 em 2026-09-19 pro botão SKINS embaixo do BUILDS (286 -> 312): a
## coluna tinha ~29px de sobra, o botão pede 36 + 6 de respiro.
const CARD_SIZE := Vector2(214, 312)
const PORTRAIT_BOX := 132.0
## 30 -> 36 de altura em 2026-09-08: o rótulo subiu pra corpo 18 (REGRA ZERO
## do CLAUDE.md) e não cabia com folga em 30. O card tem sobra pra isso — ver
## a conta de altura em CARD_SIZE logo acima.
const LOADOUT_BUTTON_SIZE := Vector2(150, 36)
const BUILDS_BUTTON_NAME := "BuildsButton"
const SKINS_BUTTON_NAME := "SkinsButton"

## Tags curtas (2 palavras-chave) que resumem a identidade do exército —
## pedido do usuário 2026-08-27: simplificar, sem frase longa, card cabe os
## 4 numa linha só.
const HERO_TAGS := {
	"orc": "Dano / Def.",
	"vampire": "Qtd. / Cura",
	"infernal": "DOT / Área",
	"slime": "Fusão",
	"religiosos": "Penitência",
	"natureza": "Espinhos",
	"reino_humano": "Escudos",
}

## Retrato ANIMADO do herói (2026-09-04, antes era um frame parado recortado
## de MatchConfig.HERO_ICONS — ver histórico em [[project_herois_pixellab]]).
## Repouso: idle-de-frente em loop.
static func build_preview(hero_id: String) -> HeroSpritePreview:
	var preview := HeroSpritePreview.new()
	preview.hero_id = hero_id
	preview.animation = "idle"
	preview.facing = "down"
	preview.loop = true
	# NEAREST: escalar pixel art com filtro linear (padrão do Godot) vira
	# mingau — mesma razão de todo outro lugar que desenha este sprite.
	preview.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	return preview

## SÓ o clique (2026-09-04 — o usuário cortou o hover, queria unicamente o…
## ver docs/notas/ui__hero_select__hero_card.md#wire-preview-interaction
static func wire_preview_interaction(button: BaseButton, preview: HeroSpritePreview) -> void:
	preview.animation_finished.connect(func():
		preview.play("idle", true))
	button.pressed.connect(func():
		if preview.animation != "attack":
			preview.play("attack", false))

## `on_loadout_pressed` (2026-09-02, pedido do usuário: a tela de escolha tinha virado…
## ver docs/notas/ui__hero_select__hero_card.md#build
## `on_skins_pressed` (2026-09-19): o botão SKINS logo abaixo do BUILDS abre a
## janela de cosméticos (ver skins/skins_modal.gd).
static func build(hero_id: String, on_pressed: Callable, on_loadout_pressed: Callable = Callable(), on_skins_pressed: Callable = Callable()) -> Button:
	var tint: Color = HeroUltimates.color_for(hero_id)
	var button := UIKit.ghost_button(CARD_SIZE)
	button.set_meta("hero_id", hero_id)
	button.pressed.connect(on_pressed.bind(hero_id))

	var frame := UIKit.card(tint, CARD_SIZE)
	frame.set_anchors_preset(Control.PRESET_FULL_RECT)
	button.add_child(frame)
	UIKit.wire_interaction(button, frame, tint)

	# Aro de seleção: nasce escondido e é o ÚNICO nó que muda de estado
	# depois (ver set_selected) — assim marcar/desmarcar um card não
	# reconstrói nada.
	var ring := UIKit.selection_ring(UIKit.TINT_SELECTED, CARD_SIZE)
	ring.name = "SelectionRing"
	ring.set_anchors_preset(Control.PRESET_FULL_RECT)
	ring.visible = false
	button.add_child(ring)

	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.set_anchors_preset(Control.PRESET_FULL_RECT)
	column.offset_left = 12
	column.offset_top = 12
	column.offset_right = -12
	column.offset_bottom = -12
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 6)
	button.add_child(column)

	var preview := build_preview(hero_id)
	wire_preview_interaction(button, preview)
	var portrait_row := CenterContainer.new()
	portrait_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	portrait_row.add_child(UIKit.portrait(null, PORTRAIT_BOX, tint, preview))
	column.add_child(portrait_row)

	# TRANCADO (2026-09-09): o nome vira "???" e o chip vira a META. Ver
	# scripts/ui/hero_select/hero_card_lock.gd.
	# FONTE DO JOGO (2026-09-11) — ver docs/notas/ui__hero_select__hero_card.md#pixel-fonts.
	var locked: bool = HeroCardLock.is_locked(hero_id)
	var name_label := UIKit.pixel_label(
		str(MatchConfig.HERO_DISPLAY_NAMES.get(hero_id, hero_id)).to_upper(),
		18, tint, HORIZONTAL_ALIGNMENT_CENTER)
	column.add_child(name_label)

	var tag := HeroCardLock.goal_text(hero_id) if locked else str(HERO_TAGS.get(hero_id, ""))
	if tag != "":
		var tag_row := CenterContainer.new()
		tag_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var chip := UIKit.chip(tag, 11, Color(1, 0.95, 0.86), tint, true)
		if locked:
			HeroCardLock.pulse(chip)
		tag_row.add_child(chip)
		column.add_child(tag_row)

	# Botão BUILDS (2026-09-02, era "LOADOUT" até 2026-09-08): abre a janela de loadout…
	# ver docs/notas/ui__hero_select__hero_card.md#bloco-4
	# BUILDS não faz sentido num herói que ainda não é seu.
	if on_loadout_pressed.is_valid() and not locked:
		var loadout_row := CenterContainer.new()
		loadout_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		# Pílula, não card() (2026-09-02, padronização): 150×30 é uma faixa fina demais pro…
		# ver docs/notas/ui__hero_select__hero_card.md#loadout-btn
		var loadout_btn := UIKit.pill_button(
			"BUILDS", tint, LOADOUT_BUTTON_SIZE, 18, on_loadout_pressed.bind(hero_id))
		UIKit.pixel_button_font(loadout_btn, 18)
		# Nome de nó fixo: é por ele que set_new() acha o botão pra acender o
		# pontinho de novidade sem reconstruir o card inteiro.
		loadout_btn.name = BUILDS_BUTTON_NAME
		loadout_row.add_child(loadout_btn)
		column.add_child(loadout_row)
	# SKINS (2026-09-19): mesma pílula, na cor do OURO — é a loja. Também só
	# em herói que já é seu.
	if on_skins_pressed.is_valid() and not locked:
		var skins_row := CenterContainer.new()
		skins_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var skins_btn := UIKit.pill_button(
			"SKINS", UIKit.TINT_GOLD, LOADOUT_BUTTON_SIZE, 18, on_skins_pressed.bind(hero_id))
		UIKit.pixel_button_font(skins_btn, 18)
		skins_btn.name = SKINS_BUTTON_NAME
		skins_row.add_child(skins_btn)
		column.add_child(skins_row)
	if locked:
		HeroCardLock.apply(button, preview, name_label, not HeroCardLock.hides_face(hero_id))
	return button

## O pontinho de "tem coisa nova no BUILDS deste herói" (2026-09-10, ver
## NewDot / LoadoutNews). Repintado pela tela de escolha ao abrir e toda vez
## que a janela de builds fecha.
static func set_new(card: Button, value: bool) -> void:
	if card == null:
		return
	NewDot.attach(card.find_child(BUILDS_BUTTON_NAME, true, false) as Control, value)

static func set_selected(card: Button, selected: bool) -> void:
	var ring := card.get_node_or_null("SelectionRing") as Control
	if ring != null:
		ring.visible = selected
	# O não-escolhido recua um pouco em vez de sumir: quatro cards apagados
	# demais fariam a tela parecer travada.
	var rest := Color.WHITE if selected else Color(0.72, 0.7, 0.78, 1.0)
	card.modulate = rest
	# UIKit.wire_interaction guarda o modulate "de repouso" em meta pra saber pra onde…
	# ver docs/notas/ui__hero_select__hero_card.md#bloco-6
	card.set_meta("_kit_rest_modulate", rest)
	# A LUZ do card escolhido (2026-09-04, queixa do usuário: "quando eu clico pra…
	# ver docs/notas/ui__hero_select__hero_card.md#bloco-7
	UIKit.set_selected_glow(card, selected)

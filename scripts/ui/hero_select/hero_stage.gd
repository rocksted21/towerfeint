extends Control
class_name HeroStage
## hero_stage.gd — o PALCO da tela de escolha (2026-09-22): o herói escolhido
## em tamanho grande, nome, tag e os botões BUILDS/SKINS dele. Um só, à
## esquerda; a fileira de retratos (hero_roster.gd) é quem troca o dono.
## ver docs/notas/ui__hero_select__hero_stage.md#cabecalho

signal builds_pressed(hero_id: String)
signal skins_pressed(hero_id: String)

const STAGE_SIZE := Vector2(340, 452)
## 4× exatos do quadro de 64px: pixel inteiro, sem serrilhado de escala.
const SPRITE_BOX := 256.0
const NAME_FONT_SIZE := 26
const TAG_FONT_SIZE := 17
const PILL_SIZE := Vector2(140, 44)
const PILL_FONT_SIZE := 18
## Halo radial na cor do herói atrás do sprite — é o que faz o card ler
## como palco e não como um retrato maior.
const GLOW_PAD := 48.0
const GLOW_ALPHA := 0.45
const BUILDS_BUTTON_NAME := "BuildsButton"
## Aviso de herói inacabado (ver docs/notas/ui__hero_select__hero_stage.md#aviso-em-testes).
const TESTING_HERO_IDS := ["religiosos", "natureza", "reino_humano"]
const TESTING_TINT := Color(1.0, 0.55, 0.15)
const TESTING_TEXT := Color(1.0, 0.96, 0.9)
const TESTING_PULSE_BRIGHT := Color(1.7, 1.55, 1.3, 1.0)
const TESTING_PULSE_SECONDS := 0.7

var hero_id := ""


func _ready() -> void:
	custom_minimum_size = STAGE_SIZE
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Redesenha o palco inteiro pro herói dado. Reconstruir é mais simples que
## retingir: moldura, halo, preenchimento de hover e botões levam a cor dele.
func show_hero(id: String) -> void:
	hero_id = id
	for child in get_children():
		remove_child(child)
		child.queue_free()
	var tint: Color = HeroUltimates.color_for(id)
	var locked: bool = HeroCardLock.is_locked(id)

	var button := UIKit.ghost_button(STAGE_SIZE)
	button.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(button)
	var frame := UIKit.card(tint, STAGE_SIZE)
	frame.set_anchors_preset(Control.PRESET_FULL_RECT)
	button.add_child(frame)
	UIKit.wire_interaction(button, frame, tint)

	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.set_anchors_preset(Control.PRESET_FULL_RECT)
	column.offset_left = 16
	column.offset_top = 16
	column.offset_right = -16
	column.offset_bottom = -16
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 8)
	button.add_child(column)

	var preview := HeroSelectCard.build_preview(id)
	var sprite_row := CenterContainer.new()
	sprite_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sprite_row.add_child(_sprite_box(preview, tint, HeroCardLock.hides_face(id)))
	column.add_child(sprite_row)

	var name_text := HeroCardLock.HIDDEN_NAME if HeroCardLock.hides_face(id) \
		else str(MatchConfig.HERO_DISPLAY_NAMES.get(id, id)).to_upper()
	column.add_child(UIKit.pixel_label(name_text, NAME_FONT_SIZE, tint, HORIZONTAL_ALIGNMENT_CENTER))

	if not locked and TESTING_HERO_IDS.has(id):
		var testing_row := CenterContainer.new()
		testing_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var testing_chip := UIKit.chip("EM TESTES", TAG_FONT_SIZE, TESTING_TEXT, TESTING_TINT, true)
		testing_row.add_child(testing_chip)
		column.add_child(testing_row)
		# create_tween chamado depois do add_child acima — o chip já está na
		# árvore (column já estava), então o tween nasce animando de verdade,
		# em vez de depender do sinal `ready` (que já tinha um caso de ficar
		# estático aqui).
		_pulse_testing_chip(testing_chip)

	# Trancado mostra a META no lugar da tag — o palco vira o convite.
	var tag := HeroCardLock.goal_text(id) if locked else str(HeroSelectCard.HERO_TAGS.get(id, ""))
	if tag != "":
		var tag_row := CenterContainer.new()
		tag_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var chip := UIKit.chip(tag, TAG_FONT_SIZE, Color(1, 0.95, 0.86), tint, true)
		if locked:
			HeroCardLock.pulse(chip)
		tag_row.add_child(chip)
		column.add_child(tag_row)

	if locked:
		button.disabled = true
		button.modulate = HeroCardLock.REST
		button.set_meta("_kit_rest_modulate", HeroCardLock.REST)
		return
	HeroSelectCard.wire_preview_interaction(button, preview)
	UIKit.set_selected_glow(button, true)
	column.add_child(_pills(tint))


func _pulse_testing_chip(node: CanvasItem) -> void:
	var tween := node.create_tween().set_loops()
	tween.tween_property(node, "modulate", TESTING_PULSE_BRIGHT, TESTING_PULSE_SECONDS).set_trans(Tween.TRANS_SINE)
	tween.tween_property(node, "modulate", Color.WHITE, TESTING_PULSE_SECONDS).set_trans(Tween.TRANS_SINE)


func _sprite_box(preview: HeroSpritePreview, tint: Color, locked: bool) -> Control:
	var box := Control.new()
	box.custom_minimum_size = Vector2(SPRITE_BOX, SPRITE_BOX)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if locked:
		preview.modulate = HeroCardLock.SILHOUETTE
	else:
		var glow := TextureRect.new()
		glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
		glow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		glow.stretch_mode = TextureRect.STRETCH_SCALE
		glow.set_anchors_preset(Control.PRESET_FULL_RECT)
		glow.offset_left = -GLOW_PAD
		glow.offset_top = -GLOW_PAD
		glow.offset_right = GLOW_PAD
		glow.offset_bottom = GLOW_PAD
		glow.texture = _glow_texture(tint)
		box.add_child(glow)
	preview.set_anchors_preset(Control.PRESET_FULL_RECT)
	preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(preview)
	return box


func _pills(tint: Color) -> Control:
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)
	# Secundários = roxo (regra de cor de 2026-09-25); dourado cheio é só o JOGAR.
	var builds := UIKit.pixel_pill_button("BUILDS", UIKit.TINT_IDLE, PILL_SIZE, PILL_FONT_SIZE,
		func() -> void: builds_pressed.emit(hero_id))
	builds.name = BUILDS_BUTTON_NAME
	row.add_child(builds)
	row.add_child(UIKit.pixel_pill_button("SKINS", UIKit.TINT_IDLE, PILL_SIZE, PILL_FONT_SIZE,
		func() -> void: skins_pressed.emit(hero_id)))
	return row


## Pontinho de novidade no BUILDS do herói em cena (ver NewDot).
func set_new(value: bool) -> void:
	NewDot.attach(find_child(BUILDS_BUTTON_NAME, true, false) as Control, value)


## Halo radial na cor do herói (mesma receita de LoadoutHeroBackdrop).
static func _glow_texture(tint: Color) -> GradientTexture2D:
	var gradient := Gradient.new()
	gradient.set_offset(0, 0.0)
	gradient.set_color(0, Color(tint.r, tint.g, tint.b, GLOW_ALPHA))
	gradient.set_offset(1, 1.0)
	gradient.set_color(1, Color(tint.r, tint.g, tint.b, 0.0))
	var tex := GradientTexture2D.new()
	tex.gradient = gradient
	tex.width = 96
	tex.height = 96
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	return tex

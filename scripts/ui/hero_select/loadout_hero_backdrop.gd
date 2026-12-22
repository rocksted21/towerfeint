extends Control
class_name LoadoutHeroBackdrop
## loadout_hero_backdrop.gd — o herói GRANDE no alto da janela de BUILDS,
## desenhado como parte do FUNDO e não como mais um quadro de UI (2026-09-08,
## pedido do usuário com print da faixa vazia do cabeçalho: "ache um jeito de
## colocar o portrait de cada herói na tela de builds, no topo... pensei em pôr
## no meio aí... mas de um jeito que pareça que está nesse fundo").
## ver docs/notas/ui__hero_select__loadout_hero_backdrop.md#cabecalho

## Lado do quadro do sprite.
## ver docs/notas/ui__hero_select__loadout_hero_backdrop.md#box
const BOX := 140.0
## Distância do topo do painel. Pequena de propósito: a cabeça do herói quase
## encosta na borda, que é o que dá a sensação de "ele está atrás do painel".
const TOP := 2.0
## 0.50 -> 0.38 no primeiro teste: em meia opacidade ele ainda lia como um
## adesivo colado por cima do painel, não como parte dele. Decoração tem que
## perder do texto SEMPRE, e a marca de que é fundo é justamente não competir.
const BACKDROP_ALPHA := 0.38
## O halo em volta: quanto ele passa do quadro do sprite, e a força da cor.
## ver docs/notas/ui__hero_select__loadout_hero_backdrop.md#glow-pad
const GLOW_PAD := 74.0
const GLOW_ALPHA := 0.55
## Onde o dissolve começa, em fração da altura do quadro.
## ver docs/notas/ui__hero_select__loadout_hero_backdrop.md#fade-from
const FADE_FROM := 0.34

## O tom pra onde a arte é puxada.
## ver docs/notas/ui__hero_select__loadout_hero_backdrop.md#backdrop-tint
const BACKDROP_TINT := Color(0.80, 0.76, 0.98)

var _preview: HeroSpritePreview
var _glow: TextureRect
var _art: Control
var _bg := Color(0, 0, 0, 1)

## `bg` é a cor EXATA do painel por trás (ver LoadoutModal.PANEL_BG). O
## dissolve termina nela; qualquer outro valor deixaria uma faixa de cor
## diferente onde o herói some, que é justamente o que se quer evitar.
static func create(bg: Color) -> LoadoutHeroBackdrop:
	var node := LoadoutHeroBackdrop.new()
	node._bg = bg
	return node

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	# A RAIZ é uma faixa do painel inteiro, recortada (`clip_contents`), e não o quadro…
	# ver docs/notas/ui__hero_select__loadout_hero_backdrop.md#bloco-6
	set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	offset_bottom = TOP + BOX + GLOW_PAD
	clip_contents = true

	# A ARTE (halo + sprite) mora num nó próprio, e é ELE que leva o tom e a opacidade de…
	# ver docs/notas/ui__hero_select__loadout_hero_backdrop.md#bloco-7
	_art = Control.new()
	_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_center_box(_art, 0.0)
	_art.modulate = Color(BACKDROP_TINT.r, BACKDROP_TINT.g, BACKDROP_TINT.b, BACKDROP_ALPHA)
	add_child(_art)

	_glow = TextureRect.new()
	_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_glow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_glow.stretch_mode = TextureRect.STRETCH_SCALE
	_glow.set_anchors_preset(Control.PRESET_FULL_RECT)
	_glow.offset_left = -GLOW_PAD
	_glow.offset_top = -GLOW_PAD
	_glow.offset_right = GLOW_PAD
	_glow.offset_bottom = GLOW_PAD
	_art.add_child(_glow)

	_preview = HeroSelectCard.build_preview("orc")
	_preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_preview.set_anchors_preset(Control.PRESET_FULL_RECT)
	_art.add_child(_preview)

	# O dissolve vai POR CIMA da arte (é ele que apaga os pés) e FORA do nó tingido (ver…
	# ver docs/notas/ui__hero_select__loadout_hero_backdrop.md#fade
	var fade := TextureRect.new()
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	fade.stretch_mode = TextureRect.STRETCH_SCALE
	_center_box(fade, GLOW_PAD)
	fade.texture = _fade_texture()
	add_child(fade)

## Centraliza `node` na largura do painel, na altura do quadro do sprite, com `pad` de…
## ver docs/notas/ui__hero_select__loadout_hero_backdrop.md#center-box
func _center_box(node: Control, pad: float) -> void:
	node.anchor_left = 0.5
	node.anchor_right = 0.5
	node.offset_left = -BOX * 0.5 - pad
	node.offset_right = BOX * 0.5 + pad
	node.offset_top = TOP - pad
	node.offset_bottom = TOP + BOX + pad

func show_hero(hero_id: String) -> void:
	if _preview == null:
		return
	_preview.hero_id = hero_id
	_preview.play("idle", true)
	_glow.texture = _glow_texture(HeroUltimates.color_for(hero_id))

## Degradê VERTICAL do transparente até a cor do painel. Textura pequena
## (2×64): ela é esticada pelo TextureRect, e um degradê não ganha nada em
## resolução — só gastaria memória.
func _fade_texture() -> GradientTexture2D:
	# O retângulo do dissolve é maior que o quadro do sprite (GLOW_PAD de folga), então…
	# ver docs/notas/ui__hero_select__loadout_hero_backdrop.md#span
	var span := BOX + GLOW_PAD * 2.0
	var gradient := Gradient.new()
	gradient.set_offset(0, (GLOW_PAD + BOX * FADE_FROM) / span)
	gradient.set_color(0, Color(_bg.r, _bg.g, _bg.b, 0.0))
	gradient.set_offset(1, (GLOW_PAD + BOX) / span)
	gradient.set_color(1, Color(_bg.r, _bg.g, _bg.b, 1.0))
	var tex := GradientTexture2D.new()
	tex.gradient = gradient
	tex.width = 2
	tex.height = 128
	tex.fill_from = Vector2(0.0, 0.0)
	tex.fill_to = Vector2(0.0, 1.0)
	return tex

## Halo RADIAL na cor do herói.
## ver docs/notas/ui__hero_select__loadout_hero_backdrop.md#glow-texture
func _glow_texture(tint: Color) -> GradientTexture2D:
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

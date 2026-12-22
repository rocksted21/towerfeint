extends SkinShopPage
class_name HeroSkinsPage
## hero_skins_page.gd — SKINS > HERÓI (2026-09-19). A vitrine é o próprio
## herói animado (HeroSpritePreview, o mesmo do card) com a arte da skin
## por cima (art_override); tocar nele dá o golpe, como no card. A lista
## vem de HeroSkinCatalog — hoje só a padrão, as próximas entram lá.
## ver docs/notas/ui__hero_select__skins__hero_skins_page.md#cabecalho

const Catalog := preload("res://scripts/data/hero_skin_catalog.gd")
const HeroAvatarArt := preload("res://scripts/data/hero_avatar_art.gd")
const BOX := Vector2(300.0, 186.0)
const SPRITE_BOX := 160.0

var _preview: HeroSpritePreview

func _showcase_build() -> Control:
	var root := Control.new()
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.custom_minimum_size = BOX
	var bg := Panel.new()
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.075, 0.06, 0.125)
	sb.border_color = Color(UIKit.TINT_IDLE.r, UIKit.TINT_IDLE.g, UIKit.TINT_IDLE.b, 0.55)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(UIKit.BLOCK_CORNER)
	bg.add_theme_stylebox_override("panel", sb)
	root.add_child(bg)
	_preview = HeroSelectCard.build_preview(hero_id if hero_id != "" else "orc")
	_preview.custom_minimum_size = Vector2(SPRITE_BOX, SPRITE_BOX)
	_preview.position = (BOX - Vector2(SPRITE_BOX, SPRITE_BOX)) * 0.5
	_preview.size = Vector2(SPRITE_BOX, SPRITE_BOX)
	root.add_child(_preview)
	# Toque = golpe, igual ao card (ver HeroSelectCard.wire_preview_interaction).
	var tap := UIKit.ghost_button(BOX)
	tap.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(tap)
	_preview.animation_finished.connect(func() -> void: _preview.play("idle", true))
	tap.pressed.connect(func() -> void:
		if _preview.animation != "attack":
			_preview.play("attack", false))
	return root

func _entries() -> Array:
	return Catalog.entries(hero_id)

func _equipped_id() -> String:
	return Progression.selected_cosmetic(Catalog.KIND, hero_id)

func _state(id: String) -> String:
	if Progression.selected_cosmetic(Catalog.KIND, hero_id) == id:
		return "equipped"
	return "owned" if Progression.cosmetic_owned(Catalog.KIND, hero_id, id) else "shop"

func _buy(id: String) -> bool:
	return Progression.buy_cosmetic(Catalog.KIND, hero_id, id, Catalog.price(hero_id, id))

func _equip(id: String) -> bool:
	return Progression.set_selected_cosmetic(Catalog.KIND, hero_id, id)

func _showcase_show(id: String) -> void:
	_preview.hero_id = hero_id
	var art := Catalog.art(hero_id, id)
	# Sempre explícito: com uma skin equipada, HeroAvatarArt.sheet já devolve
	# ela — a PADRÃO na vitrine tem que ser a arte base de verdade.
	_preview.art_override = art if not art.is_empty() else HeroAvatarArt.base_art(hero_id)
	_preview.play("idle", true)

extends SkinShopPage
class_name TowerSkinsPage
## tower_skins_page.gd — SKINS > TORRES (2026-09-19, no lugar de
## tower_skin_loadout_row.gd que morava em BUILDS > TORRES). A vitrine é a
## TowerSkinArena (a torre de verdade atirando numa tropa de verdade); os
## botões NV1/NV2/NV3 ficam POR CIMA da vitrine, no canto, e a faixa de
## arquétipos só aparece quando mais de um tem skin (hoje só PORRADA).
## ver docs/notas/ui__hero_select__skins__tower_skins_page.md#cabecalho

const Catalog := preload("res://scripts/data/tower_skin_catalog.gd")
const TowerScenes := preload("res://scripts/data/tower_scenes.gd")
const LEVEL_BUTTON := Vector2(52.0, 32.0)
const LEVEL_GAP := 4.0
const LEVEL_MARGIN := 8.0

var slot := "melee_base"
var level := 1
var _arena: TowerSkinArena
var _level_buttons := {}
var _slot_strip: HBoxContainer

func _showcase_build() -> Control:
	var root := Control.new()
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.custom_minimum_size = TowerSkinArena.VIEW
	_arena = TowerSkinArena.new()
	_arena.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(_arena)
	# Moldura fina por cima, na cor do kit, pra vitrine parecer uma janela
	# pro campo e não um retângulo solto.
	var frame := Panel.new()
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0, 0, 0, 0)
	sb.border_color = Color(UIKit.TINT_IDLE.r, UIKit.TINT_IDLE.g, UIKit.TINT_IDLE.b, 0.55)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(UIKit.BLOCK_CORNER)
	frame.add_theme_stylebox_override("panel", sb)
	root.add_child(frame)
	# NV1 / NV2 / NV3 no canto de cima À DIREITA da vitrine (2026-09-19, o
	# usuário: "o filminho está atrás dos botões" — a torre mora à esquerda).
	var levels := HBoxContainer.new()
	levels.add_theme_constant_override("separation", int(LEVEL_GAP))
	var strip_w := LEVEL_BUTTON.x * 3.0 + LEVEL_GAP * 2.0
	levels.position = Vector2(TowerSkinArena.VIEW.x - strip_w - LEVEL_MARGIN, LEVEL_MARGIN)
	for n in range(1, 4):
		var button := UIKit.pixel_pill_button("NV%d" % n, UIKit.TINT_IDLE, LEVEL_BUTTON, 13, _on_level.bind(n))
		_level_buttons[n] = button
		levels.add_child(button)
	root.add_child(levels)
	return root

func _refresh_top() -> void:
	for child in _top_holder.get_children():
		_top_holder.remove_child(child)
		child.queue_free()
	var slots := Catalog.slots_with_skins(hero_id)
	if not slots.has(slot):
		slot = slots[0] if slots.size() > 0 else "melee_base"
		shown_id = _equipped_id()
	if slots.size() <= 1:
		return
	_slot_strip = HBoxContainer.new()
	_slot_strip.add_theme_constant_override("separation", 6)
	_slot_strip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for id in slots:
		var button := UIKit.pixel_pill_button(
			str(TowerScenes.TOWER_SLOT_LABELS.get(id, id.to_upper())),
			UIKit.TINT_SELECTED if id == slot else UIKit.TINT_IDLE, Vector2(0.0, 38.0), 13, _on_slot.bind(id))
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_slot_strip.add_child(button)
	_top_holder.add_child(_slot_strip)

func _on_slot(id: String) -> void:
	if id == slot:
		return
	slot = id
	shown_id = _equipped_id()
	level = 1
	refresh()

func _on_level(n: int) -> void:
	if n == level:
		return
	level = n
	_refresh_levels()
	_arena.set_level(level)

func _refresh_levels() -> void:
	for n in _level_buttons:
		var button := _level_buttons[n] as Button
		var on := int(n) == level
		button.add_theme_color_override("font_color", Color.WHITE if on else UIKit.TINT_IDLE)
		button.add_theme_stylebox_override("normal", UIKit.pill_style(
			UIKit.TINT_SELECTED if on else UIKit.TINT_IDLE, LEVEL_BUTTON,
			UIKit.PILL_SELECTED if on else UIKit.PILL_NORMAL))

## ── contrato da página-mãe ──
func _entries() -> Array:
	return Catalog.entries(hero_id, slot)

func _equipped_id() -> String:
	return Progression.selected_tower_skin(hero_id, slot)

func _state(id: String) -> String:
	if Progression.selected_tower_skin(hero_id, slot) == id:
		return "equipped"
	return "owned" if Progression.tower_skin_owned(hero_id, slot, id) else "shop"

func _buy(id: String) -> bool:
	return Progression.buy_tower_skin(hero_id, slot, id)

func _equip(id: String) -> bool:
	return Progression.set_selected_tower_skin(hero_id, slot, id)

func _showcase_show(id: String) -> void:
	_refresh_levels()
	_arena.show_skin(hero_id, slot, id, level)

extends SkinShopPage
class_name UltimateSkinsPage
## ultimate_skins_page.gd — SKINS > ULTIMATE (2026-09-19). Uma aba por golpe
## do herói (só os liberados); a vitrine mostra o ícone e o nome do golpe na
## cor dele, e a lista as skins daquele golpe (UltimateSkinCatalog).
## ver docs/notas/ui__hero_select__skins__ultimate_skins_page.md#cabecalho

const Catalog := preload("res://scripts/data/ultimate_skin_catalog.gd")
const ICON := "res://ui/icones/shield.png"
const BOX := Vector2(300.0, 186.0)

var index := 0
var _icon_holder: CenterContainer
var _name_label: Label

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
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 12)
	root.add_child(column)
	_icon_holder = CenterContainer.new()
	_icon_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(_icon_holder)
	_name_label = UIKit.pixel_label("", 18, UIKit.TINT_SELECTED, HORIZONTAL_ALIGNMENT_CENTER)
	_name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	column.add_child(_name_label)
	return root

func _refresh_top() -> void:
	for child in _top_holder.get_children():
		_top_holder.remove_child(child)
		child.queue_free()
	var unlocked := _unlocked_indices()
	if not unlocked.has(index):
		index = unlocked[0] if unlocked.size() > 0 else 0
		shown_id = _equipped_id()
	if unlocked.size() <= 1:
		return
	var strip := HBoxContainer.new()
	strip.add_theme_constant_override("separation", 6)
	strip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for i in unlocked:
		var button := UIKit.pixel_pill_button(
			HeroUltimates.name_for(hero_id, i),
			UIKit.TINT_SELECTED if i == index else UIKit.TINT_IDLE, Vector2(0.0, 38.0), 13, _on_tab.bind(i))
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		strip.add_child(button)
	_top_holder.add_child(strip)

func _unlocked_indices() -> Array[int]:
	var out: Array[int] = []
	for i in HeroUltimates.entries(hero_id).size():
		if Progression.ultimate_unlocked(hero_id, i):
			out.append(i)
	return out

func _on_tab(i: int) -> void:
	if i == index:
		return
	index = i
	shown_id = _equipped_id()
	refresh()

func _entries() -> Array:
	return Catalog.entries(hero_id, index)

func _equipped_id() -> String:
	return Progression.selected_cosmetic(Catalog.kind(index), hero_id)

func _state(id: String) -> String:
	if Progression.selected_cosmetic(Catalog.kind(index), hero_id) == id:
		return "equipped"
	return "owned" if Progression.cosmetic_owned(Catalog.kind(index), hero_id, id) else "shop"

func _buy(id: String) -> bool:
	return Progression.buy_cosmetic(Catalog.kind(index), hero_id, id, Catalog.price(hero_id, index, id))

func _equip(id: String) -> bool:
	return Progression.set_selected_cosmetic(Catalog.kind(index), hero_id, id)

func _showcase_show(id: String) -> void:
	var tint: Color = Catalog.data(hero_id, index, id).get("color", HeroUltimates.color_for(hero_id))
	for child in _icon_holder.get_children():
		_icon_holder.remove_child(child)
		child.queue_free()
	var art := UIKit.pixel_icon(ICON, 96.0)
	art.material = UIKit.tint_material(tint, 0.15)
	_icon_holder.add_child(art)
	# A vitrine é a descrição (a lista não tem uma). Skin que MUDA A REGRA traz
	# a própria linha curta em "tag"; as de roupa continuam mostrando o nome do
	# golpe. ver docs/notas/ui__hero_select__skins__ultimate_skins_page.md#tag
	var tag := str(Catalog.data(hero_id, index, id).get("tag", ""))
	_name_label.text = UIKit.fold_accents(tag if tag != "" else HeroUltimates.name_for(hero_id, index))
	_name_label.add_theme_color_override("font_color", tint)

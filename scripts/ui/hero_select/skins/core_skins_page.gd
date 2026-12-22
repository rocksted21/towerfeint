extends SkinShopPage
class_name CoreSkinsPage
## core_skins_page.gd — SKINS > NÚCLEO (2026-09-19). As 4 skins de núcleo já
## existiam em scenes/nucleos/skins/ sem loja; aqui elas são vendidas e
## equipadas, e a partida lê a escolha em CoreGate._skinned_scene.
## ver docs/notas/ui__hero_select__skins__core_skins_page.md#cabecalho

const Catalog := preload("res://scripts/data/core_skin_catalog.gd")
const CORE_TUNING: CoreGateTuning = preload("res://tuning/core_gate_tuning.tres")

var _showcase: SceneShowcase

func _showcase_build() -> Control:
	_showcase = SceneShowcase.new()
	return _showcase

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
	var path := Catalog.scene_path(hero_id, id)
	var packed: PackedScene = null
	if path != "" and ResourceLoader.exists(path):
		packed = load(path) as PackedScene
	if packed == null:
		packed = CORE_TUNING.scene_for(hero_id, "blue")
	_showcase.show_scene(packed)

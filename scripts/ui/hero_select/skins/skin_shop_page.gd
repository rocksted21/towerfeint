extends VBoxContainer
class_name SkinShopPage
## skin_shop_page.gd — a PÁGINA-MÃE da janela SKINS (2026-09-19). Toda
## categoria (herói, torres, núcleo, ultimate) tem o mesmo desenho: à
## esquerda a VITRINE (o que a subclasse quiser mostrar) com o botão de
## ação embaixo; à direita a lista de itens. Tocar num item = a vitrine
## mostra ele; o botão embaixo compra/equipa o que está na vitrine.
## Sem texto de descrição: a vitrine é a descrição.
##
## Subclasse implementa: _entries(), _state(id), _buy(id), _equip(id) e
## _showcase_build() / _showcase_show(id). Chame refresh() depois de mudar
## o herói.
## ver docs/notas/ui__hero_select__skins__skin_shop_page.md#cabecalho

signal wallet_changed
## FALTAM cristais: a janela SKINS abre a LOJA na aba CRISTAIS.
signal wants_crystals

const COLUMN_GAP := 12
const LEFT_W := 300.0

var hero_id := ""
var shown_id := "padrao"
var _left: VBoxContainer
var _showcase_holder: Control
var _action_holder: Control
var _list: VBoxContainer
var _top_holder: Control

func _ready() -> void:
	add_theme_constant_override("separation", 8)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# Faixa de cima (abas de arquétipo nas TORRES; vazia nas outras).
	_top_holder = VBoxContainer.new()
	_top_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_top_holder)

	var body := HBoxContainer.new()
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_theme_constant_override("separation", COLUMN_GAP)
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(body)

	_left = VBoxContainer.new()
	_left.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_left.custom_minimum_size = Vector2(LEFT_W, 0.0)
	_left.add_theme_constant_override("separation", 8)
	body.add_child(_left)
	_showcase_holder = Control.new()
	_showcase_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_showcase_holder.custom_minimum_size = Vector2(LEFT_W, 0.0)
	_left.add_child(_showcase_holder)
	_showcase_holder.add_child(_showcase_build())
	_fit_showcase()
	_action_holder = VBoxContainer.new()
	_action_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_left.add_child(_action_holder)

	_list = VBoxContainer.new()
	_list.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 8)
	body.add_child(_list)
	if hero_id != "":
		refresh()

## A vitrine dita a altura do seu espaço.
func _fit_showcase() -> void:
	for child in _showcase_holder.get_children():
		var c := child as Control
		if c != null:
			c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			_showcase_holder.custom_minimum_size = Vector2(LEFT_W, c.custom_minimum_size.y)

## Trocou de herói (ou voltou a abrir): a vitrine mostra o EQUIPADO.
func show_hero(new_hero_id: String) -> void:
	hero_id = new_hero_id
	shown_id = _equipped_id()
	if is_node_ready():
		refresh()

func refresh() -> void:
	_refresh_top()
	# Faixa vazia some de verdade: visível com altura 0 ainda cobra a
	# separação do VBox, e a vitrine desceria 8px em relação à trilha.
	_top_holder.visible = _top_holder.get_child_count() > 0
	_showcase_show(shown_id)
	_refresh_action()
	_refresh_list()

func _refresh_list() -> void:
	for child in _list.get_children():
		_list.remove_child(child)
		child.queue_free()
	for entry in _entries():
		var id := str(entry.get("id", ""))
		_list.add_child(SkinShopRow.item(
			str(entry.get("label", id.to_upper())), entry.get("color", UIKit.TINT_IDLE),
			int(entry.get("price", 0)), _state(id), id == shown_id, _on_item.bind(id)))

func _refresh_action() -> void:
	for child in _action_holder.get_children():
		_action_holder.remove_child(child)
		child.queue_free()
	var entry := _entry(shown_id)
	if entry.is_empty():
		return
	_action_holder.add_child(SkinShopRow.action(
		_state(shown_id), int(entry.get("price", 0)), Progression.crystals(), _on_action,
		wants_crystals.emit))

func _on_item(id: String) -> void:
	if id == shown_id:
		return
	shown_id = id
	_showcase_show(id)
	_refresh_action()
	_refresh_list()

## Um toque só: compra E equipa (ver feedback_clique_extra_e_bug). Sem
## cristais o botão nem liga (SkinShopRow.action).
func _on_action() -> void:
	var state := _state(shown_id)
	var ok := false
	if state == "shop":
		ok = _buy(shown_id) and _equip(shown_id)
	elif state == "owned":
		ok = _equip(shown_id)
	AudioManager.play_ui("Sucesso" if ok else "Erro")
	if ok:
		wallet_changed.emit()
	_refresh_action()
	_refresh_list()

func _entry(id: String) -> Dictionary:
	for entry in _entries():
		if str(entry.get("id", "")) == id:
			return entry
	return {}

## ── o que cada página preenche ──
func _entries() -> Array:
	return []

func _equipped_id() -> String:
	return "padrao"

## "equipped" / "owned" / "shop"
func _state(_id: String) -> String:
	return "equipped"

func _buy(_id: String) -> bool:
	return false

func _equip(_id: String) -> bool:
	return false

func _showcase_build() -> Control:
	return Control.new()

func _showcase_show(_id: String) -> void:
	pass

func _refresh_top() -> void:
	pass

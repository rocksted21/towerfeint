extends Control
class_name SceneShowcase
## scene_showcase.gd — vitrine simples da janela SKINS (2026-09-19): mostra
## UMA cena 2D (o núcleo com o idle dele) dentro de um SubViewport no zoom
## da partida (2x), sem lógica nenhuma. A irmã com combate é TowerSkinArena.
## ver docs/notas/ui__hero_select__skins__scene_showcase.md#cabecalho

const VIEW := Vector2(300.0, 186.0)
const ZOOM := 2
const BG := Color(0.075, 0.06, 0.125)
const FLOOR := Color(0.13, 0.105, 0.19)

var _viewport: SubViewport
var _world: Node2D
var _packed: PackedScene
## Ajuste fino da cena dentro da vitrine (o pé do núcleo fica em y=0).
var offset := Vector2(0.0, 10.0)

func _ready() -> void:
	custom_minimum_size = VIEW
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var container := SubViewportContainer.new()
	container.stretch = true
	container.stretch_shrink = ZOOM
	container.custom_minimum_size = VIEW
	container.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	container.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(container)
	_viewport = SubViewport.new()
	_viewport.disable_3d = true
	_viewport.gui_disable_input = true
	_viewport.handle_input_locally = false
	_viewport.render_target_update_mode = SubViewport.UPDATE_WHEN_PARENT_VISIBLE
	_viewport.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	container.add_child(_viewport)
	visibility_changed.connect(_on_visibility_changed)

func show_scene(packed: PackedScene) -> void:
	_packed = packed
	if is_visible_in_tree():
		_rebuild()

func _on_visibility_changed() -> void:
	if is_visible_in_tree():
		if _packed != null:
			_rebuild()
	else:
		_clear()

func _clear() -> void:
	if _world != null and is_instance_valid(_world):
		_viewport.remove_child(_world)
		_world.queue_free()
	_world = null

func _rebuild() -> void:
	_clear()
	_world = Node2D.new()
	_world.position = Vector2(VIEW.x / float(ZOOM) * 0.5, VIEW.y / float(ZOOM) * 0.6)
	_viewport.add_child(_world)
	var ground := Node2D.new()
	ground.z_index = -10
	ground.z_as_relative = false
	ground.draw.connect(func() -> void:
		var half := VIEW / float(ZOOM) * 0.5
		ground.draw_rect(Rect2(-half.x - 4.0, -_world.position.y - 4.0, VIEW.x / float(ZOOM) + 8.0, VIEW.y / float(ZOOM) + 8.0), BG, true)
		ground.draw_rect(Rect2(-half.x - 4.0, -6.0, VIEW.x / float(ZOOM) + 8.0, 30.0), FLOOR, true)
	)
	_world.add_child(ground)
	if _packed == null:
		return
	var node := _packed.instantiate() as Node2D
	if node == null:
		return
	node.position = offset
	_world.add_child(node)

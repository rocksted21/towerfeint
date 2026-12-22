extends Node
class_name TerrainCliffOcclusion

## Componente reutilizável: coloque esta cena dentro da raiz de qualquer terreno
## e configure os TileMapLayer/tiles do cliff no Inspector.
## ver scenes/terrenos/TerrainCliffOcclusion.tscn

const CliffOcclusionScript := preload("res://scripts/rendering/cliff_occlusion.gd")
const DEFAULT_QUADRANT_SIZE := 16

@export var source_id := 0
@export var source_layer_names: Array[String] = ["Bloco NORTE", "Bloco SUL"]
@export var front_atlas_coords: Array[Vector2i] = [
	Vector2i(11, 0), Vector2i(12, 0), Vector2i(13, 0),
	Vector2i(11, 1), Vector2i(12, 1),
	Vector2i(11, 2), Vector2i(11, 3), Vector2i(11, 4),
	Vector2i(12, 2),
]
@export var front_z := 0
@export var rendering_quadrant_size := DEFAULT_QUADRANT_SIZE

var _installed := false

func _ready() -> void:
	install()


func install() -> void:
	if _installed or get_parent() == null:
		return
	_installed = true
	CliffOcclusionScript.install(
		get_parent(),
		rendering_quadrant_size,
		source_layer_names,
		front_atlas_coords,
		source_id,
		front_z,
	)

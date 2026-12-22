extends RefCounted
class_name TowerOutline
## tower_outline.gd — o MESMO contorno do herói (shaders/hero_outline.gdshader),
## aplicado nas torres (2026-09-10, pedido do usuário: "com a tela cheia de
## tropas não dá pra diferenciar torre de adorno"). Só um pouco mais fino que o
## do herói, senão a moldura pesada em cima de uma torre pequena vira poluição.
## ver docs/notas/towers__tower_outline.md#cabecalho

const SHADER: Shader = preload("res://shaders/hero_outline.gdshader")
## Liga/desliga + espessura no Inspector (2026-09-16: DESLIGADO a pedido dele).
const TUNING: TowerOutlineTuning = preload("res://tuning/tower_outline_tuning.tres")
## Cena pode desativar o contorno colorido com metadata no nó raiz.
const DISABLE_OUTLINE_META := &"disable_team_outline"

## Aplica o contorno só na arte DA TORRE — TileMapLayer (a base, os 3 níveis) e…
## ver docs/notas/towers__tower_outline.md#apply
static func apply(root: Node, color: Color) -> void:
	if root == null or not TUNING.enabled or _outline_disabled_by_ancestor(root):
		return
	var material := ShaderMaterial.new()
	material.shader = SHADER
	material.set_shader_parameter("outline_color", color)
	material.set_shader_parameter("outline_width", TUNING.outline_width)
	_apply_material(root, material)

static func _outline_disabled_by_ancestor(node: Node) -> bool:
	var current := node
	while current != null:
		if current.get_meta(DISABLE_OUTLINE_META, false):
			return true
		current = current.get_parent()
	return false

## SÓ os dois tipos que são de verdade o CORPO parado da torre. Bug do usuário
## (2026-09-10, print): recursão cega em TODO CanvasItem também pegava o
## PROJÉTIL, que fica parentado embaixo da torre enquanto viaja — e a arte dele…
## ver docs/notas/towers__tower_outline.md#bloco-2
static func _apply_material(node: Node, material: ShaderMaterial) -> void:
	if node is TileMapLayer or node is AnimatedSprite2D:
		node.material = material
	for child in node.get_children():
		_apply_material(child, material)

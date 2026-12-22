extends RefCounted
class_name AdornoTint
## adorno_tint.gd — o CENÁRIO PERDE COR PRA TORRE GANHAR (2026-09-09, pedido do
## usuário).
## ver docs/notas/rendering__adorno_tint.md#cabecalho

const SHADER: Shader = preload("res://shaders/adorno_desatura.gdshader")


## Pinta as camadas de adorno de `root` (a cópia de um lado do campo) com o
## dessaturador. Só mexe em TileMapLayer: as velas e outros props Node2D são
## filhos das camadas mas têm material próprio (nenhum), então continuam com a
## cor cheia — a chama acesa é justamente o que NÃO deve apagar.
static func apply(root: Node, tuning: TerrainArenaTuning) -> void:
	if root == null or tuning == null:
		return
	var sair := _material(tuning.adorno_sair_saturacao, tuning.adorno_sair_brilho)
	var fixo := _material(tuning.adorno_fixo_saturacao, tuning.adorno_fixo_brilho)
	if sair == null and fixo == null:
		return
	for node in _all_layers(root):
		var eh_sair: bool = str(node.name) == str(tuning.camada_adorno_sair)
		var mat: ShaderMaterial = sair if eh_sair else fixo
		if mat != null:
			node.material = mat


## Um material por par de valores — os dois lados do campo compartilham, e
## null quando não há nada a fazer (saturação cheia e brilho neutro), pra não
## pagar um shader por camada à toa.
static func _material(saturacao: float, brilho: float) -> ShaderMaterial:
	if is_equal_approx(saturacao, 1.0) and is_equal_approx(brilho, 1.0):
		return null
	var mat := ShaderMaterial.new()
	mat.shader = SHADER
	mat.set_shader_parameter("saturacao", saturacao)
	mat.set_shader_parameter("brilho", brilho)
	return mat


static func _all_layers(root: Node) -> Array:
	var out: Array = []
	var pilha: Array = [root]
	while not pilha.is_empty():
		var n: Node = pilha.pop_back()
		if n is TileMapLayer:
			out.append(n)
		for c in n.get_children():
			pilha.append(c)
	return out

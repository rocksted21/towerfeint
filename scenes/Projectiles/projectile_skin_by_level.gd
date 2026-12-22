extends Node2D
## Projétil de UMA cena só reaproveitado pra várias skins (2026-09-02, pedido
## do usuário: "opção 2, apenas pela skin" — trocar tile por script em vez de
## duplicar a cena inteira pra cada nível/variação, como
## Projectile_Torre_Orc_Base1/2/3_armor.tscn faziam).
##
## Os children listados em SKIN_LAYERS (hoje "corpo" e "cabeça", ver a cena)
## continuam existindo os dois juntos — só o `tile_map_data` de cada um troca
## pra representar a skin escolhida. Cada bloco de bytes abaixo foi copiado
## exatamente das cenas antigas (Base1/2/3_armor.tscn), que já desenhavam
## certo: é o jeito seguro de trocar sem reabrir o editor Godot pra remontar
## célula a célula um formato binário que não é feito pra mexer à mão.
##
## `skin_level` decide qual bloco aplica em cada layer no _ready. Quem
## instancia esta cena pode chamar set_skin_level(nivel) ANTES do _ready
## rodar (mesmo frame do instantiate/add_child) pra trocar a skin sem
## precisar de uma cena por nível — ver TowerSupport._fire_shield_projectile,
## que já chama isso sozinho quando o projétil tem o método.
@export_range(1, 3, 1) var skin_level: int = 1

# "var" e não "const": PackedByteArray([...]) é uma CHAMADA de construtor, e
# GDScript não aceita chamada de função dentro de expressão const — mesmo com
# os valores todos literais. O dado em si nunca muda depois de montado, só a
# palavra-chave que precisou trocar.
var corpo_tile_data := {
	1: PackedByteArray([0, 0, 0, 0, 0, 0, 2, 0, 22, 0, 2, 0, 0, 0]),
	2: PackedByteArray([0, 0, 0, 0, 0, 0, 2, 0, 22, 0, 4, 0, 0, 0]),
	3: PackedByteArray([0, 0, 0, 0, 0, 0, 2, 0, 22, 0, 6, 0, 0, 0]),
}
var cabeca_tile_data := {
	1: PackedByteArray([0, 0, 0, 0, 0, 0, 2, 0, 20, 0, 2, 0, 0, 0]),
	2: PackedByteArray([0, 0, 0, 0, 0, 0, 2, 0, 20, 0, 4, 0, 0, 0]),
	3: PackedByteArray([0, 0, 0, 0, 0, 0, 2, 0, 20, 0, 6, 0, 0, 0]),
}

func _ready() -> void:
	_apply_skin()

## Chame antes do _ready (logo após instantiate(), antes de add_child) pra
## escolher a skin dinamicamente — é o que TowerSupport._fire_shield_projectile
## faz, passando o nível da torre que disparou.
func set_skin_level(level: int) -> void:
	skin_level = clampi(level, 1, 3)
	if is_inside_tree():
		_apply_skin()

func _apply_skin() -> void:
	var corpo := get_node_or_null("corpo") as TileMapLayer
	var cabeca := get_node_or_null("cabeca") as TileMapLayer
	if corpo != null:
		corpo.tile_map_data = corpo_tile_data.get(skin_level, corpo_tile_data[1])
	if cabeca != null:
		cabeca.tile_map_data = cabeca_tile_data.get(skin_level, cabeca_tile_data[1])

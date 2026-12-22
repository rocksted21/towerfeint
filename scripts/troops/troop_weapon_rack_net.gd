extends RefCounted
class_name TroopWeaponRackNet

## troop_weapon_rack_net.gd — faz o rack de armas da torre elite do Orc (ver
## orc_carried_weapons.gd) existir também no CLIENTE.
## ver docs/notas/troops__troop_weapon_rack_net.md#cabecalho

## A tabela das 3 cenas de arma.
## ver docs/notas/troops__troop_weapon_rack_net.md#effectscenes
const EffectScenes := preload("res://scripts/data/effect_scenes.gd")

## Índice inválido (cena que não está na tabela) — some da lista em vez de
## virar arma errada no cliente.
const _NO_SCENE := -1


## HOST: registra na tropa o que o rack está carregando AGORA.
## ver docs/notas/troops__troop_weapon_rack_net.md#publish
static func publish(troop: Dictionary, rack: OrcCarriedWeapons) -> void:
	var indices: Array = []
	if rack != null and is_instance_valid(rack):
		for path in rack.scene_paths():
			var index := _scene_index(str(path))
			if index != _NO_SCENE:
				indices.append(index)
	troop["weapon_rack"] = indices


## CLIENTE: deixa o rack pendurado no corpo igual ao que o retrato descreve.
## Roda todo frame por tropa (ver net_match.client_process) — quando nada
## mudou, sai na primeira comparação de arrays.
static func sync_client(game: Node2D, troop: Dictionary) -> void:
	var nodes: Array = troop.get("visual_nodes", [])
	if nodes.is_empty() or not is_instance_valid(nodes[0]):
		return
	var body: Node2D = nodes[0]
	var want: Array = _paths(troop.get("weapon_rack", []))
	var rack := body.get_node_or_null(game.WEAPON_EFFECT_NODE_NAME) as OrcCarriedWeapons
	if rack == null:
		if want.is_empty():
			return
		rack = _new_rack(game, body)
	var have: Array = rack.scene_paths()
	if have == want:
		return
	if want.is_empty():
		rack.drop_all_visually()
		return
	var scene: PackedScene = _scene_at(str(want[0]))
	if scene != null:
		# Atualiza a arte no mesmo rack; nunca cria armas empilhadas ao trocar de nível.
		rack.add_weapon(scene, Vector2i.ZERO)


## Mesmo nó, mesmo nome, mesmo z_index que o host cria em…
## ver docs/notas/troops__troop_weapon_rack_net.md#new-rack
static func _new_rack(game: Node2D, body: Node2D) -> OrcCarriedWeapons:
	var rack := OrcCarriedWeapons.new()
	rack.name = game.WEAPON_EFFECT_NODE_NAME
	body.add_child(rack)
	rack.z_index = 4
	return rack


static func _paths(indices: Array) -> Array:
	var caminhos: Array = EffectScenes.WEAPON_BUFF_EFFECT_PATHS
	var best_index := -1
	for raw in indices:
		var index := int(raw)
		if index < 0 or index >= caminhos.size():
			continue
		best_index = maxi(best_index, index)
	return [str(caminhos[best_index])] if best_index >= 0 else []


static func _scene_index(path: String) -> int:
	var caminhos: Array = EffectScenes.WEAPON_BUFF_EFFECT_PATHS
	for index in caminhos.size():
		if str(caminhos[index]) == path:
			return index
	return _NO_SCENE


static func _scene_at(path: String) -> PackedScene:
	var index := _scene_index(path)
	if index == _NO_SCENE:
		return null
	return EffectScenes.weapon_buff_scene(index)


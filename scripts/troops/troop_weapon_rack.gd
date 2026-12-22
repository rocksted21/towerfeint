extends RefCounted
class_name TroopWeaponRack
## troop_weapon_rack.gd — acesso à espada persistente equipada pela torre Orc.
## ver docs/notas/troops__troop_weapon_rack.md#cabecalho
var game: Node2D
var ts: TroopSystem
var core: TroopCombat

func _init(match_node: Node2D, troop_system: TroopSystem, troop_combat: TroopCombat) -> void:
	game = match_node
	ts = troop_system
	core = troop_combat

## O rack de armas do grupo (ver orc_carried_weapons.gd), ou null se ele não
## está carregando nada. Ponto único: has/count/full e o arremesso todos
## passam por aqui.
func _troop_weapon_rack(troop: Dictionary) -> OrcCarriedWeapons:
	var visual_nodes: Array = troop.get("visual_nodes", [])
	if visual_nodes.is_empty() or not is_instance_valid(visual_nodes[0]):
		return null
	return (visual_nodes[0] as Node2D).get_node_or_null(game.WEAPON_EFFECT_NODE_NAME) as OrcCarriedWeapons

func _troop_has_weapon_effect(troop: Dictionary) -> bool:
	var rack := _troop_weapon_rack(troop)
	return rack != null and rack.count() > 0

## Quantas espadas persistentes a tropa carrega agora (0 ou 1).
func _troop_weapon_count(troop: Dictionary) -> int:
	var rack := _troop_weapon_rack(troop)
	return rack.count() if rack != null else 0

## Compatibilidade com o estado do rack de espada única.
## ver docs/notas/troops__troop_weapon_rack.md#troop-weapon-rack-is-full
func _troop_weapon_rack_is_full(troop: Dictionary) -> bool:
	var rack := _troop_weapon_rack(troop)
	return rack != null and rack.is_full()

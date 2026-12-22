extends RefCounted
class_name TroopCombatWeaponSmash

## Anima a espada persistente da Elite do Orc junto do ataque normal da tropa.
## O dano continua sendo calculado e aplicado pelo combate uma única vez.
const ORC_WEAPON_IMPACT_SCENE := preload("res://scenes/effects/OrcWeaponImpact.tscn")

var game: Node2D
var ts: TroopSystem


func _init(match_node: Node2D, troop_system: TroopSystem) -> void:
	game = match_node
	ts = troop_system


func _prepare_weapon_attack(troop: Dictionary, enemy: Dictionary, impact_delay: float) -> void:
	var rack := ts.combat.rack._troop_weapon_rack(troop)
	if rack == null:
		return
	rack.prepare_attack(ts._troop_world_position(enemy), impact_delay)


## Chamado no mesmo passo em que o golpe real é aplicado ao alvo.
func _land_weapon_attack(troop: Dictionary, enemy: Dictionary) -> void:
	var rack := ts.combat.rack._troop_weapon_rack(troop)
	if rack == null:
		return
	var target_position: Vector2 = ts._troop_world_position(enemy)
	rack.land_attack(target_position)
	HeroUltimateFx.spawn(game, ORC_WEAPON_IMPACT_SCENE, target_position, 1)

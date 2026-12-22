extends Node
## Conferência isolada da defesa; não inicia uma partida.
const Damage = preload("res://scripts/troops/troop_combat_damage.gd")
const TUNING = preload("res://tuning/hero_skill_tuning.tres")

class DamageGame extends Node2D:
	var animation_clock := 10.0

class DamageCombat extends RefCounted:
	var hero_defense := 0
	func _hero_buff_value(_team: String, _attr: String) -> int:
		return hero_defense
	func _troop_buff_field(troop: Dictionary, icon: String, field: String, fallback: int) -> int:
		for buff in troop.get("buffs", []):
			if str(buff.get("icon", "")) == icon:
				return int(buff.get(field, fallback))
		return fallback

var failures := 0
var checks := 0

func _ready() -> void:
	var game := DamageGame.new()
	var combat := DamageCombat.new()
	var damage = Damage.new(game, null, combat)
	var troop := {"team": "blue", "buffs": []}
	_check("tuning", float(TUNING.drum_defense_pct), 20.0)
	_check("sem tambor", damage._apply_armor_defense(troop, 10.0), 10.0)
	troop["drum_until"] = 11.0
	_check("tambor ativo", damage._apply_armor_defense(troop, 10.0), 8.0)
	troop["drum_until"] = 12.0
	_check("renovar não acumula", damage._apply_armor_defense(troop, 10.0), 8.0)
	troop["team"] = "red"
	_check("time vermelho", damage._apply_armor_defense(troop, 10.0), 8.0)
	troop["drum_until"] = 10.0
	_check("prazo expirado", damage._apply_armor_defense(troop, 10.0), 10.0)
	troop["drum_until"] = 12.0
	troop["buffs"] = [{"icon": "armor", "value": 20}]
	combat.hero_defense = 25
	_check("defesas combinadas", damage._apply_armor_defense(troop, 10.0), 4.8)
	troop["drum_until"] = 10.0
	_check("outras defesas após expiração", damage._apply_armor_defense(troop, 10.0), 6.0)
	troop["drum_until"] = 12.0
	troop["buffs"] = [{"icon": "shield", "stacks": 1}]
	combat.hero_defense = 0
	_check("escudo consumível", damage._apply_armor_defense(troop, 10.0), 0.0)
	_check("tambor depois do escudo", damage._apply_armor_defense(troop, 10.0), 8.0)
	_check("sem dano", damage._apply_armor_defense(troop, 0.0), 0.0)
	_check("tooltip", 1.0 if "20% DEF" in TUNING.tooltip_for("drum") else 0.0, 1.0)
	game.free()
	print("GORLAS DEF: %d verificações, %d falhas" % [checks, failures])
	get_tree().quit(1 if failures > 0 else 0)

func _check(label: String, actual: float, expected: float) -> void:
	checks += 1
	if not is_equal_approx(actual, expected):
		failures += 1
		push_error("%s: recebido %s, esperado %s" % [label, actual, expected])

extends Node
const Mana = preload("res://scripts/match/hero_mana.gd")
const Guard = preload("res://scripts/towers/tower_guard.gd")
const Preview = preload("res://scripts/rendering/tower_hit_preview.gd")

class Phase extends RefCounted:
	func running() -> bool:
		return true

class Assault extends RefCounted:
	var charging := true
	func charging_on(_team: String, _cell: Vector2i) -> bool:
		return charging
	func _damage(_team: String) -> float:
		return 1.0

class Health extends RefCounted:
	var guard
	var shield := false
	func can_be_hit(_cell: Vector2i) -> bool:
		return true
	func shielded(_cell: Vector2i) -> bool:
		return shield
	func life(_cell: Vector2i) -> float:
		return 1.0
	func level_life(_cell: Vector2i) -> float:
		return 1.0

class Game extends Node2D:
	var local_team := "blue"
	var tower_health = Health.new()
	var tower_assault = Assault.new()
	var hero_mana
	var towers := {Vector2i(3, 3): "red"}
	var game_over := false
	var combat_phase = Phase.new()
	func _local_build_team() -> String:
		return local_team

var checks := 0
var failures := 0
func _ready() -> void:
	var game := Game.new()
	game.tower_health.guard = Guard.new(game)
	var guard = game.tower_health.guard
	var tuning = load("res://tuning/hero_mana_tuning.tres").duplicate()
	tuning.home_only = false
	game.hero_mana = Mana.new(game, tuning)
	var mana = game.hero_mana
	var cell := Vector2i(3, 3)
	for defender in ["blue", "red"]:
		game.local_team = "red" if defender == "blue" else "blue"
		game.towers[cell] = defender
		mana.set_pips(defender, 3.0)
		guard._armed[defender] = {"cell": cell, "locked": false}
		mana.spend_concealed(defender, 2)
		_check("real payment " + defender, mana.value(defender) == 1.0)
		_check("cannot spend hidden mana " + defender, not mana.has(defender, 2))
		_check("opponent masked " + defender, mana.shown_value(defender) == 3.0)
		_check("lethal preview stays " + defender, bool(Preview.of(game, cell).get("lethal", false)))
		game.local_team = defender
		_check("owner real balance " + defender, mana.shown_value(defender) == 1.0)
		_check("owner defense feedback " + defender, Preview.of(game, cell).is_empty())
		game.local_team = "red" if defender == "blue" else "blue"
		var replica = Mana.new(game, tuning)
		replica.load_net_state(mana.net_state())
		_check("network mask " + defender, replica.shown_value(defender) == 3.0)
		_check("network real " + defender, replica.value(defender) == 1.0)
		mana.tick(float(tuning.seconds_per_pip) * 0.5)
		_check("masked regeneration " + defender, is_equal_approx(mana.shown_value(defender), minf(3.5, mana.max_pips())))
		guard.on_block(defender)
		_check("block reveals " + defender, mana.shown_value(defender) == mana.value(defender))
		mana.set_pips(defender, float(mana.max_pips()))
		mana.spend_concealed(defender, 2)
		mana.tick(float(tuning.seconds_per_pip) * 0.5)
		_check("full bar stays full " + defender, mana.shown_full(defender) and not mana.full(defender))
		guard._armed[defender] = {}
		_check("cancel reveals " + defender, mana.shown_value(defender) == mana.value(defender))
		mana.reveal(defender)
	game.tower_health.shield = true
	_check("public shield suppresses preview", Preview.of(game, cell).is_empty())
	game.tower_health.shield = false
	game.tower_assault.charging = false
	_check("impact ends preview", Preview.of(game, cell).is_empty())
	game.free()
	print("DEFENDER SURPRESA: %d verificações, %d falhas" % [checks, failures])
	get_tree().quit(1 if failures else 0)

func _check(label: String, condition: bool) -> void:
	checks += 1
	if not condition:
		failures += 1
		push_error(label)

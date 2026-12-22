extends RefCounted
## tower_shield_cast.gd — o ESCUDO da torre com CORPO (2026-09-26, playtest): o
## herói faz o golpe e ARREMESSA o escudo do Bastião do Orc na torre; a aura só
## nasce no pouso. A regra (mana, 6 s) segue em tower_health.gd, instantânea.
## Preload, não class_name. ver docs/notas/towers__tower_shield_cast.md#cabecalho
const TUNING = preload("res://tuning/tower_assault_tuning.tres")
## Trava de segurança: se o pouso nunca vier, a aura aparece assim mesmo.
const FAILSAFE_SECONDS := 4.0

var game: Node2D
## time -> {"cell", "swing", "throw", "thrown", "age"} do arremesso em curso ({} = nenhum).
var _cast := {"blue": {}, "red": {}}
var _scene: PackedScene = null


func _init(match_node: Node2D) -> void:
	game = match_node
	var path := str(TUNING.cast_projectile)
	if path != "" and ResourceLoader.exists(path):
		_scene = load(path)


func on() -> bool:
	return float(TUNING.cast_swing_seconds) > 0.0 and _scene != null


## HOST (TowerHealth.try_shield): o herói de `team` vai arremessar o escudo em `cell`.
func begin(team: String, cell: Vector2i) -> void:
	if not on():
		return
	_cast[team] = {"cell": cell, "swing": float(TUNING.cast_swing_seconds), "throw": float(TUNING.cast_throw_at), "thrown": false, "age": 0.0}


## HOST, todo quadro de simulação com o mundo andando (via TowerHealth.tick).
func tick(delta: float) -> void:
	for team in ["blue", "red"]:
		var cast: Dictionary = _cast[team]
		if cast.is_empty():
			continue
		cast.age = float(cast.age) + delta
		cast.swing = float(cast.swing) - delta
		if not bool(cast.thrown):
			cast.throw = float(cast.throw) - delta
			if float(cast.throw) <= 0.0:
				cast.thrown = true
				_throw(team, cast.cell)
		if float(cast.age) > FAILSAFE_SECONDS:
			_cast[team] = {}


## O escudo sai da mão do herói e voa até a torre (o mesmo voo giratório do Bastião).
func _throw(team: String, cell: Vector2i) -> void:
	var ts = game.tower_system
	var from: Vector2 = HeroMotion.draw_pos(game, team) + TUNING.cast_hand_offset
	var to: Vector2 = ts._tower_visual_position(cell, ts._tower_slot(cell), ts._tower_level(cell)) + TUNING.shield_fx_offset
	ts.support._fire_shield_projectile(cell, from, to, false, _land.bind(team, cell), _scene)


func _land(team: String, cell: Vector2i) -> void:
	if _cast[team].get("cell", Vector2i(-1, -1)) == cell:
		_cast[team] = {}


## Golpe do herói AGORA (o desenho pergunta; vale no cliente pelo retrato).
func swinging(team: String) -> bool:
	var cast: Dictionary = _cast.get(team, {})
	return not cast.is_empty() and float(cast.get("swing", 0.0)) > 0.0


func target(team: String) -> Vector2i:
	return _cast.get(team, {}).get("cell", Vector2i(-1, -1))


## O escudo dessa torre ainda está voando? A aura espera o pouso.
func pending(cell: Vector2i) -> bool:
	for team in ["blue", "red"]:
		if _cast[team].get("cell", Vector2i(-1, -1)) == cell:
			return true
	return false


## Retrato: [alvo.x, alvo.y, batendo 0/1] por time, [] sem arremesso.
func net_state() -> Dictionary:
	var out := {}
	for team in ["blue", "red"]:
		var cast: Dictionary = _cast[team]
		out["tc_" + str(team).substr(0, 1)] = [] if cast.is_empty() else [cast.cell.x, cast.cell.y, 1 if swinging(team) else 0]
	return out


func load_net_state(snap: Dictionary) -> void:
	for team in ["blue", "red"]:
		var key: String = "tc_" + str(team).substr(0, 1)
		if not snap.has(key):
			continue
		var row: Variant = snap.get(key, [])
		if row is Array and row.size() >= 3:
			_cast[team] = {"cell": Vector2i(int(row[0]), int(row[1])), "swing": 1.0 if int(row[2]) == 1 else 0.0}
		else:
			_cast[team] = {}

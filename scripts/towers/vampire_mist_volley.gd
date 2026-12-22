extends RefCounted
## vampire_mist_volley.gd — a NÉVOA GUIADA da elite do Vampiro (2026-09-28):
## um fio de névoa por alvo e tiros restantes em pontos aleatórios, até o teto
## do leque (2/4/6 no teste atual), como as outras elites de área. Liga/desliga em
## tuning/vampire_mist_tuning.tres.
## ver docs/notas/towers__vampire_mist_volley.md#cabecalho

const TUNING := preload("res://tuning/vampire_mist_tuning.tres")
const LAZY_ART := preload("res://scripts/data/lazy_art.gd")
const PROJECTILE_VISUAL_DEPTH := preload("res://scripts/rendering/projectile_visual_depth.gd")
const WISP_SCENE_PATH := "res://scenes/Projectiles/VampireMistWisp.tscn"


static func enabled() -> bool:
	return TUNING != null and TUNING.enabled


## Dispara a salva cheia a partir de `from`: primeiro nos alvos vivos, depois
## em pontos aleatórios da área. Devolve quando o último fio sai.
## ver docs/notas/towers__vampire_mist_volley.md#launch
static func launch(game: Node2D, core, cell: Vector2i, owner: String, enemies: Array[Dictionary], damage: int, from: Vector2, shot_beat: int) -> float:
	if not is_instance_valid(game) or int(game.beat) != shot_beat:
		return 0.0
	var live: Array[Dictionary] = []
	for enemy in enemies:
		if game.troop_system._group_count(enemy) > 0:
			live.append(enemy)
	if not live.is_empty():
		TowerAim.sort_troops(game, cell, live, from)
	var cap: int = TowerDamage.BASELINE.elite_max_targets(core._tower_level(cell))
	if cap > 0 and live.size() > cap:
		live = live.slice(0, cap)
	var targets: Array = live
	if EliteVolley.enabled():
		targets = EliteVolley.fill(game, core, cell, targets)
	if targets.is_empty():
		return 0.0
	var shot := func(target) -> void:
		if target is Vector2:
			_launch_ground_wisp(game, core, cell, owner, target, damage, from, shot_beat)
		else:
			_launch_wisp(game, core, cell, owner, target, damage, from, shot_beat)
	var delay := maxf(float(TUNING.launch_delay), 0.0)
	if is_zero_approx(delay):
		EliteFanCadence.fire(game, core, cell, owner, targets, shot)
	else:
		var timer := game.get_tree().create_timer(delay)
		timer.timeout.connect(func() -> void: _fire_later(game, core, cell, owner, targets, shot, shot_beat))
	return delay + float(targets.size() - 1) * EliteFanCadence.step_for(core, cell, targets.size())


## A torre pode cair, ser capturada ou apagada durante a espera do 1º fio.
static func _fire_later(game: Node2D, core, cell: Vector2i, owner: String, targets: Array, shot: Callable, shot_beat: int) -> void:
	if not is_instance_valid(game) or int(game.beat) != shot_beat:
		return
	if str(game.towers.get(cell, "neutral")) != owner or core._is_tower_disabled(cell) or game.blackout_hits(owner):
		return
	EliteFanCadence.fire(game, core, cell, owner, targets, shot)


static func _launch_wisp(game: Node2D, core, cell: Vector2i, owner: String, target: Dictionary, damage: int, from: Vector2, shot_beat: int) -> void:
	if not is_instance_valid(game) or int(game.beat) != shot_beat or game.troop_system._group_count(target) <= 0:
		return
	var scene := LAZY_ART.scene(WISP_SCENE_PATH)
	if scene == null:
		return
	var wisp := scene.instantiate() as Node2D
	if wisp == null:
		return
	wisp.set("level", core._tower_level(cell))
	game.add_child(wisp)
	wisp.global_position = from
	PROJECTILE_VISUAL_DEPTH.set_below_actors(wisp)
	wisp.call("launch", game, owner, cell, target, damage, float(TUNING.wisp_speed), shot_beat)
	core.vampire._vampire_play_skeleton_shot(cell)


## Tiros que completam a salva voam até um ponto aleatório da própria área.
static func _launch_ground_wisp(game: Node2D, core, cell: Vector2i, owner: String, point: Vector2, damage: int, from: Vector2, shot_beat: int) -> void:
	if not is_instance_valid(game) or int(game.beat) != shot_beat:
		return
	var scene := LAZY_ART.scene(WISP_SCENE_PATH)
	if scene == null:
		return
	var wisp := scene.instantiate() as Node2D
	if wisp == null:
		return
	wisp.set("level", core._tower_level(cell))
	game.add_child(wisp)
	wisp.global_position = from
	PROJECTILE_VISUAL_DEPTH.set_below_actors(wisp)
	wisp.call("launch_ground", game, owner, cell, point, damage, float(TUNING.wisp_speed), shot_beat)
	core.vampire._vampire_play_skeleton_shot(cell)

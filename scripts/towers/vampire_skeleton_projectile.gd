extends Node2D
## Esqueleto disparado pelo Caixão elite do Vampiro. É um efeito/projétil
## autônomo: não entra em game.troops, não ataca de volta e não participa da
## resolução da virada.

const LAZY_ART := preload("res://scripts/data/lazy_art.gd")
const RUN_SHEET_PATHS := {
	1: "res://tilesets/enemys/skeletons-character-sprite-pack/PNG/Skeleton1/Run/Skeleton1_Run_full.png",
	2: "res://tilesets/enemys/skeletons-character-sprite-pack/PNG/Skeleton2/Run/Skeleton2_Run_full.png",
	3: "res://tilesets/enemys/skeletons-character-sprite-pack/PNG/Skeleton3/Run/Skeleton3_Run_full.png",
}
const FRAME_SIZE := 64
const FRAME_COUNT := 8
const COLLISION_RADIUS := 16.0
const MAX_FLIGHT_SECONDS := 4.0

var level: int = 1
var _game: Node2D
var _team := ""
var _target: Dictionary = {}
var _ground_point := Vector2.ZERO
var _damage := 0
var _speed := 0.0
var _ground_shot := false
var _manual_flight := false
var _client_homing := false
var _shot_beat := -1
var _flight_age := 0.0
var _sprite: AnimatedSprite2D


func _ready() -> void:
	_game = get_parent() as Node2D
	_sprite = get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
	if _sprite != null:
		_sprite.sprite_frames = _make_sprite_frames()
		_update_facing(Vector2.RIGHT.rotated(rotation), true)


## Host: projétil teleguiado. O cliente recebe uma réplica visual via
## NetMatch.record_projectile; somente o host resolve o dano.
func launch_troop(game: Node2D, team: String, target: Dictionary, damage: int, speed: float, shot_beat: int = -1) -> void:
	_game = game
	_team = team
	_target = target
	_damage = damage
	_speed = maxf(speed, 0.001)
	_manual_flight = true
	_shot_beat = shot_beat if shot_beat >= 0 else int(game.beat)
	var target_position: Vector2 = game.troop_system._troop_world_position(target)
	_record_online_projectile(target_position, int(target.get("net_id", 0)))


## Host: salva cheia que cai no chão e atinge a área ao pousar.
func launch_ground(game: Node2D, team: String, point: Vector2, damage: int, speed: float, shot_beat: int = -1) -> void:
	_game = game
	_team = team
	_ground_point = point
	_damage = damage
	_speed = maxf(speed, 0.001)
	_ground_shot = true
	_manual_flight = true
	_shot_beat = shot_beat if shot_beat >= 0 else int(game.beat)
	_record_online_projectile(point, 0)


func _process(delta: float) -> void:
	if not _manual_flight:
		# No cliente, NetVfxReplay anima a posição com um tween.
		if _client_homing:
			_update_facing(Vector2.RIGHT.rotated(global_rotation), true)
		return
	if not is_instance_valid(_game):
		queue_free()
		return
	# Uma salva atrasada não pode atravessar a virada e acertar reforços novos.
	if int(_game.beat) != _shot_beat:
		queue_free()
		return
	_flight_age += maxf(delta, 0.0)
	if _flight_age >= MAX_FLIGHT_SECONDS:
		queue_free()
		return

	var goal: Vector2
	if _ground_shot:
		goal = _ground_point
	else:
		if _target.is_empty() or _game.troop_system._group_count(_target) <= 0 \
				or str(_target.get("team", "")) == _team:
			queue_free()
			return
		goal = _game.troop_system._troop_world_position(_target)

	var direction := goal - global_position
	_update_facing(direction, false)
	var travel_distance := _speed * float(_game.CELL) * maxf(delta, 0.0)
	global_position = global_position.move_toward(goal, travel_distance)
	if global_position.distance_to(goal) > COLLISION_RADIUS:
		return
	if _ground_shot:
		_impact_ground()
	else:
		_impact_troop(goal)


## Replicado como projétil normal de VFX; os dados de combate ficam no host.
func _record_online_projectile(target_position: Vector2, target_net_id: int) -> void:
	if _game.net_match == null or not _game.net_match.has_method("record_projectile"):
		return
	var travel_time := global_position.distance_to(target_position) / maxf(_speed * float(_game.CELL), 0.001)
	_game.net_match.record_projectile(
		get_scene_file_path(),
		global_position,
		target_position,
		clampi(level, 1, 3),
		target_net_id,
		false,
		false,
		false,
		maxf(travel_time, 0.05)
	)


func _impact_troop(target_position: Vector2) -> void:
	_game._spawn_bone_impact_effect(global_position.lerp(target_position, 0.5))
	if _game.troop_system._group_count(_target) > 0:
		_game.tower_system._apply_tower_hit(_target, _damage)
	queue_free()


func _impact_ground() -> void:
	_game._spawn_bone_impact_effect(_ground_point)
	EliteVolley.ground_hit(
		_game,
		_team,
		_ground_point,
		func(enemy: Dictionary) -> void: _game.tower_system._apply_tower_hit(enemy, _damage)
	)
	queue_free()


## Chamado por NetVfxReplay quando o projétil visual chega no cliente.
func play_impact() -> void:
	if is_instance_valid(_game):
		_game._spawn_bone_impact_effect(global_position)


## Opt-in para o homing visual de NetVfxReplay. O cliente só redesenha o voo;
## a simulação e o dano continuam pertencendo ao host.
func embed_in_target(_target: Dictionary, _troop_system: Object) -> void:
	_client_homing = true


func _update_facing(direction: Vector2, use_root_rotation: bool) -> void:
	if _sprite == null or direction.is_zero_approx():
		return
	var facing := "side"
	if absf(direction.y) > absf(direction.x):
		facing = "down" if direction.y > 0.0 else "up"
	var wanted := "run_%s_lvl%d" % [facing, clampi(level, 1, 3)]
	if _sprite.sprite_frames == null or not _sprite.sprite_frames.has_animation(wanted):
		return
	if _sprite.animation != wanted:
		_sprite.play(wanted)
	_sprite.flip_h = facing == "side" and direction.x < 0.0
	# O replay genérico aponta o nó inteiro para o alvo; desfaço só a rotação
	# do desenho para manter os quadros up/down/side na vertical.
	_sprite.rotation = -rotation if use_root_rotation else 0.0


func _make_sprite_frames() -> SpriteFrames:
	var frames := SpriteFrames.new()
	var sheet_path := str(RUN_SHEET_PATHS.get(clampi(level, 1, 3), RUN_SHEET_PATHS[1]))
	var sheet := LAZY_ART.texture(sheet_path)
	if sheet == null:
		return frames
	var facings: Array[String] = ["down", "up", "side"]
	for row in range(3):
		var facing: String = facings[row]
		var animation := "run_%s_lvl%d" % [facing, clampi(level, 1, 3)]
		frames.add_animation(animation)
		frames.set_animation_loop(animation, true)
		frames.set_animation_speed(animation, 30.0)
		for column in range(FRAME_COUNT):
			var atlas := AtlasTexture.new()
			atlas.atlas = sheet
			atlas.region = Rect2(column * FRAME_SIZE, row * FRAME_SIZE, FRAME_SIZE, FRAME_SIZE)
			frames.add_frame(animation, atlas)
	return frames

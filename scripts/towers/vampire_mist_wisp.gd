extends Node2D
## vampire_mist_wisp.gd — um fio da névoa guiada da elite do Vampiro: persegue
## uma tropa ou voa até um ponto aleatório e acerta a área no pouso.
## ver docs/notas/towers__vampire_mist_wisp.md#cabecalho

## Distância (px) em que o fio conta como chegado no alvo.
const ARRIVE_RADIUS := 6.0
const MAX_FLIGHT_SECONDS := 3.0
const VISUAL_LIFT := Vector2(0, -8)

## O NetVfxReplay escreve aqui o nível de quem atirou (ver net_vfx_replay.gd).
var level: int = 1
var _game: Node2D
var _team := ""
var _cell := Vector2i(-1, -1)
var _target: Dictionary = {}
var _ground_point := Vector2.ZERO
var _ground_shot := false
var _damage := 0
var _speed := 0.0
var _flying := false
var _shot_beat := -1
var _age := 0.0
var _trail: CPUParticles2D
var _sprite: AnimatedSprite2D


func _ready() -> void:
	_game = get_parent() as Node2D
	_trail = get_node_or_null("Rastro") as CPUParticles2D
	_sprite = get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
	if _trail != null:
		_trail.position += VISUAL_LIFT
	if _sprite != null:
		_sprite.position += VISUAL_LIFT


## Host: persegue o alvo. Só o host fere; o cliente recebe o voo replicado.
func launch(game: Node2D, team: String, cell: Vector2i, target: Dictionary, damage: int, speed_cells: float, shot_beat: int = -1) -> void:
	_game = game
	_team = team
	_cell = cell
	_target = target
	_damage = damage
	_speed = maxf(speed_cells, 0.1) * float(game.CELL)
	_shot_beat = shot_beat if shot_beat >= 0 else int(game.beat)
	_flying = true
	_record_online(game.troop_system._troop_world_position(target), int(target.get("net_id", 0)))


## Host: tiro restante da salva, voa até um ponto aleatório e acerta a área.
func launch_ground(game: Node2D, team: String, cell: Vector2i, point: Vector2, damage: int, speed_cells: float, shot_beat: int = -1) -> void:
	_game = game
	_team = team
	_cell = cell
	_ground_point = point
	_ground_shot = true
	_damage = damage
	_speed = maxf(speed_cells, 0.1) * float(game.CELL)
	_shot_beat = shot_beat if shot_beat >= 0 else int(game.beat)
	_flying = true
	_record_online(point, 0)


func _process(delta: float) -> void:
	if not _flying:
		return
	# Salva atrasada não atravessa a virada (mesma regra do esqueleto).
	if not is_instance_valid(_game) or int(_game.beat) != _shot_beat:
		_vanish()
		return
	_age += maxf(delta, 0.0)
	if _age >= MAX_FLIGHT_SECONDS:
		_vanish()
		return
	var goal := _ground_point
	if not _ground_shot:
		# Alvo sumiu no caminho: o fio se desfaz e NÃO deixa nuvem.
		if _game.troop_system._group_count(_target) <= 0 or str(_target.get("team", "")) == _team:
			_vanish()
			return
		goal = _game.troop_system._troop_world_position(_target)
	global_position = global_position.move_toward(goal, _speed * maxf(delta, 0.0))
	if global_position.distance_to(goal) > ARRIVE_RADIUS:
		return
	_flying = false
	if _ground_shot:
		_impact_ground()
		return
	# Com a célula da torre: passa pela régua da elite e pelo painel de dano.
	global_position = goal
	_game.tower_system._apply_tower_hit(_target, _damage, _cell)
	play_impact()


## Host e cliente: remove o projétil no contato e mostra o impacto no alvo.
func play_impact() -> void:
	if is_instance_valid(_game) and _game.has_method("_spawn_missile_impact_effect"):
		_game._spawn_missile_impact_effect(global_position)
	_vanish()


## Opt-in do voo teleguiado do NetVfxReplay: no cliente o fio persegue o alvo em reta.
func embed_in_target(_homing: Dictionary, _troop_system: Object) -> void:
	pass


## O ponto aleatório causa dano na área e encerra o projétil com o impacto.
func _impact_ground() -> void:
	if not is_instance_valid(_game):
		_vanish()
		return
	global_position = _ground_point
	EliteVolley.ground_hit(_game, _team, _ground_point, func(enemy: Dictionary) -> void:
		_game.tower_system._apply_tower_hit(enemy, _damage, _cell)
	)
	play_impact()


func _vanish() -> void:
	_flying = false
	set_process(false)
	if _sprite != null:
		_sprite.visible = false
		_sprite.stop()
	_stop_trail()
	_free_after_particles(self)


func _stop_trail() -> void:
	if _trail != null:
		_trail.emitting = false


## Prazo de morte: solta `node` depois que o último grão dele (e dos filhos) apagar.
func _free_after_particles(node: Node) -> void:
	var longest := 0.0
	var pending: Array[Node] = [node]
	while not pending.is_empty():
		var current: Node = pending.pop_back()
		var particles := current as CPUParticles2D
		if particles != null:
			longest = maxf(longest, particles.lifetime / maxf(particles.speed_scale, 0.001))
		pending.append_array(current.get_children())
	var reaper := node.create_tween()
	reaper.tween_interval(longest * 2.0 + 0.1)
	reaper.tween_callback(node.queue_free)


## Replicado como projétil comum de VFX; o dano continua só no host.
func _record_online(target_position: Vector2, target_net_id: int) -> void:
	if _game.net_match == null or not _game.net_match.has_method("record_projectile"):
		return
	var travel_time := global_position.distance_to(target_position) / maxf(_speed, 0.001)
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

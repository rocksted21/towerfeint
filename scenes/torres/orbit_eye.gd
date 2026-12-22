extends Node2D
## orbit_eye.gd — "olho vigia" da Torre Vampire Especial (ver
## Torre_Vampire_Especial.tscn, torre1/NivelN). Fica parado respirando
## (pulsa raio pra dentro/fora) num ângulo fixo ao redor da torre até um
## inimigo entrar no alcance da torre — aí vira um "drone" autônomo (pedido
## do usuário 2026-08-24): vai sozinho até a tropa, mantendo 1 grid de
## distância, dispara 3 tiros pequenos nela, e volta pro lugar. Cada olho
## detecta e persegue POR CONTA PRÓPRIA — sem coordenação entre eles, então
## dois olhos podem escolher o mesmo alvo ao mesmo tempo, de propósito.
##
## Não depende de tower_system.gd/infernal_tower.gd pra nada disso: lê
## direto de `game` (troops/troop_system/TOWER_ARCHETYPE_STATS), do mesmo
## jeito que os módulos de torre já fazem — mas fica isolado neste arquivo.

const GHOST_EYE_SCENE := preload("res://scenes/Projectiles/GhostEye.tscn")
const TOWER_PROJECTILE_FLIGHT := preload("res://scripts/towers/tower_projectile_flight.gd")

@export var base_angle_degrees: float = 0.0
@export var orbit_radius: float = 20.0
@export var breathe_amplitude: float = 5.0
@export var breathe_speed: float = 1.2

## Só true no nível 3: de tempos em tempos o olho (quando ocioso, sem
## inimigo pra caçar) dispara pra fora até quase o alcance da torre, pausa
## piscando mais forte, e volta.
@export var dive_enabled: bool = false
@export var dive_radius: float = 60.0
@export var dive_interval_min: float = 3.0
@export var dive_interval_max: float = 6.0
@export var dive_out_duration: float = 0.4
@export var dive_hold_duration: float = 0.5
@export var dive_back_duration: float = 0.5
@export var dive_hold_scale: float = 1.35

const HOVER_DISTANCE := 32.0
## Um grid (game.CELL) a MENOS que o alcance da torre — pedido do usuário
## 2026-08-25 ("eles tão indo muito longe"). O drone passa a caçar só dentro
## de uma casca menor que a da torre, então ele nunca vai até a borda do
## alcance dela. Desde 2026-08-30 é aplicado como .grow(-TRIM) no QUADRADO de
## alcance da torre (ver TowerSystem._tower_range_rect), não mais subtraído
## de um raio em pixel.
const DETECTION_RANGE_TRIM := 32.0
const APPROACH_SPEED := 130.0
const RETURN_SPEED := 130.0
const ARRIVE_THRESHOLD := 5.0
const SCAN_INTERVAL := 0.3
const SHOTS_PER_ENGAGEMENT := 2
const SHOT_INTERVAL := 0.3
const SHOT_TRAVEL_TIME := 0.12
const MINI_SHOT_DAMAGE := 1
const MINI_SHOT_SCALE := 0.6
## Torre "ficou forte demais" (usuário 2026-08-24): o culpado real não era o
## dano por tiro (já no piso, 1) e sim a falta de descanso — o olho voltava
## e no scan seguinte (0.3s depois) já reengajava, então enquanto um inimigo
## ficasse no alcance ele batia sem parar. Este cooldown é o freio de
## verdade; SHOTS_PER_ENGAGEMENT caiu de 3 pra 2 como reforço.
const ENGAGEMENT_COOLDOWN := 4.0

enum _State { ORBIT, APPROACH, ATTACK, RETURN }

var _phase := 0.0
var _diving := false
var _eye: Node2D
var _direction: Vector2
var _state := _State.ORBIT
var _scan_elapsed := 0.0
var _shot_elapsed := 0.0
var _shots_fired := 0
var _target_index := -1
var _game: Node2D
var _engagement_cooldown_remaining := 0.0

func _ready() -> void:
	_phase = randf() * TAU
	_direction = Vector2.RIGHT.rotated(deg_to_rad(base_angle_degrees))
	_eye = GHOST_EYE_SCENE.instantiate() as Node2D
	_eye.set("trailing", false)
	add_child(_eye)
	position = _direction * orbit_radius
	_game = get_tree().current_scene
	if dive_enabled:
		_schedule_next_dive()

func _process(delta: float) -> void:
	# Bug do "drone fantasma" (2026-08-25): Nivel1/2/3 coexistem na árvore e
	# tower_system só troca o `visible` deles conforme o nível da torre — e
	# visible=false NÃO para o _process. Então os 2 olhos do Nivel2 e os 3 do
	# Nivel3 continuavam caçando e atirando invisíveis (os mini-tiros são
	# filhos do nó da partida, não do nível escondido, por isso apareciam).
	# Era também a razão real da torre "ficar muito forte": 6 drones no ar em
	# vez de 1. Olho de nível escondido não faz nada e volta pra âncora.
	if not is_visible_in_tree():
		if _state != _State.ORBIT:
			_reset_to_anchor()
		return
	match _state:
		_State.ORBIT:
			_process_orbit(delta)
		_State.APPROACH:
			_process_approach(delta)
		_State.ATTACK:
			_process_attack(delta)
		_State.RETURN:
			_process_return(delta)

## Volta na hora pro ponto de órbita e zera o engajamento — usado quando o
## nível deste olho deixa de ser o visível no meio de uma caçada, pra ele não
## retomar de onde parou quando a torre voltar a mostrar esse nível.
func _reset_to_anchor() -> void:
	_target_index = -1
	_shots_fired = 0
	_engagement_cooldown_remaining = 0.0
	_state = _State.ORBIT
	position = _direction * orbit_radius

func _process_orbit(delta: float) -> void:
	if not _diving:
		_phase += delta * breathe_speed
		position = _direction * (orbit_radius + sin(_phase) * breathe_amplitude)
	if _engagement_cooldown_remaining > 0.0:
		_engagement_cooldown_remaining -= delta
		return
	_scan_elapsed += delta
	if _scan_elapsed < SCAN_INTERVAL:
		return
	_scan_elapsed = 0.0
	var found := _find_enemy_in_range()
	if found >= 0:
		_target_index = found
		_state = _State.APPROACH

func _process_approach(delta: float) -> void:
	if not _valid_target(_target_index):
		_begin_return()
		return
	var target_position: Vector2 = _game.troop_system._troop_world_position(_game.troops[_target_index])
	var hover := _hover_point(target_position)
	global_position = global_position.move_toward(hover, APPROACH_SPEED * delta)
	if global_position.distance_to(hover) <= ARRIVE_THRESHOLD:
		_shots_fired = 0
		_shot_elapsed = SHOT_INTERVAL
		_state = _State.ATTACK

func _process_attack(delta: float) -> void:
	if not _valid_target(_target_index):
		_begin_return()
		return
	var target_position: Vector2 = _game.troop_system._troop_world_position(_game.troops[_target_index])
	# a tropa pode andar durante a rajada — segue ajustando a distância.
	global_position = global_position.move_toward(_hover_point(target_position), APPROACH_SPEED * delta)
	_shot_elapsed += delta
	if _shot_elapsed < SHOT_INTERVAL:
		return
	_shot_elapsed = 0.0
	_fire_mini_shot(target_position, _target_index)
	_shots_fired += 1
	if _shots_fired >= SHOTS_PER_ENGAGEMENT:
		_begin_return()

func _process_return(delta: float) -> void:
	var anchor_local := _direction * orbit_radius
	var anchor_global: Vector2 = get_parent().to_global(anchor_local)
	global_position = global_position.move_toward(anchor_global, RETURN_SPEED * delta)
	if global_position.distance_to(anchor_global) <= ARRIVE_THRESHOLD:
		position = anchor_local
		_state = _State.ORBIT
		# Não reagenda mergulho aqui: a corrente de _schedule_next_dive já
		# está rodando desde o _ready (e se reagenda sozinha em _end_dive).
		# Chamar de novo a cada volta empilhava uma corrente NOVA por
		# engajamento, e o olho de nível 3 ia mergulhando cada vez mais.

func _begin_return() -> void:
	_target_index = -1
	_engagement_cooldown_remaining = ENGAGEMENT_COOLDOWN
	_state = _State.RETURN

func _hover_point(target_position: Vector2) -> Vector2:
	var to_target := target_position - global_position
	if to_target.is_zero_approx():
		return global_position
	return target_position - to_target.normalized() * HOVER_DISTANCE

## Alcance de detecção: o MESMO alcance da torre que carrega o olho (o
## quadrado padrão, ver TowerSystem._tower_reaches — padronização 2026-08-30,
## antes era o raio em pixel de game.TOWER_ARCHETYPE_STATS["especial"]), assim
## o olho só sai caçando quando o inimigo já entrou no alcance de ataque da
## torre como um todo.
func _find_enemy_in_range() -> int:
	if _game == null:
		return -1
	var cell := _current_tower_cell()
	if cell.x < 0:
		return -1
	var owner: String = str(_game.towers.get(cell, "neutral"))
	# O quadrado da torre encolhido de DETECTION_RANGE_TRIM em toda volta — é
	# assim que o drone continua caçando só dentro de uma casca menor que a da
	# torre, como desde 2026-08-25.
	var hunt_rect: Rect2 = _game.tower_system._tower_range_rect(cell, _game.tower_system._tower_slot(cell)).grow(-DETECTION_RANGE_TRIM)
	for index in _game.troops.size():
		var troop: Dictionary = _game.troops[index]
		if str(troop.team) == owner or _game.troop_system._group_count(troop) <= 0:
			continue
		if hunt_rect.has_point(_game.troop_system._troop_world_position(troop)):
			return index
	return -1

func _valid_target(index: int) -> bool:
	if _game == null or index < 0 or index >= _game.troops.size():
		return false
	var troop: Dictionary = _game.troops[index]
	return str(troop.team) != _current_tower_owner() and _game.troop_system._group_count(troop) > 0

## Sobe a árvore até achar o nó que está registrado em game.tower_nodes
## (a raiz da torre) e devolve o dono daquela célula. Sem cache: chamado só
## a cada SCAN_INTERVAL ou por tiro, e o dono pode mudar (torre capturada).
func _current_tower_owner() -> String:
	var cell := _current_tower_cell()
	if cell.x < 0 or _game == null:
		return "neutral"
	return str(_game.towers.get(cell, "neutral"))

## A célula da torre que carrega este olho, ou (-1,-1) se ele não está dentro
## de nenhuma torre registrada. Usada pra medir alcance pelo MESMO quadrado da
## torre (TowerSystem._tower_reaches, padronização 2026-08-30).
func _current_tower_cell() -> Vector2i:
	if _game == null or not ("tower_nodes" in _game):
		return Vector2i(-1, -1)
	var node: Node = self
	while node != null:
		var cell = _game.tower_nodes.find_key(node)
		if cell != null:
			return cell as Vector2i
		node = node.get_parent()
	return Vector2i(-1, -1)

func _fire_mini_shot(target_position: Vector2, target_index: int) -> void:
	if _game == null or target_index < 0 or target_index >= _game.troops.size():
		return
	var target_troop: Dictionary = _game.troops[target_index]
	var shot := GHOST_EYE_SCENE.instantiate() as Node2D
	shot.set("trailing", false)
	shot.scale = Vector2.ONE * MINI_SHOT_SCALE
	_game.add_child(shot)
	shot.global_position = global_position
	var tween := shot.create_tween()
	if TOWER_PROJECTILE_FLIGHT._should_home(shot, target_troop, _game):
		tween.tween_method(TOWER_PROJECTILE_FLIGHT._move_projectile_homing_lively.bind(shot, shot.position, target_position, target_troop, _game, 0.0, 0.0, 0.0), 0.0, 1.0, SHOT_TRAVEL_TIME)
	else:
		tween.tween_property(shot, "global_position", target_position, SHOT_TRAVEL_TIME)
	tween.tween_callback(_on_mini_shot_hit.bind(shot, target_troop))

func _on_mini_shot_hit(shot: Node2D, target_troop: Dictionary) -> void:
	shot.queue_free()
	if _game == null or target_troop.is_empty() or _game.troop_system._group_count(target_troop) <= 0:
		return
	var target_index := -1
	for index in _game.troops.size():
		if is_same(_game.troops[index], target_troop):
			target_index = index
			break
	if target_index < 0:
		return
	# Passa pelo painel de dano das torres (ver TowerSystem._tower_damage) —
	# o olho é o tiro de uma torre, e ficava de fora do único lugar que
	# regula dano de torre no jogo.
	_game.troop_system._damage_group(target_troop, _game.tower_system._tower_damage(MINI_SHOT_DAMAGE, _current_tower_cell()))
	_game.troops[target_index] = target_troop
	var surviving: Array[Dictionary] = []
	for t in _game.troops:
		if _game.troop_system._group_count(t) > 0:
			surviving.append(t)
	_game.troop_system._set_troops(surviving)

func _schedule_next_dive() -> void:
	if not is_inside_tree():
		return
	var wait := randf_range(dive_interval_min, dive_interval_max)
	get_tree().create_timer(wait).timeout.connect(_start_dive)

func _start_dive() -> void:
	if not is_inside_tree():
		return
	# Nível escondido não mergulha (mesmo motivo do guard em _process): o
	# timer continua correndo mesmo com o nó invisível.
	if _state != _State.ORBIT or not is_visible_in_tree():
		_schedule_next_dive()
		return
	_diving = true
	var tween := create_tween()
	tween.tween_property(self, "position", _direction * dive_radius, dive_out_duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(_eye, "scale", Vector2.ONE * dive_hold_scale, dive_out_duration)
	tween.tween_interval(dive_hold_duration)
	tween.tween_property(self, "position", _direction * orbit_radius, dive_back_duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tween.parallel().tween_property(_eye, "scale", Vector2.ONE, dive_back_duration)
	tween.tween_callback(_end_dive)

func _end_dive() -> void:
	_diving = false
	_schedule_next_dive()

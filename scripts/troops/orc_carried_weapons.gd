extends Node2D
class_name OrcCarriedWeapons

## A espada persistente que a Elite do Orc equipa na tropa aliada.
## O nível da torre escolhe uma das três cenas; o golpe visual acompanha o
## ataque normal e não altera o dano por conta própria.
const EffectScenes := preload("res://scripts/data/effect_scenes.gd")

const IDLE_BOB_SPEED := 3.1
const IDLE_BOB_AMPLITUDE := 1.0
const IDLE_SWAY_SPEED := 2.2
const IDLE_SWAY_DEGREES := 4.0
const WINDUP_DURATION_MIN := 0.025
const WINDUP_PULL := 5.0
const WINDUP_ROTATION := deg_to_rad(22.0)
# Estocada de 3/4 de célula para a lâmina sair da pose e chegar visivelmente ao alvo.
const STRIKE_REACH := 24.0
const STRIKE_ROTATION := deg_to_rad(48.0)
const WINDUP_TIME_RATIO := 0.34
const MISSED_IMPACT_HOLD := 0.10
const RECOVERY_DURATION := 0.11

var _pivot: Node2D
var _weapon_node: Node2D
var _scene_path := ""
var _weapon_level := 0
var _source_cell := Vector2i.ZERO
var _base_position := Vector2(0.0, -18.0)
var _base_rotation := deg_to_rad(-18.0)
var _clock := 0.0
var _swing_active := false
var _swing_tween: Tween


func count() -> int:
	return 1 if is_instance_valid(_weapon_node) else 0


func is_full() -> bool:
	return count() > 0


func weapon_level() -> int:
	return _weapon_level if count() > 0 else 0


func source_cell() -> Vector2i:
	return _source_cell


## Equipa ou troca a espada da tropa. Sempre existe no máximo um item.
func equip_weapon(scene: PackedScene, source_cell: Vector2i, weapon_level: int) -> bool:
	if scene == null:
		return false
	var clamped_level := clampi(weapon_level, 1, 3)
	var new_path := scene.resource_path
	if count() > 0 and _scene_path == new_path:
		_source_cell = source_cell
		_weapon_level = clamped_level
		_weapon_node.set_meta("source_cell", source_cell)
		_weapon_node.set_meta("weapon_level", clamped_level)
		return true

	var new_weapon := scene.instantiate() as Node2D
	if new_weapon == null:
		return false
	_cancel_swing()
	if _pivot == null or not is_instance_valid(_pivot):
		_pivot = Node2D.new()
		_pivot.name = "Espada"
		add_child(_pivot)
	if is_instance_valid(_weapon_node):
		_weapon_node.visible = false
		_weapon_node.queue_free()
	_pivot.position = _base_position
	_pivot.rotation = _base_rotation
	_pivot.scale = Vector2.ONE
	_pivot.add_child(new_weapon)
	new_weapon.position = -_weapon_visual_center(new_weapon)
	new_weapon.set_meta("weapon_scene_path", new_path)
	new_weapon.set_meta("source_cell", source_cell)
	new_weapon.set_meta("weapon_level", clamped_level)
	_weapon_node = new_weapon
	_scene_path = new_path
	_source_cell = source_cell
	_weapon_level = clamped_level
	return true


## Compatibilidade com a sincronização de rede: o índice da cena codifica o nível.
func add_weapon(scene: PackedScene, source_cell: Vector2i) -> bool:
	if scene == null:
		return false
	var level := 1
	for index in EffectScenes.WEAPON_BUFF_EFFECT_PATHS.size():
		if str(EffectScenes.WEAPON_BUFF_EFFECT_PATHS[index]) == scene.resource_path:
			level = index + 1
			break
	return equip_weapon(scene, source_cell, level)


func source_cells() -> Array:
	return [_source_cell] if count() > 0 else []


func scene_paths() -> Array:
	return [_scene_path] if count() > 0 else []


## Prepara a arma junto com a animação normal da tropa. O golpe final é
## sincronizado separadamente com o instante em que o combate aplica o dano.
func prepare_attack(target_position: Vector2, impact_delay: float) -> void:
	if count() == 0:
		return
	_cancel_swing()
	var pose := _attack_pose(target_position)
	_pivot.position = _base_position
	_pivot.rotation = _base_rotation
	_swing_active = true
	var duration := maxf(impact_delay, WINDUP_DURATION_MIN)
	var windup_duration := duration * WINDUP_TIME_RATIO
	var strike_duration := duration - windup_duration
	_swing_tween = create_tween()
	_swing_tween.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_swing_tween.tween_property(_pivot, "position", pose.windup_position, windup_duration)
	_swing_tween.parallel().tween_property(_pivot, "rotation", pose.windup_rotation, windup_duration)
	_swing_tween.set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_IN)
	_swing_tween.tween_property(_pivot, "position", pose.strike_position, strike_duration)
	_swing_tween.parallel().tween_property(_pivot, "rotation", pose.strike_rotation, strike_duration)
	# Mantém a pose de contato até o resolvedor aplicar o golpe. Se o alvo
	# morrer ou sair do alcance antes, o visual retorna sem ficar preso.
	_swing_tween.tween_interval(MISSED_IMPACT_HOLD)
	_swing_tween.tween_property(_pivot, "position", _base_position, RECOVERY_DURATION)
	_swing_tween.parallel().tween_property(_pivot, "rotation", _base_rotation, RECOVERY_DURATION)
	_swing_tween.tween_callback(_finish_swing)


## A chamada ocorre na mesma resolução de combate que aplica o dano real.
func land_attack(target_position: Vector2) -> void:
	if count() == 0:
		return
	_cancel_swing()
	var pose := _attack_pose(target_position)
	_pivot.position = pose.strike_position
	_pivot.rotation = pose.strike_rotation
	_swing_active = true
	_swing_tween = create_tween()
	_swing_tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_swing_tween.tween_property(_pivot, "position", _base_position, RECOVERY_DURATION)
	_swing_tween.parallel().tween_property(_pivot, "rotation", _base_rotation, RECOVERY_DURATION)
	_swing_tween.tween_callback(_finish_swing)


func _attack_pose(target_position: Vector2) -> Dictionary:
	var direction := -1.0 if target_position.x < global_position.x else 1.0
	return {
		"windup_position": _base_position - Vector2(direction * WINDUP_PULL, 0.0),
		"windup_rotation": _base_rotation - direction * WINDUP_ROTATION,
		"strike_position": _base_position + Vector2(direction * STRIKE_REACH, -1.5),
		"strike_rotation": _base_rotation + direction * STRIKE_ROTATION,
	}


func _cancel_swing() -> void:
	if _swing_tween != null and _swing_tween.is_running():
		_swing_tween.kill()
	_swing_tween = null
	_swing_active = false


func _finish_swing() -> void:
	_swing_tween = null
	_swing_active = false


func drop_top_visually() -> void:
	if not is_instance_valid(_weapon_node):
		_retire_if_empty()
		return
	_cancel_swing()
	_weapon_node.queue_free()
	_weapon_node = null
	_scene_path = ""
	_weapon_level = 0
	_retire_if_empty()


func drop_all_visually() -> void:
	drop_top_visually()


func _retire_if_empty() -> void:
	if count() == 0:
		queue_free()


func _process(delta: float) -> void:
	if count() == 0 or _swing_active:
		return
	_clock += delta
	_pivot.position = _base_position + Vector2(0.0, sin(_clock * IDLE_BOB_SPEED) * IDLE_BOB_AMPLITUDE)
	_pivot.rotation = _base_rotation + deg_to_rad(sin(_clock * IDLE_SWAY_SPEED) * IDLE_SWAY_DEGREES)


static func _weapon_visual_center(weapon: Node2D) -> Vector2:
	for child in weapon.get_children():
		var layer := child as TileMapLayer
		if layer == null or layer.tile_set == null:
			continue
		var used := layer.get_used_rect()
		if used.size == Vector2i.ZERO:
			continue
		var tile_size: Vector2 = Vector2(layer.tile_set.tile_size)
		return layer.position + (Vector2(used.position) + Vector2(used.size) / 2.0) * tile_size
	for child in weapon.get_children():
		var sprite := child as Sprite2D
		if sprite != null and sprite.texture != null:
			return sprite.position
	return Vector2.ZERO

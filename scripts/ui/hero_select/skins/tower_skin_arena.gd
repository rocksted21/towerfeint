extends Control
class_name TowerSkinArena
## tower_skin_arena.gd — a VITRINE de skin de torre da janela SKINS
## (2026-09-19, no lugar do desenho falso de tower_skin_preview.gd).
##
## É um pedaço de partida de verdade dentro de um SubViewport: a CENA da torre
## (a skin entra pelo mesmo TowerLevelArt.apply_skin da partida), uma tropa
## inimiga de verdade marchando pra ela, e o tiro sai como em campo — a
## animação de ataque virada pro alvo, o projétil da skin nascendo no
## marcador no quadro de contato (OrcBruteSwing), o voo de
## TowerProjectileFlight/TowerSupport, o impacto do projétil e a tropa
## tomando hurt/death. Sem `game`: o que a partida pede ao jogo aqui é
## resolvido pela própria vitrine (ver TowerSkinArenaRig).
## ver docs/notas/ui__hero_select__skins__tower_skin_arena.md#cabecalho

const Rig := preload("res://scripts/ui/hero_select/skins/tower_skin_arena_rig.gd")
const TowerScenes := preload("res://scripts/data/tower_scenes.gd")
const TroopArt := preload("res://scripts/data/troop_art.gd")
const SLIME_PROJECTILE_SCRIPT := preload("res://scenes/Projectiles/projectile_slime.gd")
const VisualTheme := preload("res://scripts/data/visual_theme.gd")

## Tamanho na tela. O mundo é desenhado em metade disso e ampliado 2x, o
## mesmo zoom da partida (CAMERA_ZOOM_CLASSIC) — pixel art no tamanho real.
## 186 de altura: vitrine + 8 + botão de ação (46) = 240, a altura exata da
## trilha (4 botões de 54 + 3 vãos de 8) — o botão termina rente ao ULTIMATE.
const VIEW := Vector2(300.0, 186.0)
const ZOOM := 2
## Onde a torre fica e por onde a tropa entra/para, em pixels de MUNDO,
## a partir do centro do chão.
const TOWER_X := -48.0
const GROUND_Y := 0.0
const ENEMY_SPAWN_X := 96.0
const ENEMY_STOP_X := 26.0
const ENEMY_SPEED := 30.0
## A torre só atira com a tropa já perto (dentro do "alcance").
const RANGE_X := 66.0
const ATTACK_INTERVAL := 1.9
const HITS_TO_KILL := 3
## Ponto do corpo da tropa que o projétil mira (acima do pé).
const HIT_OFFSET := Vector2(0.0, -12.0)
const HURT_TIME := 0.35
const DEATH_HOLD := 1.0
const FADE_TIME := 0.25
## Cores do chão: pista escura com a faixa da lane um tom acima.
const GROUND := Color(0.075, 0.06, 0.125)
const LANE := Color(0.13, 0.105, 0.19)
const LANE_EDGE := Color(0.22, 0.18, 0.32, 0.6)

var hero_id := ""
var slot := "melee_base"
var skin_id := "padrao"
var level := 1

var _viewport: SubViewport
var _world: Node2D
var _tower: Node2D
var _enemy: Node2D
var _enemy_sprite: AnimatedSprite2D
var _enemy_hits := 0
var _enemy_state := "walk"
var _cooldown := 0.6
## Cresce a cada torre construída: o disparo agendado de uma torre que já
## foi trocada (skin/nível) chega e é ignorado.
var _serial := 0
var _swing: OrcBruteSwing

func _ready() -> void:
	custom_minimum_size = VIEW
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Marca pros efeitos da cena (o estouro do chicote da Infernal) nascerem
	# AQUI, e não na cena atual, que é o menu em outro mundo.
	set_meta("fx_host", true)
	var container := SubViewportContainer.new()
	container.stretch = true
	container.stretch_shrink = ZOOM
	container.custom_minimum_size = VIEW
	container.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	container.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(container)
	_viewport = SubViewport.new()
	_viewport.disable_3d = true
	_viewport.transparent_bg = false
	_viewport.gui_disable_input = true
	_viewport.handle_input_locally = false
	_viewport.render_target_update_mode = SubViewport.UPDATE_WHEN_PARENT_VISIBLE
	_viewport.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	container.add_child(_viewport)
	visibility_changed.connect(_on_visibility_changed)
	set_process(false)

## Troca o que está na vitrine. Reconstrói tudo: é barato (uma torre, uma
## tropa) e evita o "nível só sobe" do TowerLevelArt.
func show_skin(new_hero_id: String, new_slot: String, new_skin_id: String, new_level: int) -> void:
	hero_id = new_hero_id
	slot = new_slot
	skin_id = new_skin_id
	level = clampi(new_level, 1, 3)
	if is_visible_in_tree():
		_rebuild()

func set_level(new_level: int) -> void:
	show_skin(hero_id, slot, skin_id, new_level)

## Fechou a janela: a vitrine some inteira (nada roda nem desenha). Abriu de
## novo: nasce de novo com o que estava escolhido.
func _on_visibility_changed() -> void:
	if is_visible_in_tree():
		if hero_id != "":
			_rebuild()
	else:
		_clear()

func _clear() -> void:
	_serial += 1
	set_process(false)
	_tower = null
	_enemy = null
	_enemy_sprite = null
	_swing = null
	if _world != null and is_instance_valid(_world):
		_viewport.remove_child(_world)
		_world.queue_free()
	_world = null

func _rebuild() -> void:
	_clear()
	_world = Node2D.new()
	_world.name = "Mundo"
	_world.y_sort_enabled = true
	_world.position = Vector2(VIEW.x / float(ZOOM) * 0.5, VIEW.y / float(ZOOM) * 0.66)
	_viewport.add_child(_world)
	_world.add_child(_build_ground())
	_spawn_tower()
	_spawn_enemy()
	_cooldown = 0.6
	set_process(_tower != null)

## ───────────────────────────── o chão ─────────────────────────────
func _build_ground() -> Node2D:
	var ground := Node2D.new()
	ground.name = "Chao"
	ground.z_index = -10
	ground.z_as_relative = false
	ground.draw.connect(func() -> void:
		var half := VIEW / float(ZOOM) * 0.5
		ground.draw_rect(Rect2(-half.x - 4.0, -_world.position.y - 4.0, VIEW.x / float(ZOOM) + 8.0, VIEW.y / float(ZOOM) + 8.0), GROUND, true)
		ground.draw_rect(Rect2(-half.x - 4.0, GROUND_Y - 22.0, VIEW.x / float(ZOOM) + 8.0, 44.0), LANE, true)
		ground.draw_line(Vector2(-half.x - 4.0, GROUND_Y - 22.0), Vector2(half.x + 4.0, GROUND_Y - 22.0), LANE_EDGE, 1.0)
		ground.draw_line(Vector2(-half.x - 4.0, GROUND_Y + 22.0), Vector2(half.x + 4.0, GROUND_Y + 22.0), LANE_EDGE, 1.0)
	)
	return ground

## ───────────────────────────── a torre ─────────────────────────────
## A MESMA cena e o MESMO caminho de skin/nível da partida (tower_nodes.gd):
## o que aparece aqui é o que aparece em campo.
func _spawn_tower() -> void:
	var packed := TowerScenes.scene_for(hero_id, slot)
	if packed == null:
		return
	_tower = packed.instantiate() as Node2D
	if _tower == null:
		return
	_tower.position = Vector2(TOWER_X, GROUND_Y)
	_tower.z_as_relative = false
	_tower.z_index = 1
	_world.add_child(_tower)
	TowerLevelArt.apply_skin(_tower, hero_id, slot, skin_id)
	if level > 1:
		if bool(_tower.get_meta("tower_skin_active", false)):
			TowerLevelArt.ensure_skin_level(_tower, level, VisualTheme.BLUE)
		elif TowerLevelArt.is_split(str(_tower.scene_file_path)):
			TowerLevelArt.ensure_level(_tower, level, VisualTheme.BLUE)
	TowerOutline.apply(_tower, VisualTheme.BLUE)
	_swing = OrcBruteSwing.new(Rig.swing_tuning(hero_id, slot, skin_id))

func _level_node() -> Node2D:
	if _tower == null or not is_instance_valid(_tower):
		return null
	var node := _tower.get_node_or_null("torre1/Nivel%d" % level) as Node2D
	if node == null:
		node = _tower.get_node_or_null("torre1/Nivel1") as Node2D
	return node

## De onde o projétil nasce: o marcador da cena (Tiro1/Shield), como em campo.
func _shot_origin(level_node: Node2D) -> Vector2:
	var marker_name := str(Rig.rig(hero_id, slot).get("marker", "Tiro1"))
	var marker := level_node.find_child(marker_name, true, false) as Node2D if level_node != null else null
	if marker != null:
		return _world.to_local(marker.global_position)
	return _tower.position + Vector2(0.0, -14.0)

## ───────────────────────────── a tropa ─────────────────────────────
func _spawn_enemy() -> void:
	var enemy_type := str(Rig.rig(hero_id, slot).get("enemy", "orc_grunt"))
	var packed := TroopArt.body_scene(enemy_type)
	if packed == null:
		return
	_enemy = packed.instantiate() as Node2D
	if _enemy == null:
		return
	# Só o corpo interessa: nada de física da tropa dentro da vitrine.
	if _enemy is CollisionObject2D:
		(_enemy as CollisionObject2D).collision_layer = 0
		(_enemy as CollisionObject2D).collision_mask = 0
	_enemy.position = Vector2(ENEMY_SPAWN_X, GROUND_Y)
	_enemy.modulate = Color.WHITE
	_enemy.z_as_relative = false
	_enemy.z_index = 1
	_world.add_child(_enemy)
	_enemy_sprite = _enemy.get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
	_enemy_hits = 0
	_enemy_state = "walk"
	_play_enemy("walk")

## As cenas de tropa registram <ação>_side_lvl1; vindo da direita pra
## esquerda a arte lateral já olha pro lado certo (o vermelho não espelha,
## ver TroopVisuals._should_flip_side_sprite).
func _play_enemy(action: String) -> void:
	if _enemy_sprite == null or _enemy_sprite.sprite_frames == null:
		return
	for name in ["%s_side_lvl1" % action, "idle_side_lvl1", "idle_down_lvl1"]:
		if _enemy_sprite.sprite_frames.has_animation(name):
			_enemy_sprite.flip_h = false
			_enemy_sprite.play(name)
			return

func _process(delta: float) -> void:
	if _enemy == null or not is_instance_valid(_enemy) or _tower == null or not is_instance_valid(_tower):
		return
	if _enemy_state == "walk":
		_enemy.position.x = maxf(_enemy.position.x - ENEMY_SPEED * delta, ENEMY_STOP_X)
		if _enemy.position.x <= ENEMY_STOP_X:
			_enemy_state = "idle"
			_play_enemy("idle")
	if _enemy_state == "walk" or _enemy_state == "idle" or _enemy_state == "hurt":
		_cooldown -= delta
		if _cooldown <= 0.0 and _enemy.position.x <= RANGE_X:
			_cooldown = ATTACK_INTERVAL
			_attack()

## ───────────────────────────── o tiro ─────────────────────────────
func _attack() -> void:
	var level_node := _level_node()
	if level_node == null:
		return
	var kind := str(Rig.rig(hero_id, slot).get("kind", "throw"))
	var target: Vector2 = _enemy.position + HIT_OFFSET
	var serial := _serial
	if kind == "lash":
		var own := level_node.find_child("AtaqueProprio", true, false)
		if own == null or not own.has_method("strike"):
			return
		var delay := float(own.call("strike", _world.to_global(target), level))
		get_tree().create_timer(maxf(delay, 0.0)).timeout.connect(_on_hit.bind(serial))
		return
	if kind == "tub":
		_tub_attack(level_node, serial)
		return
	var origin := _shot_origin(level_node)
	var anim := _swing.anim_for_target(origin, target)
	var sprite := _swing.play_attack(level_node, null, Vector2i.ZERO, level, false, anim)
	if sprite == null and anim != "attack":
		sprite = _swing.play_attack(level_node, null, Vector2i.ZERO, level, false, "attack")
	_swing.await_contact(sprite, _release.bind(serial), get_tree(), level)

## A Banheira: o "Medidor" enche em TUB_FILL_TIME, ela se joga ("attack"), a
## tropa apanha e a banheira zera — o mesmo ciclo da partida, sem os fios.
const TUB_FILL_TIME := 1.6
func _tub_attack(level_node: Node2D, serial: int) -> void:
	var meter := level_node.get_node_or_null("Medidor")
	var tween := create_tween()
	if meter != null:
		meter.set("fill", 0.0)
		tween.tween_property(meter, "fill", 1.0, TUB_FILL_TIME)
	else:
		tween.tween_interval(TUB_FILL_TIME)
	tween.tween_callback(func() -> void:
		if serial != _serial or level_node == null or not is_instance_valid(level_node):
			return
		if meter != null and is_instance_valid(meter):
			meter.set("fill", 0.0)
		var sprite := _swing.play_attack(level_node, null, Vector2i.ZERO, level, false, "attack")
		if sprite != null:
			_swing.await_contact(sprite, _on_hit.bind(serial), get_tree(), level)
		else:
			_on_hit(serial))

## Quadro de contato: o projétil da skin nasce no marcador e voa até a tropa.
func _release(serial: int) -> void:
	if serial != _serial or _tower == null or not is_instance_valid(_tower) or _enemy == null or not is_instance_valid(_enemy):
		return
	if not _tower.has_method("get_projectile_scene"):
		return
	var scene := _tower.call("get_projectile_scene", level) as PackedScene
	if scene == null:
		return
	var projectile := scene.instantiate() as Node2D
	if projectile == null:
		return
	if projectile.has_method("set_skin_level"):
		projectile.call("set_skin_level", level)
	var from := _shot_origin(_level_node())
	var to: Vector2 = _enemy.position + HIT_OFFSET
	projectile.position = from
	projectile.z_as_relative = false
	projectile.z_index = 2
	_world.add_child(projectile)
	var heading := to - from
	if not heading.is_zero_approx():
		projectile.rotation = heading.angle()
	if str(Rig.rig(hero_id, slot).get("flight", "lively")) == "shield":
		_fly_shield(projectile, from, to, serial)
	else:
		_fly_lively(projectile, scene.resource_path, from, to, serial)

## O escudo do Orc: reto, girando, e o estouro do pouso (TowerSupport).
func _fly_shield(projectile: Node2D, from: Vector2, to: Vector2, serial: int) -> void:
	var travel_time := clampf(from.distance_to(to) / 156.0, 0.2, 0.83)
	var spin := (1.0 if randf() < 0.5 else -1.0) * TAU * 2.4
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(projectile, "position", to, travel_time).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.tween_property(projectile, "rotation", projectile.rotation + spin, travel_time)
	tween.set_parallel(false)
	tween.tween_callback(func() -> void:
		if not is_instance_valid(projectile) or _world == null:
			return
		var impact_scene := TowerScenes.shield_impact_scene()
		if impact_scene != null:
			var impact := impact_scene.instantiate() as Node2D
			if impact != null:
				impact.position = projectile.position
				_world.add_child(impact)
		projectile.queue_free()
	)
	tween.tween_callback(_on_hit.bind(serial))

## Todo outro projétil: o voo com vida da partida (TowerProjectileFlight),
## estilo por cena, e o impacto do próprio projétil na chegada.
func _fly_lively(projectile: Node2D, scene_path: String, from: Vector2, to: Vector2, serial: int) -> void:
	var travel_time := float(projectile.get_meta("travel_time", 0.4))
	var tween := create_tween()
	tween.set_parallel(true)
	var is_slime: bool = projectile.get_script() == SLIME_PROJECTILE_SCRIPT
	var has_arc := projectile.has_meta("travel_arc_height") or projectile.has_meta("travel_wobble_amplitude")
	if is_slime:
		if has_arc:
			tween.tween_method(TowerProjectileFlight._move_projectile_lively.bind(projectile, from, to,
				float(projectile.get_meta("travel_arc_height", 0.0)),
				float(projectile.get_meta("travel_wobble_amplitude", 0.0)),
				float(projectile.get_meta("travel_wobble_cycles", 2.0))), 0.0, 1.0, travel_time)
		else:
			tween.tween_property(projectile, "position", to, travel_time)
	else:
		var style := TowerProjectileFlight._flight_style_for(projectile, scene_path)
		var span := from.distance_to(to)
		if style == "straight":
			tween.tween_property(projectile, "position", to, travel_time)
		elif style == "arremesso":
			var toss_arc := float(projectile.get_meta("travel_arc_height", TowerTossFlight.toss_arc_height(span)))
			var toss_spin := float(projectile.get_meta("travel_spin", TowerTossFlight.TOSS_SPIN))
			tween.tween_method(TowerTossFlight.step.bind(projectile, from, to, toss_arc, toss_spin), 0.0, 1.0, travel_time)
		else:
			tween.tween_method(TowerProjectileFlight._move_projectile_aimed_lively.bind(projectile, from, to,
				float(projectile.get_meta("travel_arc_height", TowerProjectileFlight._style_arc_height(style, span))),
				float(projectile.get_meta("travel_wobble_amplitude", TowerProjectileFlight._style_wobble_amplitude(style, span))),
				float(projectile.get_meta("travel_wobble_cycles", TowerProjectileFlight._style_wobble_cycles(style)))), 0.0, 1.0, travel_time)
	if projectile.has_meta("travel_end_scale"):
		var end_scale := float(projectile.get_meta("travel_end_scale"))
		tween.tween_property(projectile, "scale", Vector2(end_scale, end_scale), travel_time)
	tween.set_parallel(false)
	tween.tween_callback(_on_hit.bind(serial))
	if projectile.has_method("play_impact"):
		tween.tween_callback(Callable(projectile, "play_impact"))
	else:
		tween.tween_callback(_retire.bind(projectile))

func _retire(projectile: Node2D) -> void:
	if not is_instance_valid(projectile):
		return
	for child in projectile.get_children():
		if child is CPUParticles2D:
			(child as CPUParticles2D).emitting = false
	var fade := create_tween()
	fade.tween_property(projectile, "modulate:a", 0.0, 0.18)
	fade.tween_callback(projectile.queue_free)

## ───────────────────────────── o golpe ─────────────────────────────
func _on_hit(serial: int) -> void:
	if serial != _serial or _enemy == null or not is_instance_valid(_enemy):
		return
	if _enemy_state == "dead":
		return
	_enemy_hits += 1
	if _enemy_hits >= HITS_TO_KILL:
		_enemy_state = "dead"
		_play_enemy("death")
		var tween := create_tween()
		tween.tween_interval(DEATH_HOLD)
		tween.tween_property(_enemy, "modulate:a", 0.0, FADE_TIME)
		tween.tween_callback(_respawn.bind(serial))
		return
	_enemy_state = "hurt"
	_play_enemy("hurt")
	get_tree().create_timer(HURT_TIME).timeout.connect(func() -> void:
		if serial != _serial or _enemy == null or not is_instance_valid(_enemy) or _enemy_state != "hurt":
			return
		_enemy_state = "idle" if _enemy.position.x <= ENEMY_STOP_X else "walk"
		_play_enemy(_enemy_state)
	)

## A tropa morta some e a próxima entra pela direita — a vitrine nunca para.
func _respawn(serial: int) -> void:
	if serial != _serial or _world == null or not is_instance_valid(_world):
		return
	if _enemy != null and is_instance_valid(_enemy):
		_world.remove_child(_enemy)
		_enemy.queue_free()
	_enemy = null
	_enemy_sprite = null
	_spawn_enemy()
	_cooldown = 0.9

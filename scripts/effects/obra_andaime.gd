extends Node2D
class_name ObraAndaime
## obra_andaime.gd — o ANDAIME no lugar da torre subindo (2026-09-16): martela
## enquanto a obra (real ou blefe) está viva e DESABA quando ela morre sem
## virar torre — INTERROMPER ou blefe que ninguém mordeu.
## ver docs/notas/effects__obra_andaime.md#cabecalho

const TUNING: ObraAndaimeTuning = preload("res://tuning/obra_andaime_tuning.tres")
## Caminho e não preload: a cena usa este script, preload aqui seria ciclo.
const SCENE_PATH := "res://scenes/effects/ObraAndaime.tscn"

## Tela de 64 (alcance/especial) ou estreita 32×64 (as duas melee).
@export var wide := true
## Nasce desabando e se apaga sozinho (blefe que ninguém mordeu).
@export var collapsing := false

@onready var _sprite: AnimatedSprite2D = get_node_or_null("Sprite")
var _collapse_started_ms := 0


func _ready() -> void:
	set_process(collapsing)
	if _sprite == null:
		return
	_sprite.sprite_frames = TUNING.frames
	_sprite.offset = offset_for(wide)
	if not collapsing:
		_sprite.play(anim_name(false, wide))
		return
	# Relógio de PAREDE: a virada fecha e a janela congela o mundo.
	# ver docs/notas/effects__obra_andaime.md#relogio-de-parede
	_collapse_started_ms = Time.get_ticks_msec()
	_sprite.animation = anim_name(true, wide)
	_sprite.stop()


func _process(_delta: float) -> void:
	var state := collapse_state(wide, float(Time.get_ticks_msec() - _collapse_started_ms) / 1000.0)
	if state.is_empty() or _sprite == null:
		queue_free()
		return
	_sprite.frame = int(state.frame)
	modulate.a = float(state.alpha)


# ─────────────────────────── REGRA ───────────────────────────

## Ritual que ergue torre nova: a obra ou o blefe dela (os dois com a mesma cara).
static func is_build_project(project: Dictionary) -> bool:
	return str(project.get("type", "")) in ["tower", "feint"] and not str(project.get("slot", "")).is_empty()


## Footprint de 2+ colunas usa o andaime de 64; o de 1 coluna, o estreito.
static func wide_for_slot(game: Node2D, slot: String) -> bool:
	var size: Vector2i = game.TOWER_FOOTPRINTS.get(slot, Vector2i(1, 2))
	return size.x >= 2


## Carimbo da marca de cancelamento: "largo"/"estreito", ou "" pra cena seguir
## com a barra de sempre (ritual que não é obra, ou pausado sem andaime na tela).
static func cancel_kind(game: Node2D, project: Dictionary, live: bool) -> String:
	if not TUNING.enabled or not live or not is_build_project(project):
		return ""
	return "largo" if wide_for_slot(game, str(project.slot)) else "estreito"


static func is_cancel_entry(entry: Dictionary) -> bool:
	return not str(entry.get("obra", "")).is_empty()


## Este ritual está com andaime na tela agora?
static func shows_on(project: Dictionary) -> bool:
	return TUNING.enabled and is_build_project(project)


## Onde o ícone do arquétipo senta: no meio do andaime, abaixo do martelo.
static func type_icon_center(game: Node2D, project: Dictionary) -> Vector2:
	var is_wide := wide_for_slot(game, str(project.get("slot", "")))
	var nudge: Vector2 = TUNING.type_icon_offset_largo if is_wide else TUNING.type_icon_offset_estreito
	return game.ritual_system._project_footprint_center(project) + offset_for(is_wide) + nudge


# ─────────────────────────── OBRA VIVA ───────────────────────────

## Um andaime por time enquanto a obra existir, nas vagas da antiga torre crescendo.
## ver docs/notas/effects__obra_andaime.md#sync-team
static func sync_team(game: Node2D, team: String) -> void:
	var project: Dictionary = game.ritual_system._project(team)
	var kind := ""
	if is_build_project(project):
		kind = "largo" if wide_for_slot(game, str(project.slot)) else "estreito"
	var node: Node2D = game.tower_grow_preview_blue if team == "blue" else game.tower_grow_preview_red
	var current: String = game.tower_grow_slot_blue if team == "blue" else game.tower_grow_slot_red
	if node != null and current != kind:
		_drop_live(game, team)
		node = null
	if kind.is_empty():
		return
	if node == null:
		var scene := load(SCENE_PATH) as PackedScene
		if scene == null:
			push_warning("ObraAndaime: cena não carregou (%s)" % SCENE_PATH)
			return
		var andaime := scene.instantiate() as ObraAndaime
		andaime.wide = kind == "largo"
		# Mesma camada da torre de verdade, como a prévia antiga.
		andaime.z_index = 1
		game.add_child(andaime)
		_store(game, team, andaime, kind)
		node = andaime
	node.position = game.ritual_system._project_footprint_center(project)


static func _drop_live(game: Node2D, team: String) -> void:
	var node: Node2D = game.tower_grow_preview_blue if team == "blue" else game.tower_grow_preview_red
	if node != null and is_instance_valid(node):
		node.queue_free()
	_store(game, team, null, "")


static func _store(game: Node2D, team: String, node: Node2D, kind: String) -> void:
	if team == "blue":
		game.tower_grow_preview_blue = node
		game.tower_grow_slot_blue = kind
	else:
		game.tower_grow_preview_red = node
		game.tower_grow_slot_red = kind


## BLEFE QUE NINGUÉM MORDEU: o andaime vazio desaba no fim da virada.
## ver docs/notas/effects__obra_andaime.md#collapse-unbitten-feint
static func collapse_unbitten_feint(game: Node2D, team: String, project: Dictionary) -> void:
	if not TUNING.enabled or str(project.get("type", "")) != "feint" or str(project.get("slot", "")).is_empty():
		return
	var scene := load(SCENE_PATH) as PackedScene
	if scene == null:
		return
	_drop_live(game, team)
	var props := {"wide": wide_for_slot(game, str(project.slot)), "collapsing": true}
	HeroUltimateFx.spawn_ex(game, scene, game.ritual_system._project_footprint_center(project), props, HeroUltimateFx.Z_GROUND)


# ─────────────────────────── QUEDA ───────────────────────────

## "martelando_largo", "desabando_estreito"… — os nomes do andaime_frames.tres.
static func anim_name(falling: bool, is_wide: bool) -> StringName:
	return StringName(("desabando_" if falling else "martelando_") + ("largo" if is_wide else "estreito"))


static func offset_for(is_wide: bool) -> Vector2:
	return TUNING.offset_largo if is_wide else TUNING.offset_estreito


## Quadro e alfa da queda `t` segundos depois do tombo (negativo = ainda de pé);
## {} quando a pilha já sumiu.
static func collapse_state(is_wide: bool, t: float) -> Dictionary:
	var frames: SpriteFrames = TUNING.frames
	var anim := anim_name(true, is_wide)
	if frames == null or not frames.has_animation(anim):
		return {}
	var count: int = maxi(frames.get_frame_count(anim), 1)
	var fps: float = maxf(frames.get_animation_speed(anim), 1.0)
	var fade: float = maxf(TUNING.fade_seconds, 0.001)
	var end: float = float(count) / fps + TUNING.pile_hold_seconds + fade
	if t >= end:
		return {}
	return {
		"frame": clampi(int(floor(maxf(t, 0.0) * fps)), 0, count - 1),
		"alpha": clampf((end - t) / fade, 0.0, 1.0),
	}


# ─────────────────────── CENA DO CANCELAMENTO ───────────────────────

## Preparação: o andaime inteiro tremendo no lugar da barra condenada.
## `flash` 0..1 é a piscada.
static func draw_cancel_windup(canvas: CanvasItem, entry: Dictionary, anchor: Vector2, flash: float) -> void:
	_draw_frame(canvas, anchor, str(entry.get("obra", "")) == "largo", true, 0, 1.0, flash)


## Depois do golpe: `fall` segundos desde a rachadura.
static func draw_cancel_fall(canvas: CanvasItem, entry: Dictionary, pos: Vector2, fall: float, flash: float) -> void:
	var is_wide := str(entry.get("obra", "")) == "largo"
	var state := collapse_state(is_wide, fall)
	if not state.is_empty():
		_draw_frame(canvas, pos, is_wide, true, int(state.frame), float(state.alpha), flash)


## Quadro centrado em `pos`, direto no canvas: a cena conta tempo de parede e
## não tem nó pra animar.
static func _draw_frame(canvas: CanvasItem, pos: Vector2, is_wide: bool, falling: bool, frame: int, alpha: float, flash: float) -> void:
	var frames: SpriteFrames = TUNING.frames
	var anim := anim_name(falling, is_wide)
	if frames == null or alpha <= 0.01 or not frames.has_animation(anim):
		return
	var tex: Texture2D = frames.get_frame_texture(anim, clampi(frame, 0, frames.get_frame_count(anim) - 1))
	if tex == null:
		return
	# Cor acima de 1 clareia o quadro inteiro: é o clarão sem precisar de shader.
	var glow: float = 1.0 + maxf(flash, 0.0) * TUNING.flash_boost
	canvas.draw_texture(tex, (pos + offset_for(is_wide) - tex.get_size() * 0.5).round(), Color(glow, glow, glow, alpha))

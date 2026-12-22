extends RefCounted
class_name MatchUIEventVeil
## match_ui_event_veil.gd — o VÉU do evento (quebra de MatchUI.gd, 2026-09-09).
## O retângulo preto e branco que cobre o campo na chegada de um evento, o
## zoom da câmera que vem junto, o holofote que abre um buraco na célula do
## evento e o encaixe do véu no quadro da câmera.
## ver docs/notas/ui__match_ui_event_veil.md#cabecalho
var game: Node2D
var core: MatchUI

func _init(match_node: Node2D, match_ui: MatchUI) -> void:
	game = match_node
	core = match_ui

## Camada "preto-e-branco menos o que importa" (2026-08-26, pedido do usuário: o…
## ver docs/notas/ui__match_ui_event_veil.md#veil-z
const VEIL_Z := 3
## A introdução do combate dessatura o campo inteiro, incluindo heróis, tropas
## e efeitos; as placas coloridas de ação são desenhadas depois, em z=10.
const COMBAT_INTRO_VEIL_Z := 9
## Folga além da borda da tela, em pixel de mundo.
## ver docs/notas/ui__match_ui_event_veil.md#veil-margin
const VEIL_MARGIN := 96.0
const LevelUpStage = preload("res://scripts/towers/tower_level_up_stage.gd")

func _make_event_dim_overlay() -> void:
	var veil := ColorRect.new()
	veil.z_index = VEIL_Z
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# ColorRect nasce BRANCO OPACO por padrão (bug visto 2026-08-26: cobria a tela…
	# ver docs/notas/ui__match_ui_event_veil.md#bloco-4
	veil.color = Color(1, 1, 1, 0)
	veil.visible = false
	var material := ShaderMaterial.new()
	material.shader = preload("res://shaders/event_spotlight.gdshader")
	veil.material = material
	game.add_child(veil)
	game.event_dim_overlay = veil

## Encaixa o véu na área visível da câmera, em coordenadas do MUNDO.
## ver docs/notas/ui__match_ui_event_veil.md#fit-veil-to-camera
func _fit_veil_to_camera() -> void:
	var viewport := game.get_viewport()
	var inverse := viewport.get_canvas_transform().affine_inverse()
	var top_left: Vector2 = inverse * Vector2.ZERO
	var bottom_right: Vector2 = inverse * viewport.get_visible_rect().size
	var margin := Vector2(VEIL_MARGIN, VEIL_MARGIN)
	game.event_dim_overlay.position = game.to_local(top_left) - margin
	game.event_dim_overlay.size = (bottom_right - top_left) + margin * 2.0

## Zoom-alvo relativo ao zoom de repouso (ver camera_base_zoom).
## ver docs/notas/ui__match_ui_event_veil.md#event-zoom-factor
const EVENT_ZOOM_FACTOR := 1.7
## Os números da cena do INTERROMPER moram no .tres dele, não aqui — é o mesmo
## arquivo que a barra quebrando e o golpe já usam.
const INTERRUPT_SCENE_TUNING: InterruptSceneTuning = preload("res://tuning/interrupt_scene_tuning.tres")
## Quem mede a coluna do ritual (ver scripts/rituals/ritual_column.gd) — aqui só
## pra o zoom do INTERROMPER enquadrar a cena inteira.
const RitualColumn = preload("res://scripts/rituals/ritual_column.gd")
## Raio (em unidades de MUNDO, não pixel de tela) do círculo que fica colorido
## — perto do alcance do pulso do marcador (ver map_event_system.draw_marker),
## um pouco maior pra sobrar respiro em volta do rótulo do prêmio.
const EVENT_SPOTLIGHT_RADIUS := 30.0
const EVENT_SPOTLIGHT_EDGE := 26.0
## Fases da relíquia, em TERÇOS da duração real do congelamento (não segundos fixos)…
## ver docs/notas/ui__match_ui_event_veil.md#event-ramp-in-end-t
const EVENT_RAMP_IN_END_T := 1.0 / 3.0
const EVENT_HOLD_END_T := 2.0 / 3.0

## 2026-08-26 (pedido do usuário: "ficou legal isso" sobre o zoom da RELÍQUIA): o…
## ver docs/notas/ui__match_ui_event_veil.md#update-event-dim-and-zoom
func _update_event_dim_and_zoom() -> void:
	if game.event_dim_overlay == null or game.world_camera == null:
		return
	# Forja acima do véu enquanto o palco do LEVEL UP vale; volta ao fim.
	LevelUpStage.sync_tower_lift(game)
	LevelUpStage.sync_tower_blink(game)
	# CHEGADA DE EVENTO (2026-09-07, ver scripts/events/event_stage.gd) tem prioridade…
	# ver docs/notas/ui__match_ui_event_veil.md#bloco-9
	if game.event_stage != null and game.event_stage.active():
		_apply_event_stage_spotlight()
		return
	# "event_grab" = comemoração de conquista de evento (ver scripts/events/…
	# ver docs/notas/ui__match_ui_event_veil.md#active
	var combat_intro: bool = game.combat_intro_active()
	var active: bool = combat_intro or (game.freeze_until_ms > 0 and game.freeze_kind in ["event", "tower_level_up", "cancel", "event_grab", "auction"])
	if not active:
		# Sem congelamento de relíquia rolando: o véu fica ESCONDIDO (visible = false), não…
		# ver docs/notas/ui__match_ui_event_veil.md#bloco-11
		if game.event_dim_overlay.visible:
			game.event_dim_overlay.visible = false
		game.event_dim_overlay.z_index = VEIL_Z
		# A FASE DE REVELAÇÃO (ver game.REVEAL_SECONDS) chegou a ter uma inclinação de câmera…
		# ver docs/notas/ui__match_ui_event_veil.md#bloco-12
		if game.world_camera.zoom != game.camera_base_zoom:
			game.world_camera.zoom = game.camera_base_zoom
			game.world_camera.position = game.camera_base_position
		return
	if combat_intro:
		game.event_dim_overlay.visible = true
		game.event_dim_overlay.z_index = COMBAT_INTRO_VEIL_Z
		if game.world_camera.zoom != game.camera_base_zoom:
			game.world_camera.zoom = game.camera_base_zoom
			game.world_camera.position = game.camera_base_position
		_fit_veil_to_camera()
		var intro_material := game.event_dim_overlay.material as ShaderMaterial
		intro_material.set_shader_parameter("spotlight_center_px", Vector2.ZERO)
		intro_material.set_shader_parameter("spotlight_radius_px", 0.0)
		intro_material.set_shader_parameter("edge_softness_px", 1.0)
		intro_material.set_shader_parameter("mix_amount", 1.0)
		return
	game.event_dim_overlay.z_index = VEIL_Z
	var duration: float = float(game.freeze_until_ms - game.freeze_started_ms) / 1000.0
	if duration <= 0.0:
		return
	game.event_dim_overlay.visible = true
	var t: float = clampf(float(Time.get_ticks_msec() - game.freeze_started_ms) / 1000.0 / duration, 0.0, 1.0)
	var mix := 1.0
	var level_up: bool = game.freeze_kind == "tower_level_up"
	var zoom_t := 0.0 if level_up else 1.0
	if level_up:
		# LEVEL UP (2026-09-24): P&B cheio o palco inteiro, sem zoom e sem
		# pisca; a Forja subiu acima do véu, então nem precisa de círculo.
		mix = LevelUpStage.veil_mix(game)
	elif t < EVENT_RAMP_IN_END_T:
		# Zoom entrando: P&B sobe JUNTO com o zoom, não antes — os dois chegam
		# ao máximo exatamente quando a câmera para de se mover.
		zoom_t = t / EVENT_RAMP_IN_END_T
		mix = zoom_t
	elif t < EVENT_HOLD_END_T:
		# Câmera parada (zoom_t fica em 1.0, herdado do valor default acima).
		# ver docs/notas/ui__match_ui_event_veil.md#hold-t
		var hold_t: float = (t - EVENT_RAMP_IN_END_T) / (EVENT_HOLD_END_T - EVENT_RAMP_IN_END_T)
		mix = 1.0 if fmod(hold_t * 3.0, 1.0) < 0.6 else 0.2
	else:
		var out_t: float = (t - EVENT_HOLD_END_T) / (1.0 - EVENT_HOLD_END_T)
		mix = 1.0 - out_t
		zoom_t = 1.0 - out_t
	var focus_world: Vector2 = game._cell_to_pos(game.freeze_focus)
	# SOBE O QUADRO no cancelamento: o assunto da cena não é só a barra que
	# quebra na célula, é o herói e o número de ouro girando na plaquinha ACIMA
	# dele. Ver InterruptSceneTuning.cancel_zoom_lift.
	if game.freeze_kind == "cancel":
		# ENQUADRA A CENA INTEIRA, não um deslocamento fixo — ver
		# RitualColumn.cancel_focus_y (2026-09-07).
		focus_world.y = RitualColumn.cancel_focus_y(game, focus_world, game.freeze_focus)
		# TESTE (2026-09-28, pedido do usuario): sem zoom no INTERROMPER, so o pisca P&B.
		zoom_t = 0.0
	game.world_camera.zoom = game.camera_base_zoom.lerp(game.camera_base_zoom * EVENT_ZOOM_FACTOR, zoom_t)
	game.world_camera.position = game.camera_base_position.lerp(focus_world, zoom_t)
	# Centro/raio do círculo colorido em PIXEL DE TELA, não de mundo: a câmera está se…
	# ver docs/notas/ui__match_ui_event_veil.md#bloco-14
	_fit_veil_to_camera()
	var canvas_xform := game.get_viewport().get_canvas_transform()
	var screen_pos: Vector2 = canvas_xform * focus_world
	var px_per_world: float = canvas_xform.get_scale().x
	var material: ShaderMaterial = game.event_dim_overlay.material
	material.set_shader_parameter("spotlight_center_px", screen_pos)
	var lifted: bool = level_up and LevelUpStage.TUNING.tower_above_veil
	material.set_shader_parameter("spotlight_radius_px", 0.0 if lifted else EVENT_SPOTLIGHT_RADIUS * px_per_world)
	material.set_shader_parameter("edge_softness_px", 1.0 if lifted else EVENT_SPOTLIGHT_EDGE * px_per_world)
	material.set_shader_parameter("mix_amount", mix)

## O holofote da CHEGADA DE EVENTO: mesmo véu e mesmo shader do flash da relíquia — só…
## ver docs/notas/ui__match_ui_event_veil.md#apply-event-stage-spotlight
func _apply_event_stage_spotlight() -> void:
	var mix: float = game.event_stage.veil_mix()
	game.event_dim_overlay.visible = true
	var focus_world: Vector2 = game._cell_to_pos(game.event_stage.cell)
	if game.world_camera.zoom != game.camera_base_zoom:
		game.world_camera.zoom = game.camera_base_zoom
		game.world_camera.position = game.camera_base_position
	_fit_veil_to_camera()
	var canvas_xform := game.get_viewport().get_canvas_transform()
	var screen_pos: Vector2 = canvas_xform * focus_world
	var px_per_world: float = canvas_xform.get_scale().x
	var material: ShaderMaterial = game.event_dim_overlay.material
	material.set_shader_parameter("spotlight_center_px", screen_pos)
	material.set_shader_parameter("spotlight_radius_px", EVENT_SPOTLIGHT_RADIUS * px_per_world)
	material.set_shader_parameter("edge_softness_px", EVENT_SPOTLIGHT_EDGE * px_per_world)
	material.set_shader_parameter("mix_amount", mix)

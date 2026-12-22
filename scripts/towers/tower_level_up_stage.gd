extends RefCounted
class_name TowerLevelUpStage
## tower_level_up_stage.gd — o PALCO DO LEVEL UP da Forja (2026-09-24).
## Mundo parado seco, tudo P&B menos a torre, modal grande em cima dela.
## A conclusão da virada espera o palco acabar (ver BeatCycle.start_beat).
## ver docs/notas/towers__tower_level_up_stage.md

const TUNING: TowerLevelUpTuning = preload("res://tuning/tower_level_up_tuning.tres")
const FREEZE_KIND := "tower_level_up"
## Um acima do véu P&B (MatchUIEventVeil.VEIL_Z = 3), abaixo dos avisos (10).
const LIFT_Z := 4
const BOX_TUNING: ActionButtonTuning = preload("res://tuning/action_button_tuning.tres")
const GameLogo := preload("res://scripts/ui/kit/game_logo.gd")
const UIKit := preload("res://scripts/ui/kit/ui_kit.gd")

static var _lifted: Node2D = null
static var _lifted_relative := true
static var _lifted_z := 0
static var _blinking: Node2D = null
static var _blinking_cell := Vector2i(-1, -1)


static func active(game: Node2D) -> bool:
	return int(game.freeze_until_ms) > 0 and str(game.freeze_kind) == FREEZE_KIND


static func begin(game: Node2D, cell: Vector2i) -> void:
	game.ritual_system._begin_dramatic_freeze(cell, false, "", TUNING.freeze_seconds, FREEZE_KIND)


## 0..1 do tempo real do palco (Engine.time_scale é zero durante ele).
static func elapsed(game: Node2D) -> float:
	return float(Time.get_ticks_msec() - int(game.freeze_started_ms)) / 1000.0


static func duration(game: Node2D) -> float:
	return maxf(float(int(game.freeze_until_ms) - int(game.freeze_started_ms)) / 1000.0, 0.001)


## P&B cheio no palco inteiro, só com rampa curta de entrada e saída.
static func veil_mix(game: Node2D) -> float:
	var fade := maxf(TUNING.veil_fade_seconds, 0.001)
	var e := elapsed(game)
	return clampf(minf(e / fade, (duration(game) - e) / fade), 0.0, 1.0)


## Chamada todo frame pelo véu: sobe a torre acima dele enquanto o palco vale,
## devolve o z original quando acaba.
static func sync_tower_lift(game: Node2D) -> void:
	var want: Node2D = null
	if active(game) and TUNING.tower_above_veil:
		want = game.tower_nodes.get(game.freeze_focus, null) as Node2D
	if want == _lifted:
		return
	if is_instance_valid(_lifted):
		_lifted.z_as_relative = _lifted_relative
		_lifted.z_index = _lifted_z
	_lifted = null
	if is_instance_valid(want):
		_lifted = want
		_lifted_relative = want.z_as_relative
		_lifted_z = want.z_index
		want.z_as_relative = false
		want.z_index = LIFT_Z


## PISCA do level up (2026-09-25): a torre acende e apaga o palco inteiro e
## volta ao normal quando ele acaba. Relógio de parede (time_scale é zero aqui).
## ver docs/notas/towers__tower_level_up_stage.md#pisca
static func sync_tower_blink(game: Node2D) -> void:
	var node: Node2D = null
	var e := -1.0
	if active(game) and TUNING.blink_period_seconds > 0.0:
		node = game.tower_nodes.get(game.freeze_focus, null) as Node2D
		e = elapsed(game) - TUNING.blink_delay_seconds
	if is_instance_valid(node) and e >= 0.0:
		var cell: Vector2i = game.freeze_focus
		var base: Color = game.tower_system.nodes.base_modulate(cell)
		var lit: Color = Color.WHITE if base != Color.WHITE else TUNING.blink_flash_color
		var period := TUNING.blink_period_seconds
		node.modulate = lit if fmod(e, period) < period * 0.5 else base
		_blinking = node
		_blinking_cell = cell
		return
	if is_instance_valid(_blinking):
		_blinking.modulate = game.tower_system.nodes.base_modulate(_blinking_cell)
	_blinking = null


## O modal: "LEVEL UP!" dourado + "FORJA NIVEL N", embaixo da torre, plim de entrada.
## Corpo fixo em pixel de tela; o plim é escala de TRANSFORM, nunca font_size
## (animar font_size vaza atlas de glifo).
static func draw_modal(canvas: Node2D, game: Node2D, alert: Dictionary) -> void:
	if not active(game):
		return
	var e := elapsed(game)
	var dur := duration(game)
	var alpha := clampf(minf(e / 0.10, (dur - e) / 0.12), 0.0, 1.0)
	if alpha <= 0.0:
		return
	var font: Font = GameLogo.pixel_font()
	var screen_scale := maxf(absf(canvas.get_global_transform_with_canvas().get_scale().y), 0.001)
	var heading_fs := maxi(1, roundi(float(TUNING.heading_font_px) / screen_scale))
	var detail_fs := maxi(1, roundi(float(TUNING.detail_font_px) / screen_scale))
	var pad := Vector2(18.0, 12.0) / screen_scale
	var gap := 6.0 / screen_scale
	var heading := "LEVEL UP!"
	var detail := UIKit.fold_accents(Lang.t(str(alert.get("text", "Forja Nível 2"))).to_upper())
	var heading_size := font.get_string_size(heading, HORIZONTAL_ALIGNMENT_LEFT, -1, heading_fs)
	var detail_size := font.get_string_size(detail, HORIZONTAL_ALIGNMENT_LEFT, -1, detail_fs)
	var content := Vector2(maxf(heading_size.x, detail_size.x), heading_size.y + gap + detail_size.y)
	var box_size := content + pad * 2.0
	# Ancorado EMBAIXO do pé da torre (topo da caixa = pé + offset_y), preso na tela.
	var target: Vector2i = alert.target
	var center: Vector2 = game._cell_to_pos(target) + Vector2(0.0, TUNING.offset_y + box_size.y * 0.5)
	var inverse := canvas.get_viewport().get_canvas_transform().affine_inverse()
	var view_tl: Vector2 = canvas.to_local(inverse * Vector2.ZERO)
	var view_br: Vector2 = canvas.to_local(inverse * canvas.get_viewport().get_visible_rect().size)
	var margin := 8.0 / screen_scale
	center.x = clampf(center.x, view_tl.x + box_size.x * 0.5 + margin, maxf(view_tl.x + box_size.x * 0.5 + margin, view_br.x - box_size.x * 0.5 - margin))
	center.y = clampf(center.y, view_tl.y + box_size.y * 0.5 + margin, maxf(view_tl.y + box_size.y * 0.5 + margin, view_br.y - box_size.y * 0.5 - margin))
	var pop_scale := _pop_scale(e)
	canvas.draw_set_transform(center, 0.0, Vector2(pop_scale, pop_scale))
	var rect := Rect2(-box_size * 0.5, box_size)
	var gold: Color = alert.get("color", Color(1.0, 0.80, 0.35))
	var backdrop: Color = BOX_TUNING.interrupt_lock_backdrop
	var panel := StyleBoxFlat.new()
	panel.bg_color = Color(backdrop.r, backdrop.g, backdrop.b, maxf(backdrop.a, 0.92) * alpha)
	panel.set_corner_radius_all(roundi(10.0 / screen_scale))
	panel.set_border_width_all(maxi(1, roundi(2.5 / screen_scale)))
	panel.border_color = Color(gold.r, gold.g, gold.b, alpha)
	canvas.draw_style_box(panel, rect)
	var top := rect.position.y + pad.y
	var heading_pos := Vector2(-heading_size.x * 0.5, top + font.get_ascent(heading_fs))
	var detail_pos := Vector2(-detail_size.x * 0.5, top + heading_size.y + gap + font.get_ascent(detail_fs))
	_draw_outlined(canvas, font, heading, heading_fs, heading_pos, Color(gold.r, gold.g, gold.b, alpha), screen_scale)
	_draw_outlined(canvas, font, detail, detail_fs, detail_pos, Color(1.0, 0.97, 0.87, alpha), screen_scale)
	canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


static func _pop_scale(e: float) -> float:
	var pop := TUNING.pop_seconds
	if pop <= 0.0 or e >= pop:
		return 1.0
	var t := e / pop
	# Sobe até 1 + overshoot nos primeiros 70%, assenta em 1 no resto.
	if t < 0.7:
		return lerpf(0.2, 1.0 + TUNING.pop_overshoot, t / 0.7)
	return lerpf(1.0 + TUNING.pop_overshoot, 1.0, (t - 0.7) / 0.3)


static func _draw_outlined(canvas: CanvasItem, font: Font, text: String, fs: int, pos: Vector2, color: Color, screen_scale: float) -> void:
	var outline := Color(0.09, 0.07, 0.10, color.a)
	var o := 1.5 / screen_scale
	for off in [Vector2(-o, 0), Vector2(o, 0), Vector2(0, -o), Vector2(0, o)]:
		canvas.draw_string(font, pos + off, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, outline)
	canvas.draw_string(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, color)

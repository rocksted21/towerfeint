extends Control
## card_lane_pick.gd — O ULTIMATE ESCOLHE A LANE (2026-09-29, 2ª tentativa). A de
## 09-18 acendia uma lane forte e a outra fraca + OK/X no rodapé, e ele não
## percebeu que o jogo PERGUNTAVA. Agora, com a carta tocada: as DUAS lanes acendem
## IGUAIS na cor da carta, um PINO com o rosto do herói marca onde ele pousa, as
## setas do ATAQUE saem da carta até cada pino e o resto da tela escurece. UM toque
## na lane solta o golpe nela; fora dela (ou na carta de novo) guarda a carta.
## ver docs/notas/ui__card_hand__card_lane_pick.md

const TUNING = preload("res://tuning/card_hand_tuning.tres")
const Marks = preload("res://scripts/ui/card_hand/card_target_marks.gd")
const Trail = preload("res://scripts/ui/card_hand/card_target_trail.gd")

var game: Node2D
## Rosto do pino: a mesma arte da carta do ULTIMATE (a mão entrega no `open`).
var art: Texture2D = null
## A carta na tela (de onde as setas saem) e quanto as setas já andaram, em px.
var source := Rect2()
var phase := 0.0
var _clock := 0.0
## Entrada do golpe (GUERREIRO pousa mais à frente), lida uma vez no `open`.
var _mode := ""
var _color := Color("f0be46")
var _hint: Label = null
## Uma entrada por lane, em px de tela: {band, box, hit, pin}. Refeita por quadro.
var _lanes: Array = []


## A carta pergunta a lane? Só com escolha de verdade.
## ver docs/notas/ui__card_hand__card_lane_pick.md#quando
static func wanted(host: Node2D, team: String, for_skill: bool = false) -> bool:
	var key := "skill_lane_pick_enabled" if for_skill else "lane_pick_enabled"
	if not bool(opt(key, not for_skill)):
		return false
	if not host.wide_central_lane or HeroUltimateBand.choices(host).size() < 2:
		return false
	# Show do rival no ar (a fila): câmera no zoom dele e toque no chão travado.
	return host.hero_ultimate_active.is_empty()


## Número do .tres com rede (editor com o recurso velho em cache lê null).
static func opt(key: String, fallback: Variant) -> Variant:
	var value: Variant = TUNING.get(key)
	return fallback if value == null else value


func open(card_art: Texture2D, for_skill: bool = false, details: String = "") -> void:
	art = card_art
	_mode = "" if for_skill else HeroUltimateMode.for_team(game._local_build_team())
	_color = TUNING.skill_color if for_skill else opt("lane_pick_color", Color("f0be46"))
	_show_hint(details if for_skill else "")
	_clock = 0.0
	phase = 0.0
	_lanes.clear()
	visible = true


## A regra do degrau aparece ao escolher a lane, também no celular sem hover.
func _show_hint(details: String) -> void:
	if _hint == null:
		_hint = Label.new()
		_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_hint.add_theme_font_size_override("font_size", 18)
		_hint.add_theme_color_override("font_color", Color("fff6e0"))
		var back := StyleBoxFlat.new()
		back.bg_color = Color("171020")
		back.content_margin_left = 10.0
		back.content_margin_right = 10.0
		back.content_margin_top = 10.0
		back.content_margin_bottom = 10.0
		_hint.add_theme_stylebox_override("normal", back)
		add_child(_hint)
	_hint.visible = details != ""
	_hint.text = details + "\n" + Lang.t("TOQUE NA LANE")
	var view := get_viewport_rect().size
	var width := minf(520.0, maxf(view.x - 280.0, 180.0))
	_hint.size = Vector2(width, 0.0)
	_hint.position = Vector2((view.x - width) * 0.5, view.y - 155.0)


func close() -> void:
	visible = false
	_lanes.clear()
	source = Rect2()
	queue_redraw()


## Por quadro com a carta escolhida: a câmera anda, então a geometria é refeita.
func flow(card: Rect2, dt: float) -> void:
	source = card
	_clock += dt
	phase += float(TUNING.trail_speed) * dt
	_lanes = _measure()
	queue_redraw()


## A lane debaixo do toque (px de tela). NAN = fora das duas: guarda a carta.
func band_at(screen: Vector2) -> float:
	if _lanes.is_empty():
		_lanes = _measure()
	for lane in _lanes:
		if (lane.hit as Rect2).has_point(screen):
			return float(lane.band)
	return NAN


## O que é desenhado é o que o toque aceita: a lane inteira, de núcleo a núcleo.
## ver docs/notas/ui__card_hand__card_lane_pick.md#alvo
func _measure() -> Array:
	var out: Array = []
	var team: String = game._local_build_team()
	var xform: Transform2D = game.get_global_transform_with_canvas()
	var cell := float(game.CELL)
	var left: float = game.ORIGIN.x - cell * 0.5
	var right: float = game.ORIGIN.x + float(game.COLS - 1) * cell + cell * 0.5
	var margin: float = cell * float(opt("lane_pick_hit_margin", 1.0))
	var bands: Array = HeroUltimateBand.choices(game)
	for i in bands.size():
		var band := float(bands[i])
		var rows: Array[int] = MarchBand.rows_for_band(game, band)
		var top: float = game.ORIGIN.y + float(rows.min()) * cell - cell * 0.5
		var bottom: float = game.ORIGIN.y + float(rows.max()) * cell + cell * 0.5
		# O toque perdoa só pra FORA (a zona de torre vizinha); o meio é o risco
		# entre as duas, igual ao desenho.
		var hit_top: float = top - (margin if i == 0 else 0.0)
		var hit_bottom: float = bottom + (margin if i == bands.size() - 1 else 0.0)
		var pin := Vector2.INF
		if game.hero_lane_unit != null:
			var col: float = game.hero_lane_unit.landing_col(team, band, _mode)
			pin = xform * HeroUltimateBand.world_point(game, team, band, col)
		out.append({
			"band": band,
			"box": _screen_rect(xform, Rect2(left, top, right - left, bottom - top)),
			"hit": _screen_rect(xform, Rect2(left, hit_top, right - left, hit_bottom - hit_top)),
			"pin": pin,
		})
	return out


static func _screen_rect(xform: Transform2D, world: Rect2) -> Rect2:
	var a: Vector2 = xform * world.position
	var b: Vector2 = xform * world.end
	return Rect2(a.min(b), (b - a).abs())


# ─────────────────────────── desenho ───────────────────────────

func _draw() -> void:
	if _lanes.is_empty():
		return
	var gold: Color = _color
	var veil: float = float(opt("lane_pick_veil", 0.35))
	if veil > 0.0:
		_draw_veil(veil)
	# As DUAS iguais, respirando juntas: é pergunta, não aviso.
	var wave: float = 0.5 + 0.5 * sin(TAU * float(TUNING.pulse_hz) * _clock)
	var fill: float = lerpf(float(opt("lane_pick_fill_min", 0.14)), float(opt("lane_pick_fill_max", 0.3)), wave)
	var mouse: Vector2 = get_viewport().get_mouse_position()
	var inset: float = float(opt("lane_pick_inset", 4.0))
	for lane in _lanes:
		var hover: bool = (lane.hit as Rect2).has_point(mouse)
		var gain: float = float(opt("lane_pick_hover_gain", 0.16)) if hover else 0.0
		Marks.corners(self, (lane.box as Rect2).grow(-inset), gold, fill + gain)
	var zoom: float = absf(game.get_global_transform_with_canvas().get_scale().y)
	var bob: float = float(opt("lane_pick_pin_bob", 6.0)) * absf(sin(PI * float(opt("lane_pick_pin_hz", 1.6)) * _clock))
	var pins: bool = bool(opt("lane_pick_pin", true))
	var trail: bool = bool(opt("lane_pick_trail", true)) and TUNING.trail_enabled and source.has_area()
	for lane in _lanes:
		var tip: Vector2 = lane.pin
		if not tip.is_finite():
			continue
		var badge: Rect2 = _badge_rect(tip, zoom, bob)
		if trail:
			Trail.draw(self, source, badge.grow(6.0), phase, gold)
		if pins:
			_draw_pin(tip, badge, gold)


## Escurece a tela em volta do campo (as duas lanes ficam de fora).
func _draw_veil(alpha: float) -> void:
	var view: Rect2 = get_viewport_rect()
	var field: Rect2 = _lanes[0].box
	for lane in _lanes:
		field = field.merge(lane.box)
	field = field.intersection(view)
	var ink := Color(0.02, 0.01, 0.05, alpha)
	draw_rect(Rect2(view.position.x, view.position.y, view.size.x, maxf(field.position.y - view.position.y, 0.0)), ink)
	draw_rect(Rect2(view.position.x, field.end.y, view.size.x, maxf(view.end.y - field.end.y, 0.0)), ink)
	draw_rect(Rect2(view.position.x, field.position.y, maxf(field.position.x - view.position.x, 0.0), field.size.y), ink)
	draw_rect(Rect2(field.end.x, field.position.y, maxf(view.end.x - field.end.x, 0.0), field.size.y), ink)


## A placa do pino (o rosto), em cima da ponta que encosta onde ele pousa.
func _badge_rect(tip: Vector2, zoom: float, bob: float) -> Rect2:
	var size: float = float(game.CELL) * zoom * float(opt("lane_pick_pin_cells", 1.2))
	var tail: float = size * 0.32
	return Rect2((tip - Vector2(size * 0.5, size + tail + bob)).round(), Vector2(size, size).round())


## PINO DE MAPA: sombra parada no chão, placa dourada com o rosto pulando em cima.
## ver docs/notas/ui__card_hand__card_lane_pick.md#pino
func _draw_pin(tip: Vector2, badge: Rect2, gold: Color) -> void:
	var ink := Color(0.1, 0.06, 0.1, 0.9)
	var shadow_r: float = badge.size.x * 0.3
	draw_set_transform(tip, 0.0, Vector2(1.0, 0.42))
	draw_circle(Vector2.ZERO, shadow_r, Color(0.0, 0.0, 0.0, 0.45))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var border: float = maxf(round(badge.size.x * 0.07), 3.0)
	var point := Vector2(badge.get_center().x, badge.end.y + badge.size.x * 0.32)
	var half: float = badge.size.x * 0.24
	var tri := PackedVector2Array([Vector2(point.x - half, badge.end.y), Vector2(point.x + half, badge.end.y), point])
	var tri_ink := PackedVector2Array([Vector2(point.x - half - 2.0, badge.end.y), Vector2(point.x + half + 2.0, badge.end.y), point + Vector2(0.0, 3.0)])
	draw_colored_polygon(tri_ink, ink)
	draw_colored_polygon(tri, gold)
	var frame: Rect2 = badge.grow(border)
	draw_rect(frame.grow(2.0), ink)
	draw_rect(frame, gold)
	draw_rect(badge, Color(0.08, 0.05, 0.1, 1.0))
	if art != null:
		var ratio: float = float(art.get_width()) / maxf(float(art.get_height()), 1.0)
		var fit := Vector2(badge.size.x * minf(ratio, 1.0), badge.size.y / maxf(ratio, 1.0))
		draw_texture_rect(art, Rect2((badge.get_center() - fit * 0.5).round(), fit.round()), false)

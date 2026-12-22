extends Control
class_name OpponentLessonProgress
## opponent_lesson_progress.gd — faixa persistente no lado do veterano.
## Mostra que o boneco está ensinando, quantos turnos faltam (estimativa) e
## quando o dock dele será liberado.

const TUNING: OpponentCoachTuning = preload("res://tuning/opponent_coach_tuning.tres")
const CoachChrome = preload("res://scripts/ui/first_match/coach_chrome.gd")

var coach = null
var _amount := 0.0
var _last_ms := 0


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	visible = false


func _process(_delta: float) -> void:
	if coach == null:
		return
	var now := Time.get_ticks_msec()
	var step := clampf(float(now - _last_ms) / 1000.0, 0.0, 0.1)
	_last_ms = now
	var target: float = 1.0 if coach.lesson_progress_visible() else 0.0
	var fade := 0.28 if target > _amount else 0.22
	_amount = target if fade <= 0.0 else move_toward(_amount, target, step / fade)
	visible = _amount > 0.001
	if visible or _amount > 0.0:
		queue_redraw()


func _draw() -> void:
	if _amount <= 0.001 or coach == null:
		return
	var viewport_size := get_viewport_rect().size
	if viewport_size == Vector2.ZERO:
		return

	var box_w := minf(360.0, maxf(260.0, viewport_size.x - 28.0))
	var box := Rect2(Vector2((viewport_size.x - box_w) * 0.5, 18.0), Vector2(box_w, 88.0))
	var pad := 16.0
	var title := "AULA EM ANDAMENTO"
	var title_px := 14
	var title_w := NameplateText.measure(title, title_px)
	var left: int = coach.lesson_turns_left()
	var detail := "DOCK LIVRE EM %d TURNOS" % left
	if left == 1:
		detail = "DOCK LIVRE EM 1 TURNO"
	var detail_px := 16
	var detail_w := NameplateText.measure(detail, detail_px)
	var color := Color("66d9ff")
	var breath := 0.5 + 0.5 * sin(float(Time.get_ticks_msec()) / 1000.0 * TAU * 0.7)
	var alpha := _amount * lerpf(0.78, 1.0, breath)
	CoachChrome.draw_plaque(self, box, color, alpha)
	CoachChrome.draw_corners(self, box, color, alpha, breath)
	CoachChrome.line(self, title, title_px,
		Vector2(box.position.x + (box.size.x - title_w) * 0.5, box.position.y + pad),
		color, alpha)
	CoachChrome.line(self, detail, detail_px,
		Vector2(box.position.x + (box.size.x - detail_w) * 0.5,
			box.position.y + pad + 22.0), Color.WHITE, alpha)

	var track := Rect2(box.position + Vector2(pad, box.size.y - 22.0),
		Vector2(box.size.x - pad * 2.0, 8.0))
	draw_rect(track, Color(0.0, 0.0, 0.0, 0.55 * alpha), true)
	var fill := track
	var progress: float = coach.lesson_fraction()
	fill.size.x *= progress
	var fill_color := Color("ffd166")
	fill_color.a = alpha
	draw_rect(fill, fill_color, true)
	# Pequenos marcos tornam a barra legível como TURNOS, não como uma simples
	# barra de carregamento.
	var total: int = coach.lesson_total_turns()
	for index in range(total + 1):
		var x := lerpf(track.position.x, track.end.x, float(index) / float(total))
		draw_line(Vector2(x, track.position.y - 3.0), Vector2(x, track.end.y + 3.0),
			Color(1.0, 1.0, 1.0, 0.45 * alpha), 1.0)

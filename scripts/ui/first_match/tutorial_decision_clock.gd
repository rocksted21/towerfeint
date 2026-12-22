extends Control
class_name TutorialDecisionClock
## tutorial_decision_clock.gd — contador central da janela de decisão do tutorial.
## O relógio lateral continua sendo informação complementar; este cartão só
## aparece nos 10s finais dos 20s, quando o novato ainda não fez nada.

const TUNING: FirstMatchCoachTuning = preload("res://tuning/first_match_coach_tuning.tres")
const CoachChrome = preload("res://scripts/ui/first_match/coach_chrome.gd")

var coach = null
var _amount := 0.0
var _last_ms := 0
## Desvio vertical suavizado quando o menu contextual abre. O cartão fica no
## lado oposto do menu, seguindo a mesma regra da placa da primeira partida.
var _dodge := 0.0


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
	var target: float = 1.0 if coach.decision_clock_active() else 0.0
	var duration := TUNING.call_fade_in if target > _amount else TUNING.call_fade_out
	_amount = target if duration <= 0.0 else move_toward(_amount, target, step / duration)
	var dodge_to: float = _menu_dodge_target(coach.game)
	var dodge_distance := absf(dodge_to - _dodge)
	if dodge_distance <= 0.5:
		_dodge = dodge_to
	else:
		_dodge = move_toward(_dodge, dodge_to,
			dodge_distance * step / maxf(TUNING.call_fade_in, 0.01))
	visible = _amount > 0.001
	if visible or _amount > 0.0:
		queue_redraw()


func _draw() -> void:
	if _amount <= 0.001 or coach == null:
		return
	var viewport_size := get_viewport_rect().size
	if viewport_size == Vector2.ZERO:
		return

	var seconds: int = maxi(1, int(ceil(coach.decision_clock_left())))
	var headline := "TEMPO"
	var countdown := "00:%02d" % seconds
	var headline_px := 18
	var countdown_px := 38
	var gap := 6.0
	var padding := Vector2(20.0, 14.0)
	var headline_w := NameplateText.measure(headline, headline_px)
	var countdown_w := NameplateText.measure(countdown, countdown_px)
	var font := GameLogo.pixel_font()
	var block_h := float(font.get_height(headline_px) + gap + font.get_height(countdown_px))
	# ALTURA POR TUNING (ver TUNING.clock_y): no centro ele deitava em cima das
	# placas de texto da guia, que é exatamente onde o novato está lendo.
	var box := Rect2(
		Vector2(viewport_size.x * 0.5 - maxf(headline_w, countdown_w) * 0.5 - padding.x,
			viewport_size.y * TUNING.clock_y - block_h * 0.5 - padding.y + _dodge),
		Vector2(maxf(headline_w, countdown_w) + padding.x * 2.0, block_h + padding.y * 2.0)
	)
	# O deslocamento é contextual, mas nunca pode cortar o cartão na borda.
	box.position.y = clampf(box.position.y, 8.0,
		maxf(8.0, viewport_size.y - box.size.y - 8.0))

	var clock_color := Color("ffd166")
	var breath := 0.5 + 0.5 * sin(float(Time.get_ticks_msec()) / 1000.0 * TAU * 0.8)
	var alpha := _amount * lerpf(0.78, 1.0, breath)
	CoachChrome.draw_plaque(self, box, clock_color, alpha)
	CoachChrome.draw_corners(self, box, clock_color, alpha, breath)
	var origin := Vector2(box.position.x + (box.size.x - headline_w) * 0.5,
		box.position.y + padding.y)
	CoachChrome.line(self, headline, headline_px, origin, clock_color, alpha)
	var countdown_origin := Vector2(box.position.x + (box.size.x - countdown_w) * 0.5,
		origin.y + font.get_height(headline_px) + gap)
	CoachChrome.line(self, countdown, countdown_px, countdown_origin, Color.WHITE, alpha)


## Retorna o desvio para o lado oposto da célula onde o menu abriu:
## sul -> relógio sobe; norte -> relógio desce. É deliberadamente a mesma
## leitura usada por BuildCallPlaque, para a guia não parecer mudar de idioma.
func _menu_dodge_target(game) -> float:
	if game == null or game.tower_menu == null or not game.tower_menu.visible:
		return 0.0
	var viewport_size := get_viewport_rect().size
	if viewport_size == Vector2.ZERO:
		return 0.0

	# A regra não é "norte sempre desce"; é a INTERSEÇÃO dos dois cartões.
	# Menus altos podem atravessar o centro, e menus em regiões diferentes podem
	# não tocar no relógio. Nesses casos mover por linha do mapa só cria ruído.
	var font := GameLogo.pixel_font()
	var padding := Vector2(20.0, 14.0)
	var clock_width := maxf(NameplateText.measure("TEMPO", 18), NameplateText.measure("00:00", 38)) + padding.x * 2.0
	var block_h := float(font.get_height(18) + 6 + font.get_height(38))
	var clock_size := Vector2(clock_width, block_h + padding.y * 2.0)
	var base_top := viewport_size.y * TUNING.clock_y - block_h * 0.5 - padding.y
	var base_rect := Rect2(Vector2(viewport_size.x * 0.5 - clock_width * 0.5, base_top), clock_size)
	var menu_rect: Rect2 = game.tower_menu.get_global_rect()
	if not base_rect.intersects(menu_rect.grow(6.0)):
		return 0.0

	const EDGE_GAP := 8.0
	const MENU_GAP := 10.0
	var above_top := menu_rect.position.y - clock_size.y - MENU_GAP
	var below_top := menu_rect.end.y + MENU_GAP
	var above_ok := above_top >= EDGE_GAP
	var below_ok := below_top + clock_size.y <= viewport_size.y - EDGE_GAP
	# Quando os dois lados cabem, escolhe o lado indicado pela posição do menu.
	# Se só um cabe, usa esse — inclusive para menus grandes no centro.
	var chosen_top := base_top
	if menu_rect.get_center().y >= viewport_size.y * 0.5 and above_ok:
		chosen_top = above_top
	elif menu_rect.get_center().y < viewport_size.y * 0.5 and below_ok:
		chosen_top = below_top
	elif above_ok:
		chosen_top = above_top
	elif below_ok:
		chosen_top = below_top
	else:
		# Não há um vão completo: fica no lado que exige menor deslocamento e
		# o clamp do _draw garante que o cartão continue inteiro na tela.
		chosen_top = above_top if absf(above_top - base_top) < absf(below_top - base_top) else below_top
	return chosen_top - base_top

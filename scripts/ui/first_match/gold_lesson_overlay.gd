extends Control
class_name GoldLessonOverlay
## gold_lesson_overlay.gd — a AULA DO OURO da guia da primeira partida: quando o
## jogador compra a 1ª torre, o mundo PARA (FirstMatchCoach.holding_time) e um
## cartão no centro da tela mostra "SEU OURO" + a moeda + o número girando do
## valor ANTES pro DEPOIS. Assim a pessoa liga "aquele número é o meu ouro".
##
## 2026-09-09, 2ª passada: era um RECORTE em volta da plaquinha do herói. Só que
## a plaquinha segue o herói, e quando a aula dispara o herói está indo canalizar
## a torre — o recorte caía torto, em cima do sprite e do nome. Virou um cartão
## CENTRADO, que não depende da posição de ninguém.
## ver docs/notas/ui__first_match__gold_lesson_overlay.md#cabecalho

const TUNING: FirstMatchCoachTuning = preload("res://tuning/first_match_coach_tuning.tres")
const VisualTheme = preload("res://scripts/data/visual_theme.gd")
const CoachChrome = preload("res://scripts/ui/first_match/coach_chrome.gd")
const COIN := preload("res://ui/icones/moeda.png")

## Precisa de `.game`, `.lesson_active()`, `.lesson_ratio()`, `.gold_lesson_from/to()`.
var coach = null

## Próximo tilintar de moeda (relógio de parede — o mundo está congelado).
var _sfx_next_ms := 0
var _sfx_armed := false


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _process(_delta: float) -> void:
	if coach == null:
		return
	var active: bool = coach.lesson_active()
	visible = active
	if active:
		_tick_coin_sfx()
		queue_redraw()
	else:
		_sfx_armed = false


## 0 -> 1 conforme o número desce (mesma conta do _draw). >= 1 = já assentou.
func _roll() -> float:
	return clampf(coach.lesson_ratio() * maxf(TUNING.lesson_seconds, 0.1) / 0.9, 0.0, 1.0)


## O TILINTAR enquanto o ouro cai (pedido do usuário 2026-09-09). Re-toca o
## evento de perda a cada `gold_sfx_interval` até o número parar de descer.
func _tick_coin_sfx() -> void:
	if TUNING.gold_sfx_event == "" or _roll() >= 1.0:
		return
	var now := Time.get_ticks_msec()
	if not _sfx_armed:
		_sfx_armed = true
		_sfx_next_ms = now
	if now >= _sfx_next_ms:
		var player: AudioStreamPlayer = AudioManager.play_ui_local(TUNING.gold_sfx_event)
		if player != null:
			player.volume_db += TUNING.gold_sfx_volume_offset_db
		_sfx_next_ms = now + int(maxf(TUNING.gold_sfx_interval, 0.05) * 1000.0)


func _draw() -> void:
	if coach == null or not coach.lesson_active():
		return
	var game = coach.game
	if game == null or not game.is_inside_tree():
		return
	var vp: Vector2 = get_viewport_rect().size
	# envelope 0 -> 1 -> 0 (entra, segura, sai) — relógio de parede (o mundo
	# está congelado, o delta do _process chega zerado).
	var env: float = sin(clampf(coach.lesson_ratio(), 0.0, 1.0) * PI)
	var fade: float = clampf(env * 3.0, 0.0, 1.0)

	# ESCURECE A TELA TODA, uniforme. O herói congelado atrás some no preto —
	# nada de recorte tentando caçar a plaquinha dele.
	draw_rect(Rect2(Vector2.ZERO, vp), Color(0.0, 0.0, 0.0, TUNING.lesson_dim_alpha * fade), true)

	# O NÚMERO gira do ouro ANTES da compra pro DEPOIS (cofre um quadro antes da
	# queda -> depois). Rolo em ~0.9s (casa com GoldReel.SPIN_SECONDS) e segura.
	var g_from: int = coach.gold_lesson_from()
	var g_to: int = coach.gold_lesson_to()
	var roll: float = _roll()
	var shown: int = int(round(lerpf(float(g_from), float(g_to), 1.0 - pow(1.0 - roll, 3.0))))

	var font := GameLogo.pixel_font()
	var cap: String = TUNING.lesson_caption
	var cap_px: int = TUNING.lesson_caption_size
	var num_px: int = cap_px + 20
	var num_txt: String = str(shown)
	var cap_w: float = NameplateText.measure(cap, cap_px) if cap != "" else 0.0
	var cap_h: float = font.get_height(cap_px) if cap != "" else 0.0
	var num_w: float = NameplateText.measure(num_txt, num_px)
	var num_h: float = font.get_height(num_px)
	var coin_sz: float = round(num_px * 1.1)
	var coin_gap: float = 10.0
	var row_w: float = coin_sz + coin_gap + num_w
	var line_gap: float = 10.0
	var block_w: float = maxf(cap_w, row_w)
	var block_h: float = cap_h + (line_gap if cap != "" else 0.0) + num_h
	var pad: float = TUNING.call_padding

	var center := Vector2(vp.x * 0.5, vp.y * 0.42)
	var box := Rect2(
		center - Vector2(block_w, block_h) * 0.5 - Vector2(pad, pad),
		Vector2(block_w, block_h) + Vector2(pad, pad) * 2.0)

	var gold: Color = VisualTheme.GOLD
	var breath: float = 0.5 + 0.5 * sin(Time.get_ticks_msec() / 1000.0 * TAU * TUNING.call_pulse_hz)
	CoachChrome.draw_plaque(self, box, gold, fade)
	CoachChrome.draw_corners(self, box, gold, fade, breath)

	var y: float = center.y - block_h * 0.5
	if cap != "":
		CoachChrome.line(self, cap, cap_px, Vector2(center.x - cap_w * 0.5, y), gold.lerp(Color.WHITE, 0.7), fade)
		y += cap_h + line_gap
	var row_x: float = center.x - row_w * 0.5
	draw_texture_rect(COIN,
		Rect2(Vector2(row_x, y + (num_h - coin_sz) * 0.5), Vector2(coin_sz, coin_sz)),
		false, Color(1.0, 1.0, 1.0, fade))
	CoachChrome.line(self, num_txt, num_px, Vector2(row_x + coin_sz + coin_gap, y),
		Color(1.0, 0.86, 0.42), fade)

extends Control
class_name CombatDemoFilm
## combat_demo_film.gd — a JANELINHA DO FILMINHO (2026-09-09, pedido do
## usuário: "o que seria legal mesmo era pegar essa tropa, fazer um mini
## filminho em câmera rápida andando até o núcleo e pontuando — aí sim ela iria
## entender"). Roda em laço durante a etapa "spawn" da aula do combate (mundo
## parado, ver first_match_coach.holding_time).
##
## É um FILME, não uma simulação: nada aqui olha pra game.troops nem mexe em
## regra. Uma tropa genérica (o esqueleto — o usuário liberou: "nem precisa ser
## a própria tropa dela") anda da esquerda até o núcleo do time inimigo, bate,
## a barra do núcleo cai e o carimbo de vitória sobe. Aí recomeça.
##
## Os dois atores são as CENAS DE VERDADE do jogo (corpo de tropa e NucleoP*),
## instanciadas aqui dentro e presas na janelinha — é o que faz o filme parecer
## o jogo em vez de um desenho à parte.
## ver docs/notas/ui__first_match__combat_demo_film.md#cabecalho

const TUNING: FirstMatchCoachTuning = preload("res://tuning/first_match_coach_tuning.tres")
const LazyArt = preload("res://scripts/data/lazy_art.gd")
const VisualThemeRef = preload("res://scripts/data/visual_theme.gd")
const CoachChrome = preload("res://scripts/ui/first_match/coach_chrome.gd")
## Desde 2026-09-28 o filme também abre TODA partida (match_start_call.gd, que
## carrega o esqueleto no boot); na aula ele segue sendo a etapa "spawn".
const TROOP_SCENE_PATH := "res://scenes/Tropas/Esqueleto/Esqueleto.tscn"
const CORE_SCENES := {
	"blue": preload("res://scenes/NucleoP1.tscn"),
	"red": preload("res://scenes/NucleoP2.tscn"),
}

var coach = null

var _amount := 0.0
var _last_ms := 0
## Começo do laço atual (relógio de PAREDE — o mundo está parado nesta etapa).
var _cycle_ms := 0
var _troop: Node2D = null
var _troop_sprite: AnimatedSprite2D = null
var _core: Node2D = null
var _core_team := ""


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _process(_delta: float) -> void:
	if coach == null:
		return
	var now := Time.get_ticks_msec()
	var step := clampf(float(now - _last_ms) / 1000.0, 0.0, 0.1)
	_last_ms = now
	var live: bool = coach.film_active()
	var target := 1.0 if live else 0.0
	var seconds: float = TUNING.call_fade_in if target > _amount else TUNING.call_fade_out
	if seconds <= 0.0:
		_amount = target
	else:
		_amount = move_toward(_amount, target, step / seconds)
	visible = _amount > 0.001
	if not visible:
		_teardown()
		return
	if _cycle_ms == 0:
		_cycle_ms = now
	if _phase_time() >= TUNING.film_cycle_seconds:
		_cycle_ms = now
	_build_actors()
	_place_actors()
	queue_redraw()


## Segundos desde o começo do laço.
func _phase_time() -> float:
	return float(Time.get_ticks_msec() - _cycle_ms) / 1000.0


## A janelinha, em pixels de tela.
func _window() -> Rect2:
	var vp: Vector2 = get_viewport_rect().size
	var size := Vector2(TUNING.film_width, TUNING.film_height)
	return Rect2(Vector2(vp.x * 0.5 - size.x * 0.5, vp.y * TUNING.film_center_y - size.y * 0.5), size)


func _foe() -> String:
	if coach == null or coach.game == null:
		return "red"
	return "red" if coach.game._local_build_team() == "blue" else "blue"


func _build_actors() -> void:
	if _troop == null or not is_instance_valid(_troop):
		var troop_scene := LazyArt.scene(TROOP_SCENE_PATH)
		_troop = troop_scene.instantiate() as Node2D if troop_scene != null else null
		if _troop != null:
			_troop.scale = Vector2(TUNING.film_troop_scale, TUNING.film_troop_scale)
			add_child(_troop)
			_troop_sprite = _troop.get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
			# A cena de tropa traz corpo de colisão pro jogo de verdade; aqui
			# ela é um ATOR, então nada de física dentro da janelinha.
			_strip_physics(_troop)
	var foe := _foe()
	if _core == null or not is_instance_valid(_core) or _core_team != foe:
		if _core != null and is_instance_valid(_core):
			_core.queue_free()
		_core_team = foe
		var scene: PackedScene = CORE_SCENES.get(foe)
		_core = scene.instantiate() as Node2D if scene != null else null
		if _core != null:
			_core.scale = Vector2(TUNING.film_core_scale, TUNING.film_core_scale)
			add_child(_core)
			# O HitBox do núcleo é do jogo (ver scripts/match/core_hitbox.gd) —
			# a cópia da janelinha não pode responder a nada.
			_strip_physics(_core)


func _strip_physics(node: Node) -> void:
	for child in node.get_children():
		if child is CollisionObject2D or child is CollisionShape2D:
			child.queue_free()
		else:
			_strip_physics(child)


func _teardown() -> void:
	_cycle_ms = 0
	if _troop != null and is_instance_valid(_troop):
		_troop.queue_free()
	if _core != null and is_instance_valid(_core):
		_core.queue_free()
	_troop = null
	_troop_sprite = null
	_core = null
	_core_team = ""


## ─────────────────── O ROTEIRO ───────────────────
## 0 -> march_seconds: marcha. Depois hit_seconds batendo. Depois o carimbo.
func _march_ratio() -> float:
	return clampf(_phase_time() / maxf(TUNING.film_march_seconds, 0.01), 0.0, 1.0)


func _hitting() -> bool:
	var t := _phase_time()
	return t >= TUNING.film_march_seconds and t < TUNING.film_march_seconds + TUNING.film_hit_seconds


## 0 -> 1 durante o carimbo de vitória (0 antes dele).
func _win_ratio() -> float:
	var start: float = TUNING.film_march_seconds + TUNING.film_hit_seconds
	if _phase_time() < start:
		return 0.0
	return clampf((_phase_time() - start) / maxf(TUNING.film_win_seconds, 0.01), 0.0, 1.0)


## Quanto da vida do núcleo já foi — cai em degraus, um por pancada.
func _core_damage() -> float:
	if _win_ratio() > 0.0:
		return 1.0
	if not _hitting():
		return 0.0
	var t: float = (_phase_time() - TUNING.film_march_seconds) / maxf(TUNING.film_hit_seconds, 0.01)
	return clampf(floor(t * float(TUNING.film_hits)) / float(maxi(TUNING.film_hits, 1)), 0.0, 1.0)


func _place_actors() -> void:
	var win := _window()
	var ground: float = win.position.y + win.size.y * TUNING.film_ground_y
	var core_x: float = win.end.x - TUNING.film_core_inset
	if _core != null and is_instance_valid(_core):
		_core.position = Vector2(core_x, ground + TUNING.film_core_nudge_y)
		var shake: float = 0.0
		if _hitting():
			shake = sin(_phase_time() * 60.0) * TUNING.film_core_shake
		_core.position.x += shake
		_core.modulate = Color(1, 1, 1, _amount)
		# Piscada branca a cada pancada, e o apagão no carimbo de vitória.
		if _win_ratio() > 0.0:
			_core.modulate.a = _amount * (1.0 - _win_ratio())
	if _troop == null or not is_instance_valid(_troop):
		return
	var start_x: float = win.position.x + TUNING.film_troop_inset
	var stop_x: float = core_x - TUNING.film_stop_gap
	_troop.position = Vector2(lerpf(start_x, stop_x, _march_ratio()), ground)
	_troop.modulate = Color(1, 1, 1, _amount * (1.0 - _win_ratio() * 0.15))
	if _troop_sprite == null:
		return
	var wanted := "attack_side" if _hitting() else "walk_side"
	if _win_ratio() > 0.0:
		wanted = "idle_side"
	if _troop_sprite.sprite_frames != null and _troop_sprite.sprite_frames.has_animation(wanted):
		if _troop_sprite.animation != wanted:
			_troop_sprite.animation = wanted
			_troop_sprite.play()
		elif not _troop_sprite.is_playing():
			_troop_sprite.play()
	# CÂMERA RÁPIDA (o pedido): o próprio sprite corre mais que no jogo.
	_troop_sprite.speed_scale = TUNING.film_anim_speed
	# Arte de esqueleto olha pra ESQUERDA por padrão (ver
	# troop_visuals._should_flip_side_sprite): marchando pra direita, vira.
	_troop_sprite.flip_h = true


func _draw() -> void:
	if _amount <= 0.001 or coach == null:
		return
	var win := _window()
	var clock := float(Time.get_ticks_msec()) / 1000.0
	var breath := 0.5 + 0.5 * sin(clock * TAU * TUNING.call_pulse_hz)
	var color: Color = VisualThemeRef.BLUE
	# ESCURECIDO DO CAMPO: a janelinha só vira tela de cinema se o resto sair
	# da frente (mesma ideia da aula do ouro). Na ABERTURA o mundo anda: sem véu.
	var dim: float = coach.film_dim_alpha()
	if dim > 0.0:
		draw_rect(get_viewport_rect(), Color(0.0, 0.0, 0.0, dim * _amount), true)
	# Moldura primeiro; a TELA escura vem DEPOIS, por dentro dela — desenhar o
	# escuro antes deixava o miolo azulado do halo por cima e o campo aparecia.
	CoachChrome.draw_plaque(self, win, color, _amount)
	draw_rect(win.grow(-2.0), Color(0.03, 0.02, 0.06, TUNING.film_backdrop_alpha * _amount), true)
	CoachChrome.draw_corners(self, win, color, _amount, breath)

	# CHÃO: uma linha só, pra tropa e núcleo pisarem em algo.
	var ground: float = win.position.y + win.size.y * TUNING.film_ground_y
	var floor_ink := color
	floor_ink.a = 0.30 * _amount
	draw_line(Vector2(win.position.x + 10.0, ground), Vector2(win.end.x - 10.0, ground), floor_ink, 2.0)

	_draw_core_bar(win, ground)
	_draw_win_stamp(win)


## Barra de vida do núcleo, logo acima dele — é ela que conta a história
## ("bateu, caiu").
func _draw_core_bar(win: Rect2, ground: float) -> void:
	var w: float = TUNING.film_bar_width
	var h: float = TUNING.film_bar_height
	var core_x: float = win.end.x - TUNING.film_core_inset
	var box := Rect2(Vector2(core_x - w * 0.5, ground + TUNING.film_bar_y), Vector2(w, h))
	draw_rect(box, Color(0.06, 0.03, 0.05, 0.85 * _amount), true)
	var left: float = 1.0 - _core_damage()
	if left > 0.0:
		var fill := box
		fill.size.x = w * left
		var red: Color = VisualThemeRef.RED
		red.a = _amount
		draw_rect(fill, red, true)
	var edge := Color(0.0, 0.0, 0.0, 0.9 * _amount)
	draw_rect(box, edge, false, 2.0)


## O CARIMBO: a frase que fecha a lição, na hora em que o núcleo cai.
func _draw_win_stamp(win: Rect2) -> void:
	var ratio := _win_ratio()
	if ratio <= 0.0 or TUNING.film_win_stamp == "":
		return
	var font := GameLogo.pixel_font()
	var px: int = TUNING.film_stamp_size
	var text: String = TUNING.film_win_stamp
	var w: float = NameplateText.measure(text, px)
	var h: float = font.get_height(px)
	# Entra crescendo e segura: nada de piscar (a etapa inteira é curta).
	var pop: float = clampf(ratio / 0.25, 0.0, 1.0)
	var a: float = _amount * pop
	# Acima do chão: centrado no meio da janelinha o carimbo caía em cima da
	# tropa e do núcleo justo no quadro em que eles fecham a história.
	var origin := Vector2(win.get_center().x - w * 0.5, win.position.y + win.size.y * TUNING.film_stamp_y - h * 0.5)
	CoachChrome.line(self, text, px, origin, Color(1.0, 0.86, 0.42), a)

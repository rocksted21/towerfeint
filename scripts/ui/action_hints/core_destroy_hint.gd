extends Control
## core_destroy_hint.gd — DESTRUA + seta batendo no NÚCLEO INIMIGO (2026-09-29).
## Entra depois da sua 1ª torre; some quando o núcleo dele perde a 1ª vida.
## ver docs/notas/ui__action_hints__core_destroy_hint.md#cabecalho
const TUNING = preload("res://tuning/core_destroy_hint_tuning.tres")
const Card = preload("res://scripts/ui/action_hints/action_hint_card.gd")
const NameplateText = preload("res://scripts/ui/nameplate_text.gd")
const CoreHitbox = preload("res://scripts/match/core_hitbox.gd")
const SpectateMatch = preload("res://scripts/net/spectate_match.gd")
## Varredura do estado: nunca por quadro (regra de FPS do projeto).
const SCAN_MS := 500

var game: Node2D
## Segundos de partida desde que a 1ª torre sua apareceu (-1 = ainda não).
var _since := -1.0
var _done := false
var _k := 0.0
var _last_ms := 0
var _scan_ms := 0
var _refresh := UiRefresh.new()


## Mesmas portas das dicas de ação: fora do TUTORIAL/aula, da partida de ensino e da plateia.
static func build(host: Node2D) -> Control:
	if not TUNING.enabled or host.hud == null:
		return null
	if MatchConfig.first_match_coached or MatchConfig.teaching_match or SpectateMatch.watching():
		return null
	var node = load("res://scripts/ui/action_hints/core_destroy_hint.gd").new()
	node.name = "CoreDestroyHint"
	node.game = host
	host.hud.add_child(node)
	return node


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_last_ms = Time.get_ticks_msec()
	modulate.a = 0.0


func _process(delta: float) -> void:
	if _since >= 0.0:
		_since += delta
	var now: int = Time.get_ticks_msec()
	if now >= _scan_ms and not _done:
		_scan_ms = now + SCAN_MS
		_scan()
	_fade(now)


func _scan() -> void:
	var team: String = game._local_build_team()
	var foe: String = _foe(team)
	if game.game_over or int(game.red_core if foe == "red" else game.blue_core) < game.CORE_MAX_HP:
		_done = true
		return
	if TUNING.max_seconds > 0.0 and _since > TUNING.delay_after_tower + TUNING.max_seconds:
		_done = true
		return
	if _since < 0.0 and _has_tower(team):
		_since = 0.0


func _fade(now: int) -> void:
	var dt: float = float(now - _last_ms) / 1000.0
	_last_ms = now
	var want: bool = not _done and _since >= TUNING.delay_after_tower and not _hidden()
	if not want and _k <= 0.0:
		if modulate.a > 0.0:
			modulate.a = 0.0
		if _done:
			queue_free()
		return
	_k = clampf(_k + dt / maxf(TUNING.fade_seconds, 0.01) * (1.0 if want else -1.0), 0.0, 1.0)
	modulate.a = _k
	if _refresh.due():
		queue_redraw()


## O anel aberto ou uma mira armada tomam a tela: a dica some por baixo.
func _hidden() -> bool:
	if game.board_ring != null and game.board_ring.is_open():
		return true
	return (game.touch_place_aim != null and game.touch_place_aim.armed()) \
		or (game.target_verb_aim != null and game.target_verb_aim.armed())


func _foe(team: String) -> String:
	return "red" if team == "blue" else "blue"


## `team` já tem torre ERGUIDA? (a Forja neutra/capturada não conta)
func _has_tower(team: String) -> bool:
	for cell in game.towers:
		if str(game.towers[cell]) == team and cell != game.neutral_tower_cell \
				and not game.captured_towers.has(cell):
			return true
	return false


func _draw() -> void:
	var world: Rect2 = CoreHitbox.rect(game, _foe(game._local_build_team()))
	if world.size == Vector2.ZERO:
		return
	var xform: Transform2D = game.get_global_transform_with_canvas()
	var box := Rect2(xform * world.position, world.size * xform.get_scale().abs())
	var center := box.get_center()
	var beat := 0.5 + 0.5 * sin(float(Time.get_ticks_msec()) / 1000.0 * TAU * TUNING.pulse_hz)
	# A seta mora do lado do MEIO DA TELA e bate na direção do núcleo.
	var dir: float = 1.0 if center.x > get_viewport_rect().size.x * 0.5 else -1.0
	var tip_x: float = center.x - dir * (box.size.x * 0.5 + TUNING.arrow_gap + TUNING.arrow_travel * (1.0 - beat))
	var back_x: float = tip_x - dir * TUNING.arrow_length
	var half: float = TUNING.arrow_height * 0.5
	var ink: Color = TUNING.color
	var shadow := Color(0.0, 0.0, 0.0, 0.8)
	var tail_h: float = half * 0.5
	var tail := Rect2(Vector2(minf(back_x, back_x - dir * TUNING.arrow_tail), center.y - tail_h),
		Vector2(TUNING.arrow_tail, tail_h * 2.0))
	draw_rect(tail.grow(3.0), shadow, true)
	draw_colored_polygon(PackedVector2Array([
		Vector2(tip_x + dir * 3.0, center.y),
		Vector2(back_x - dir * 3.0, center.y - half - 3.0),
		Vector2(back_x - dir * 3.0, center.y + half + 3.0)]), shadow)
	draw_rect(tail, ink, true)
	draw_colored_polygon(PackedVector2Array([
		Vector2(tip_x, center.y), Vector2(back_x, center.y - half), Vector2(back_x, center.y + half)]), ink)
	# [DESTRUA] ➜ núcleo: a caixa das dicas de ação, sem custo, colada no cabo e na mesma linha.
	# A caixa agora se põe AO LADO de um retângulo (folga fixa de 10 px): um retângulo sem
	# largura na ponta do cabo, recuado pra folga continuar sendo `box_gap`.
	var tail_end: float = back_x - dir * TUNING.arrow_tail
	var anchor := Rect2(Vector2(tail_end - dir * (TUNING.box_gap - 10.0), center.y), Vector2.ZERO)
	Card.draw(self, TUNING, anchor, TUNING.text, ink, {}, 0.0)

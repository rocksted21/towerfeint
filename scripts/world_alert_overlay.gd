extends Node2D
## Camada só pros avisos flutuantes ("TORRE NÍVEL 2!", "TORRE CAPTURADA!" etc,
## ver _show_floating_alert em arcane_feint_match.gd). Existe porque draw_rect/
## draw_string desenham no CanvasItem do NÓ que os chama — como esses avisos
## eram desenhados dentro do _draw() do tabuleiro (z_index 0), ficavam atrás
## de qualquer torre/tropa recém-colocada (z_index até 5). Este nó só serve
## ver docs/notas/world_alert_overlay.md#cabecalho
const WORLD_TAG_FONT_SIZE := 6
## Fonte da provocação da caverna (ver _draw_world_taunts) — menor que a dos avisos de…
## ver docs/notas/world_alert_overlay.md#orc-cave-taunt-font-size
const ORC_CAVE_TAUNT_FONT_SIZE := 6
const LevelUpStage = preload("res://scripts/towers/tower_level_up_stage.gd")

var match_node: Node2D = null
var _was_active := false


func _ready() -> void:
	queue_redraw()


## Esta camada só precisa acompanhar o relógio enquanto algum dos elementos
## abaixo está visível/animando. Antes ela recebia queue_redraw de
## MatchEffects todo frame, inclusive durante o tabuleiro completamente calmo.
func _process(_delta: float) -> void:
	if match_node == null:
		return
	var profiler: MatchLoopProfiler = match_node.match_loop.prof if MatchLoopProfiler.active and match_node.match_loop != null else null
	var started_usec: int = profiler.now() if profiler != null else 0
	var active: bool = _needs_redraw()
	if active or _was_active:
		queue_redraw()
	_was_active = active
	if profiler != null:
		profiler.add("layer:world_alert_process", started_usec)


func _needs_redraw() -> bool:
	if not match_node.blue_project.is_empty() or not match_node.red_project.is_empty():
		return true
	if not match_node.cancel_marks.is_empty():
		return true
	if AuctionPayoutScene.active(match_node):
		return true
	if not match_node.floating_alerts.is_empty() or not match_node.world_taunts.is_empty():
		return true
	return match_node.reveal_active() or match_node.combat_intro_active()

func _draw() -> void:
	if match_node == null:
		return
	var profiler: MatchLoopProfiler = match_node.match_loop.prof if MatchLoopProfiler.active and match_node.match_loop != null else null
	var started_usec: int = profiler.now() if profiler != null else 0
	# Palavra da ação do ritual em andamento ("Construindo", "Capturando"…).
	# ver docs/notas/world_alert_overlay.md#bloco-3
	if match_node.renderer != null:
		match_node.renderer._draw_ritual_action_words(self)
	# CENA DO CANCELAMENTO (barra condenada tremendo, cacos, "CANCELADO", moedas do…
	# ver docs/notas/world_alert_overlay.md#bloco-4
	CancelScene.draw_all(match_node, self)
	# CENA DE PAGAMENTO DO LEILÃO (2026-09-08): as moedas do lance vencedor atravessando…
	# ver docs/notas/world_alert_overlay.md#bloco-5
	AuctionPayoutScene.draw_all(match_node, self)
	_draw_alerts()
	_draw_world_taunts()
	# O cronômetro + contador de virada SAÍRAM daqui em 2026-09-05 (pedido do usuário…
	# ver docs/notas/world_alert_overlay.md#bloco-6
	if match_node.renderer != null:
		# FASE DE REVELAÇÃO (ver game.REVEAL_SECONDS / renderer._draw_order_ reveal): por…
		# ver docs/notas/world_alert_overlay.md#bloco-7
		match_node.renderer._draw_order_reveal(self)
	if profiler != null:
		profiler.add("layer:world_alert_draw", started_usec)

func _draw_alerts() -> void:
	var font := ThemeDB.fallback_font
	var font_size := WORLD_TAG_FONT_SIZE
	var alerts: Array = match_node.floating_alerts
	var placed: Array[Rect2] = []
	for index in alerts.size():
		var alert: Dictionary = alerts[index]
		var progress := 1.0 - float(alert.age) / 1.45
		var alpha := minf(1.0, float(alert.age) / 0.32) * minf(1.0, (1.45 - float(alert.age)) / 0.14)
		if bool(alert.get("level_up", false)):
			# Palco próprio do LEVEL UP (relógio de parede, ver TowerLevelUpStage).
			LevelUpStage.draw_modal(self, match_node, alert)
			continue
		var text: String = Lang.t(str(alert.text))
		# "scale" (2026-09-26): aviso que precisa de letra maior (OU BLEFA, OU BAÚ).
		font_size = int(round(WORLD_TAG_FONT_SIZE * float(alert.get("scale", 1.0))))
		var text_size := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
		var target: Vector2i = alert.target
		# y_shift POSITIVO empurra o aviso pra BAIXO (ex.: "Forja Nível N" fica
		# abaixo da base da forja, não por cima dela).
		var desired_center: Vector2 = match_node._cell_to_pos(target) + Vector2(0.0, -48.0 - progress * 18.0 + float(alert.get("y_shift", 0.0)))
		# Mesmo uma torre no limite do mapa conserva o aviso totalmente legível.
		var center := Vector2(
			clampf(desired_center.x, text_size.x / 2.0 + 12.0, match_node.COLS * match_node.CELL - text_size.x / 2.0 - 12.0),
			clampf(desired_center.y, text_size.y + 12.0, match_node.ORIGIN.y + (match_node.ROWS - 1) * match_node.CELL - 12.0)
		)
		var color: Color = alert.color
		var rect := Rect2(center - Vector2(text_size.x / 2.0 + 6.0, 6.0), text_size + Vector2(12.0, 12.0))
		# Dois heróis concluindo/castando em torres vizinhas geravam avisos
		# encavalados (pedido do usuário 2026-08-27): sobe este aviso até ele
		# não encostar em nenhum outro já desenhado neste frame.
		var lift := 0.0
		var guard := 0
		while guard < 12 and _rect_overlaps_any(Rect2(rect.position - Vector2(0.0, lift), rect.size), placed):
			lift += rect.size.y + 4.0
			guard += 1
		rect.position.y -= lift
		placed.append(rect)
		# boxless (resultado do leilão, pedido do usuário 2026-09-05 — "não faça mais a caixa…
		# ver docs/notas/world_alert_overlay.md#boxless
		var boxless: bool = bool(alert.get("boxless", false))
		if not boxless:
			draw_rect(rect, Color(0.025, 0.015, 0.06, 0.90 * alpha), true)
			draw_rect(rect, Color(color.r, color.g, color.b, alpha), false, 1.3)
		var text_x := center.x - text_size.x / 2.0
		var text_y := center.y + 2.0 - lift
		var warm := Color(1.0, 0.97, 0.87, alpha)
		if boxless:
			var outline := Color(0.11, 0.08, 0.15, alpha)
			for off in [Vector2(-1, -1), Vector2(0, -1), Vector2(1, -1), Vector2(-1, 0), Vector2(1, 0), Vector2(-1, 1), Vector2(0, 1), Vector2(1, 1)]:
				draw_string(font, Vector2(text_x, text_y) + off, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, outline)
			draw_string(font, Vector2(text_x, text_y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, warm)
			continue
		var space_i := text.rfind(" ")
		if bool(alert.get("blink_tail", false)) and space_i > 0:
			# Cabeça normal + última palavra piscando (ex.: o "2" em "Forja Nível 2").
			var head := text.substr(0, space_i + 1)
			var tail := text.substr(space_i + 1)
			var head_w := font.get_string_size(head, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
			# Ritmo do pisca em tempo REAL (Time.get_ticks_msec), não no
			# animation_clock: durante o congelamento do evento o clock quase
			# não anda e o número mal piscaria. ~2 Hz.
			var blink := 0.22 + 0.78 * absf(sin(float(Time.get_ticks_msec()) * 0.012))
			draw_string(font, Vector2(text_x, text_y), head, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, warm)
			draw_string(font, Vector2(text_x + head_w, text_y), tail, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color(color.r, color.g, color.b, alpha * blink))
		else:
			draw_string(font, Vector2(text_x, text_y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, warm)

func _rect_overlaps_any(r: Rect2, others: Array) -> bool:
	for o in others:
		if r.grow(2.0).intersects(o):
			return true
	return false

## Fala da caverna (match_node.world_taunts, ver _orc_cave_fire) — só sobe e…
## ver docs/notas/world_alert_overlay.md#draw-world-taunts
func _draw_world_taunts() -> void:
	var font := ThemeDB.fallback_font
	var hero_taunt_duration: float = match_node.HERO_TAUNT_DURATION
	var hero_taunt_delay: float = match_node.HERO_TAUNT_DELAY
	var hero_taunt_rise: float = match_node.HERO_TAUNT_RISE
	for taunt in match_node.world_taunts:
		var elapsed_total := (hero_taunt_duration + hero_taunt_delay) - float(taunt.age)
		if elapsed_total < hero_taunt_delay:
			continue
		var elapsed := elapsed_total - hero_taunt_delay
		var alpha := minf(1.0, elapsed / 0.12) * minf(1.0, float(taunt.age) / 0.35)
		if alpha <= 0.0:
			continue
		var color: Color = taunt.color
		var text := Lang.t(str(taunt.text))
		var anchor: Vector2 = Vector2(taunt.pos) + Vector2(0.0, -elapsed * hero_taunt_rise)
		var text_width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, ORC_CAVE_TAUNT_FONT_SIZE).x
		_draw_outlined_text_here(Vector2(anchor.x - text_width / 2.0, anchor.y + 4.0), text, ORC_CAVE_TAUNT_FONT_SIZE, Color(color.r, color.g, color.b, alpha))

## Cópia local de match_node._draw_outlined_text — precisa desenhar neste
## CanvasItem (ver comentário de _draw_world_taunts acima), não no do
## match_node.
func _draw_outlined_text_here(pos: Vector2, text: String, font_size: int, color: Color) -> void:
	var font := ThemeDB.fallback_font
	var outline := Color("1c1526")
	for offset in [Vector2(-1, -1), Vector2(0, -1), Vector2(1, -1), Vector2(-1, 0), Vector2(1, 0), Vector2(-1, 1), Vector2(0, 1), Vector2(1, 1)]:
		draw_string(font, pos + offset, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, outline)
	draw_string(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)

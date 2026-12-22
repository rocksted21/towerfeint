extends Node2D
class_name WarHeroBanner
## war_hero_banner.gd — a placa "+1 HERÓI DE GUERRA" quando uma coroada pontua:
## coroa grande com raios de luz, o "+1" em ouro e uma faixa de fita na cor do
## time. Fica ~3s de pé (relógio de parede) e não trava a partida.
## ver docs/notas/ui__war_hero_banner.md#cabecalho
const TUNING: WarHeroTuning = preload("res://tuning/war_hero_tuning.tres")

var game: Node2D

## Fila de placas {team, kills} (dois heróis pontuando juntos saem um de cada vez).
var _queue: Array[Dictionary] = []
var _team := ""
var _kills := 0
var _start_ms := -1
## Placar visto no quadro anterior — a placa dispara na BORDA de subida.
var _seen := {"blue": 0, "red": 0}
var _seen_ready := false
## Relógio de parede antes do qual nenhuma placa nova entra (respiro pós-palco).
var _gap_until_ms := 0
## Palcos com névoa que a placa não atropela (ver MatchUIEventVeil).
const STAGE_KINDS := ["event", "tower_level_up", "cancel", "event_grab", "auction", "chest"]


static func build(match_node: Node2D) -> WarHeroBanner:
	var layer := CanvasLayer.new()
	layer.name = "WarHeroBannerLayer"
	# Acima da HUD (a placa do JUNTAR também é 7), abaixo da guia e da tela de fim.
	layer.layer = 7
	match_node.add_child(layer)
	var node := WarHeroBanner.new()
	node.name = "WarHeroBanner"
	node.game = match_node
	node.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	layer.add_child(node)
	return node


func _process(_delta: float) -> void:
	if game == null or game.war_hero == null or not TUNING.banner_enabled:
		visible = false
		return
	_watch_scores()
	# ATROPELO DE MODAIS (2026-09-26): palco de pé = placa fora; ela volta
	# banner_stage_gap_seconds depois que a névoa sai.
	if _stage_up():
		_gap_until_ms = Time.get_ticks_msec() + int(TUNING.banner_stage_gap_seconds * 1000.0)
		if _start_ms >= 0 and _elapsed() < TUNING.banner_seconds:
			_queue.push_front({"team": _team, "kills": _kills})
		_start_ms = -1
		visible = false
		return
	if _start_ms < 0 and not _queue.is_empty() and Time.get_ticks_msec() >= _gap_until_ms:
		var next: Dictionary = _queue.pop_front()
		_team = str(next["team"])
		_kills = int(next["kills"])
		_start_ms = Time.get_ticks_msec()
	if _start_ms >= 0 and _elapsed() > _total():
		_start_ms = -1
	visible = _start_ms >= 0
	if visible:
		queue_redraw()


func _stage_up() -> bool:
	return int(game.freeze_until_ms) > 0 and str(game.freeze_kind) in STAGE_KINDS


func _watch_scores() -> void:
	for team in ["blue", "red"]:
		var now_scores: int = game.war_hero.scores(team)
		# Primeiro quadro (ou cliente entrando no meio): só decora, não anuncia.
		if _seen_ready and now_scores > int(_seen[team]):
			_queue.append({"team": team, "kills": game.war_hero.last_kills(team)})
		_seen[team] = now_scores
	_seen_ready = true


func _elapsed() -> float:
	return float(Time.get_ticks_msec() - _start_ms) / 1000.0


func _total() -> float:
	return TUNING.banner_seconds + TUNING.banner_close_seconds


func _draw() -> void:
	if _start_ms < 0:
		return
	var t := _elapsed()
	var open := clampf(t / TUNING.banner_open_seconds, 0.0, 1.0)
	var close := clampf((t - TUNING.banner_seconds) / TUNING.banner_close_seconds, 0.0, 1.0)
	var amount := _ease_out(open) * (1.0 - close)
	if amount <= 0.01:
		return
	var vp: Vector2 = get_viewport_rect().size
	# Some subindo um tico: sai "pra cima" em vez de apagar no lugar.
	var center := Vector2(vp.x * 0.5, vp.y * 0.5 + TUNING.banner_nudge_y - 18.0 * _ease_in(close))
	var team_color: Color = game.BLUE if _team == "blue" else game.RED

	var crown_tex: Texture2D = TUNING.banner_crown_texture if TUNING.banner_crown_texture != null else TUNING.crown_texture
	var crown_size := Vector2(17, 15) * float(TUNING.banner_crown_zoom)
	if crown_tex != null:
		crown_size = crown_tex.get_size() * float(TUNING.banner_crown_zoom)
	var crown_center := center + Vector2(0.0, -crown_size.y * 0.15)

	_draw_rays(crown_center, amount, t)
	var ribbon_at := center + Vector2(0.0, crown_size.y * 0.55)
	_draw_ribbon(ribbon_at, team_color, amount, open, t)
	_draw_kills(ribbon_at, amount, t)
	_draw_crown(crown_tex, crown_center, crown_size, amount, t)
	_draw_sparkles(crown_center, crown_size, amount, t)
	_draw_points(crown_center + Vector2(0.0, -crown_size.y * 0.5 - 10.0), amount, t)


## RAIOS: fatias de luz dourada girando devagar atrás da coroa.
func _draw_rays(at: Vector2, amount: float, t: float) -> void:
	var count: int = TUNING.banner_ray_count
	if count <= 0 or TUNING.banner_ray_alpha <= 0.0:
		return
	var ray_color: Color = TUNING.banner_gold
	ray_color.a = TUNING.banner_ray_alpha * amount
	var length: float = TUNING.banner_ray_length * (0.6 + 0.4 * _ease_out(clampf(t / 0.6, 0.0, 1.0)))
	var half_width := PI / float(count) * 0.42
	var spin := t * TUNING.banner_ray_speed
	for i in count:
		var angle := spin + TAU * float(i) / float(count)
		var tip_a := at + Vector2.from_angle(angle - half_width) * length
		var tip_b := at + Vector2.from_angle(angle + half_width) * length
		draw_colored_polygon(PackedVector2Array([at, tip_a, tip_b]), ray_color)
	# Miolo mais quente, pra coroa não ficar solta no meio dos raios.
	var core := ray_color
	core.a = minf(1.0, ray_color.a * 1.6)
	draw_circle(at, length * 0.32, core)


## FAIXA DE FITA: miolo na cor do time, pontas dobradas pra trás em rabo de
## andorinha, filete de ouro em cima e embaixo. Abre do centro pros lados.
func _draw_ribbon(at: Vector2, team_color: Color, amount: float, open: float, t: float) -> void:
	var font := GameLogo.pixel_font()
	var title := UIKit.fold_accents(TUNING.banner_title_text)
	var px: int = TUNING.banner_title_size
	var text_w: float = NameplateText.measure(title, px)
	var text_h: float = font.get_height(px)
	var pad_x := 26.0
	var pad_y := 12.0
	var full_w := text_w + pad_x * 2.0
	var h := text_h + pad_y * 2.0
	var w := full_w * (0.25 + 0.75 * _ease_out(open))
	var left := at.x - w * 0.5
	var right := at.x + w * 0.5
	var top := at.y - h * 0.5
	var bottom := at.y + h * 0.5

	var face := team_color.darkened(TUNING.banner_ribbon_darken)
	face.a = amount
	var fold := team_color.darkened(minf(TUNING.banner_ribbon_darken + 0.3, 0.95))
	fold.a = amount
	var ink := Color(0.05, 0.03, 0.08, amount)
	var gold: Color = TUNING.banner_gold
	gold.a = amount

	# As pontas de trás: um degrau abaixo do miolo, com o corte em V pra fora.
	var tail := h * 0.9
	var drop := h * 0.28
	for side: float in [-1.0, 1.0]:
		var inner_x: float = left if side < 0.0 else right
		var outer_x: float = inner_x + side * tail
		var back := PackedVector2Array([
			Vector2(inner_x - side * 10.0, top + drop),
			Vector2(outer_x, top + drop),
			Vector2(outer_x - side * h * 0.35, top + drop + h * 0.5),
			Vector2(outer_x, bottom + drop),
			Vector2(inner_x - side * 10.0, bottom + drop),
		])
		draw_colored_polygon(back, fold)
		_outline(back, ink, 3.0)
		# A dobra: triângulo escuro ligando a ponta ao miolo.
		var crease := PackedVector2Array([
			Vector2(inner_x, bottom),
			Vector2(inner_x - side * 10.0, bottom + drop),
			Vector2(inner_x - side * 10.0, bottom),
		])
		draw_colored_polygon(crease, ink)

	# O miolo, com as bordas laterais levemente anguladas (não é um retângulo).
	var slant := 6.0
	var face_poly := PackedVector2Array([
		Vector2(left + slant, top),
		Vector2(right - slant, top),
		Vector2(right, at.y),
		Vector2(right - slant, bottom),
		Vector2(left + slant, bottom),
		Vector2(left, at.y),
	])
	draw_colored_polygon(face_poly, face)
	_outline(face_poly, ink, 3.0)
	# Filetes de ouro por dentro da borda.
	draw_line(Vector2(left + slant + 4.0, top + 5.0), Vector2(right - slant - 4.0, top + 5.0), gold, 2.0)
	draw_line(Vector2(left + slant + 4.0, bottom - 5.0), Vector2(right - slant - 4.0, bottom - 5.0), gold, 2.0)

	# O BRILHO: uma faixa clara atravessa a fita uma vez, logo depois de abrir.
	var glint := clampf((t - TUNING.banner_open_seconds) / 0.55, 0.0, 1.0)
	if glint > 0.0 and glint < 1.0:
		var gx := lerpf(left - 20.0, right + 20.0, glint)
		var shine := Color(1.0, 1.0, 1.0, 0.28 * amount)
		var band := PackedVector2Array([
			Vector2(gx - 6.0, top + 3.0), Vector2(gx + 8.0, top + 3.0),
			Vector2(gx - 2.0, bottom - 3.0), Vector2(gx - 16.0, bottom - 3.0),
		])
		if gx > left + slant and gx < right - slant:
			draw_colored_polygon(band, shine)

	# O texto só entra com a fita aberta o bastante pra caber nele.
	if w < text_w + pad_x:
		return
	var text_at := Vector2(at.x - text_w * 0.5, at.y - text_h * 0.5)
	var cream: Color = TUNING.banner_cream
	cream.a = amount
	NameplateText.draw(self, title, px, text_at, Color(0.0, 0.0, 0.0, amount * 0.95), 0.0, 0.0, 0.0, 0.0, 3.0)
	NameplateText.draw(self, title, px, text_at, cream)


## ABATES: "4 ABATES" embaixo da fita, entra por último, junto com o "+1".
func _draw_kills(ribbon_at: Vector2, amount: float, t: float) -> void:
	if _kills <= 0 or TUNING.banner_kills_text == "":
		return
	var local := clampf((t - TUNING.banner_open_seconds * 0.7) / 0.3, 0.0, 1.0)
	if local <= 0.0:
		return
	var text := UIKit.fold_accents(TUNING.banner_kills_text % _kills)
	var px: int = TUNING.banner_kills_size
	var w: float = NameplateText.measure(text, px)
	var h: float = GameLogo.pixel_font().get_height(TUNING.banner_title_size) + 24.0
	# Abaixo do rabo da fita (h*0.5 + drop), com folga; sobe no lugar ao entrar.
	var at := (ribbon_at + Vector2(-w * 0.5, h * 0.5 + h * 0.28 + 10.0 + 8.0 * (1.0 - _ease_out(local)))).round()
	var cream: Color = TUNING.banner_cream
	cream.a = amount * local
	NameplateText.draw(self, text, px, at, Color(0.0, 0.0, 0.0, amount * local * 0.95), 0.0, 0.0, 0.0, 0.0, 3.0)
	NameplateText.draw(self, text, px, at, cream)


## A COROA GRANDE: cai de cima com um quique e respira devagar.
func _draw_crown(tex: Texture2D, at: Vector2, size: Vector2, amount: float, t: float) -> void:
	var pop := _pop(clampf(t / TUNING.banner_open_seconds, 0.0, 1.0))
	var bob := sin(t * 3.2) * 3.0
	var s := size * pop
	var rect := Rect2((at + Vector2(0.0, bob) - s * 0.5).round(), s.round())
	if tex != null:
		# Sombra dura embaixo: descola a coroa dos raios.
		draw_texture_rect(tex, Rect2(rect.position + Vector2(4, 4), rect.size), false, Color(0.0, 0.0, 0.0, 0.45 * amount))
		draw_texture_rect(tex, rect, false, Color(1.0, 1.0, 1.0, amount))


## Estrelinhas em cruz piscando em volta da coroa.
func _draw_sparkles(at: Vector2, crown_size: Vector2, amount: float, t: float) -> void:
	var spots := [Vector2(-0.72, -0.35), Vector2(0.78, -0.5), Vector2(-0.6, 0.45), Vector2(0.66, 0.38), Vector2(0.05, -0.95)]
	var gold: Color = TUNING.banner_cream
	for i in spots.size():
		var phase := t * 4.0 + float(i) * 1.7
		var blink := maxf(0.0, sin(phase))
		if blink <= 0.05:
			continue
		var p: Vector2 = (at + Vector2(spots[i].x * crown_size.x, spots[i].y * crown_size.y)).round()
		var arm := 2.0 + 5.0 * blink
		var c := gold
		c.a = amount * blink
		draw_rect(Rect2(p - Vector2(arm, 1.5), Vector2(arm * 2.0, 3.0)), c, true)
		draw_rect(Rect2(p - Vector2(1.5, arm), Vector2(3.0, arm * 2.0)), c, true)


## O "+1": entra depois da coroa, com estouro de tamanho, em ouro com contorno.
func _draw_points(bottom_center: Vector2, amount: float, t: float) -> void:
	var delay := TUNING.banner_open_seconds * 0.55
	var local := clampf((t - delay) / 0.35, 0.0, 1.0)
	if local <= 0.0:
		return
	var text: String = TUNING.banner_points_text
	var px: int = TUNING.banner_points_size
	var zoom := _pop(local)
	if zoom <= 0.01:
		return
	var w := ScaledText.width(text, px, zoom)
	var h := ScaledText.height(px, zoom)
	var at := (bottom_center - Vector2(w * 0.5, h)).round()
	var gold: Color = TUNING.banner_gold
	gold.a = amount
	ScaledText.draw(self, text, px, at, zoom, Color(0.0, 0.0, 0.0, amount * 0.95), 5.0)
	ScaledText.draw(self, text, px, at + Vector2(0, 4), zoom, Color(0.45, 0.25, 0.02, amount))
	ScaledText.draw(self, text, px, at, zoom, gold)


func _outline(poly: PackedVector2Array, color: Color, width: float) -> void:
	var closed := poly.duplicate()
	closed.append(poly[0])
	draw_polyline(closed, color, width)


## 0 -> passa do tamanho -> assenta em 1.
func _pop(x: float) -> float:
	if x >= 1.0:
		return 1.0
	if x < 0.65:
		return lerpf(0.0, 1.25, _ease_out(x / 0.65))
	return lerpf(1.25, 1.0, (x - 0.65) / 0.35)


func _ease_out(x: float) -> float:
	return 1.0 - pow(1.0 - x, 3.0)


func _ease_in(x: float) -> float:
	return x * x

extends RefCounted
class_name CancelGlyphBreak
## cancel_glyph_break.gd — INTERROMPER em EVOLUIR, CAPTURAR e VENDER (2026-09-16):
## o selo que o adversário estava lendo treme no lugar e RACHA no golpe, em vez
## da barra que não existe mais. Irmão do andaime da obra (ObraAndaime).
## ver docs/notas/rituals__cancel_glyph_break.md#cabecalho

const TUNING: InterruptSceneTuning = preload("res://tuning/interrupt_scene_tuning.tres")
const BADGE: TowerBadgeTuning = preload("res://tuning/tower_badge_tuning.tres")
const SHADOW_OFFSETS := [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1), Vector2(0, -1), Vector2(0, 1), Vector2(-1, 0), Vector2(1, 0)]


# ─────────────────────────── CARIMBO ───────────────────────────

## O que o selo mostrava, tirado ANTES do ritual ser apagado. {} = a cena segue
## com a barra de sempre (quebra desligada, ritual pausado ou sem selo).
static func mark_fields(game: Node2D, project: Dictionary, live: bool) -> Dictionary:
	if not TUNING.glyph_break_enabled or not live:
		return {}
	match str(project.get("type", "")):
		"upgrade", "feint_upgrade":
			var levels: Dictionary = RitualLevelPair.levels_for(project, game)
			if not levels.is_empty() and BADGE.ritual_show_level_pair and BADGE.ritual_state_evolve_icon != null:
				return {"selo": "evoluir", "selo_de": int(levels["from"]), "selo_para": int(levels["to"])}
		"capture", "feint_capture":
			if CaptureProgressGlyph.enabled():
				return {"selo": "capturar"}
		"sell", "feint_sell":
			if BADGE.ritual_coin_icon != null:
				return {"selo": "vender", "selo_ouro": TowerSell.refund_for(game, project.get("target", Vector2i(-1, -1)))}
	return {}


static func applies(entry: Dictionary) -> bool:
	return not str(entry.get("selo", "")).is_empty()


## Onde o selo estava. Calculado na hora de desenhar: a trava na borda da tela é
## da câmera de quem olha, e no online cada lado tem a sua.
## ver docs/notas/rituals__cancel_glyph_break.md#center
static func center(game: Node2D, entry: Dictionary) -> Vector2:
	var origin: Vector2 = CancelScene._entry_origin(game, entry)
	if game.renderer == null:
		return origin
	var block_below := bool(entry.get("block_below", false))
	var bar_top: float = RenderOrders.RITUAL_WORD_FALLBACK_BAR_TOP
	var orders: RenderOrders = game.renderer.orders
	match str(entry.get("selo", "")):
		"evoluir":
			return Vector2(origin.x, orders.ritual_pair_center_y(origin, bar_top, block_below, float(entry.get("ratio", 0.0))))
		"vender":
			return Vector2(origin.x, orders.ritual_coin_center_y(origin, bar_top, block_below))
		"capturar":
			return CaptureProgressGlyph.center(game.renderer.tower_chips._chip_anchor(entry.get("target", Vector2i.ZERO)))
	return origin


# ─────────────────────────── CENA ───────────────────────────

## PREPARAÇÃO: o selo inteiro tremendo e piscando onde estava.
static func draw_windup(game: Node2D, canvas: CanvasItem, entry: Dictionary, shake: Vector2, flash: float) -> void:
	_draw(game, canvas, entry, center(game, entry) + shake * TUNING.glyph_shake_scale, -1.0, flash)


## Depois do golpe: `t` segundos desde a rachadura (negativo = ainda inteiro).
static func draw_break(game: Node2D, canvas: CanvasItem, entry: Dictionary, t: float, flash: float) -> void:
	if t < TUNING.glyph_break_seconds:
		_draw(game, canvas, entry, center(game, entry), t, flash)


static func _draw(game: Node2D, canvas: CanvasItem, entry: Dictionary, at: Vector2, t: float, flash: float) -> void:
	var glow: float = 1.0 + maxf(flash, 0.0) * TUNING.glyph_flash_boost
	var alpha: float = _fade(t)
	match str(entry.get("selo", "")):
		"evoluir":
			_draw_evolve(game, canvas, entry, at, t, glow, alpha)
		"capturar":
			var size: float = RitualStateGlyph.steady_size(BADGE, float(entry.get("ratio", 0.0)), BADGE.capture_glyph_size)
			# Quatro cacos; a seta de posse fica, desenhada pela própria relíquia.
			_draw_split(canvas, BADGE.capture_glyph_icon, at, size, t, glow, alpha, true)
		"vender":
			_draw_sell(game, canvas, entry, at, t, glow, alpha)


## EVOLUIR: o "1" fica (a torre não subiu), a seta racha ao meio e o "2" despenca.
static func _draw_evolve(game: Node2D, canvas: CanvasItem, entry: Dictionary, at: Vector2, t: float, glow: float, alpha: float) -> void:
	var ratio := float(entry.get("ratio", 0.0))
	var digit_h: float = RitualLevelPair._digit_height(BADGE)
	var half: float = RitualLevelPair.height(BADGE, ratio) * 0.5
	var prims = game.renderer.prims if game.renderer != null else null
	if prims != null:
		RitualLevelPair._draw_level(canvas, at.x, at.y + half - digit_h * 0.5, int(entry.get("selo_de", 1)), BADGE, alpha, prims)
		var to_at: Vector2 = _fly(Vector2(at.x, at.y - half + digit_h * 0.5), Vector2(0.0, -TUNING.glyph_break_lift * 0.4), t)
		RitualLevelPair._draw_level(canvas, to_at.x, to_at.y, int(entry.get("selo_para", 2)), BADGE, _falling_alpha(alpha, t), prims)
	_draw_split(canvas, BADGE.ritual_state_evolve_icon, at, RitualStateGlyph.steady_size(BADGE, ratio), t, glow, alpha, false)


## VENDER: a moeda parte ao meio e o número do troco cai junto.
static func _draw_sell(game: Node2D, canvas: CanvasItem, entry: Dictionary, at: Vector2, t: float, glow: float, alpha: float) -> void:
	var refund := int(entry.get("selo_ouro", 0))
	var coin: float = BADGE.ritual_coin_size
	var coin_x: float = RitualCoinGlyph.coin_x_for(at.x, coin, refund, BADGE)
	_draw_split(canvas, BADGE.ritual_coin_icon, Vector2(coin_x, at.y), coin, t, glow, alpha, false)
	if refund <= 0 or game.renderer == null:
		return
	var number_at: Vector2 = _fly(Vector2(coin_x + coin * 0.5 + BADGE.ritual_coin_text_gap, at.y), Vector2(TUNING.glyph_break_spread * 0.5, -TUNING.glyph_break_lift * 0.4), t)
	RitualCoinGlyph.draw_refund(canvas, number_at.x, number_at.y, refund, BADGE, _falling_alpha(alpha, t), game.renderer.prims)


# ─────────────────────────── CACOS ───────────────────────────

## A textura inteira (t <= 0) ou rachada: ao meio na vertical, ou em quatro.
static func _draw_split(canvas: CanvasItem, tex: Texture2D, at: Vector2, size: float, t: float, glow: float, alpha: float, quarters: bool) -> void:
	if tex == null or alpha <= 0.01:
		return
	var src_size: Vector2 = tex.get_size()
	if t <= 0.0:
		_draw_piece(canvas, tex, Rect2(Vector2.ZERO, src_size), Vector2(size, size), at, 0.0, glow, alpha)
		return
	var rows := 2 if quarters else 1
	var piece := Vector2(size * 0.5, size / float(rows))
	var src_piece := Vector2(src_size.x * 0.5, src_size.y / float(rows))
	for row in range(rows):
		for col in range(2):
			var side := -1.0 if col == 0 else 1.0
			var home: Vector2 = at + Vector2((float(col) + 0.5) * piece.x - size * 0.5, (float(row) + 0.5) * piece.y - size * 0.5)
			# O caco de baixo sobe menos: a quebra abre de cima pra baixo.
			var lift: float = TUNING.glyph_break_lift * (1.0 if row == 0 else 0.45)
			var pos: Vector2 = _fly(home, Vector2(side * TUNING.glyph_break_spread, -lift), t)
			var src := Rect2(Vector2(float(col) * src_piece.x, float(row) * src_piece.y), src_piece)
			_draw_piece(canvas, tex, src, piece, pos, side * TUNING.glyph_break_spin * t, glow, alpha)


## Um pedaço da textura girado em volta do próprio centro, com o contorno escuro
## de 8 direções dos selos vivos (no corte ele vira a borda da rachadura).
static func _draw_piece(canvas: CanvasItem, tex: Texture2D, src: Rect2, size: Vector2, pivot: Vector2, angle: float, glow: float, alpha: float) -> void:
	canvas.draw_set_transform(pivot, angle, Vector2.ONE)
	var rect := Rect2(-size * 0.5, size)
	var shadow := Color(0.04, 0.03, 0.02, 0.7 * alpha)
	for off in SHADOW_OFFSETS:
		canvas.draw_texture_rect_region(tex, Rect2(rect.position + off, rect.size), src, shadow)
	# Cor acima de 1 clareia o pedaço: é o clarão da piscada e do golpe.
	canvas.draw_texture_rect_region(tex, rect, src, Color(glow, glow, glow, alpha))
	canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Onde um caco está `t` segundos depois de soltar: arremesso + gravidade.
static func _fly(home: Vector2, velocity: Vector2, t: float) -> Vector2:
	if t <= 0.0:
		return home
	return home + velocity * t + Vector2(0.0, 0.5 * TUNING.glyph_break_gravity * t * t)


## 1 até o sumiço começar, 0 no fim da quebra.
static func _fade(t: float) -> float:
	if t <= 0.0:
		return 1.0
	return clampf((TUNING.glyph_break_seconds - t) / maxf(TUNING.glyph_break_fade_seconds, 0.001), 0.0, 1.0)


## O número que despenca some antes do resto.
static func _falling_alpha(alpha: float, t: float) -> float:
	if t <= 0.0:
		return alpha
	return alpha * clampf(1.0 - t / maxf(TUNING.glyph_break_seconds * 0.6, 0.001), 0.0, 1.0)

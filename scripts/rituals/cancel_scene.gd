extends RefCounted
class_name CancelScene
## cancel_scene.gd — A CENA DO CANCELAMENTO: a barra condenada tremendo, o
## estalo, os cacos (ou os "K"s do blefe), o rótulo sendo riscado e virando
## "CANCELADO", e as moedas do preço saindo do herói.
## ver docs/notas/rituals__cancel_scene.md#cabecalho

const TUNING: InterruptSceneTuning = preload("res://tuning/interrupt_scene_tuning.tres")

## Base da barra de cast, em coordenadas locais da célula alvo.
## ver docs/notas/rituals__cancel_scene.md#bar-top
const BAR_TOP := -34.0
const BAR_HALF_WIDTH := 18.0
const BAR_HEIGHT := 6.0
const BADGE_TUNING: TowerBadgeTuning = preload("res://tuning/tower_badge_tuning.tres")

## O bloco palavra+barra do ritual vivo troca de lado da torre conforme onde o herói…
## ver docs/notas/rituals__cancel_scene.md#bar-top-2
static func bar_top(block_below: bool) -> float:
	return BADGE_TUNING.ritual_block_below_y if block_below else BAR_TOP

static func _entry_bar_top(entry: Dictionary) -> float:
	return bar_top(bool(entry.get("block_below", false)))

## ONDE A CENA É DESENHADA: o centro do footprint da torre, carimbado na marca (ver…
## ver docs/notas/rituals__cancel_scene.md#entry-origin
static func _entry_origin(game: Node2D, entry: Dictionary) -> Vector2:
	var origin: Variant = entry.get("origin")
	if typeof(origin) == TYPE_VECTOR2:
		return origin
	return game._cell_to_pos(entry.get("target", Vector2i.ZERO))


## Ponto de entrada: chamada pela world_alert_overlay (z 10).
static func draw_all(game: Node2D, canvas: CanvasItem) -> void:
	var now := Time.get_ticks_msec()
	for entry in game.cancel_marks:
		var age := float(now - int(entry.started_ms)) / 1000.0
		if age < 0.0:
			continue
		var pos: Vector2 = _entry_origin(game, entry)
		var color: Color = game.BLUE if entry.team == "blue" else game.RED
		if age < game.CANCEL_WINDUP_SECONDS:
			# Preparação: a barra ainda está inteira na tela, tremendo.
			_draw_windup(game, canvas, entry, pos, age, color)
			continue
		# Daqui pra baixo o tempo é contado do IMPACTO, não do clique.
		# ver docs/notas/rituals__cancel_scene.md#impact
		var impact: float = age - game.CANCEL_WINDUP_SECONDS
		var obra: bool = ObraAndaime.is_cancel_entry(entry)
		var selo: bool = CancelGlyphBreak.applies(entry)
		# O estalo clareia o que está quebrando (andaime ou selo) em vez do risco branco da barra.
		var hit_flash: float = (1.0 - impact / game.BAR_SHATTER_FLASH_SECONDS) if impact < game.BAR_SHATTER_FLASH_SECONDS else 0.0
		if obra:
			# OBRA: no lugar da barra, o ANDAIME desaba (ver obra_andaime.gd). Antes
			# do rótulo, que fica por cima; dura mais que os cacos.
			ObraAndaime.draw_cancel_fall(canvas, entry, pos, impact - game.CANCEL_SHATTER_DELAY, hit_flash)
		elif selo:
			# SELO: o que o adversário lia racha no lugar (ver cancel_glyph_break.gd).
			CancelGlyphBreak.draw_break(game, canvas, entry, impact - game.CANCEL_SHATTER_DELAY, hit_flash)
		_draw_label(game, canvas, entry, pos, impact, color)
		if impact >= game.BAR_SHATTER_SECONDS:
			continue
		# 1º ATO — O GOLPE. Vale TAMBÉM no blefe: o herói acertou alguma coisa;
		# que era isca ele descobre no instante seguinte.
		CancelStrike.draw_burst(game, canvas, entry, impact, color)
		if impact < game.BAR_SHATTER_FLASH_SECONDS and not obra and not selo:
			# Estalo: a barra inteira vira um risco branco um pouco maior que ela mesma, pra…
			# ver docs/notas/rituals__cancel_scene.md#flash
			var flash: float = 1.0 - impact / game.BAR_SHATTER_FLASH_SECONDS
			canvas.draw_rect(Rect2(pos + Vector2(-20.0, _entry_bar_top(entry) - 1.0), Vector2(40.0, BAR_HEIGHT + 2.0)), Color(1, 1, 1, 0.35 + 0.65 * flash), true)
		# 2º ATO — A BARRA RACHA, um pouco depois do golpe.
		if impact < game.CANCEL_SHATTER_DELAY:
			continue
		if bool(entry.get("bluff", false)):
			# Blefe não estilhaça: vira risada (ver _draw_bluff_laugh).
			_draw_bluff_laugh(game, canvas, entry, pos, impact, color)
			continue
		if not obra and not selo:
			_draw_shards(game, canvas, entry, pos, impact, color)


## Andamento (0..1) da preparação a partir do tempo desde o clique: fica em 0 durante…
## ver docs/notas/rituals__cancel_scene.md#windup-progress
static func windup_progress(game: Node2D, age: float) -> float:
	# `stalled_age`, não `age` cru: durante o HIT STOP (ver
	# CancelStrike.strike_hitstop_seconds) o tremor e a piscada param no meio do
	# gesto, junto com o projétil grudado na barra e com a pose do herói.
	var span: float = maxf(game.CANCEL_WINDUP_SECONDS - game.CANCEL_WINDUP_DELAY, 0.001)
	return clampf((CancelStrike.stalled_age(game, age) - game.CANCEL_WINDUP_DELAY) / span, 0.0, 1.0)


## A cena está NO AR agora?
## ver docs/notas/rituals__cancel_scene.md#stage-active
static func stage_active(game: Node2D) -> bool:
	if not TUNING.plate_hide_enabled:
		return false
	return game.freeze_until_ms > 0 and game.freeze_kind in ["dash", "cancel"]


## Quanto tempo a placa do herói leva pra sair/voltar (ver
## hero_nameplate_layer). Acessor porque o TUNING é privado do módulo.
static func plate_hide_seconds() -> float:
	return TUNING.plate_hide_seconds


## PREPARAÇÃO (ver game.CANCEL_WINDUP_SECONDS): a barra condenada continua na tela…
## ver docs/notas/rituals__cancel_scene.md#draw-windup
static func _draw_windup(game: Node2D, canvas: CanvasItem, entry: Dictionary, pos: Vector2, age: float, color: Color) -> void:
	# Nos primeiros game.CANCEL_WINDUP_DELAY segundos a barra fica quieta: é o
	# tempo do mundo estar desacelerando, e o tremor começar já ali roubaria o
	# silêncio que faz a preparação funcionar.
	var progress := windup_progress(game, age)
	# HIT STOP (ver CancelStrike.stalled_age): do contato até a quebra este relógio PARA…
	# ver docs/notas/rituals__cancel_scene.md#shake-age
	var shake_age := CancelStrike.stalled_age(game, age)
	# O tremor cresce no quadrado: quase parado no começo, sacudindo de
	# verdade só na iminência da quebra.
	var amplitude: float = lerpf(0.0, game.CANCEL_WINDUP_SHAKE, progress * progress)
	var shake := Vector2(sin(shake_age * 47.0), cos(shake_age * 79.0) * 0.55) * amplitude
	var anchor := pos + shake
	var bar_y: float = _entry_bar_top(entry)
	# Piscada branca acelerando: 6 por segundo no começo, 18 no fim.
	var blink: float = lerpf(0.17, 0.055, progress)
	var blink_on: bool = progress > 0.0 and fmod(shake_age, blink) < blink * 0.42
	if ObraAndaime.is_cancel_entry(entry):
		# OBRA: o ANDAIME tremendo e piscando no lugar do anel e da barra.
		var obra_anchor: Vector2 = pos + shake * ObraAndaime.TUNING.windup_shake_scale
		ObraAndaime.draw_cancel_windup(canvas, entry, obra_anchor, (0.3 + 0.45 * progress) if blink_on else 0.0)
	elif CancelGlyphBreak.applies(entry):
		# SELO: o selo tremendo e piscando no lugar do anel e da barra.
		CancelGlyphBreak.draw_windup(game, canvas, entry, shake, (0.3 + 0.45 * progress) if blink_on else 0.0)
	else:
		var bar_alpha := 1.0 if bool(entry.get("live", true)) else 0.62
		var tinted := Color(color.r, color.g, color.b, bar_alpha)
		canvas.draw_arc(anchor, 20.0, 0.0, TAU, 16, tinted, 2.4)
		canvas.draw_rect(Rect2(anchor + Vector2(-BAR_HALF_WIDTH, bar_y), Vector2(BAR_HALF_WIDTH * 2.0, BAR_HEIGHT)), Color("201827"), true)
		canvas.draw_rect(Rect2(anchor + Vector2(-BAR_HALF_WIDTH, bar_y), Vector2(BAR_HALF_WIDTH * 2.0 * float(entry.ratio), BAR_HEIGHT)), tinted, true)
		if blink_on:
			canvas.draw_rect(Rect2(anchor + Vector2(-BAR_HALF_WIDTH, bar_y), Vector2(BAR_HALF_WIDTH * 2.0, BAR_HEIGHT)), Color(1, 1, 1, 0.3 + 0.45 * progress), true)
	_draw_word(canvas, _word_anchor(game, anchor, bar_y), _entry_word(entry), color, 1.0, TUNING.word_font_size)
	# O GOLPE ATRAVESSANDO O VÃO (ver cancel_strike.gd): sai do herói na metade da…
	# ver docs/notas/rituals__cancel_scene.md#bloco-11
	CancelStrike.draw_flight(game, canvas, entry, age, color)


## O rótulo do ritual morto, em dois tempos, no MESMO lugar em que ele estava vivo…
## ver docs/notas/rituals__cancel_scene.md#draw-label
static func _draw_label(game: Node2D, canvas: CanvasItem, entry: Dictionary, pos: Vector2, age: float, color: Color) -> void:
	if age >= game.CANCEL_LABEL_SECONDS:
		return
	var anchor := _word_anchor(game, pos, _entry_bar_top(entry))
	# A PALAVRA FICA DE PÉ enquanto a barra quebra embaixo dela (2026-09-05, ver…
	# ver docs/notas/rituals__cancel_scene.md#strike-age
	var strike_age: float = age - game.CANCEL_STRIKE_DELAY
	if strike_age < 0.0:
		_draw_word(canvas, anchor, _entry_word(entry), color, 1.0, TUNING.word_font_size)
		return
	if strike_age < game.CANCEL_STRIKE_SECONDS:
		var word := _entry_word(entry)
		_draw_word(canvas, anchor, word, color, 1.0, TUNING.word_font_size)
		# O risco cresce da esquerda pra direita: o jogador VÊ o ritual sendo
		# riscado, em vez de encontrar um texto já riscado na tela.
		var half := _word_half_width(word, TUNING.word_font_size)
		var grown: float = clampf(strike_age / (game.CANCEL_STRIKE_SECONDS * 0.8), 0.0, 1.0)
		# O risco corta na ALTURA DO MEIO da letra, não na base — na base ele
		# lê como sublinhado, que é o oposto do que a gente quer dizer.
		var mid: float = anchor.y - float(TUNING.word_font_size) * 0.35
		var left: float = anchor.x - half - 2.0
		var right: float = left + (half * 2.0 + 4.0) * grown
		canvas.draw_line(Vector2(left, mid), Vector2(right, mid), game.CANCEL_STRIKE_COLOR, TUNING.strike_width)
		return
	var since_strike: float = strike_age - game.CANCEL_STRIKE_SECONDS
	var span: float = game.CANCEL_LABEL_SECONDS - game.CANCEL_STRIKE_DELAY - game.CANCEL_STRIKE_SECONDS
	# Tranco de entrada: nasce um corpo maior e assenta no tamanho de manchete.
	var pop: float = clampf(since_strike / maxf(TUNING.cancelled_pop_seconds, 0.001), 0.0, 1.0)
	# O tranco vira ZOOM, não corpo de fonte novo: cada corpo abre um atlas de
	# glifos que nunca é devolvido (ver docs/notas/ui__kit__scaled_text.md).
	var word_zoom: float = lerpf(
		float(TUNING.cancelled_pop_font_size) / float(maxi(TUNING.cancelled_font_size, 1)), 1.0, pop)
	var rise: float = since_strike * TUNING.cancelled_rise
	var fade: float = clampf((span - since_strike) / 0.3, 0.0, 1.0)
	# Cancelar um blefe REVELA o blefe: se o feint tivesse terminado sozinho, o jogo…
	# ver docs/notas/rituals__cancel_scene.md#text
	var text := str(entry.get("reveal_text", "ERA FEINT!")) if bool(entry.get("bluff", false)) else "CANCELADO"
	# Perto do topo do tabuleiro o rótulo não pode subir: a câmera corta ali em
	# cima e "CANCELADO" saía da tela, sumindo antes do jogador ler. Nas linhas
	# de cima ele desce em vez de subir; embaixo continua subindo como sempre.
	var near_top: bool = entry.target.y < game.ROWS / 2
	var rise_offset := Vector2(0.0, rise) if near_top else Vector2(0.0, -rise)
	_draw_word(canvas, anchor + rise_offset, text, game.CANCEL_STRIKE_COLOR, fade, TUNING.cancelled_font_size, word_zoom)


## Os cacos da barra caindo (ver ritual_system._mark_cancelled_ritual, que
## sorteia velocidade/giro de cada um no instante do golpe).
static func _draw_shards(game: Node2D, canvas: CanvasItem, entry: Dictionary, pos: Vector2, impact: float, color: Color) -> void:
	# Conta de CANCEL_SHATTER_DELAY (quando a barra racha), não do clarão: os
	# dois deixaram de ser o mesmo instante em 2026-09-05.
	var fall: float = impact - game.CANCEL_SHATTER_DELAY
	var fade_span: float = game.BAR_SHATTER_SECONDS - game.CANCEL_SHATTER_DELAY
	var alpha: float = clampf(1.0 - fall / fade_span, 0.0, 1.0)
	for shard in entry.shards:
		var velocity: Vector2 = shard.velocity
		var center: Vector2 = pos + Vector2(shard.offset) + velocity * fall + Vector2(0.0, 0.5 * game.BAR_SHARD_GRAVITY * fall * fall)
		var shard_color: Color = color if bool(shard.filled) else Color("3a3048")
		shard_color.a = alpha
		_draw_rotated_rect(canvas, center, Vector2(float(shard.width) - 0.6, BAR_HEIGHT), float(shard.spin) * fall, shard_color)


## No lugar dos cacos, "K"s dançando: era um BLEFE, não tinha nada sólido ali pra…
## ver docs/notas/rituals__cancel_scene.md#draw-bluff-laugh
static func _draw_bluff_laugh(game: Node2D, canvas: CanvasItem, entry: Dictionary, pos: Vector2, impact: float, color: Color) -> void:
	# Mesmo relógio dos cacos (ver _draw_shards): os K entram no lugar deles, no
	# instante em que eles entrariam. O clarão do golpe já foi desenhado por
	# draw_all, que agora cuida dele pros dois caminhos.
	var dance: float = impact - game.CANCEL_SHATTER_DELAY
	var span: float = maxf(game.BAR_SHATTER_SECONDS - game.CANCEL_SHATTER_DELAY, 0.001)
	var progress: float = clampf(dance / span, 0.0, 1.0)
	# Some só no finalzinho: risada tem que durar, não piscar e sumir.
	var alpha: float = clampf((1.0 - progress) / 0.35, 0.0, 1.0)
	for shard in entry.get("shards", []):
		var phase := float(shard.get("phase", 0.0))
		var base: Vector2 = pos + Vector2(Vector2(shard.offset).x * game.BLUFF_LAUGH_SPREAD, game.BLUFF_LAUGH_BASE_Y)
		var wobble := sin(dance * 9.0 + phase) * 3.6
		var tilt := sin(dance * 11.5 + phase) * 0.42
		var pulse := 1.0 + 0.16 * sin(dance * 13.0 + phase)
		canvas.draw_set_transform(base + Vector2(wobble, -dance * game.BLUFF_LAUGH_RISE), tilt, Vector2(pulse, pulse))
		_draw_outlined(canvas, Vector2(-4.0, 4.0), game.BLUFF_LAUGH_LETTER, game.BLUFF_LAUGH_FONT_SIZE, Color(color.r, color.g, color.b, alpha))
		canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## O PREÇO (6 moedas pipocando do herói que interrompeu) morava aqui e foi REMOVIDO em…
## ver docs/notas/rituals__cancel_scene.md#bloco-16


# ─────────────────────────── AJUDANTES ─────────────────────────── Cópias locais das…
# ver docs/notas/rituals__cancel_scene.md#bloco-17

## A palavra que estava viva na tela (ver ritual_system._project_action_word).
## ver docs/notas/rituals__cancel_scene.md#entry-word
static func _entry_word(entry: Dictionary) -> String:
	var word := str(entry.get("word", ""))
	return word if not word.is_empty() else str(entry.get("label", ""))

## Linha da palavra: logo ACIMA da barra, exatamente onde o ritual vivo escreve a dele…
## ver docs/notas/rituals__cancel_scene.md#word-anchor
static func _word_anchor(game: Node2D, pos: Vector2, bar_y: float) -> Vector2:
	var font := ThemeDB.fallback_font
	var y: float = pos.y + bar_y - TUNING.word_gap_under_bar - font.get_descent(TUNING.word_font_size)
	# Uma torre na primeira fileira empurraria a palavra pra fora do tabuleiro
	# (mesma trava do "Capturável" da Forja).
	y = maxf(y, float(game.ORIGIN.y) - float(game.CELL) * 0.5 + 10.0)
	return Vector2(pos.x, y)

static func _word_half_width(text: String, font_size: int) -> float:
	return ThemeDB.fallback_font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x * 0.5

## Palavra centrada em `anchor.x`, com contorno e sem caixa — o estilo que o
## resto do jogo usa pros rótulos de ritual.
static func _draw_word(canvas: CanvasItem, anchor: Vector2, text: String, color: Color, alpha: float, font_size: int, zoom: float = 1.0) -> void:
	if alpha <= 0.01 or text.is_empty():
		return
	text = Lang.t(text)
	var origin := Vector2(anchor.x - _word_half_width(text, font_size) * zoom, anchor.y)
	_draw_outlined(canvas, origin, text, font_size, Color(color.r, color.g, color.b, alpha), alpha, zoom)

## `zoom` != 1.0 abre uma transformada e desenha na origem dela. Com zoom 1.0
## NÃO toca na transformada: a risada de blefe (ver _draw_bluff_laugh) já chama
## isto com a dela montada, e um pop aqui apagaria a dança das letras.
static func _draw_outlined(canvas: CanvasItem, pos: Vector2, text: String, font_size: int, color: Color, outline_alpha: float = 1.0, zoom: float = 1.0) -> void:
	var font := ThemeDB.fallback_font
	var outline := Color(0.04, 0.03, 0.02, 0.85 * outline_alpha)
	var scaled: bool = not is_equal_approx(zoom, 1.0)
	if scaled:
		ScaledText.push(canvas, pos, zoom)
		pos = Vector2.ZERO
	# O contorno segue com 1 pixel de TELA: dividido pelo zoom aqui, ele não
	# engorda junto com a letra durante o tranco.
	var step: float = 1.0 / maxf(zoom, 0.001)
	for off in [Vector2(-1, -1), Vector2(0, -1), Vector2(1, -1), Vector2(-1, 0), Vector2(1, 0), Vector2(-1, 1), Vector2(0, 1), Vector2(1, 1)]:
		canvas.draw_string(font, pos + off * step, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, outline)
	canvas.draw_string(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)
	if scaled:
		ScaledText.pop(canvas)

static func _draw_rotated_rect(canvas: CanvasItem, center: Vector2, size: Vector2, angle: float, color: Color) -> void:
	var half := size * 0.5
	var points := PackedVector2Array()
	for corner in [Vector2(-half.x, -half.y), Vector2(half.x, -half.y), Vector2(half.x, half.y), Vector2(-half.x, half.y)]:
		points.append(center + Vector2(corner).rotated(angle))
	canvas.draw_colored_polygon(points, color)

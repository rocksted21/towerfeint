extends RefCounted
class_name HeroStatusStrip
## PAINEL FIXO ligado = a faixa do pé some (ver scripts/ui/side_resources_hud.gd).
const SIDE_HUD_TUNING = preload("res://tuning/side_resources_hud_tuning.tres")
## hero_status_strip.gd — UMA faixa embaixo dos pés do herói: o NÚMERO DE OURO
## e, SUBLINHANDO ele, a régua de cargas de INTERROMPER (hero_charge_rule.gd).
## ver docs/notas/heroes__hero_status_strip.md#cabecalho

const NameplateText = preload("res://scripts/ui/nameplate_text.gd")
const ChargeRule = preload("res://scripts/heroes/hero_charge_rule.gd")
const StatusPip = preload("res://scripts/heroes/hero_status_pip.gd")
const PlateMetrics = preload("res://scripts/heroes/hero_plate_metrics.gd")
const HeroMotion = preload("res://scripts/heroes/hero_motion.gd")
const RitualColumn = preload("res://scripts/rituals/ritual_column.gd")


## `center`: o centro do SPRITE do herói em mundo. `draw_width`/`draw_height`: a
## caixa de desenho dele (HERO_DRAW_SIZE) — a faixa nasce abaixo dos PÉS, e pé
## de Infernal (caixa 88) não está na mesma altura que o dos outros (64).
static func draw(layer: Node2D, tuning: HeroNameplateTuning, game: Node2D, team: String, center: Vector2, draw_size: Vector2, reel: GoldReel = null) -> void:
	if not tuning.strip_enabled or bool(SIDE_HUD_TUNING.enabled):
		return
	var gold: int = PlateMetrics.spendable_gold(game, team)
	# CENA DE PAGAMENTO DO LEILÃO: enquanto as moedas atravessam a tela, o
	# número mostrado anda JUNTO com elas (sai da placa de quem venceu, entra na
	# de quem perdeu) — ver AuctionPayoutScene.gold_offset. Zero fora da cena.
	var payout_offset: int = AuctionPayoutScene.gold_offset(game, team)
	gold += payout_offset
	var ammo: Dictionary = PlateMetrics.charge_state(game, team)
	var slots: int = int(ammo.max)

	var size_px: int = maxi(1, roundi(tuning.strip_gold_size))
	var gold_text := "%d" % gold
	var gold_w: float = NameplateText.measure(gold_text, size_px)
	# MOEDA + NÚMERO andam juntos, centrados como um grupo só (2026-09-26).
	# ver docs/notas/heroes__hero_status_strip.md#moeda
	var coin_w: float = _coin_width(tuning)
	var group_w: float = coin_w + gold_w
	# A LARGURA É A DO NÚMERO (2026-09-21).
	# ver docs/notas/heroes__hero_status_strip.md#regua
	var rule_w: float = ChargeRule.width(tuning, group_w, ammo)
	var content_w: float = maxf(group_w, rule_w)
	var content_h: float = _content_height(tuning, size_px, slots)
	var pad: Vector2 = tuning.strip_pad
	var left: float = center.x - content_w * 0.5
	# FORA DE TRÁS DA DOCK (2026-09-08).
	# ver docs/notas/heroes__hero_status_strip.md#bloco-2
	if HeroMotion.parked(game, team):
		left += tuning.strip_parked_shift * (1.0 if team == "blue" else -1.0)
	# ABAIXO DOS PÉS DE VERDADE — não da CAIXA.
	# ver docs/notas/heroes__hero_status_strip.md#top
	var top: float = center.y + draw_size.y * tuning.strip_foot_ratio + tuning.strip_gap + pad.y
	# ESPELHADA NO HERÓI DE BAIXO (2026-09-08).
	# ver docs/notas/heroes__hero_status_strip.md#bloco-4
	if flips_above(game, team, above_head(game, team), top, content_h, pad.y):
		top = center.y - draw_size.y * tuning.strip_head_ratio - tuning.strip_gap - content_h - pad.y

	var rise: float = tuning.strip_plaque_rise if tuning.strip_plaque_enabled else 0.0
	var plate := Rect2(Vector2(left - pad.x, top - pad.y - rise),
		Vector2(content_w + pad.x * 2.0, content_h + pad.y * 2.0 + rise))
	# O HOLOFOTE DO TUTORIAL recorta esta caixa (FirstMatchCoach.plate_world_rect).
	game.hero_plate_rect[team] = plate
	if tuning.strip_plaque_enabled:
		# SÓ O TETO DA CAIXA SOBE — o conteúdo não anda.
		# ver docs/notas/heroes__hero_status_strip.md#plaque-rise
		StatusPip.rounded_rect(layer, plate.position, plate.size,
			tuning.strip_plaque_radius, tuning.strip_plaque_bg)

	var alpha: float = tuning.status_pip_alpha
	var shade: Color = tuning.shadow_color
	shade.a *= alpha
	var off: Vector2 = tuning.shadow_offset
	# DEVENDO = VERMELHO: o saldo pode ficar negativo desde a aposta espelhada
	# (ver feint_stake.gd), e o "-" sozinho é pequeno demais pra anunciar isso.
	var ink: Color = tuning.status_pip_debt_color if gold < 0 else tuning.status_pip_gold_color
	ink.a = alpha
	var group_left: float = left + (content_w - group_w) * 0.5
	if coin_w > 0.0:
		_draw_coin(layer, tuning, Vector2(group_left, top + _baseline(size_px) * 0.5), shade, off, alpha)
	var gold_pos := Vector2(group_left + coin_w, top)
	# ONDE MORA O OURO, pra a CENA DE PAGAMENTO DO LEILÃO saber de onde/pra onde voam as…
	# ver docs/notas/heroes__hero_status_strip.md#bloco-5
	game.hero_gold_anchor[team] = gold_pos + Vector2(gold_w * 0.5, float(size_px) * 0.5)
	if reel != null and payout_offset != 0:
		# Durante o rio o número muda a cada moeda: o caça-níquel giraria em cima de si mesmo…
		# ver docs/notas/heroes__hero_status_strip.md#bloco-6
		reel.settle(gold, int(game.gold_reel_cue.get(team, 0)))
		NameplateText.draw(layer, gold_text, size_px, gold_pos + off, shade)
		NameplateText.draw(layer, gold_text, size_px, gold_pos, ink)
	elif reel != null:
		reel.sync(gold, int(game.gold_reel_cue.get(team, 0)))
		reel.draw(gold_pos + off, size_px, shade, func(text: String, at: Vector2, color: Color) -> void:
			NameplateText.draw(layer, text, size_px, at, color))
		reel.draw(gold_pos, size_px, ink, func(text: String, at: Vector2, color: Color) -> void:
			NameplateText.draw(layer, text, size_px, at, color))
	else:
		NameplateText.draw(layer, gold_text, size_px, gold_pos + off, shade)
		NameplateText.draw(layer, gold_text, size_px, gold_pos, ink)

	if slots <= 0:
		return
	ChargeRule.draw(layer, tuning, game, team, ammo,
		left + (content_w - rule_w) * 0.5,
		top + _baseline(size_px) + tuning.strip_rule_lift,
		rule_w, alpha)


## A LINHA DE BASE dos dígitos dentro da caixa da faixa. A régua pendura DAQUI,…
## ver docs/notas/heroes__hero_status_strip.md#baseline
## O PÉ da plaquinha (ouro + régua), em mundo — o PASSAR pendura embaixo dela
## desde 2026-09-24. Mesma conta do draw, sem desenhar.
static func bottom(game: Node2D, team: String, tuning: HeroNameplateTuning, center: Vector2, draw_size: Vector2) -> float:
	var size_px: int = maxi(1, roundi(tuning.strip_gold_size))
	var slots: int = int(PlateMetrics.charge_state(game, team).max)
	var content_h: float = _content_height(tuning, size_px, slots)
	var pad: Vector2 = tuning.strip_pad
	var top: float = center.y + draw_size.y * tuning.strip_foot_ratio + tuning.strip_gap + pad.y
	if flips_above(game, team, above_head(game, team), top, content_h, pad.y):
		top = center.y - draw_size.y * tuning.strip_head_ratio - tuning.strip_gap - content_h - pad.y
	return top + content_h + pad.y


## Quanto a moedinha (e o respiro dela) come antes do número. Zero sem ícone.
static func _coin_width(tuning: HeroNameplateTuning) -> float:
	if tuning.strip_coin_icon == null or tuning.strip_coin_size <= 0.0:
		return 0.0
	return tuning.strip_coin_size + tuning.strip_coin_gap


## A moeda com a borda esquerda em `at.x` e o centro na altura `at.y` (meio dos
## dígitos). Leva a mesma sombra deslocada do número.
static func _draw_coin(layer: Node2D, tuning: HeroNameplateTuning, at: Vector2, shade: Color, off: Vector2, alpha: float) -> void:
	var s: float = tuning.strip_coin_size
	var rect := Rect2(Vector2(at.x, at.y - s * 0.5), Vector2(s, s))
	layer.draw_texture_rect(tuning.strip_coin_icon, Rect2(rect.position + off, rect.size), false, shade)
	layer.draw_texture_rect(tuning.strip_coin_icon, rect, false, Color(1, 1, 1, alpha))


static func _baseline(size_px: int) -> float:
	return NameplateText.font().get_ascent(size_px)


## Altura da caixa: dos dígitos até o pé da régua.
## ver docs/notas/heroes__hero_status_strip.md#content-height
static func _content_height(tuning: HeroNameplateTuning, size_px: int, slots: int) -> float:
	if slots <= 0:
		return float(size_px)
	return _baseline(size_px) + ChargeRule.height(tuning, slots)


## A faixa deste herói vira pra CIMA da cabeça?
## ver docs/notas/heroes__hero_status_strip.md#above-head
static func above_head(game: Node2D, team: String) -> bool:
	if game.map_event_system == null or game.map_event.is_empty():
		return false
	var relic: Vector2i = game.map_event_system.event_cell()
	var cell: Vector2i = game._hero_cell(team)
	return cell.x == relic.x and cell.y > relic.y


## A faixa NASCERIA CORTADA embaixo da tela? (2026-09-10, print do usuário: o
## herói comemorando no sul — mordida de blefe ou vitória de leilão — com a
## faixa de ouro/cargas sumindo por baixo da borda). `top` já é a posição SEM
## espelhar (embaixo dos pés); comparamos o PÉ da faixa contra o quadro da
## câmera, do mesmo jeito que RitualColumn.plate_pull protege a borda de CIMA.
## ver docs/notas/heroes__hero_status_strip.md#clips-frame-bottom
static func _clips_frame_bottom(game: Node2D, top: float, content_h: float, pad_y: float) -> bool:
	var frame: Rect2 = RitualColumn.field_rect(game)
	var strip_bottom: float = top + content_h + pad_y
	return strip_bottom > frame.position.y + frame.size.y


## Decisão FINAL de espelhar pra cima: relíquia (`above_head`) OU faixa cortada…
## ver docs/notas/heroes__hero_status_strip.md#flips-above
static func flips_above(game: Node2D, team: String, above_relic: bool, top: float, content_h: float, pad_y: float) -> bool:
	return above_relic or _clips_frame_bottom(game, top, content_h, pad_y)


## Mesma pergunta, pronta pra quem (hero_nameplate_layer.gd) só tem `center`/
## `draw_size` à mão e não quer recalcular a caixa da faixa inteira.
## ver docs/notas/heroes__hero_status_strip.md#flips-above-for
static func flips_above_for(game: Node2D, team: String, tuning: HeroNameplateTuning, center: Vector2, draw_size: Vector2) -> bool:
	if not tuning.strip_enabled or bool(SIDE_HUD_TUNING.enabled):
		return false
	var size_px: int = maxi(1, roundi(tuning.strip_gold_size))
	var slots: int = int(PlateMetrics.charge_state(game, team).max)
	var content_h: float = _content_height(tuning, size_px, slots)
	var top: float = center.y + draw_size.y * tuning.strip_foot_ratio + tuning.strip_gap + tuning.strip_pad.y
	return flips_above(game, team, above_head(game, team), top, content_h, tuning.strip_pad.y)

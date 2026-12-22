extends RefCounted
class_name AuctionPayoutScene
## auction_payout_scene.gd — A CENA DE PAGAMENTO DO LEILÃO (2026-09-08).
## ver docs/notas/match__auction_payout_scene.md#cabecalho

const TUNING: AuctionPayoutTuning = preload("res://tuning/auction_payout_tuning.tres")

## Deixa de som — LOCAL deste lado (host e cliente disparam cada um o próprio
## play_ui_local, senão o retrato do host tocaria em dobro na mesma máquina).
## Reancorada quando a janela de freeze muda (freeze_started_ms diferente).
static var _sound_anchor_ms := 0
static var _coins_sounded := 0


static func active(game: Node2D) -> bool:
	return game.freeze_until_ms > 0 and game.freeze_kind == "auction" \
		and not game.auction_payout.is_empty()


## Ponto de entrada: chamado pela world_alert_overlay.
static func draw_all(game: Node2D, canvas: CanvasItem) -> void:
	if not active(game):
		return
	var data: Dictionary = game.auction_payout
	var span_ms: float = maxf(float(int(game.freeze_until_ms) - int(game.freeze_started_ms)), 1.0)
	var progress: float = clampf(
		float(Time.get_ticks_msec() - int(game.freeze_started_ms)) / span_ms, 0.0, 1.0)

	if _sound_anchor_ms != int(game.freeze_started_ms):
		_sound_anchor_ms = int(game.freeze_started_ms)
		_coins_sounded = 0

	if str(data.get("mode", "river")) == "burn":
		_draw_burn(game, canvas, progress)
		return
	_draw_river(game, canvas, data, progress, span_ms)


## O RIO: N moedas lançadas em sequência da placa do vencedor pra a do
## perdedor, cada uma num arco. N sai do tamanho do lance (mapeado numa faixa —
## não dá pra voar 200 sprites, e o placar de texto já diz o número exato).
static func _draw_river(game: Node2D, canvas: CanvasItem, data: Dictionary, progress: float, span_ms: float) -> void:
	var from_anchor: Vector2 = _anchor(game, str(data.get("winner", "blue")))
	var to_anchor: Vector2 = _anchor(game, str(data.get("loser", "red")))
	var amount: int = int(data.get("amount", 0))
	var count: int = _coin_count(amount)
	if count <= 0:
		return

	var flight_frac: float = _flight_frac(span_ms)
	var last_launch: float = _last_launch()
	var landed := 0

	for i in count:
		var launch: float = _launch_of(i, count, last_launch)
		var land: float = launch + flight_frac
		var u: float = clampf((progress - launch) / flight_frac, 0.0, 1.0)
		if progress < launch:
			continue
		if progress >= land:
			landed += 1
		var jitter_from := Vector2(_rand(i, 11) * TUNING.scatter, _rand(i, 23) * TUNING.scatter)
		var jitter_to := Vector2(_rand(i, 37) * TUNING.scatter, _rand(i, 51) * TUNING.scatter)
		var eased: float = u * u * (3.0 - 2.0 * u)
		var ground: Vector2 = (from_anchor + jitter_from).lerp(to_anchor + jitter_to, eased)
		var pos: Vector2 = ground + Vector2(0.0, -TUNING.arc_height * sin(PI * u))
		var alpha: float = clampf(u / 0.14, 0.0, 1.0) * clampf((1.0 - u) / 0.10, 0.0, 1.0)
		alpha = maxf(alpha, 0.0)
		if u >= 1.0:
			alpha = 0.0
		var spin: float = float(Time.get_ticks_msec()) * 0.001 * TAU * TUNING.coin_spin_hz + float(i) * 1.7
		_draw_coin(game, canvas, pos, spin, alpha)

		# Brilho no pouso: janela curta logo depois de a moeda tocar a placa.
		var since_land: float = (progress - land) * span_ms / 1000.0
		if since_land >= 0.0 and since_land < TUNING.land_flash_seconds:
			var f: float = 1.0 - since_land / TUNING.land_flash_seconds
			canvas.draw_circle(to_anchor + jitter_to, TUNING.land_flash_radius * f, Color(1.0, 0.92, 0.55, 0.5 * f))

	_drive_sound(landed)


## EMPATE: sem rio. As moedas dos dois lances queimam — caem pra fora das duas
## placas e somem, com um baque duplo.
static func _draw_burn(game: Node2D, canvas: CanvasItem, progress: float) -> void:
	for team in ["blue", "red"]:
		var anchor: Vector2 = _anchor(game, team)
		for i in 5:
			var u: float = clampf(progress / 0.8 - float(i) * 0.05, 0.0, 1.0)
			if u <= 0.0:
				continue
			var pos: Vector2 = anchor + Vector2(_rand(i, team.hash()) * TUNING.scatter * 2.0, u * u * 46.0)
			var alpha: float = clampf((1.0 - u) / 0.3, 0.0, 1.0)
			_draw_coin(game, canvas, pos, float(i) * 1.7 + progress * 7.0, alpha)
	if _coins_sounded < 1 and progress >= 0.12:
		_coins_sounded = 1
		AudioManager.play_ui_local("MoedaPerda")
	if _coins_sounded < 2 and progress >= 0.26:
		_coins_sounded = 2
		AudioManager.play_ui_local("MoedaPerda")


## "UI/Moeda" (play_ui_local) a cada TUNING.sound_every moedas pousadas, com
## teto por frame pra um frame lento não disparar dez de uma vez.
static func _drive_sound(landed: int) -> void:
	var fired := 0
	while _coins_sounded < landed and fired < TUNING.sound_max_per_frame:
		if _coins_sounded % maxi(TUNING.sound_every, 1) == 0:
			AudioManager.play_ui_local("Moeda")
			fired += 1
		_coins_sounded += 1


## A placa de OURO deste time, no mundo.
## ver docs/notas/match__auction_payout_scene.md#anchor
static func _anchor(game: Node2D, team: String) -> Vector2:
	var a: Variant = game.hero_gold_anchor.get(team)
	if a is Vector2:
		return a
	# Reserva: a cabeça do herói ONDE ELE ESTÁ DESENHADO (HeroMotion.ground_pos)
	# — estacionado ao lado do dock a célula crua fica duas casas adiante.
	return HeroMotion.ground_pos(game, team) + Vector2(0.0, 10.0)


static func _draw_coin(game: Node2D, canvas: CanvasItem, pos: Vector2, angle: float, alpha: float) -> void:
	if alpha <= 0.01:
		return
	var sz: float = TUNING.coin_size
	# Achatamento no eixo X = a moeda "girando de perfil" sem precisar de sheet.
	var flip: float = 0.3 + 0.7 * absf(cos(angle))
	canvas.draw_set_transform(pos, 0.0, Vector2(flip, 1.0))
	canvas.draw_texture_rect(
		game.COIN_TEXTURE, Rect2(-Vector2(sz, sz) * 0.5, Vector2(sz, sz)), false, Color(1, 1, 1, alpha))
	canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## ─────────── O PLACAR ANDA JUNTO COM A MOEDA (2026-09-08) ─────────── Antes disto a…
## ver docs/notas/match__auction_payout_scene.md#gold-offset
static func gold_offset(game: Node2D, team: String) -> int:
	if not active(game):
		return 0
	var data: Dictionary = game.auction_payout
	if str(data.get("mode", "river")) != "river":
		return 0
	var amount: int = int(data.get("amount", 0))
	if amount <= 0:
		return 0
	var winner := str(data.get("winner", ""))
	var loser := str(data.get("loser", ""))
	if team != winner and team != loser:
		return 0
	var count: int = _coin_count(amount)
	if count <= 0:
		return 0
	var span_ms: float = maxf(float(int(game.freeze_until_ms) - int(game.freeze_started_ms)), 1.0)
	var progress: float = clampf(
		float(Time.get_ticks_msec() - int(game.freeze_started_ms)) / span_ms, 0.0, 1.0)
	var flight_frac: float = _flight_frac(span_ms)
	var last_launch: float = _last_launch()
	var departed := 0
	var landed := 0
	for i in count:
		var launch: float = _launch_of(i, count, last_launch)
		if progress >= launch:
			departed += 1
		if progress >= launch + flight_frac:
			landed += 1
	if team == winner:
		# Já foi debitado na lógica: mostra de volta o que ainda não voou.
		return amount - _carried(amount, count, departed)
	# Já foi creditado na lógica: esconde o que ainda não chegou.
	return _carried(amount, count, landed) - amount


## Quanto ouro as `k` primeiras moedas do rio carregam, no total.
static func _carried(amount: int, count: int, k: int) -> int:
	if k <= 0:
		return 0
	if k >= count:
		return amount
	return int(round(float(k) * float(amount) / float(count)))


static func _flight_frac(span_ms: float) -> float:
	return clampf(TUNING.coin_flight_seconds * 1000.0 / span_ms, 0.05, 0.9)


static func _last_launch() -> float:
	return clampf(TUNING.stream_fraction, 0.05, 0.95)


## Em que fração da janela a moeda `i` sai da placa do vencedor.
static func _launch_of(i: int, count: int, last_launch: float) -> float:
	return last_launch * (float(i) / maxf(float(count - 1), 1.0))


## Lance (ouro) -> número de moedas do rio, dentro da faixa do tuning.
static func _coin_count(amount: int) -> int:
	if amount <= 0:
		return 0
	var t: float = clampf(float(amount) / maxf(float(TUNING.coin_saturation_bid), 1.0), 0.0, 1.0)
	# Nunca mais moedas do que ouro: cada moeda do rio tem que valer pelo menos
	# 1 no placar, senão algumas atravessam a tela sem mudar número nenhum.
	return mini(int(round(lerpf(float(TUNING.coin_min), float(TUNING.coin_max), t))), amount)


## Pseudo-aleatório determinístico em [-1, 1] a partir de (i, salt) — a pilha
## não pode "chacoalhar" entre frames, então nada de randf() aqui.
static func _rand(i: int, salt: int) -> float:
	var s: float = sin(float(i) * 12.9898 + float(salt) * 78.233) * 43758.5453
	return (s - floor(s)) * 2.0 - 1.0

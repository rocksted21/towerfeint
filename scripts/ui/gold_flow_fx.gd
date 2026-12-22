extends RefCounted
## gold_flow_fx.gd — O OURO SE MEXENDO NO PAINEL (2026-10-01): todo ganho (abate, renda,
## venda) brilha dourado e o número gira; todo gasto (obra, evolução) brilha vermelho e
## gira em vermelho; o selo ±N sai do lado. Toque sem ouro: o painel treme (o mesmo
## tremor da mana), o número fica vermelho e o selo diz FALTAM N.
## ver docs/notas/ui__gold_flow_fx.md
const TUNING = preload("res://tuning/gold_flow_fx_tuning.tres")
const HudTuning = preload("res://tuning/side_resources_hud_tuning.tres")
const NameplateText = preload("res://scripts/ui/nameplate_text.gd")
const ChipScript = preload("res://scripts/ui/gold_gain_chip.gd")
const COIN = preload("res://ui/icones/moeda.png")
const PlateMetrics = preload("res://scripts/heroes/hero_plate_metrics.gd")
## Depois de o painel nascer, o ouro de DEBUG e o desconto do veterano ainda entram.
const WARMUP_SECONDS := 0.5

## time -> último ouro visto no painel (já sem a reserva da ordem selada).
var _last := {}
## Relógio a partir do qual o ouro mudando brilha (ver _silent).
var _armed_at := -1.0
## time -> {"at": relógio, "gain": bool, "k": força 0..1} do último ganho/gasto.
var _flash := {}
## time -> GoldReel: o caça-níquel da plaquinha antiga, agora no painel.
var _reels := {}
## time -> relógio do último toque sem ouro.
var _refused := {}


static func on() -> bool:
	return bool(TUNING.enabled)


static func _now() -> float:
	return float(Time.get_ticks_msec()) / 1000.0


## O ouro que o jogador VÊ: o cofre menos a ordem selada, mais o leilão em pagamento.
## O painel e o cofre do meio do anel leem daqui (um número só na tela).
static func shown_gold(game: Node2D, team: String) -> int:
	return PlateMetrics.spendable_gold(game, team) + AuctionPayoutScene.gold_offset(game, team)


## Moeda + número centrados na linha do OURO: {coin, text_at, font_size}. O painel
## (com o efeito desligado) e este desenho usam a MESMA conta.
static func gold_row_layout(rect: Rect2, value: String) -> Dictionary:
	var line: float = line_height(rect)
	var coin_size: float = minf(20.0, line - 6.0)
	var font_size: int = HudTuning.gold_size
	# Na caixinha da placa (10-01) a altura também manda; nunca abaixo de 16.
	while font_size > 16 and (NameplateText.measure(value, font_size) + coin_size + 6.0 > rect.size.x - 8.0 \
			or float(font_size) > line - 6.0):
		font_size -= 1
	var row_width: float = coin_size + 6.0 + NameplateText.measure(value, font_size)
	var x: float = roundf(rect.get_center().x - row_width * 0.5)
	var mid: float = rect.position.y + line * 0.5
	return {
		"coin": Rect2(Vector2(x, roundf(mid - coin_size * 0.5)), Vector2.ONE * coin_size),
		"text_at": Vector2(x + coin_size + 6.0, roundf(mid - float(font_size) * 0.5)),
		"font_size": font_size,
	}


## Altura da linha do ouro: a do painel do canto, ou a caixinha toda na placa (10-01).
static func line_height(rect: Rect2) -> float:
	return minf(rect.size.y, float(HudTuning.gold_height))


## Cor do número: vermelho no toque sem ouro e na dívida, dourado no resto.
func number_color(team: String, gold: int) -> Color:
	if refusing(team):
		return HudTuning.refuse_missing_color
	return HudTuning.gold_color if gold >= 0 else HudTuning.life_color


## Olhar o ouro do painel (portão de 20 Hz do SideResourcesHUD): mudou = brilho + giro + selo.
func watch(game: Node2D, team: String, gold: int) -> void:
	var reel: GoldReel = _reel(team)
	if _armed_at < 0.0:
		_armed_at = _now() + WARMUP_SECONDS
	if not _last.has(team) or not on() or _silent(game):
		_last[team] = gold
		reel.settle(gold)
		return
	var delta: int = gold - int(_last[team])
	if delta == 0:
		return
	_last[team] = gold
	reel.sync(gold)
	var gain: bool = delta > 0
	var amount: int = absi(delta)
	var k: float = clampf(float(amount) / maxf(float(TUNING.flash_full_amount), 1.0), float(TUNING.flash_min), 1.0)
	# Brilho em cima de brilho do mesmo lado: fica o mais forte (a renda não some num +1).
	var prev: Dictionary = _flash.get(team, {})
	if not prev.is_empty() and bool(prev.gain) == gain:
		k = maxf(k, float(prev.k) * (1.0 - _flash_t(prev)))
	_flash[team] = {"at": _now(), "gain": gain, "k": k}
	_chip(game, team, amount, "gain" if gain else "spend")


## Abertura (DEBUG, veterano, 1º retrato do online, VS do Turno Zero): o número
## assenta sem brilho nem selo até o tabuleiro valer. A preparação já brilha.
func _silent(game: Node2D) -> bool:
	if _now() < _armed_at:
		return true
	var turn_zero = game.turn_zero_system if game != null else null
	return turn_zero != null and not turn_zero.board_is_live()


## Toque sem OURO: liga o tremor, o vermelho do número e o selo FALTAM N.
func refuse(game: Node2D, team: String, missing: int) -> void:
	_refused[team] = _now()
	_chip(game, team, missing, "need")


func refusing(team: String) -> bool:
	return _refused.has(team) and _now() - float(_refused[team]) < float(HudTuning.refuse_seconds)


func shaking() -> bool:
	for team in _refused.keys():
		if refusing(team):
			return true
	return false


## Deslocamento do painel no "sem ouro" — a mesma conta do ManaCostRow.shake_offset.
func shake_offset(team: String) -> Vector2:
	if not refusing(team):
		return Vector2.ZERO
	var t: float = _now() - float(_refused[team])
	var decay: float = 1.0 - t / maxf(float(HudTuning.refuse_seconds), 0.01)
	return Vector2(roundf(sin(t * TAU * float(HudTuning.refuse_shake_hz)) * float(HudTuning.refuse_shake_px) * decay), 0.0)


## Algum brilho ou giro no ar? (o overlay redesenha a 20 Hz enquanto sim)
func busy() -> bool:
	for team in _flash.keys():
		if _flash_t(_flash[team]) < 1.0:
			return true
	for team in _reels.keys():
		if (_reels[team] as GoldReel).spinning():
			return true
	return false


## Moeda + número (girando ou parado) + brilho, por cima da caixa do painel.
func draw(canvas: CanvasItem, team: String, rect: Rect2, gold: int) -> void:
	var row: Dictionary = gold_row_layout(rect, str(gold))
	var flash: Dictionary = _flash.get(team, {})
	var t: float = _flash_t(flash) if not flash.is_empty() else 1.0
	var gain: bool = bool(flash.get("gain", true))
	var k: float = float(flash.get("k", 0.0))
	if t < 1.0:
		var col: Color = TUNING.gain_color if gain else TUNING.spend_color
		var band := Rect2(rect.position + Vector2(3.0, 3.0), Vector2(rect.size.x - 6.0, line_height(rect) - 6.0))
		# Banho de luz na linha do ouro + contorno que cresce e some (o clarão do pip de mana).
		canvas.draw_rect(band, Color(col, float(TUNING.glow_alpha) * k * pow(1.0 - t, 2.0)))
		canvas.draw_rect(band.grow(float(TUNING.flash_grow_px) * t), Color(col, k * (1.0 - t)), false, 2.0)
	var coin: Rect2 = row["coin"]
	if gain and t < 1.0:
		var s: float = 1.0 + float(TUNING.coin_pop) * k * sin(t * PI)
		coin = Rect2(coin.get_center() - coin.size * s * 0.5, coin.size * s)
	canvas.draw_texture_rect(COIN, coin, false)
	var color: Color = number_color(team, gold)
	var at: Vector2 = row["text_at"]
	var font_size: int = int(row["font_size"])
	if not _last.has(team):
		_text(str(gold), at, color, canvas, font_size)
		return
	_reel(team).draw(at, font_size, color, _text.bind(canvas, font_size))


## Número com a sombra do painel; o alfa do giro vale pros dois.
func _text(value: String, at: Vector2, color: Color, canvas: CanvasItem, size_px: int) -> void:
	NameplateText.draw(canvas, value, size_px, at + Vector2(1, 2), Color(0.035, 0.03, 0.05, color.a))
	NameplateText.draw(canvas, value, size_px, at, color)


func _reel(team: String) -> GoldReel:
	if not _reels.has(team):
		_reels[team] = GoldReel.new()
	var reel: GoldReel = _reels[team]
	# Lido ao vivo: mexer no .tres vale sem recriar nada.
	reel.spin_seconds = float(TUNING.reel_seconds)
	reel.travel_ratio = float(TUNING.reel_travel)
	return reel


func _flash_t(flash: Dictionary) -> float:
	return clampf((_now() - float(flash.at)) / maxf(float(TUNING.flash_seconds), 0.05), 0.0, 1.0)


## Selo ±N / FALTAM N do lado do painel — só o do jogador local, salvo chip_rival.
func _chip(game: Node2D, team: String, amount: int, kind: String) -> void:
	var allowed: bool = bool(TUNING.chip_gains)
	if kind == "spend":
		allowed = bool(TUNING.chip_spends)
	elif kind == "need":
		allowed = bool(TUNING.chip_need)
	if not allowed or amount <= 0 or game == null:
		return
	if team != game._local_build_team() and not bool(TUNING.chip_rival):
		return
	var chip = ChipScript.of(game)
	if chip != null:
		chip.add(team, amount, kind)

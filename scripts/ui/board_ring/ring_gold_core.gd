extends Control
## ring_gold_core.gd — O COFRE NO MEIO DO ANEL (2026-10-01): o ouro do jogador no centro
## do anel, girando quando muda. Quando ele alcança o preço de uma opção trancada, uma
## moeda voa do cofre até o preço puxando um fio dourado; no pouso o preço vira ouro e a
## opção estoura de cinza pra cor (flash, onda, faíscas). Só desenho, relógio de parede.
## ver docs/notas/ui__board_ring__ring_gold_core.md
const TUNING = preload("res://tuning/ring_gold_core_tuning.tres")
const RING = preload("res://tuning/board_ring_tuning.tres")
const HudTuning = preload("res://tuning/side_resources_hud_tuning.tres")
const GoldFlowFx = preload("res://scripts/ui/gold_flow_fx.gd")
const OptionScript = preload("res://scripts/ui/board_ring/board_ring_option.gd")
const NameplateText = preload("res://scripts/ui/nameplate_text.gd")
const COIN = preload("res://ui/icones/moeda.png")

var game: Node2D
var team := ""
## id -> Button das opções que o OURO destrava (as que têm preço em ouro).
var _buttons := {}
## A placa do número e a moeda em cima dela (Rect2 vazio = o cofre não coube).
var _plaque := Rect2()
var _coin := Rect2()
var _gold := 0
var _reel := GoldReel.new()
var _refresh := UiRefresh.new()
## Último ganho/gasto {"at", "gain"}: o cofre pulsa.
var _pulse := {}
## id -> {"at": relógio da saída da moeda, "landed": bool}. Várias saem em fila.
var _ignite := {}
var _last_launch := -100.0
var _was_live := false
var _box := StyleBoxFlat.new()
var _glow_box := StyleBoxFlat.new()
var _flash_box := StyleBoxFlat.new()


static func on() -> bool:
	return bool(TUNING.enabled)


static func _now() -> float:
	return float(Time.get_ticks_msec()) / 1000.0


## Nasce dentro do círculo, por cima das opções, se alguma delas tem preço em OURO.
static func make(match_node: Node2D, ring: Control, ring_origin: Vector2) -> Control:
	if not on() or match_node == null:
		return null
	var tracked := {}
	for child in ring.get_children():
		if child is Button and child.has_meta("ring_short") and int(child.get_meta("ring_cost", 0)) > 0:
			tracked[str(child.get_meta("ring_id", ""))] = child
	if tracked.is_empty():
		return null
	var core = new()
	core.name = "GoldCore"
	core.size = ring.size
	core.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ring.add_child(core)
	core.setup(match_node, ring_origin, tracked)
	return core


func setup(match_node: Node2D, ring_origin: Vector2, tracked: Dictionary) -> void:
	game = match_node
	team = match_node._local_build_team()
	_buttons = tracked
	_box.bg_color = RING.plate_color
	_box.border_color = RING.build_accent
	_box.set_border_width_all(2)
	_box.set_corner_radius_all(int(TUNING.plaque_corner))
	_box.shadow_color = Color(0, 0, 0, 0.45)
	_box.shadow_size = 4
	_glow_box.draw_center = false
	_glow_box.set_border_width_all(2)
	_glow_box.set_corner_radius_all(int(TUNING.plaque_corner) + 4)
	_flash_box.set_corner_radius_all(int(RING.option_corner))
	_place(ring_origin)
	_gold = GoldFlowFx.shown_gold(game, team)
	_reel.spin_seconds = float(TUNING.reel_seconds)
	_reel.travel_ratio = float(TUNING.reel_travel)
	_reel.settle(_gold)


## A opção `id` acabou de destravar pelo OURO: a moeda sai do cofre (em fila, se várias).
## false = não é comigo (a vista acende na hora).
func ignite(id: String) -> bool:
	if not _buttons.has(id):
		return false
	if _ignite.has(id):
		return true
	# O número do cofre chega no preço ANTES da moeda sair (24 -> 25, aí voa).
	_watch_gold(_now())
	var start: float = maxf(_now() + float(TUNING.launch_delay), _last_launch + float(TUNING.stagger_seconds))
	_last_launch = start
	_ignite[id] = {"at": start, "landed": false}
	return true


## Essa opção está no meio da festa? (a vista não mexe na cor dela enquanto isso)
func igniting(id: String) -> bool:
	return _ignite.has(id)


func _process(_delta: float) -> void:
	if game == null:
		return
	var now: float = _now()
	# O ouro olhado no portão de 20 Hz; a animação curta redesenha por quadro e morre.
	if _refresh.due():
		_watch_gold(now)
	_animate_nodes(now)
	var live: bool = _live(now)
	if live or _was_live:
		queue_redraw()
	_was_live = live


func _watch_gold(now: float) -> void:
	var gold: int = GoldFlowFx.shown_gold(game, team)
	if gold == _gold:
		return
	_pulse = {"at": now, "gain": gold > _gold}
	_gold = gold
	_reel.spin_seconds = float(TUNING.reel_seconds)
	_reel.travel_ratio = float(TUNING.reel_travel)
	_reel.sync(gold)


func _live(now: float) -> bool:
	if _reel.spinning() or not _ignite.is_empty():
		return true
	return not _pulse.is_empty() and now - float(_pulse.at) < float(TUNING.pulse_seconds)


## Segundos de voo da moeda (sem cofre na tela, ela não voa: a opção estoura na hora).
func _fly() -> float:
	return float(TUNING.fly_seconds) if _plaque.size.x > 0.0 else 0.0


## Opção e preço de cada ignição: cinza e vermelho até a moeda pousar, depois cor + pulo.
func _animate_nodes(now: float) -> void:
	for id in _ignite.keys():
		var btn = _buttons.get(id)
		if btn == null or not is_instance_valid(btn):
			_ignite.erase(id)
			continue
		var te: float = now - float(_ignite[id].at) - _fly()
		if te < 0.0:
			continue
		var price := (btn as Button).get_node_or_null("Price") as Label
		if not bool(_ignite[id].landed):
			_ignite[id].landed = true
			if price != null:
				price.pivot_offset = price.size * 0.5
				price.add_theme_color_override("font_color", RING.price_color)
		var k: float = clampf(te / maxf(float(TUNING.pop_seconds), 0.05), 0.0, 1.0)
		OptionScript.set_grey(btn, 1.0 - _ease_out(k), RING)
		(btn as Button).scale = Vector2.ONE * (1.0 + (float(TUNING.option_pop) - 1.0) * pow(1.0 - k, 2.0))
		if price != null:
			price.scale = Vector2.ONE * (1.0 + (float(TUNING.price_bump) - 1.0) * pow(1.0 - k, 2.0))
		if te >= maxf(float(TUNING.burst_seconds), float(TUNING.thread_fade_seconds)):
			_finish(id, btn, price)


## Fim da festa: escala de volta e o visual que a regra manda AGORA (o ouro pode ter caído).
func _finish(id: String, btn: Button, price: Label) -> void:
	_ignite.erase(id)
	btn.scale = Vector2.ONE
	OptionScript.set_locked(btn, not bool(btn.get_meta("ring_enabled", true)), RING)
	if price != null:
		price.scale = Vector2.ONE
		var missing: int = int(btn.get_meta("ring_short", 0))
		price.add_theme_color_override("font_color", HudTuning.refuse_missing_color if missing > 0 else RING.price_color)


func _draw() -> void:
	var now: float = _now()
	# O fio sai de trás do cofre; moeda, onda e faíscas por cima de tudo.
	for id in _ignite.keys():
		_draw_thread(id, now)
	_draw_plaque(now)
	for id in _ignite.keys():
		_draw_flight_and_burst(id, now)


## O COFRE: a placa com o número (caça-níquel) e a moeda coroando, que pula no ganho.
func _draw_plaque(now: float) -> void:
	if _plaque.size.x <= 0.0:
		return
	var pt := 1.0
	var gain := true
	if not _pulse.is_empty():
		pt = clampf((now - float(_pulse.at)) / maxf(float(TUNING.pulse_seconds), 0.05), 0.0, 1.0)
		gain = bool(_pulse.gain)
	var hot: Color = Color.WHITE if gain else HudTuning.refuse_missing_color
	_box.border_color = RING.build_accent.lerp(hot, (1.0 - pt) * 0.8)
	draw_style_box(_box, _plaque)
	if pt < 1.0:
		_glow_box.border_color = Color(RING.build_accent if gain else hot, 1.0 - pt)
		draw_style_box(_glow_box, _plaque.grow(float(TUNING.pulse_grow_px) * _ease_out(pt)))
	var s := 1.0
	if gain and pt < 1.0:
		s += float(TUNING.coin_pop) * sin(pt * PI)
	var c: Vector2 = _coin.get_center()
	draw_texture_rect(COIN, Rect2(c - _coin.size * s * 0.5, _coin.size * s), false)
	var value := str(_gold)
	var fs: int = _fit_font(value)
	var at := Vector2(roundf(_plaque.get_center().x - NameplateText.measure(value, fs) * 0.5), roundf(_plaque.get_center().y - float(fs) * 0.5) + 3.0)
	var color: Color = HudTuning.gold_color if _gold >= 0 else HudTuning.life_color
	_reel.draw(at, fs, color, _text.bind(fs))


## O fio dourado que a moeda puxa do cofre até o preço — pisca no pouso e apaga.
func _draw_thread(id: String, now: float) -> void:
	if _plaque.size.x <= 0.0:
		return
	var t: float = now - float(_ignite[id].at)
	var fly: float = _fly()
	if t < 0.0 or fly <= 0.0:
		return
	var reach: float = _ease_in_out(clampf(t / fly, 0.0, 1.0))
	var fade: float = 1.0 - clampf((t - fly) / maxf(float(TUNING.thread_fade_seconds), 0.05), 0.0, 1.0)
	if fade <= 0.0 or reach <= 0.0:
		return
	var a: Vector2 = _coin.get_center()
	var b: Vector2 = _price_center(id)
	var ctrl: Vector2 = _ctrl(a, b)
	var pts := PackedVector2Array()
	var steps := 18
	for i in steps + 1:
		pts.append(_bezier(a, ctrl, b, reach * float(i) / float(steps)))
	var landed_glow: float = 1.0 if t >= fly and t < fly + 0.1 else 0.55
	draw_polyline(pts, Color(0, 0, 0, 0.5 * fade), 5.0, true)
	draw_polyline(pts, Color(TUNING.thread_color, fade), 3.0, true)
	draw_polyline(pts, Color(1, 1, 1, landed_glow * fade), 1.0, true)


## A moeda no ar (com rastro) e, depois do pouso, o estouro em volta da opção.
func _draw_flight_and_burst(id: String, now: float) -> void:
	var btn = _buttons.get(id)
	if btn == null or not is_instance_valid(btn):
		return
	var t: float = now - float(_ignite[id].at)
	var fly: float = _fly()
	if t < 0.0:
		return
	if t < fly:
		_draw_flying_coin(id, t / fly)
		return
	var te: float = t - fly
	var k: float = clampf(te / maxf(float(TUNING.burst_seconds), 0.05), 0.0, 1.0)
	var inv: Transform2D = get_global_transform().affine_inverse()
	var shown: Rect2 = inv * (btn as Button).get_global_rect()
	var center: Vector2 = shown.get_center()
	var side: float = (btn as Button).size.x
	# Flash branco por cima da opção e do preço (some rápido).
	var fl: float = clampf(1.0 - te / 0.25, 0.0, 1.0)
	if fl > 0.0:
		_flash_box.bg_color = Color(1, 1, 1, float(TUNING.flash_alpha) * fl * fl)
		draw_style_box(_flash_box, shown)
		var price := (btn as Button).get_node_or_null("Price") as Control
		if price != null:
			draw_rect(inv * price.get_global_rect(), Color(1, 1, 1, 0.8 * fl * fl))
	if k >= 1.0:
		return
	# Onda: um aro dourado que abre a partir da opção.
	var radius: float = side * 0.5 * (1.0 + float(TUNING.shock_grow) * _ease_out(k))
	draw_arc(center, radius, 0.0, TAU, 40, Color(0, 0, 0, 0.35 * (1.0 - k)), lerpf(6.0, 3.0, k), true)
	draw_arc(center, radius, 0.0, TAU, 40, Color(TUNING.thread_color, 1.0 - k), lerpf(4.0, 1.0, k), true)
	# Faíscas: quadradinhos que saem em leque e somem até alfa zero.
	var n: int = int(TUNING.sparks)
	var salt: int = hash(id)
	for i in n:
		var jitter: float = float((salt >> (i % 24)) & 7) * 0.08
		var dir := Vector2.from_angle(TAU * float(i) / float(maxi(n, 1)) + jitter)
		var dist: float = side * 0.45 + float(TUNING.spark_speed) * te * (1.0 - 0.5 * k)
		var sz: float = roundf(lerpf(4.0, 1.0, k))
		var col: Color = Color.WHITE if i % 3 == 0 else TUNING.thread_color
		draw_rect(Rect2(center + dir * dist - Vector2(sz, sz) * 0.5, Vector2(sz, sz)), Color(col, pow(1.0 - k, 1.5)))


## A moeda voando em arco do cofre até o preço: vira no ar, cresce no alto, deixa rastro.
func _draw_flying_coin(id: String, u: float) -> void:
	var a: Vector2 = _coin.get_center()
	var b: Vector2 = _price_center(id)
	var ctrl: Vector2 = _ctrl(a, b)
	var e: float = _ease_in_out(u)
	var steps: int = int(TUNING.trail_steps)
	for k in range(steps, 0, -1):
		var back: float = e - float(k) * 0.05
		if back <= 0.0:
			continue
		var fade: float = 1.0 - float(k) / float(steps + 1)
		var sz: float = roundf(lerpf(2.0, 5.0, fade))
		var p: Vector2 = _bezier(a, ctrl, b, back)
		draw_rect(Rect2(p - Vector2(sz, sz) * 0.5, Vector2(sz, sz)), Color(TUNING.thread_color, 0.85 * fade))
	var pos: Vector2 = _bezier(a, ctrl, b, e)
	var size: float = lerpf(float(TUNING.coin_px), float(TUNING.fly_coin_px), sin(u * PI))
	var flip: float = maxf(absf(cos(u * PI * float(TUNING.fly_flips))), 0.2)
	draw_texture_rect(COIN, Rect2(pos - Vector2(size * flip, size) * 0.5, Vector2(size * flip, size)), false)


## Centro do preço da opção `id`, nas coordenadas do cofre (segue o pulo da opção).
func _price_center(id: String) -> Vector2:
	var btn: Control = _buttons[id]
	var price := btn.get_node_or_null("Price") as Control
	var target: Control = price if price != null else btn
	return (get_global_transform().affine_inverse() * target.get_global_rect()).get_center()


## Ponto de controle do arco: o meio do caminho, erguido (a moeda é jogada pra cima).
func _ctrl(a: Vector2, b: Vector2) -> Vector2:
	return (a + b) * 0.5 - Vector2(0.0, float(TUNING.fly_lift_px))


static func _bezier(a: Vector2, c: Vector2, b: Vector2, u: float) -> Vector2:
	return a.lerp(c, u).lerp(c.lerp(b, u), u)


static func _ease_out(x: float) -> float:
	return 1.0 - pow(1.0 - clampf(x, 0.0, 1.0), 3.0)


static func _ease_in_out(x: float) -> float:
	var c: float = clampf(x, 0.0, 1.0)
	return c * c * (3.0 - 2.0 * c)


## Maior corpo (do pedido até o piso 17) em que o número cabe na placa.
func _fit_font(value: String) -> int:
	var fs: int = int(TUNING.number_size)
	while fs > 17 and NameplateText.measure(value, fs) > _plaque.size.x - 8.0:
		fs -= 1
	return fs


## Número com sombra; o alfa do giro vale pros dois.
func _text(value: String, at: Vector2, color: Color, size_px: int) -> void:
	NameplateText.draw(self, value, size_px, at + Vector2(1, 2), Color(0.035, 0.03, 0.05, color.a))
	NameplateText.draw(self, value, size_px, at, color)


## O cofre nasce no centro; o que ele tampar (o preço do EVOLUIR, no anel da torre) o
## empurra pelo lado mais curto. Não coube em 5 empurrões = não aparece.
func _place(ring_origin: Vector2) -> void:
	var size: Vector2 = TUNING.plaque_size
	var coin: float = float(TUNING.coin_px)
	var lift: float = coin - float(TUNING.coin_overlap)
	var plaque := Rect2(ring_origin - Vector2(size.x * 0.5, (size.y - lift) * 0.5), size)
	var blockers: Array = _blockers()
	for i in 5:
		var coin_rect := Rect2(Vector2(plaque.get_center().x - coin * 0.5, plaque.position.y - lift), Vector2(coin, coin))
		var blocked := false
		var hit := Rect2()
		for b in blockers:
			if plaque.intersects(b) or coin_rect.intersects(b):
				blocked = true
				hit = b
				break
		if not blocked:
			_plaque = plaque
			_coin = coin_rect
			return
		plaque.position += _push(plaque.merge(coin_rect), hit)
	_plaque = Rect2()
	_coin = Rect2()


## O que o cofre não pode tampar: todas as opções do anel e o preço de cada uma.
func _blockers() -> Array:
	var out: Array = []
	var ring := get_parent()
	if ring == null:
		return out
	for child in ring.get_children():
		if not (child is Button):
			continue
		var btn := child as Button
		out.append(Rect2(btn.position, btn.size))
		var price := btn.get_node_or_null("Price") as Control
		if price != null:
			out.append(Rect2(btn.position + price.position, price.size))
	return out


## Menor empurrão (num eixo só, com 2 px de folga) que tira `rect` de cima de `hit`.
static func _push(rect: Rect2, hit: Rect2) -> Vector2:
	var moves: Array = [
		Vector2(hit.end.x - rect.position.x + 2.0, 0.0),
		Vector2(hit.position.x - rect.end.x - 2.0, 0.0),
		Vector2(0.0, hit.end.y - rect.position.y + 2.0),
		Vector2(0.0, hit.position.y - rect.end.y - 2.0),
	]
	var best: Vector2 = moves[0]
	for m in moves:
		if (m as Vector2).length() < best.length():
			best = m
	return best

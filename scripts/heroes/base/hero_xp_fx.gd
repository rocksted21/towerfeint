extends Node2D
## hero_xp_fx.gd — o XP SENDO GANHO e o LEVEL UP (2026-10-01). "+5 XP" sobe de onde o XP saiu
## (herói no ATAQUE, tropa no abate do ULT, a própria barra na virada) e uma bolinha dourada voa
## até a barra de XP do quadro na base — só quando ela pousa o XP entra na barra. Fechou o nível =
## LEVEL UP à esquerda do contador da base, na mesma linha; só texto e som.
## Host e cliente desenham igual (o "+XP" chega no cliente pelo "xpg"). Só desenho, nada de regra.
## ver docs/notas/heroes__base__hero_xp_fx.md
const LevelPlate = preload("res://scripts/heroes/base/hero_level_plate.gd")
const HouseTuning = preload("res://tuning/hero_house_tuning.tres")
## Teto de "+XP" no ar (ULT cheio de abate): o mais velho pousa na hora.
const MAX_POPS := 24

var match_node: Node2D = null
## time -> XP já somado no hero_xp mas ainda voando (fora da barra).
var _in_flight := {"blue": 0, "red": 0}
## "+XP" no ar: {team, amount, at, born, orb, landed}.
var _pops: Array = []
## Avisos de LEVEL UP: {team, born}.
var _bursts: Array = []
var _shown_level := {}
var _last_beat := -1
var _level_up_at := {}
var _gain_at := {}
var _was_busy := false


func _now() -> float:
	return float(Time.get_ticks_msec()) / 1000.0


func _xt() -> Resource:
	if match_node == null or match_node.hero_xp == null:
		return null
	return match_node.hero_xp.tuning


# ─────────────────────────── leitura (o quadro da casa pergunta) ───────────────────────────

## XP MOSTRADO: o real menos o que ainda está voando.
func shown_xp(team: String) -> int:
	return maxi(match_node.hero_xp.xp(team) - int(_in_flight.get(team, 0)), 0)


func shown_level(team: String) -> int:
	var hx = match_node.hero_xp
	return hx.level_for_xp(shown_xp(team)) if hx.enabled() else hx.level(team)


## (tem, precisa) até o próximo nível, no XP mostrado. (0, 0) = máximo ou XP desligado.
func shown_progress(team: String) -> Vector2i:
	var hx = match_node.hero_xp
	return hx.progress_for_xp(shown_xp(team)) if hx.enabled() else Vector2i.ZERO


## 0..1: o selo do quadro inchando (subiu de nível).
func swell(team: String) -> float:
	var xt := _xt()
	if xt == null:
		return 0.0
	var k: float = (_now() - float(_level_up_at.get(team, -100.0))) / maxf(float(xt.level_up_seconds), 0.05)
	return sin(k * PI) if k < 1.0 else 0.0


## 0..1: a barra de XP clareando (XP acabou de entrar).
func flash(team: String) -> float:
	var xt := _xt()
	if xt == null:
		return 0.0
	var k: float = (_now() - float(_gain_at.get(team, -100.0))) / maxf(float(xt.gain_flash_seconds), 0.05)
	return 1.0 - k if k < 1.0 else 0.0


func busy(team: String) -> bool:
	return swell(team) > 0.0 or flash(team) > 0.0


# ─────────────────────────── entrada ───────────────────────────

## Host (HeroXp.gain) e cliente ("xpg"): "+N XP" sobe de `at` e a bolinha leva o XP até a barra.
func popup(team: String, amount: int, at: Vector2) -> void:
	var xt := _xt()
	if xt == null or amount <= 0 or not bool(xt.popup_enabled) or (team != "blue" and team != "red"):
		return
	_in_flight[team] = int(_in_flight.get(team, 0)) + amount
	_pops.append({"team": team, "amount": amount, "at": at, "born": _now(), "orb": true, "landed": false})
	while _pops.size() > MAX_POPS:
		_land(_pops.pop_front(), _now())


func _land(p: Dictionary, now: float) -> void:
	if bool(p.landed):
		return
	p.landed = true
	_in_flight[p.team] = maxi(int(_in_flight.get(p.team, 0)) - int(p.amount), 0)
	_gain_at[p.team] = now


# ─────────────────────────── quadro a quadro (só com algo no ar) ───────────────────────────

func _process(_delta: float) -> void:
	var xt := _xt()
	if xt == null:
		return
	var now := _now()
	_watch_turn(xt, now)
	var travel: float = float(xt.orb_delay) + float(xt.orb_seconds)
	var life: float = maxf(float(xt.popup_seconds), travel)
	for p in _pops:
		if bool(p.orb) and not bool(p.landed) and now - float(p.born) >= travel:
			_land(p, now)
	_pops = _pops.filter(func(p): return now - float(p.born) < life or not bool(p.landed))
	for team in ["blue", "red"]:
		var lv := shown_level(team)
		var was: int = int(_shown_level.get(team, -1))
		if was >= 0 and lv > was:
			_level_up(team, now, xt)
		_shown_level[team] = lv
	var burst_life: float = float(xt.burst_seconds)
	_bursts = _bursts.filter(func(b): return now - float(b.born) < burst_life)
	var busy_now: bool = not _pops.is_empty() or not _bursts.is_empty()
	if busy_now or _was_busy:
		queue_redraw()
	_was_busy = busy_now


## A virada passou: "+2 XP" em cima da barra de cada um (entra na hora, sem bolinha).
func _watch_turn(xt: Resource, now: float) -> void:
	var beat: int = int(match_node.beat)
	var hx = match_node.hero_xp
	if _last_beat >= 0 and beat > _last_beat and hx.enabled() and bool(xt.popup_enabled):
		var gained: int = hx.turn_xp(beat) - hx.turn_xp(_last_beat)
		if gained > 0:
			for team in ["blue", "red"]:
				var at: Vector2 = _turn_point(team)
				_pops.append({"team": team, "amount": gained, "at": at, "born": now, "orb": false, "landed": true})
				_gain_at[team] = now
	_last_beat = beat


func _level_up(team: String, now: float, xt: Resource) -> void:
	_bursts = _bursts.filter(func(b): return str(b.team) != team)
	_bursts.append({"team": team, "born": now})
	_level_up_at[team] = now
	var sound: AudioStream = xt.level_up_sound
	if sound != null:
		# Local nos dois lados: cada um vê o próprio LEVEL UP pelo XP do retrato.
		AudioManager._play(sound, float(xt.level_up_volume_db), "SFX", false)


## Onde o "+XP" da virada sobe: à direita do quadro, na altura da barra de XP (em cima tampava o quadro).
func _turn_point(team: String) -> Vector2:
	var frame: Dictionary = LevelPlate.layout(match_node, team, _xt(), HouseTuning.bar_size)
	return Vector2(Rect2(frame.back).end.x + 22.0, Rect2(frame.xp).get_center().y)


## Ponta do enchimento da barra de XP de `team` (onde a bolinha pousa).
func _bar_point(team: String) -> Vector2:
	var frame: Dictionary = LevelPlate.layout(match_node, team, _xt(), HouseTuning.bar_size)
	var prog := shown_progress(team)
	return LevelPlate.xp_landing(frame, prog.x, prog.y)


# ─────────────────────────── desenho ───────────────────────────

func _draw() -> void:
	var xt := _xt()
	if xt == null:
		return
	var now := _now()
	var font: Font = NameplateText.font()
	for b in _bursts:
		_draw_burst(b, now, xt, font)
	for p in _pops:
		_draw_pop(p, now, xt, font)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## "+N XP" subindo e apagando; a bolinha sai depois de `orb_delay` e acelera até a barra.
func _draw_pop(p: Dictionary, now: float, xt: Resource, font: Font) -> void:
	var age: float = now - float(p.born)
	var life: float = maxf(float(xt.popup_seconds), 0.05)
	var t: float = age / life
	if t < 1.0:
		var alpha: float = 1.0 if t < 0.6 else 1.0 - (t - 0.6) / 0.4
		var rise: float = float(xt.popup_rise) * (1.0 - pow(1.0 - t, 2.2))
		var pop: float = lerpf(1.6, 1.0, minf(age / 0.14, 1.0))
		var text := "+%d XP" % int(p.amount)
		var size: int = int(xt.popup_font_size)
		var w: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
		var anchor := Vector2(-w * 0.5, font.get_ascent(size) * 0.5)
		draw_set_transform(Vector2(p.at) + Vector2(0.0, -rise), 0.0, Vector2(pop, pop))
		draw_string_outline(font, anchor, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, int(xt.popup_outline), Color(0.04, 0.02, 0.06, alpha))
		draw_string(font, anchor, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(xt.popup_color, alpha))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if not bool(p.orb) or bool(p.landed) or age < float(xt.orb_delay):
		return
	var k: float = clampf((age - float(xt.orb_delay)) / maxf(float(xt.orb_seconds), 0.05), 0.0, 1.0)
	var from: Vector2 = p.at
	var to: Vector2 = _bar_point(str(p.team))
	var side := Vector2(-(to - from).y, (to - from).x).normalized() * 26.0
	var ctrl: Vector2 = from.lerp(to, 0.5) + side
	var gold: Color = xt.popup_color
	var s: float = float(xt.orb_size)
	# Cauda de cometa (12 amostras da curva atrás da bolinha) e a cabeça com halo claro.
	var tail := PackedVector2Array()
	var tail_colors := PackedColorArray()
	for i in range(11, -1, -1):
		var kk: float = clampf(k - float(i) * 0.018, 0.0, 1.0)
		var e: float = kk * kk
		tail.append(from.lerp(ctrl, e).lerp(ctrl.lerp(to, e), e))
		tail_colors.append(Color(gold, 0.9 * (1.0 - float(i) / 12.0)))
	draw_polyline_colors(tail, tail_colors, maxf(s - 2.0, 1.0))
	var head: Vector2 = tail[tail.size() - 1].round()
	draw_rect(Rect2(head - Vector2(s + 4.0, s + 4.0) * 0.5, Vector2(s + 4.0, s + 4.0)), Color(gold.lightened(0.5), 0.4))
	draw_rect(Rect2(head - Vector2(s, s) * 0.5, Vector2(s, s)), gold.lightened(0.45))


## Só LEVEL UP à esquerda do selo existente da base; mesma linha nos dois times.
func _draw_burst(b: Dictionary, now: float, xt: Resource, font: Font) -> void:
	var age: float = now - float(b.born)
	var t: float = clampf(age / maxf(float(xt.burst_seconds), 0.1), 0.0, 1.0)
	var alpha: float = 1.0 if t < 0.8 else (1.0 - t) / 0.2
	var frame: Dictionary = LevelPlate.layout(match_node, str(b.team), xt, HouseTuning.bar_size)
	var badge: Vector2 = frame.badge
	var size: int = int(xt.level_up_font_size)
	var text: String = Lang.t(str(xt.level_up_text))
	var width: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var side: float = HeroLevelBadge.side_for(int(xt.plate_font_size))
	# O selo usa esta altura de glifo para a baseline do número; alinhar o texto a ela.
	var cap: float = roundf(float(size) * 0.875)
	var at := Vector2(roundf(badge.x - side * 0.5 - 8.0 - width), roundf(badge.y + cap * 0.5))
	draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 2, Color(0.04, 0.02, 0.06, alpha))
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(xt.level_up_color, alpha))

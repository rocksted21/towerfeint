extends Node2D
## hero_house_layer.gd — A CASA DO HERÓI (2026-09-29): cada herói mora na sua casa fixa
## (azul no vão de cima, vermelho no de baixo, ver hero_base.gd). A casa tem a cara do
## herói, CRESCE com a partida (barraca -> cabana -> forte) e se LÊ de longe:
## luz na janela = mana cheia (ULT pagável), fumaça = skill pronta, e o CÍRCULO DE
## MANA no chão enquanto a mana enche (herói em casa). Estado a 20 Hz; só a fumaça anima (quando há). Só desenho, nada de regra.
## ver docs/notas/heroes__base__hero_house.md

const TUNING = preload("res://tuning/hero_house_tuning.tres")
const HomeBase = preload("res://scripts/heroes/base/hero_base.gd")
const SideHud = preload("res://scripts/ui/side_resources_hud.gd")
const ManaChargeFx = preload("res://scripts/ui/mana_charge_fx.gd")
const LevelPlate = preload("res://scripts/heroes/base/hero_level_plate.gd")

var match_node: Node2D = null
var _refresh := UiRefresh.new()
## time -> {"stage", "light", "smoke", "regen", "level", "have", "need", "mana"} do último portão.
var _state := {}
## time -> relógio de parede (s) em que o efeito da skill acabou (conta a recarga).
var _skill_end := {}
var _was_effect := {}
## time -> onde a barra de mana do painel dele está (mundo), relido a 20 Hz.
var _panel_at := {}
## Batida da barra + clarão do pip que fecha (ver mana_charge_fx.gd).
var _fx := ManaChargeFx.new()
var _hud_node = null
var _was_refusing := false


func _process(_delta: float) -> void:
	if match_node == null or not TUNING.enabled or not HomeBase.TUNING.split_homes:
		return
	var smoking := false
	if _refresh.due():
		var next := {}
		for team in ["blue", "red"]:
			next[team] = _read(team)
			_panel_at[team] = _panel_point(team)
			if match_node.hero_mana != null:
				_fx.watch(team, match_node.hero_mana.shown_value(team))
		if next != _state:
			_state = next
			queue_redraw()
	for team in _state:
		smoking = smoking or bool(_state[team].smoke) or bool(_state[team].regen) or _fx.flashing(team) or _frame_live(team)
	# Toque sem mana (10-01, mana fora do canto): o quadro treme e os pips que faltam ficam vermelhos.
	var hud = _hud()
	var refusing: bool = hud != null and not bool(SideHud.TUNING.show_mana) and hud._costs.shaking()
	# Um quadro a mais quando acaba, pra não sobrar pip vermelho parado.
	if refusing or _was_refusing:
		smoking = true
	_was_refusing = refusing
	if smoking:
		queue_redraw()


func _read(team: String) -> Dictionary:
	var xpfx = match_node.hero_xp_fx
	var level: int = xpfx.shown_level(team) if xpfx != null else 1
	var prog: Vector2i = xpfx.shown_progress(team) if xpfx != null else Vector2i.ZERO
	var mana = match_node.hero_mana
	return {
		"stage": _stage(level),
		"light": mana != null and mana.tuning.enabled and mana.shown_full(team),
		"smoke": _skill_ready(team),
		"regen": mana != null and mana.tuning.enabled and mana.resting(team) and not mana.shown_full(team),
		"level": level,
		"have": prog.x,
		"need": prog.y,
		# Com o quadro a mana fica sempre à mostra: o gasto também precisa redesenhar.
		"mana": snappedf(mana.shown_value(team), 0.05) if mana != null and _frame_on() else 0.0,
	}


## Barraca/cabana/forte: pelo NÍVEL do herói (XP, 10-01) ou, desligado, pela virada.
func _stage(level: int) -> int:
	if TUNING.stage_by_hero_level and match_node.hero_xp != null:
		return 2 if level >= TUNING.stage_levels.y else (1 if level >= TUNING.stage_levels.x else 0)
	var beat: int = int(match_node.beat)
	return 2 if beat >= TUNING.stage_turns.y else (1 if beat >= TUNING.stage_turns.x else 0)


## O QUADRO DO HERÓI (selo + mana + XP, hero_level_plate.gd) manda nesta partida?
func _frame_on() -> bool:
	var xp = match_node.hero_xp
	return xp != null and match_node.hero_xp_fx != null and bool(xp.tuning.plate_enabled)


## O selo do quadro de `team` está pulando ou a barra de XP piscando? (redesenho por quadro só aí)
func _frame_live(team: String) -> bool:
	return _frame_on() and match_node.hero_xp_fx.busy(team)


## Skill pronta: efeito fora do ar e a recarga do herói já correu desde que ele acabou.
func _skill_ready(team: String) -> bool:
	var skills = match_node.hero_skills
	if skills == null or skills.skill_of(team) == "":
		return false
	var now: float = float(Time.get_ticks_msec()) / 1000.0
	var active: bool = skills.effect_active(team)
	if bool(_was_effect.get(team, false)) and not active:
		_skill_end[team] = now
	_was_effect[team] = active
	if active:
		return false
	# Com preço em mana (09-29) não há recarga: pronta = mana no preço.
	if skills.mana_cost() > 0:
		return match_node.hero_mana != null and match_node.hero_mana.shown_value(team) + 0.0001 >= float(skills.mana_cost())
	return now - float(_skill_end.get(team, -1000.0)) >= skills.cooldown(team)


func _texture(team: String, stage: int) -> Texture2D:
	var list: Array = TUNING.art.get(match_node._hero_id_for_team(team), TUNING.fallback)
	if list.is_empty():
		return null
	return list[mini(stage, list.size() - 1)] as Texture2D


## Centro da casa (mundo): a célula-casa do herói + o empurrão do time.
func house_pos(team: String) -> Vector2:
	var off: Vector2 = TUNING.offset if team == "blue" else TUNING.offset_red
	return match_node._cell_to_pos(HomeBase.home_cell(match_node, team)) + off


func _draw() -> void:
	for team in _state:
		var st: Dictionary = _state[team]
		var tex: Texture2D = _texture(team, int(st.stage))
		var at: Vector2 = house_pos(team)
		var framed := _frame_on()
		if bool(st.regen):
			_draw_regen(team)
			if not framed:
				_draw_bar(team)
			_draw_sparks(team)
		elif _fx.flashing(team) and not framed:
			_draw_bar(team, false) # o último pip fechou: a barra fica pro clarão
		var sc: float = float(TUNING.art_scale) * [TUNING.stage_scale.x, TUNING.stage_scale.y, TUNING.stage_scale.z][int(st.stage)]
		var size := Vector2(32.0, 32.0) * sc
		if tex != null:
			size = Vector2(tex.get_size()) * sc
			draw_texture_rect(tex, Rect2((at - size * 0.5).round(), size), false)
		if bool(st.light):
			_draw_light(at + TUNING.light_offset * sc)
		if bool(st.smoke):
			_draw_smoke(at + TUNING.smoke_offset * sc)
		if framed:
			_draw_frame(team, st)


## QUADRO DO HERÓI (XP, 10-01): selo do nível à esquerda, MANA e XP colada embaixo, um bloco
## só no lugar da barra de mana da casa. ver docs/notas/heroes__base__hero_level_plate.md
func _draw_frame(team: String, st: Dictionary) -> void:
	var hx = match_node.hero_xp
	var xt = hx.tuning
	var xpfx = match_node.hero_xp_fx
	var frame: Dictionary = LevelPlate.layout(match_node, team, xt, TUNING.bar_size)
	var mana = match_node.hero_mana
	var show_mana: bool = mana != null and mana.tuning.enabled and (bool(xt.mana_always) or bool(st.regen) or _fx.flashing(team))
	var show_xp: bool = hx.enabled()
	if show_mana or show_xp:
		var back: Rect2 = frame.back
		if not show_mana:
			back = Rect2(Vector2(back.position.x, Rect2(frame.xp).position.y - 1.0), Vector2(back.size.x, Rect2(frame.xp).size.y + 2.0))
		draw_rect(back, xt.fill_color)
	if show_mana:
		# A fileira inteira treme junto com o "não" (o tremor vem em px de tela).
		draw_set_transform(_refusal_shake(team))
		_draw_mana_row(team, frame.mana, bool(st.regen))
		_draw_refusal(team, frame.mana)
		draw_set_transform(Vector2.ZERO)
	if show_xp:
		LevelPlate.draw_xp(self, frame.xp, int(st.have), int(st.need), xt, xpfx.flash(team))
	LevelPlate.draw_badge(self, frame.badge, int(st.level), xt, xpfx.swell(team))


## O "não" da mana (carta sem mana) no quadro: pips que faltam em vermelho, tremendo.
## Só com a mana fora do canto (SideHud show_mana false). ver docs/notas/ui__side_resources_hud.md#ouro-na-placa
func _draw_refusal(team: String, row: Rect2) -> void:
	var hud = _hud()
	if hud == null or bool(SideHud.TUNING.show_mana):
		return
	var refusal: Dictionary = hud.mana_refusal(team)
	var miss: Vector2i = refusal.missing
	if miss.x < 0:
		return
	var slots: int = match_node.hero_mana.max_pips()
	for i in range(maxi(miss.x, 0), mini(miss.y, slots)):
		draw_rect(ManaChargeFx.mana_cell(row, slots, i), SideHud.TUNING.refuse_missing_color)


## Tremor do "não" da mana em px de MUNDO (zero sem recusa ou com a mana no canto).
func _refusal_shake(team: String) -> Vector2:
	var hud = _hud()
	if hud == null or bool(SideHud.TUNING.show_mana):
		return Vector2.ZERO
	var zoom: float = maxf(match_node.get_global_transform_with_canvas().get_scale().x, 0.01)
	return (hud.mana_refusal(team).shake as Vector2) / zoom


## O painel lateral, guardado (nada de busca de nó por quadro, REGRA DE OURO do FPS).
func _hud():
	if _hud_node != null and is_instance_valid(_hud_node):
		return _hud_node
	_hud_node = match_node.hud.get_node_or_null("SideResourcesHUD") if match_node != null and match_node.hud != null else null
	return _hud_node


## Luz quente na janela/porta: dois discos, o de fora bem fraco.
func _draw_light(p: Vector2) -> void:
	var c: Color = TUNING.light_color
	draw_circle(p, TUNING.light_radius, Color(c, 0.25))
	draw_circle(p, TUNING.light_radius * 0.5, Color(c, 0.85))


## CÍRCULO DE MANA: elipse azul pulsando no chão + faíscas subindo (relógio de parede).
## Desenhado ANTES da casa, então fica embaixo dela e do herói.
func _draw_regen(team: String) -> void:
	var off: Vector2 = TUNING.regen_offset if team == "blue" else TUNING.regen_offset_red
	var c: Vector2 = match_node._cell_to_pos(HomeBase.home_cell(match_node, team)) + off
	var t: float = float(Time.get_ticks_msec()) / 1000.0
	var period: float = maxf(float(TUNING.regen_pulse_seconds), 0.2)
	var wave: float = 0.5 + 0.5 * sin(t / period * TAU)
	var col: Color = TUNING.regen_color
	var r: Vector2 = TUNING.regen_size
	draw_colored_polygon(_ellipse(c, r), Color(col, 0.18 + 0.14 * wave))
	draw_polyline(_ellipse(c, r * (0.92 + 0.08 * wave), true), Color(col, 0.75), 1.5)
	for i in 4:
		var k: float = fposmod(t / (period * 1.4) + float(i) / 4.0, 1.0)
		var x: float = c.x + (float(i) - 1.5) * r.x * 0.45
		var p := Vector2(x, c.y - k * 22.0)
		draw_rect(Rect2(p - Vector2(1.0, 1.0), Vector2(2.0, 2.0)), Color(col.lightened(0.4), 1.0 - k))


## A barra de mana do dono em cima/embaixo da casa — o MESMO desenho do painel.
func _draw_bar(team: String, charging: bool = true) -> void:
	var off: Vector2 = TUNING.bar_offset if team == "blue" else TUNING.bar_offset_red
	var c: Vector2 = match_node._cell_to_pos(HomeBase.home_cell(match_node, team)) + off
	var size: Vector2 = TUNING.bar_size
	var row := Rect2(c - size * 0.5, size)
	draw_rect(row.grow(1.0), Color(0.05, 0.04, 0.08, 0.85))
	_draw_mana_row(team, row, charging)


## A fileira de pips de mana em `row` (o mesmo desenho do painel) + a batida do pip que fecha.
func _draw_mana_row(team: String, row: Rect2, charging: bool) -> void:
	var mana = match_node.hero_mana
	var slots: int = mana.max_pips()
	SideHud.draw_mana_row(self, row, mana.shown_value(team), slots, mana.shown_value(team) >= float(mana.tuning.interrupt_cost))
	_fx.draw(self, team, row, mana.shown_value(team), slots, charging)


## Faíscas voando da casa até a barra de mana do painel do dono.
func _draw_sparks(team: String) -> void:
	if not TUNING.spark_enabled:
		return
	var to: Vector2
	var arc: float = 40.0
	if bool(SideHud.TUNING.show_mana):
		if not _panel_at.has(team):
			return
		to = _panel_at[team]
	else:
		# Mana só no quadro (10-01): da casa pra barra de mana do quadro, ali do lado.
		if not _frame_on():
			return
		to = Rect2(LevelPlate.layout(match_node, team, match_node.hero_xp.tuning, TUNING.bar_size).mana).get_center()
		arc = float(TUNING.spark_plate_arc)
	var from: Vector2 = house_pos(team)
	var ctrl: Vector2 = from.lerp(to, 0.5) + Vector2(0.0, -arc if team == "blue" else arc)
	var t: float = float(Time.get_ticks_msec()) / 1000.0
	# MEDITANDO (+MANA): o dobro de faíscas, mais rápidas e mais claras — o x2 à vista.
	var task = match_node.hero_home_task
	var boost: float = float(TUNING.spark_meditate_mult) if task != null and task.kind(team) == "meditate" else 1.0
	var n: int = maxi(roundi(float(TUNING.spark_count) * boost), 1)
	var seconds: float = maxf(float(TUNING.spark_seconds), 0.3) / boost
	var col: Color = TUNING.regen_color.lightened(0.3 if boost <= 1.0 else 0.55)
	for i in n:
		var k: float = fposmod(t / seconds + float(i) / float(n), 1.0)
		var p: Vector2 = from.lerp(ctrl, k).lerp(ctrl.lerp(to, k), k)
		var a: float = minf(k / 0.15, 1.0) * minf((1.0 - k) / 0.15, 1.0)
		draw_rect(Rect2(p.round() - Vector2(1.5, 1.5), Vector2(3.0, 3.0)), Color(col, a))


## Centro da barra de mana do painel do time, em coordenadas do tabuleiro.
func _panel_point(team: String) -> Vector2:
	var hud = match_node.hud.get_node_or_null("SideResourcesHUD") if match_node.hud != null else null
	if hud == null or not hud.gold_rects.has(team):
		return house_pos(team)
	var rect: Rect2 = hud.gold_rects[team]
	var screen := Vector2(rect.get_center().x, rect.position.y + float(SideHud.TUNING.gold_height) + 13.0)
	return match_node.get_global_transform_with_canvas().affine_inverse() * screen


static func _ellipse(c: Vector2, r: Vector2, closed: bool = false) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var n := 24
	for i in (n + 1 if closed else n):
		var a: float = TAU * float(i) / float(n)
		pts.append(c + Vector2(cos(a) * r.x, sin(a) * r.y))
	return pts


## Três baforadas subindo e sumindo (relógio de parede, laço de `smoke_seconds`).
func _draw_smoke(p: Vector2) -> void:
	var t: float = float(Time.get_ticks_msec()) / 1000.0
	var period: float = maxf(float(TUNING.smoke_seconds), 0.2)
	var c: Color = TUNING.smoke_color
	for i in 3:
		var k: float = fposmod(t / period + float(i) / 3.0, 1.0)
		var q: Vector2 = p + Vector2(sin(k * TAU) * 2.0, -k * 14.0)
		draw_circle(q, 2.0 + k * 3.0, Color(c, c.a * (1.0 - k)))

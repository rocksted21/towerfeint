extends Control
## Ouro fixo nas laterais e vida numérica acima dos núcleos, sem mudar a câmera.
## ver docs/notas/ui__side_resources_hud.md

const TUNING = preload("res://tuning/side_resources_hud_tuning.tres")
const CoreGate = preload("res://scripts/rendering/core_gate.gd")
const PlateMetrics = preload("res://scripts/heroes/hero_plate_metrics.gd")
const NameplateText = preload("res://scripts/ui/nameplate_text.gd")
const ManaCostRow = preload("res://scripts/ui/mana_cost_row.gd")
const ManaChargeFx = preload("res://scripts/ui/mana_charge_fx.gd")
const ManaChargeOverlay = preload("res://scripts/ui/mana_charge_overlay.gd")
const GoldFlowFx = preload("res://scripts/ui/gold_flow_fx.gd")
const GoldFlowOverlay = preload("res://scripts/ui/gold_flow_overlay.gd")
## OURO NA PLACA (10-01): a caixinha do ouro mora à direita das barras do quadro do herói.
const LevelPlate = preload("res://scripts/heroes/base/hero_level_plate.gd")
const HOUSE_TUNING = preload("res://tuning/hero_house_tuning.tres")

var game: Node2D
var gold_rects: Dictionary = {}
## Topo livre de cada canto ("left"/"right"), embaixo da engrenagem/2x: as cartas +MANA/+OURO moram aí.
var corner_tops: Dictionary = {}
var life_rects: Dictionary = {}
var _values: Dictionary = {}
var _key: Array = []
var _refresh := UiRefresh.new()
var _panel_style := StyleBoxFlat.new()
var _costs := ManaCostRow.new()
var _was_shaking := false
## OURO SE MEXENDO: brilho, caça-níquel e o "sem ouro" (ver gold_flow_fx.gd).
var gold_fx := GoldFlowFx.new()
var _gold_overlay: Control = null


## O painel está ligado? Quem desenhava ouro/vida em outro lugar pergunta aqui.
static func on() -> bool:
	return bool(TUNING.enabled)


## Toque sem mana (ATACAR/ESCUDO/INTERROMPER): o painel desse time treme.
## ver docs/notas/ui__side_resources_hud.md#custos
static func refuse_mana(host: Node2D, team: String, cost: int) -> void:
	var hud = host.hud.get_node_or_null("SideResourcesHUD") if host != null and host.hud != null else null
	if hud != null and host.hero_mana != null:
		hud._costs.refuse(team, host.hero_mana.pips(team), cost, float(TUNING.refuse_seconds))
		hud.queue_redraw()
	AudioManager.play_ui("Erro")


## Toque sem OURO (CONSTRUIR/EVOLUIR apagados, ordem recusada): o painel treme igual
## ao "sem mana", o número fica vermelho e o selo diz FALTAM N. ver docs/notas/ui__gold_flow_fx.md#sem-ouro
static func refuse_gold(host: Node2D, team: String, missing: int) -> void:
	var hud = host.hud.get_node_or_null("SideResourcesHUD") if host != null and host.hud != null else null
	if hud != null:
		hud.gold_fx.refuse(host, team, missing)
		hud.queue_redraw()
	AudioManager.play_ui("Erro")


static func build(host: Node2D) -> Control:
	var hud := new()
	hud.name = "SideResourcesHUD"
	hud.game = host
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	host.hud.add_child(hud)
	hud._panel_style.bg_color = TUNING.background
	hud._panel_style.border_color = TUNING.border
	hud._panel_style.set_border_width_all(1)
	hud._panel_style.set_corner_radius_all(5)
	# Herói em casa energizando: a barra bate por cima (ver mana_charge_overlay.gd).
	var glow := ManaChargeOverlay.new()
	glow.name = "ManaChargeOverlay"
	glow.hud = hud
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(glow)
	# Ouro se mexendo: moeda + número (caça-níquel) + brilho por cima (ver gold_flow_overlay.gd).
	var flow := GoldFlowOverlay.new()
	flow.name = "GoldFlowOverlay"
	flow.hud = hud
	flow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(flow)
	hud._gold_overlay = flow
	hud.refresh()
	return hud


func _process(_delta: float) -> void:
	var shaking: bool = panel_shaking()
	if shaking or _was_shaking:
		queue_redraw()
	_was_shaking = shaking
	if _refresh.due():
		refresh()


## O painel está tremendo agora (toque sem mana OU sem ouro)?
func panel_shaking() -> bool:
	return _costs.shaking() or gold_fx.shaking()


## Tremor do painel `team` agora: o "não" da mana e o do ouro somados (zero fora deles).
## Sem a mana no canto, o "não" da mana treme o quadro do herói (hero_house_layer), não o ouro.
func panel_shake(team: String) -> Vector2:
	var mana_shake: Vector2 = _costs.shake_offset(team, TUNING) if bool(TUNING.show_mana) else Vector2.ZERO
	return mana_shake + gold_fx.shake_offset(team)


## O "não" da mana agora (pros pips vermelhos/tremor do quadro do herói): {"shake", "missing"}.
func mana_refusal(team: String) -> Dictionary:
	return {"shake": _costs.shake_offset(team, TUNING), "missing": _costs.missing(team)}


func refresh() -> void:
	if game == null or game.hud == null:
		return
	var view: Vector2 = game.get_viewport_rect().size
	var transform: Transform2D = game.get_global_transform_with_canvas()
	var inverse := transform.affine_inverse()
	var next_key: Array = [view]
	for team in ["blue", "red"]:
		var left: float = TUNING.edge_margin if team == "blue" else view.x - TUNING.edge_margin - TUNING.panel_width
		var top: float = _top_below_corner(left, view)
		corner_tops["left" if team == "blue" else "right"] = top
		var mana_h: float = TUNING.mana_height if _mana_shown() else 0.0
		var gold_rect := Rect2(Vector2(left, roundf(top)), Vector2(TUNING.panel_width, TUNING.gold_height + mana_h))
		if bool(TUNING.gold_on_plate):
			var on_plate: Rect2 = _plate_gold_rect(team, transform)
			if on_plate.size != Vector2.ZERO:
				gold_rect = on_plate
		var core_screen: Vector2 = transform * CoreGate.core_world(game, team)
		var core_top: float = core_screen.y - CoreGate.TUNING.core_radius * transform.y.length()
		var life_top: float = roundf(core_top - TUNING.core_gap - TUNING.core_height)
		var life_rect := Rect2(Vector2(left, life_top), Vector2(TUNING.panel_width, TUNING.core_height))
		var gold: int = GoldFlowFx.shown_gold(game, team)
		var hp: int = maxi(0, int(game.blue_core if team == "blue" else game.red_core))
		var pulse: float = snappedf(CoreGate.pulse_t(game, team), 0.05)
		var mana: float = snappedf(game.hero_mana.shown_value(team), 0.05) if _mana_shown() else -1.0
		gold_rects[team] = gold_rect
		life_rects[team] = life_rect
		# Ganhou/gastou desde a última olhada: brilho + giro + selo (ver gold_flow_fx.gd).
		gold_fx.watch(game, team, gold)
		_values[team] = {"gold": gold, "hp": hp, "pulse": pulse, "mana": mana}
		next_key.append_array([gold_rect, life_rect, gold, hp, pulse, mana])
		# Mantém os destinos do leilão e os recortes do tutorial em coordenadas de mundo.
		game.hero_gold_anchor[team] = inverse * (gold_rect.position + Vector2(gold_rect.size.x * 0.5, minf(gold_rect.size.y, TUNING.gold_height) * 0.5))
		game.hero_plate_rect[team] = Rect2(inverse * gold_rect.position, gold_rect.size / transform.get_scale())
	if next_key != _key:
		_key = next_key
		queue_redraw()
		if _gold_overlay != null:
			_gold_overlay.queue_redraw()


## Topo do painel: embaixo da engrenagem/relógio SÓ se eles estiverem nesta coluna
## (desde 09-29 eles moram no meio do topo e o painel sobe até a borda).
func _top_below_corner(left: float, view: Vector2) -> float:
	var top: float = TUNING.top_gap
	var column := Rect2(left, 0.0, TUNING.panel_width, view.y)
	for path in ["LeftDock/SettingsButton", "RightDock/ClockStrip"]:
		var control := game.hud.get_node_or_null(path) as Control
		if control != null and control.visible and control.get_global_rect().intersects(column):
			top = maxf(top, control.get_global_rect().end.y + TUNING.top_gap)
	# CANTOS (09-29): engrenagem+virada à esquerda e o 2x à direita na MESMA faixa —
	# os dois painéis descem juntos pra baixo dela (ver gear_turn_plate.gd).
	var plate := game.hud.get_node_or_null("GearTurnPlate") as Control
	if plate != null and plate.visible:
		top = maxf(top, plate.get_global_rect().end.y + TUNING.top_gap)
	return top


func _draw() -> void:
	for team in ["blue", "red"]:
		if not _values.has(team):
			continue
		draw_set_transform(panel_shake(team))
		_draw_gold(team, gold_rects[team], int(_values[team].gold))
		if float(_values[team].mana) >= 0.0:
			_draw_mana(team, gold_rects[team], float(_values[team].mana))
		draw_set_transform(Vector2.ZERO)
		_draw_life(life_rects[team], int(_values[team].hp), float(_values[team].pulse))


## OURO: moedinha + número numa linha só (a moeda já diz "ouro").
func _draw_gold(team: String, rect: Rect2, gold: int) -> void:
	draw_style_box(_panel_style, rect)
	# Moeda e número moram no gold_flow_overlay (brilho + caça-níquel), salvo com ele desligado.
	if GoldFlowFx.on():
		return
	var value := str(gold)
	var row: Dictionary = GoldFlowFx.gold_row_layout(rect, value)
	draw_texture_rect(game.COIN_TEXTURE, row["coin"], false)
	_text(value, row["text_at"], int(row["font_size"]), gold_fx.number_color(team, gold))


func _mana_on() -> bool:
	return game != null and game.hero_mana != null and game.hero_mana.tuning.enabled


## A mana aparece no canto? (desligada desde 10-01: mora só no quadro do herói)
func _mana_shown() -> bool:
	return _mana_on() and bool(TUNING.show_mana)


## A caixinha do OURO à direita das barras do quadro do herói, em tela. ZERO = sem quadro.
## ver docs/notas/ui__side_resources_hud.md#ouro-na-placa
func _plate_gold_rect(team: String, transform: Transform2D) -> Rect2:
	var xp = game.hero_xp
	if xp == null or not bool(xp.tuning.plate_enabled):
		return Rect2()
	var frame: Dictionary = LevelPlate.layout(game, team, xp.tuning, HOUSE_TUNING.bar_size)
	var back: Rect2 = frame.back
	var anchor: Vector2 = transform * Vector2(back.end.x + float(TUNING.plate_gold_gap), back.get_center().y)
	# O selo do ULT (10-03) mora entre a barra de mana e o ouro: o ouro anda pra direita (só o seu).
	var hand = game.board_ring.card_hand if game.board_ring != null else null
	if hand != null and team == game._local_build_team():
		anchor.x += hand.plate_reserve()
	var box: Vector2 = TUNING.plate_gold_size
	return Rect2(Vector2(roundf(anchor.x), roundf(anchor.y - box.y * 0.5)), box)


## MANA: pips (sem a palavra) + ícone de cada verbo embaixo dos pips que o pagam.
## ver docs/notas/match__hero_mana.md#painel e docs/notas/ui__side_resources_hud.md#custos
func _draw_mana(team: String, rect: Rect2, mana: float) -> void:
	var top: float = rect.position.y + TUNING.gold_height
	draw_line(Vector2(rect.position.x + 6.0, top), Vector2(rect.end.x - 6.0, top), Color(TUNING.border, 0.45), 1.0)
	var slots: int = game.hero_mana.max_pips()
	var row: Rect2 = mana_row_rect(rect)
	draw_mana_row(self, row, mana, slots, mana >= float(game.hero_mana.tuning.interrupt_cost))
	var miss: Vector2i = _costs.missing(team)
	if miss.x >= 0:
		for i in range(maxi(miss.x, 0), mini(miss.y, slots)):
			draw_rect(ManaChargeFx.mana_cell(row, slots, i), TUNING.refuse_missing_color)
	if TUNING.cost_icons:
		_costs.draw_icons(self, game, row, slots, int(floor(mana + 0.0001)), row.end.y + 6.0, TUNING)


## Onde a fileira de pips mora dentro do painel `rect` (também o brilho de mana_charge_overlay).
func mana_row_rect(rect: Rect2) -> Rect2:
	return Rect2(rect.position.x + 6.0, rect.position.y + TUNING.gold_height + 8.0, rect.size.x - 12.0, 10.0)


## A fileira de pips da MANA (também no aviso do ESCUDO agendado, ver shield_queue.gd).
static func draw_mana_row(canvas: CanvasItem, row: Rect2, mana: float, slots: int, ready: bool) -> void:
	for i in slots:
		var cell: Rect2 = ManaChargeFx.mana_cell(row, slots, i)
		canvas.draw_rect(cell, TUNING.mana_empty)
		var fill: float = clampf(mana - float(i), 0.0, 1.0)
		if fill > 0.0:
			var full: bool = fill >= 0.999
			var color: Color = (TUNING.mana_ready_color if ready else TUNING.mana_color) if full else Color(TUNING.mana_color, 0.55)
			canvas.draw_rect(Rect2(cell.position, Vector2(roundf(cell.size.x * fill), cell.size.y)), color)


func _draw_life(rect: Rect2, hp: int, pulse: float) -> void:
	var label: String = "VIDA" if not Lang.is_english() else "LIFE"
	draw_style_box(_panel_style, rect)
	_centered(label, rect, 3.0, TUNING.label_size, Color("f4ebda"))
	var bar := Rect2(rect.position + Vector2(4.0, 23.0), Vector2(rect.size.x - 8.0, 18.0))
	draw_rect(bar, TUNING.track_color)
	var ratio: float = clampf(float(hp) / maxf(float(game.CORE_MAX_HP), 1.0), 0.0, 1.0)
	draw_rect(Rect2(bar.position, Vector2(roundf(bar.size.x * ratio), bar.size.y)), TUNING.life_color.lerp(Color.WHITE, pulse * 0.55))
	_centered("%d/%d" % [hp, game.CORE_MAX_HP], rect, 22.0, TUNING.life_size, Color.WHITE)


func _centered(value: String, rect: Rect2, top: float, font_size: int, color: Color) -> void:
	var at := Vector2(roundf(rect.get_center().x - NameplateText.measure(value, font_size) * 0.5), rect.position.y + top)
	_text(value, at, font_size, color)


func _text(value: String, at: Vector2, font_size: int, color: Color) -> void:
	NameplateText.draw(self, value, font_size, at + Vector2(1, 2), Color("09080c"))
	NameplateText.draw(self, value, font_size, at, color)

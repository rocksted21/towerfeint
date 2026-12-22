extends BuildCallPlaque
class_name CombatCallPlaque
## combat_call_plaque.gd — a PLACA DA FASE DE COMBATE (2026-09-09). Nos
## playtests com amigos ninguém entendeu esta fase: ficavam clicando pra erguer
## torre com o dock travado. A aula abre no PRIMEIRO combate, assim que a
## preparação acaba, e vem em ETAPAS (a máquina mora em first_match_coach):
##
##   "spawn" — MUNDO PARADO: cada torre gera uma tropa, e ela vai no NÚCLEO
##             INIMIGO (a setona de core_arrow_marker.gd aponta qual é).
##   "watch" — mundo solto: "veja o ritual do oponente".
##   "gold"  — só na virada SEGUINTE: a moeda + a renda por virada.
##
## Cada etapa leva o cronômetro regressivo do lado (o mesmo da preparação).
## INTERROMPER e ULTIMATE ficam pras próximas partes.
##
## Herda o desenho da placa do beat 2 (halo + Ls de canto + texto do jogo) e só
## troca o texto, a âncora e a cor.
## ver docs/notas/ui__first_match__combat_call_plaque.md#cabecalho

const VisualThemeRef = preload("res://scripts/data/visual_theme.gd")
# CoachChrome (a moldura) vem herdado de BuildCallPlaque.
## Portão de cadência do redesenho (ver ui_refresh.gd).
var _refresh := UiRefresh.new()


func _process(_delta: float) -> void:
	if coach == null:
		return
	var now := Time.get_ticks_msec()
	var step := clampf(float(now - _last_ms) / 1000.0, 0.0, 0.1)
	_last_ms = now
	var target := 1.0 if coach.combat_call_active() else 0.0
	var seconds: float = TUNING.call_fade_in if target > _amount else TUNING.call_fade_out
	if seconds <= 0.0:
		_amount = target
	else:
		_amount = move_toward(_amount, target, step / seconds)
	# DESVIO DO MENU DE TORRE: o mesmo da placa da preparação (herdado de
	# BuildCallPlaque._menu_dodge_target) — a placa do MENTIR nascia POR CIMA do
	# menu de contexto, que é justamente onde a pessoa tem que clicar.
	var dodge_to: float = _menu_dodge_target(coach.game)
	var dodge_d: float = absf(dodge_to - _dodge)
	if dodge_d <= 0.5:
		_dodge = dodge_to
	else:
		_dodge = move_toward(_dodge, dodge_to, dodge_d * step / maxf(TUNING.call_fade_in, 0.01))
	visible = _amount > 0.001
	# Em cadência (ver UiRefresh): no LG este _draw custava 3,3 ms/quadro
	# durante a aula. O fade continua por quadro no _amount; só o desenho espera.
	if visible and _refresh.due():
		queue_redraw()


## Título da etapa atual.
func _stage_headline(stage: String) -> String:
	match stage:
		"spawn":
			return TUNING.combat_spawn_headline
		"watch":
			return TUNING.combat_watch_headline
		"gold":
			return TUNING.combat_gold_headline
		"evolve":
			return TUNING.evolve_headline
		"interrupt":
			return TUNING.interrupt_headline
		"feint":
			return TUNING.feint_headline
		"feint_bitten":
			return TUNING.feint_bitten_headline
		"finale":
			return TUNING.finale_headline
		"charge_mine":
			return TUNING.charge_mine_headline
		"charge_foe":
			return TUNING.charge_foe_headline
		"read_plate":
			return TUNING.read_plate_headline
	return ""


## As linhas de apoio da etapa, de cima pra baixo (vazias já saem fora).
func _stage_lines(stage: String) -> PackedStringArray:
	var raw: PackedStringArray
	match stage:
		"spawn":
			raw = _tuning_lines(TUNING.combat_spawn_lines)
		"watch":
			raw = _tuning_lines(TUNING.combat_watch_lines)
		"gold":
			raw = _tuning_lines(TUNING.combat_gold_lines)
		"evolve":
			raw = _tuning_lines(TUNING.evolve_lines)
		"interrupt":
			raw = _tuning_lines(TUNING.interrupt_lines)
		"feint":
			raw = _tuning_lines(TUNING.feint_lines)
		"feint_bitten":
			raw = _tuning_lines(TUNING.feint_bitten_lines)
		"finale":
			raw = _tuning_lines(TUNING.finale_lines)
		"charge_mine":
			raw = _tuning_lines(TUNING.charge_mine_lines)
		"charge_foe":
			raw = _tuning_lines(TUNING.charge_foe_lines)
		"read_plate":
			raw = _tuning_lines(TUNING.read_plate_lines)
		_:
			return PackedStringArray()
	var kept := PackedStringArray()
	for entry in raw:
		if str(entry) != "":
			kept.append(str(entry))
	return kept


func _tuning_lines(value: Variant) -> PackedStringArray:
	return value as PackedStringArray if value is PackedStringArray else PackedStringArray()


## A COR da placa por etapa. As etapas da FASE DE CONSTRUÇÃO (ouro, evoluir)
## são SUAS: saem na cor do seu time (pedido do usuário 2026-09-09, "porque
## estamos na fase de construção"). As do combate falam do oponente e saem na
## cor dele.
func _stage_color(stage: String, game) -> Color:
	var mine: bool = stage in ["gold", "evolve", "feint", "feint_bitten", "finale", "charge_mine"]
	var team: String = game._local_build_team() if mine else _foe_of(game)
	return VisualThemeRef.RED if team == "red" else VisualThemeRef.BLUE


func _foe_of(game) -> String:
	return "red" if game._local_build_team() == "blue" else "blue"


## O número VIVO desta etapa — o que entra no lugar de `{n}`.
func _live_number(stage: String, game) -> int:
	match stage:
		"gold":
			return int(game.TURN_INCOME)
		"evolve":
			var mine: Array = coach._local_towers()
			if mine.is_empty():
				return 0
			return int(game.tower_system._tower_upgrade_cost(mine[0]))
	return 0


## Altura da placa nesta etapa, em fração da tela.
func _stage_y(stage: String) -> float:
	match stage:
		"spawn":
			return TUNING.combat_spawn_plaque_y
		"watch":
			return TUNING.combat_watch_plaque_y
		"gold":
			return TUNING.combat_gold_plaque_y
		"evolve":
			return TUNING.evolve_plaque_y
		"interrupt":
			return TUNING.interrupt_plaque_y
		"feint":
			return TUNING.feint_plaque_y
		"feint_bitten":
			return TUNING.feint_bitten_plaque_y
		"finale":
			return TUNING.finale_plaque_y
		"charge_mine":
			return TUNING.charge_mine_plaque_y
		"charge_foe":
			return TUNING.charge_foe_plaque_y
		"read_plate":
			return TUNING.read_plate_plaque_y
	return 0.5


func _draw() -> void:
	if _amount <= 0.001 or coach == null:
		return
	var game = coach.game
	if game == null or not game.is_inside_tree():
		return
	var stage: String = coach.combat_stage()
	if stage == "":
		return

	# TODAS as etapas ficam no MEIO DA TELA (pedido do usuário: em cima do
	# herói, no topo, ficava ruim de ler). A altura muda por etapa: a 1ª sobe
	# pra dar lugar à janelinha do filminho embaixo.
	var vp: Vector2 = get_viewport_rect().size
	var anchor := Vector2(vp.x * 0.5, vp.y * _stage_y(stage) + _dodge)

	var clock := float(Time.get_ticks_msec()) / 1000.0
	var breath := 0.5 + 0.5 * sin(clock * TAU * TUNING.call_pulse_hz)
	var a: float = _amount * lerpf(1.0 - TUNING.call_pulse_depth, 1.0, breath)
	var color: Color = _stage_color(stage, game)

	var font := GameLogo.pixel_font()
	var head: String = _stage_headline(stage)
	var lines: PackedStringArray = _stage_lines(stage)
	var head_px: int = TUNING.combat_headline_size
	var body_px: int = TUNING.combat_body_size
	var gap: float = TUNING.call_line_gap
	var pad: float = TUNING.call_padding
	var body_h: float = font.get_height(body_px)
	# Larguras medidas na própria fonte do jogo (ver NameplateText.measure).
	var head_w: float = NameplateText.measure(head, head_px)
	var head_h: float = font.get_height(head_px) if head != "" else 0.0

	# `{n}` vira o número VIVO da etapa (a renda da virada, o custo real do
	# upgrade). A MOEDA DOURADA (ui/icones/moeda.png, a MESMA do custo das torres
	# no dock) é colada no fim da ÚLTIMA linha das etapas de ouro — a palavra
	# "Gold"/"ouro" saiu de todo texto do tutorial (pedido do usuário 2026-09-09:
	# "põe a moeda de ícone GOLD que nós temos, mais intuitivo").
	var number: int = _live_number(stage, game)
	var coin_sz: float = round(body_px * 1.3)
	var coin_gap: float = 6.0
	for i in lines.size():
		if lines[i].contains("{n}"):
			lines[i] = lines[i].replace("{n}", str(number))

	# QUEBRA DE LINHA (2026-09-13): a placa nasce do tamanho do texto, e no
	# celular a frase do INTERROMPER crescia PRA FORA da tela (print do
	# playtest). A frase é picada em palavras até caber na largura útil. Duas
	# passadas porque o cronômetro do lado é mais alto quanto mais linhas a
	# placa tem — a 1ª mede sem ele, a 2ª já desconta a largura real.
	var left_lim: float = TUNING.call_edge_margin_left
	var right_lim: float = vp.x - TUNING.call_edge_margin_right
	var avail: float = right_lim - left_lim - TUNING.call_wrap_slack - pad * 2.0
	var shown := PackedStringArray()
	var text_widths := PackedFloat32Array()
	var widths := PackedFloat32Array()
	var line_has_coin := PackedInt32Array()
	var block_w := 0.0
	var block_h := 0.0
	var box := Rect2()
	var timer_w := 0.0
	var coin_line := -1
	for _pass in 2:
		var room: float = avail - (TUNING.call_timer_gap + timer_w if timer_w > 0.0 else 0.0)
		shown = CoachChrome.wrap_lines(lines, body_px, room)
		# "over" é a etapa do LADO DO VETERANO (ver opponent_call_plaque): o
		# cartão do fim da aula mostra o que ele ganhou por ensinar. O novato
		# nunca tem essa etapa, então listar aqui não muda nada pra ele. A moeda
		# fica na ÚLTIMA linha JÁ QUEBRADA, senão ela some do fim da frase.
		coin_line = shown.size() - 1 if stage in ["gold", "evolve", "over"] else -1
		text_widths = PackedFloat32Array()
		widths = PackedFloat32Array()
		line_has_coin = PackedInt32Array()
		block_w = head_w
		block_h = head_h
		for i in shown.size():
			var tw: float = NameplateText.measure(shown[i], body_px)
			text_widths.append(tw)
			line_has_coin.append(1 if i == coin_line else 0)
			var w: float = tw + (coin_gap + coin_sz if i == coin_line else 0.0)
			widths.append(w)
			block_w = maxf(block_w, w)
			block_h += gap + body_h
		box = Rect2(
			anchor - Vector2(block_w, block_h) * 0.5 - Vector2(pad, pad),
			Vector2(block_w, block_h) + Vector2(pad, pad) * 2.0)
		var measured: float = _stage_timer_width(box, pad)
		if is_equal_approx(measured, timer_w):
			break
		timer_w = measured
	lines = shown

	# Mesmo clamp da placa do beat 2 — o conjunto é placa + cronômetro.
	var group_w: float = box.size.x + (TUNING.call_timer_gap + timer_w if timer_w > 0.0 else 0.0)
	# Centrado de verdade: o conjunto (placa + cronômetro) é que fica no meio,
	# senão a caixinha do relógio empurra a frase pra esquerda.
	# O TEXTO ANDA JUNTO: `anchor` é o centro das linhas, então todo pixel que a
	# caixa desliza (centragem do grupo E clamp de borda) tem que entrar no
	# anchor também — senão o texto fica torto dentro da moldura, sobrando pra
	# cima do cronômetro (relato do usuário 2026-09-13).
	var x0: float = clampf(vp.x * 0.5 - group_w * 0.5, left_lim, maxf(left_lim, right_lim - group_w))
	var y0: float = maxf(box.position.y, TUNING.call_edge_margin_top)
	anchor += Vector2(x0, y0) - box.position
	box.position = Vector2(x0, y0)

	# O VÉU ESCURO não mora mais aqui: é o CoachDimVeil, o nó mais fundo da
	# aula (aqui ele apagava o filminho e o núcleo apontado).
	CoachChrome.draw_plaque(self, box, color, a)
	CoachChrome.draw_corners(self, box, color, a, breath)
	_draw_stage_timer(box, color, breath, pad)

	# TEXTO SEM PULSO: o filminho escurece o campo inteiro, e uma frase
	# meio-transparente por cima do escuro vira cinza. A moldura respira, a
	# palavra não — ela é pra ler.
	a = _amount
	var outline := Color(0.0, 0.0, 0.0, 0.9 * _amount)
	var ring: float = TUNING.call_text_ring
	var y: float = anchor.y - block_h * 0.5
	if head != "":
		_line(head, head_px, Vector2(anchor.x - head_w * 0.5, y), color.lerp(Color.WHITE, 0.85), a, outline, ring)
		y += head_h
	for i in lines.size():
		y += gap
		var origin := Vector2(anchor.x - widths[i] * 0.5, y)
		var tint: Color = Color(1.0, 0.83, 0.42) if i == coin_line else color.lerp(Color.WHITE, 0.5)
		_line(lines[i], body_px, origin, tint, a, outline, ring)
		if line_has_coin[i] == 1:
			# A moeda depois do texto, mesma receita do build_call_plaque: a
			# Press Start 2P desenha o glifo na parte de cima da caixa da linha,
			# então -0.12*body_h desce a moeda pro miolo visual.
			var coin_rect := Rect2(
				Vector2(origin.x + text_widths[i] + coin_gap, y + (body_h - coin_sz) * 0.5 - body_h * 0.12),
				Vector2(coin_sz, coin_sz))
			draw_texture_rect(BuildCallPlaque.COIN, coin_rect, false, Color(1.0, 1.0, 1.0, a))
		y += body_h


## Largura da caixinha do cronômetro (0 desligado) — entra na conta do clamp.
func _stage_timer_width(box: Rect2, pad: float) -> float:
	if not TUNING.combat_timer_enabled or coach == null or not coach.stage_shows_timer():
		return 0.0
	var text: String = str(maxi(0, int(ceil(coach.combat_stage_left()))))
	return maxf(NameplateText.measure(text, TUNING.call_timer_size) + pad * 2.0, box.size.y)


## O MESMO cronômetro da preparação, agora contando a etapa da aula (pedido do
## usuário: "coloca ao lado ali o cronômetro regressivo, ficou muito bom").
func _draw_stage_timer(box: Rect2, color: Color, breath: float, pad: float) -> void:
	if not TUNING.combat_timer_enabled or coach == null or not coach.stage_shows_timer():
		return
	var left: float = coach.combat_stage_left()
	var text: String = str(maxi(0, int(ceil(left))))
	var px: int = TUNING.call_timer_size
	var font := GameLogo.pixel_font()
	var w: float = NameplateText.measure(text, px)
	var h: float = font.get_height(px)
	var tbox := Rect2(
		Vector2(box.position.x + box.size.x + TUNING.call_timer_gap, box.position.y),
		Vector2(_stage_timer_width(box, pad), box.size.y))
	var tint: Color = Color(1.0, 0.72, 0.3) if left <= TUNING.combat_timer_warn_at else color
	CoachChrome.draw_plaque(self, tbox, tint, _amount)
	CoachChrome.draw_corners(self, tbox, tint, _amount, breath)
	var ink := tint.lerp(Color.WHITE, 0.85)
	ink.a = _amount
	var outline := Color(0.0, 0.0, 0.0, 0.9 * _amount)
	var origin := Vector2(tbox.get_center().x - w * 0.5, tbox.get_center().y - h * 0.5)
	NameplateText.draw(self, text, px, origin, outline, 0.0, 0.0, 0.0, 0.0, TUNING.call_text_ring)
	NameplateText.draw(self, text, px, origin, ink)

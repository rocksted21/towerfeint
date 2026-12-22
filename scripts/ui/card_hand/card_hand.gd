extends Control
## card_hand.gd — AS CARTAS (2026-09-28/29). Playtest: o amigo demorou a entender
## que era pra tocar nas torres pra atacar/defender. Agora são cartas inteiras
## estilo Arena embaixo de cada NÚCLEO (os heróis moram no vão da Forja), com o
## custo dentro; UM toque usa (o ATAQUE ainda pede a torre). Os botões e o toque
## na torre ficaram DORMENTES. ver docs/notas/ui__card_hand__card_hand.md

const TUNING = preload("res://tuning/card_hand_tuning.tres")
const ASSAULT = preload("res://tuning/tower_assault_tuning.tres")
const SKILL = preload("res://tuning/hero_skill_tuning.tres")
const CardView = preload("res://scripts/ui/card_hand/card_view.gd")
## O ULT no fim da barra de mana (10-03): uma carta pequena colada no quadro do herói.
const UltSeal = preload("res://scripts/ui/card_hand/ult_seal.gd")
const Sabotage = preload("res://scripts/towers/tower_sabotage.gd")
const RomperBar = preload("res://scripts/ui/card_hand/romper_bar.gd")
const Rules = preload("res://scripts/ui/card_hand/card_rules.gd")
const Marks = preload("res://scripts/ui/card_hand/card_target_marks.gd")
const LanePick = preload("res://scripts/ui/card_hand/card_lane_pick.gd")
const SideHud = preload("res://scripts/ui/side_resources_hud.gd")
const HOME_TASK = preload("res://tuning/hero_home_task_tuning.tres")
const NONE := Vector2i(-1, -1)

var game: Node2D
## O botão de SKILL antigo, escondido: é ele que guarda a recarga (ver hero_skill_button.gd).
var skill_button = null
var _cards := {}
var _order: Array = []
var _state := {}
var _pos := {}
var _jump_ms := {}
## ATAQUE/SABOTAGEM escolhida esperando a torre ("" = nenhum).
var _selected := ""
var _marks: Control = null
## ULTIMATE escolhido esperando a lane (card_lane_pick.gd).
var _lane_pick: Control = null
## Torre evoluindo do rival cuja barra de vida a barra do ROMPER cobre (NONE = nenhuma).
var _covered := NONE
## Torre sua onde a carta DEFESA mora agora (relida a 20 Hz; NONE = sem ataque vindo).
var _guard_at := NONE
var _refresh := UiRefresh.new()
var _last_ms := 0
## O painel lateral (onde fica o topo livre dos cantos), guardado pra não buscar por quadro.
var _side = null
## O rival está EXPOSTO (meditando preso)? Relido no portão de 20 Hz; o ATAQUE pulsa/brilha.
var _rival_exposed := false
var _clock := 0.0


static func on() -> bool:
	return bool(TUNING.enabled)


## A mão está de pé nesta partida? (Só nasce com o anel no tabuleiro, ver board_ring.gd.)
static func live(host: Node2D) -> bool:
	return host != null and host.board_ring != null and host.board_ring.card_hand != null


## A carta `id` tem lugar? (Fora das listas, o verbo segue no jeito antigo.)
static func placed(id: String) -> bool:
	return id in left_ids() or id in right_ids() or id in site_ids() or top_card(id) or id in plate_ids()


## +MANA/+OURO (10-01): cartas dos cantos de cima, onde morava o ouro/mana.
static func top_left_ids() -> PackedStringArray:
	if not bool(HOME_TASK.enabled):
		return PackedStringArray()
	return _ids(TUNING.get("top_left_cards"), PackedStringArray(["meditate"]))


static func top_right_ids() -> PackedStringArray:
	if not bool(HOME_TASK.enabled):
		return PackedStringArray()
	return _ids(TUNING.get("top_right_cards"), PackedStringArray(["mine"]))


static func top_card(id: String) -> bool:
	return id in top_left_ids() or id in top_right_ids()


## As listas do .tres com rede: editor aberto com o recurso velho em cache lê null.
static func left_ids() -> PackedStringArray:
	return _ids(TUNING.get("left_cards"), PackedStringArray(["attack", "sabotage"]))


static func right_ids() -> PackedStringArray:
	return _ids(TUNING.get("right_cards"), PackedStringArray(["ultimate", "skill"]))


## Cartas que moram no QUADRO DO HERÓI (o ULT, 10-03) em vez de na coluna.
static func plate_ids() -> PackedStringArray:
	return _ids(TUNING.get("plate_cards"), PackedStringArray())


static func site_ids() -> PackedStringArray:
	return _ids(TUNING.get("site_cards"), PackedStringArray(["interrupt", "defend"]))


static func _ids(value: Variant, fallback: PackedStringArray) -> PackedStringArray:
	return value if value is PackedStringArray else fallback


## A mão está de pé E a carta `id` é dela: a pergunta dos botões/toques que dormem.
static func owns(host: Node2D, id: String) -> bool:
	return live(host) and placed(id)


static func build(host: Node2D, skill_btn) -> Control:
	var hand = new()
	hand.name = "CardHand"
	hand.game = host
	hand.skill_button = skill_btn
	hand.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host.hud.add_child(hand)
	hand._marks = Marks.new()
	hand._marks.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hand.add_child(hand._marks)
	hand._lane_pick = LanePick.new()
	hand._lane_pick.game = host
	hand._lane_pick.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hand._lane_pick.visible = false
	hand.add_child(hand._lane_pick)
	hand._last_ms = Time.get_ticks_msec()
	return hand


## A carta `id` na tela (a placa "SKILL PRONTA" mira nela). null = não está na mão.
func card(id: String) -> Control:
	return _cards.get(id) as Control


func selected() -> String:
	return _selected


## Quanto o OURO do quadro anda pra direita pra dar lugar ao selo do ULT (px de tela; 0 = sem selo).
func plate_reserve() -> float:
	var seal = _cards.get("ultimate")
	if not (seal is UltSeal) or not seal.visible or not visible:
		return 0.0
	return seal.full_size.x + float(TUNING.ult_seal_gap)


## A barra de vida desta torre está coberta pela barra do ROMPER? (a camada de vida pula ela)
func covers_cell(cell: Vector2i) -> bool:
	return _covered != NONE and _covered == cell


# Relógio de PAREDE: pausa dramática (time_scale 0) não congela a mão.
func _process(_delta: float) -> void:
	var now: int = Time.get_ticks_msec()
	var dt: float = clampf(float(now - _last_ms) / 1000.0, 0.0, 0.1)
	_last_ms = now
	_clock += dt
	if _refresh.due():
		_evaluate()
	if visible:
		_animate(dt, now)


func _evaluate() -> void:
	var hus = game.hero_ultimate_system
	visible = not game.game_over and (hus == null or not hus.in_preparation())
	if not visible:
		_select("")
		_covered = NONE
		return
	var ids: Array = []
	for id in Rules.ids(game, skill_button):
		if placed(id):
			ids.append(id)
	if ids != _order:
		_sync_cards(ids)
	var now: int = Time.get_ticks_msec()
	var team: String = game._local_build_team()
	var rival: String = "red" if team == "blue" else "blue"
	# SEM DEFESA (10-03): só pulsa se sair AGORA ainda pega alguma torre antes da DEFESA dele.
	_rival_exposed = game.hero_home_task != null and game.hero_home_task.locked(rival, true) \
		and (game.hero_home_task.open == null or game.hero_home_task.open.any(rival))
	# Mana com a fração (o pip enchendo aparece igual ao painel, 09-29).
	var mana_now: float = snappedf(game.hero_mana.value(team), 0.05) if game.hero_mana != null else 0.0
	for id in _order:
		var st: Dictionary = Rules.state(game, id, skill_button)
		if bool(st.usable) and not bool(_state.get(id, {}).get("usable", false)):
			_jump_ms[id] = now
		_state[id] = st
		var view = _cards[id]
		# Carta da obra: só existe na tela enquanto o rival tem obra (ROMPER: toda obra).
		if id in site_ids():
			var show: bool = bool(st.get("show", false))
			if not show and view.visible:
				_pos.erase(id)
			view.visible = show
		view.set_count(str(st.get("count", "")))
		view.set_armed(bool(st.get("armed", false)))
		view.set_have(mana_now)
		if id == "skill":
			view.set_skill_tooltip(game.hero_skills.skill_of(team), game.hero_skills.level(team))
		if st.has("uses"):
			view.set_uses(int(st.uses))
		if id == "ultimate":
			view.set_free_ult(bool(st.get("free", false)))
	if _selected != "" and not bool(_state.get(_selected, {}).get("usable", false)):
		_select("")
	var bar = _cards.get("interrupt")
	_covered = RomperBar.covered_cell(game) if bar is RomperBar and bar.visible else NONE
	_guard_at = Rules.guard_cell(game, team) if _cards.has("defend") and "defend" in site_ids() else NONE
	var rects: Array = []
	if _selected == "attack" or _selected == "sabotage":
		for cell in (Sabotage.targets(game, team) if _selected == "sabotage" else Rules.attack_targets(game, team)):
			rects.append(game.board_ring._tower_rect(cell))
	_marks.set_rects(rects)


## Cria/solta as cartas pra casar com `ids` (o ULTIMATE sai quando é gasto).
func _sync_cards(ids: Array) -> void:
	for id in _cards.keys():
		if not (id in ids):
			_cards[id].queue_free()
			_cards.erase(id)
			_state.erase(id)
			_pos.erase(id)
			if _selected == id:
				_select("")
	for id in ids:
		if not _cards.has(id):
			_cards[id] = _make(id)
	_order = ids.duplicate()
	move_child(_marks, 0)
	move_child(_lane_pick, 0)


func _make(id: String) -> Control:
	var team: String = game._local_build_team()
	# O ROMPER na obra é a BARRA (romper_bar.gd); o resto é carta.
	var view = RomperBar.new() if id == "interrupt" and id in site_ids() else (UltSeal.new() if id in plate_ids() else CardView.new())
	if top_card(id):
		view.px = TUNING.top_card_pixels
	elif id in plate_ids():
		view.px = TUNING.ult_seal_pixels
	elif id == "defend" and id in site_ids():
		view.px = TUNING.defend_site_pixels
	match id:
		"meditate":
			view.setup(id, TUNING.meditate_name, TUNING.meditate_color, _tex(str(TUNING.meditate_icon)), 0)
			var med_gold: Variant = HOME_TASK.get("meditate_gold_cost")
			view.gold_cost = int(med_gold) if med_gold != null else 0
			view.set_note(str(TUNING.meditate_note))
		"mine":
			var mine_cost: int = int(HOME_TASK.get("mine_mana_cost")) if HOME_TASK.get("mine_mana_cost") != null else 0
			view.setup(id, TUNING.mine_name, TUNING.mine_color, _tex(str(TUNING.mine_icon)), mine_cost)
			if mine_cost <= 0:
				view.set_note("+%d" % int(HOME_TASK.mine_gold))
		"attack":
			view.setup(id, TUNING.attack_name, TUNING.attack_color, _tex(str(ASSAULT.attack_icon)), int(ASSAULT.attack_cost))
		"defend":
			view.setup(id, TUNING.defend_name, TUNING.defend_color, _tex(str(ASSAULT.shield_icon)), int(ASSAULT.shield_cost))
		"sabotage":
			view.setup(id, TUNING.sabotage_name, TUNING.sabotage_color, _tex(Sabotage.icon_path()), Sabotage.cost())
		"interrupt":
			view.setup(id, TUNING.interrupt_name, TUNING.interrupt_color, _tex(str(game.ACTION_ICONS.get("interrupt", ""))), int(game.hero_mana.tuning.interrupt_cost))
		"skill":
			var skill: String = game.hero_skills.skill_of(team)
			view.setup(id, str(TUNING.skill_names.get(skill, "SKILL")), TUNING.skill_color, _tex(SKILL.icon_for(skill)), game.hero_skills.mana_cost())
		"ultimate":
			var hus = game.hero_ultimate_system
			var hero: String = game._hero_id_for_team(team)
			var bust := "res://ui/retratos/%s_busto.png" % hero
			var art: Texture2D = _tex(bust) if ResourceLoader.exists(bust) else _tex(hus.button_icon(team))
			# Com preço em mana (09-29) a carta mostra os pips; sem ele, o "1/1" de sempre.
			view.setup(id, hus.button_label(team), TUNING.ultimate_color, art, hus.mana_cost() if hus.mana_cost() > 0 else -1)
	view.pressed.connect(_on_card.bind(id))
	add_child(view)
	return view


static func _tex(path: String) -> Texture2D:
	if path == "" or not ResourceLoader.exists(path):
		return null
	return load(path) as Texture2D


## Onde a carta `id` mora: empilhada de baixo pra cima embaixo do núcleo do lado dela.
func _target(id: String, view_size: Vector2) -> Vector2:
	var full: Vector2 = _cards[id].full_size
	if id in site_ids():
		return _site_target(id, view_size, full)
	if top_card(id):
		return _top_target(id, view_size, full)
	if id in plate_ids():
		return _plate_target(id, view_size, full)
	var left: bool = id in left_ids()
	var list: Array = []
	for other in (left_ids() if left else right_ids()):
		if _cards.has(other):
			list.append(other)
	var from_bottom: int = list.size() - 1 - list.find(id)
	var x: float = float(TUNING.side_margin) if left else view_size.x - float(TUNING.side_margin) - full.x
	if id == _selected:
		x += float(TUNING.selected_nudge) if left else -float(TUNING.selected_nudge)
	var y: float = view_size.y - float(TUNING.bottom_margin) - full.y - float(from_bottom) * (full.y + float(TUNING.gap))
	return Vector2(x, y)


## +MANA/+OURO: no canto de cima, embaixo da engrenagem (esq.) / do 2x (dir.), alinhada com a VIDA.
func _top_target(id: String, view_size: Vector2, full: Vector2) -> Vector2:
	var left: bool = id in top_left_ids()
	if _side == null or not is_instance_valid(_side):
		_side = game.hud.get_node_or_null("SideResourcesHUD") if game.hud != null else null
	var side = _side
	var y: float = float(side.corner_tops.get("left" if left else "right", 8.0)) if side != null else 8.0
	var margin: float = float(SideHud.TUNING.edge_margin)
	return Vector2(margin if left else view_size.x - margin - full.x, y)


## O selo do ULT no fim da barra de mana do quadro. Sem quadro: em cima da coluna da direita.
func _plate_target(id: String, view_size: Vector2, full: Vector2) -> Vector2:
	var at: Vector2 = UltSeal.screen_target(game, full)
	if at.is_finite():
		return Vector2(clampf(at.x, 4.0, view_size.x - full.x - 4.0), clampf(at.y, 4.0, view_size.y - full.y - 4.0))
	var stacked: float = 0.0
	for other in right_ids():
		if _cards.has(other) and other != id:
			stacked += _cards[other].full_size.y + float(TUNING.gap)
	return Vector2(view_size.x - float(TUNING.side_margin) - full.x, view_size.y - float(TUNING.bottom_margin) - stacked - full.y)


## Na obra do rival: a barra do ROMPER centrada onde a barra de vida mora (a carta
## antiga pendurava em cima da obra e tampava o tile). Sempre dentro da tela.
func _site_target(id: String, view_size: Vector2, full: Vector2) -> Vector2:
	if id == "defend":
		return _defend_target(view_size, full)
	var center: Vector2 = RomperBar.screen_center(game)
	if not center.is_finite():
		return _pos.get(id, Vector2.ZERO)
	var at: Vector2 = center - full * 0.5 + TUNING.site_bar_nudge
	return Vector2(clampf(at.x, 4.0, view_size.x - full.x - 4.0), clampf(at.y, 4.0, view_size.y - full.y - 4.0))


## DEFESA NA TORRE (10-03): do lado da torre atacada, pra fora (rumo à borda) ou pra dentro
## (`defend_site_outward`); vira de lado se não couber. ver docs/notas/ui__card_hand__card_hand.md#defesa-na-torre
func _defend_target(view_size: Vector2, full: Vector2) -> Vector2:
	var cell: Vector2i = _guard_at
	if cell == NONE:
		return _pos.get("defend", Vector2.ZERO)
	var box: Rect2 = game.board_ring._tower_rect(cell)
	var gap: float = float(TUNING.defend_site_gap)
	var left_x: float = box.position.x - gap - full.x
	var right_x: float = box.end.x + gap
	var go_left: bool = (box.get_center().x < view_size.x * 0.5) == bool(TUNING.defend_site_outward)
	var x: float = left_x if go_left else right_x
	if x < 4.0 or x + full.x > view_size.x - 4.0:
		x = right_x if go_left else left_x
	var at: Vector2 = Vector2(x, box.get_center().y - full.y * 0.5) + TUNING.defend_site_nudge
	return Vector2(clampf(at.x, 4.0, view_size.x - full.x - 4.0), clampf(at.y, 4.0, view_size.y - full.y - 4.0)).round()


func _animate(dt: float, now: int) -> void:
	var view_size: Vector2 = game.get_viewport_rect().size
	var settle: float = 1.0 - exp(-float(TUNING.settle_speed) * dt)
	for i in _order.size():
		var id: String = _order[i]
		var view = _cards[id]
		if not view.visible:
			continue
		var goal: Vector2 = _target(id, view_size)
		var next: Vector2 = (_pos.get(id, goal) as Vector2).lerp(goal, settle)
		# A barra da obra e o selo do ULT ficam colados no tabuleiro (sem correr atrás dele).
		_pos[id] = goal if next.distance_to(goal) < 0.75 or id in site_ids() or id in plate_ids() else next
		var usable: bool = bool(_state.get(id, {}).get("usable", false))
		# ARMADA conta como escolhida: acesa, brilho cheio, sem respirar.
		# Meditando/minerando também: acesa e parada, contando os segundos.
		var chosen: bool = id == _selected or bool(_state.get(id, {}).get("armed", false)) \
			or bool(_state.get(id, {}).get("running", false))
		var hop := 0.0
		if _jump_ms.has(id):
			var t: float = float(now - int(_jump_ms[id])) / 1000.0 / maxf(float(TUNING.jump_seconds), 0.01)
			if t < 1.0:
				hop = sin(PI * t) * float(TUNING.jump_px)
			else:
				_jump_ms.erase(id)
		view.position = (_pos[id] as Vector2 - Vector2(0.0, hop)).round()
		# Apagada: cinza com os pips acesos (rascunho 09-29) ou o escurecido antigo.
		if bool(TUNING.dim_grey):
			view.modulate = Color.WHITE
			view.set_dim(not (usable or chosen))
		else:
			view.modulate = Color.WHITE if usable or chosen else TUNING.dim_color
			view.set_dim(false)
		# RIVAL EXPOSTO (+MANA): o ATAQUE pulsa forte, rápido e brilha — "bate agora".
		var hype: bool = (id == "attack" or id == "sabotage") and usable and not chosen and _rival_exposed
		var speed: float = float(TUNING.exposed_pulse_speed) if hype else 1.0
		var wave: float = 0.5 + 0.5 * sin(TAU * float(TUNING.pulse_hz) * speed * _clock + float(i) * 0.7)
		view.glow.visible = usable or chosen
		view.glow.modulate.a = 1.0 if chosen or hype else lerpf(float(TUNING.glow_min), float(TUNING.glow_max), wave)
		var breath: float = float(TUNING.pulse_scale) * wave * (float(TUNING.exposed_pulse_mult) if hype else 1.0) if usable and not chosen else 0.0
		if hype:
			var flash: float = 1.0 + float(TUNING.exposed_flash) * wave
			view.modulate = Color(flash, flash, flash, 1.0)
		view.scale = Vector2.ONE * (1.0 + breath)
	if (_selected == "attack" or _selected == "sabotage") and _cards.has(_selected):
		_marks.modulate.a = 0.55 + 0.45 * (0.5 + 0.5 * sin(TAU * 2.0 * _clock))
		_marks.flow(Rect2(_cards[_selected].position, _cards[_selected].full_size), dt)
	if _selected in ["ultimate", "skill"] and _cards.has(_selected):
		_lane_pick.flow(Rect2(_cards[_selected].position, _cards[_selected].full_size), dt)


## UM toque usa. O ATAQUE escolhe e espera a torre (tocar de novo guarda).
func _on_card(id: String) -> void:
	var team: String = game._local_build_team()
	if game.board_ring != null:
		game.board_ring.close()
	if id == _selected:
		_select("")
		AudioManager.play_ui("Clique")
		return
	_select("")
	var st: Dictionary = _state.get(id, Rules.state(game, id, skill_button))
	if not bool(st.get("usable", false)):
		_refuse(id, st, team)
		return
	match id:
		"attack", "sabotage":
			_action_hint_clicked("attack")
			_select(id)
			AudioManager.play_ui("Clique")
		"defend":
			_action_hint_clicked("defend")
			var cell: Vector2i = Rules.defend_cell(game, team)
			if cell != NONE:
				game.board_ring._raise_shield(cell)
		"interrupt":
			game.order_planning._interrupt_now()
		"skill":
			if LanePick.wanted(game, team, true):
				_select("skill")
				AudioManager.play_ui("Clique")
			else:
				skill_button.press()
		"ultimate":
			# A LANE (09-29): com escolha de verdade a carta sai e espera o toque na lane.
			if LanePick.wanted(game, team):
				_select("ultimate")
				AudioManager.play_ui("Clique")
			else:
				game.hero_ultimate_system._try_ultimate()
		"meditate", "mine":
			if game.hero_home_task.request(team, id):
				AudioManager.play_ui("Sucesso")
	_refresh = UiRefresh.new()


func _action_hint_clicked(verb: String) -> void:
	if game.hud == null:
		return
	var hints = game.hud.get_node_or_null("ActionHints")
	if hints != null:
		hints.action_clicked(verb)


## Apagada: falta de mana treme o painel; o resto só diz "não" (a skill diz o porquê).
func _refuse(id: String, st: Dictionary, team: String) -> void:
	# +MANA PRESO (10-01): qualquer outra carta = "Erro" + o MEDITANDO treme (ver hero_home_task_fx.gd).
	var task = game.hero_home_task
	if id != "meditate" and task != null and task.locked(team, id == "defend"):
		task.refuse_tap(team)
		AudioManager.play_ui("Erro")
		return
	if bool(st.get("short_mana", false)):
		SideHud.refuse_mana(game, team, int(st.get("cost", 0)))
	elif bool(st.get("short_gold", false)):
		SideHud.refuse_gold(game, team, int(st.get("missing_gold", 0)))
	elif id == "skill":
		skill_button.press()
	elif bool(st.get("needs_tower", false)):
		# +MANA sem torre (10-02): avisa em cima do herói por que não dá.
		game.ritual_contest._show_floating_alert(str(HOME_TASK.no_tower_text), game.GOLD, game._hero_cell(team))
		AudioManager.play_ui("Erro")
	elif bool(st.get("running", false)):
		AudioManager.play_ui("Clique")  # já meditando/minerando: não é erro
	elif id == "ultimate" and game.match_ui.ultimate_lock_notice != null \
			and game.match_ui.ultimate_lock_notice.show_at(_cards[id].get_global_rect()):
		return
	else:
		AudioManager.play_ui("Erro")


func _select(id: String) -> void:
	if id == _selected:
		return
	_selected = id
	if id == "":
		_marks.set_rects([])
		_marks.source = Rect2()
	if id == "ultimate" and _cards.has("ultimate"):
		_lane_pick.open(_cards["ultimate"].art)
	elif id == "skill" and _cards.has("skill"):
		_lane_pick.open(_cards["skill"].art, true, _cards["skill"].tooltip_text)
	else:
		_lane_pick.close()
	_refresh = UiRefresh.new()


## Toque no tabuleiro com o ATAQUE escolhido: torre do rival = ataca; fora = guarda a
## carta. true = a mão ficou com o toque. ver docs/notas/ui__card_hand__card_hand.md#alvo
func board_tap(screen: Vector2) -> bool:
	if _selected in ["ultimate", "skill"]:
		return _lane_tap(screen)
	if _selected != "attack" and _selected != "sabotage":
		return _obra_tap(screen) or _guard_tap(screen)
	var sabotage: bool = _selected == "sabotage"
	_select("")
	var team: String = game._local_build_team()
	var world: Vector2 = game.get_global_transform_with_canvas().affine_inverse() * screen
	var raw: Vector2i = game._world_to_cell(world)
	var cell: Vector2i = game._resolve_cell(raw) if game._valid_cell(raw) else NONE
	var targets: Array = Sabotage.targets(game, team) if sabotage else Rules.attack_targets(game, team)
	if cell != NONE and cell in targets and game.tower_assault.can_afford(team, sabotage):
		game.board_ring._seal_assault(cell, sabotage)
		AudioManager.play_ui("Sucesso")
	else:
		AudioManager.play_ui("Clique")
	return true


## Toque com o ULTIMATE escolhido: dentro de uma lane solta o golpe nela; fora guarda
## a carta. ver docs/notas/ui__card_hand__card_lane_pick.md#toque
func _lane_tap(screen: Vector2) -> bool:
	var band: float = _lane_pick.band_at(screen)
	var action := _selected
	_select("")
	if is_nan(band):
		AudioManager.play_ui("Clique")
	elif action == "skill":
		skill_button.press(band)
	else:
		game.hero_ultimate_system._try_ultimate(band)
	return true


## Toque na SUA torre atacada com a DEFESA à vista: o mesmo toque da carta (defende, ou treme a mana).
func _guard_tap(screen: Vector2) -> bool:
	var view = _cards.get("defend")
	if view == null or not ("defend" in site_ids()) or not view.is_visible_in_tree():
		return false
	var cell: Vector2i = _guard_at
	if cell == NONE or not game.board_ring._tower_rect(cell).has_point(screen):
		return false
	_on_card("defend")
	return true


## Toque na OBRA do rival com a barra do ROMPER à vista: o mesmo toque da barra (rompe,
## ou treme o painel de mana sem mana). Desligado em `site_bar_taps_obra`.
func _obra_tap(screen: Vector2) -> bool:
	var bar = _cards.get("interrupt")
	if not bool(TUNING.site_bar_taps_obra) or not (bar is RomperBar) or not bar.is_visible_in_tree():
		return false
	if not RomperBar.hits_obra(game, screen):
		return false
	_on_card("interrupt")
	return true

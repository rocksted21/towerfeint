extends RefCounted
## hero_prepare.gd — PREPARAR (2026-09-24): em vez de sair pro campo, o herói
## gasta a vez NA BASE, mexendo o caldeirão. Três preparos — AFIAR (+1 pip da
## recarga do INTERROMPER), RECRUTAR (+tropa na leva seguinte), GUARDAR (juros no ouro) —
## que caem na CONCLUSÃO da virada seguinte, igual torre. Não é ritual: nada
## pra INTERROMPER morder. O rival vê o caldeirão fervendo, nunca O QUÊ.
## ver docs/notas/heroes__base__hero_prepare.md#cabecalho
const TUNING = preload("res://tuning/hero_base_tuning.tres")
const HeroBase = preload("res://scripts/heroes/base/hero_base.gd")
const CauldronScript = preload("res://scripts/heroes/base/hero_base_cauldron.gd")
const NoticeScript = preload("res://scripts/heroes/base/hero_prepare_notice.gd")

## Os preparos, na ordem do anel.
const RECIPES := ["sharpen", "recruit", "save"]
## O id da ação armada é "prepare_" + preparo (é o que viaja no clique GUARDADO
## e na intenção online, ver OrderPlanning._select_action / NetMatch).
const ACTION_PREFIX := "prepare_"
## O que aparece pro jogador quando o preparo cai (só pra quem preparou).
const DONE_TEXT := {"sharpen": "+%d RECARGA", "recruit": "+%d TROPA", "save": "+%d OURO"}

var game: Node2D
## time -> nó do caldeirão (só existe com a base ligada).
var _cauldrons := {}
## A caixinha ao lado do herói (só do time local).
var _notice = null


func _init(match_node: Node2D) -> void:
	game = match_node


func on() -> bool:
	return HeroBase.on() and bool(TUNING.cauldron_enabled)


## CALDEIRÃO +OURO (2026-09-26): um preparo só, com barra, que nada anula.
## ver docs/notas/heroes__base__hero_prepare.md#ouro-fixo
func timed() -> bool:
	return int(TUNING.fixed_gold) > 0


## Os preparos que o anel oferece agora.
func recipes() -> Array:
	return ["save"] if timed() else RECIPES


static func is_prepare_action(action: String) -> bool:
	return action.begins_with(ACTION_PREFIX) and RECIPES.has(action.trim_prefix(ACTION_PREFIX))


static func recipe_of(action: String) -> String:
	return action.trim_prefix(ACTION_PREFIX)


func cost(recipe: String) -> int:
	match recipe:
		"sharpen": return TUNING.sharpen_cost
		"recruit": return TUNING.recruit_cost
		"save": return TUNING.save_cost
	return 0


## A ordem que o herói de `team` executa. O alvo é a casa (ele prepara de lá).
func order_for(team: String, recipe: String) -> Dictionary:
	return {"type": "prepare", "recipe": recipe, "target": HeroBase.home_cell(game, team), "cost": cost(recipe)}


## Juros que o GUARDAR renderia com o ouro de agora.
func save_amount(team: String) -> int:
	if timed():
		return int(TUNING.fixed_gold)
	var gold: int = GoldLedger.gold_of(game, team)
	return clampi(floori(float(gold) * TUNING.save_rate), 0, maxi(TUNING.save_cap, 0))


## Vale a pena agora? (O anel apaga o que não faria nada.)
func available(team: String, recipe: String) -> bool:
	if not on() or game.game_over:
		return false
	# Turno Zero: a abertura tem regra própria (1ª torre instantânea).
	if game.turn_zero_system != null and game.turn_zero_system.holding_time():
		return false
	if timed():
		return recipe == "save" and not brewing(team)
	match recipe:
		"sharpen":
			var ammo = game.interrupt_charges
			return TUNING.sharpen_pips > 0 and ammo != null and ammo.tuning.enabled and not ammo.at_max(team)
		"recruit":
			return TUNING.recruit_count > 0
		"save":
			return save_amount(team) > 0
	return false


## O número do anel: o que o preparo dá.
func preview(team: String, recipe: String) -> String:
	match recipe:
		"sharpen": return "+%d" % TUNING.sharpen_pips
		"recruit": return "+%d" % TUNING.recruit_count
		"save": return "+%d" % save_amount(team)
	return ""


## ─────────────────────────── EXECUÇÃO (host) ───────────────────────────

## RitualOrders.begin_order: o herói volta pra casa (se já está, chega na hora).
func begin(_order: Dictionary, team: String) -> bool:
	var home: Vector2i = HeroBase.home_cell(game, team)
	game.ritual_orders.set_path(team, game._manhattan_path(game._hero_cell(team), home))
	return true


## RitualOrders.finish_order: chegou em casa, o preparo vai pro fogo.
func arrive(team: String, order: Dictionary) -> void:
	game.hero_prepare_state[team] = {"recipe": str(order.get("recipe", "")), "beat": int(game.beat)}
	if timed():
		game.hero_prepare_state[team]["left"] = float(TUNING.brew_seconds)
	game.status = "%s está preparando algo na base." % game._team_name(team)
	sync_visuals()


## BeatCycle.conclude_beat, ANTES da renda (o GUARDAR rende sobre o que ficou
## guardado, não sobre a renda nova). Só o preparo de uma virada anterior cai.
func on_conclusion() -> void:
	var changed := false
	for team in ["blue", "red"]:
		var state: Dictionary = game.hero_prepare_state.get(team, {})
		if state.is_empty() or int(state.get("beat", 0)) >= int(game.beat):
			continue
		# Com barra quem paga é o tempo (ver tick), não a virada.
		if state.has("left"):
			continue
		var amount: int = _apply(team, str(state.get("recipe", "")))
		game.hero_prepare_state.erase(team)
		changed = true
		if team == game._local_build_team():
			_show_done(team, str(state.get("recipe", "")), amount)
	if changed:
		sync_visuals()


## HOST, todo quadro de simulação com o mundo andando (MatchLoop). A barra corre
## mesmo com o herói fora de casa: começou, paga.
func tick(delta: float) -> void:
	if not on() or delta <= 0.0:
		return
	for team in ["blue", "red"]:
		var state: Dictionary = game.hero_prepare_state.get(team, {})
		if not state.has("left"):
			continue
		var left: float = float(state.left) - delta
		if left > 0.0:
			state.left = left
			_set_bar(team, progress(team))
			continue
		var recipe := str(state.get("recipe", ""))
		var amount: int = _apply(team, recipe)
		game.hero_prepare_state.erase(team)
		if team == game._local_build_team():
			_show_done(team, recipe, amount)
		sync_visuals()


## 0..1 da barra do caldeirão; -1 sem barra.
func progress(team: String) -> float:
	var state: Dictionary = game.hero_prepare_state.get(team, {})
	if not state.has("left"):
		return -1.0
	return clampf(1.0 - float(state.left) / maxf(float(TUNING.brew_seconds), 0.1), 0.0, 1.0)


func _set_bar(team: String, ratio: float) -> void:
	var node = _cauldrons.get(team)
	if node != null and is_instance_valid(node):
		node.set_progress(ratio)


func _apply(team: String, recipe: String) -> int:
	match recipe:
		"sharpen":
			if game.interrupt_charges != null:
				game.interrupt_charges.advance_recharge(team, TUNING.sharpen_pips)
			return TUNING.sharpen_pips
		"recruit":
			_queue_recruits(team)
			return TUNING.recruit_count
		"save":
			var interest: int = save_amount(team)
			if team == "blue":
				game.blue_gold += interest
			else:
				game.red_gold += interest
			return interest
	return 0


## A tropa extra sai DA BASE e espera a leva (a fila não anda na janela).
func _queue_recruits(team: String) -> void:
	var troop_type := str(game.HERO_TROOP_ROSTER.get(team, {}).get(TUNING.recruit_slot, "skeleton"))
	var lane: int = int(game.FIELD_LANE) if game.wide_central_lane else int(game.troop_lanes[0])
	var band: float = -1.0
	if game.wide_central_lane:
		band = MarchBand.band_for_any_row(game, HeroBase.home_cell(game, team).y)
	var spawn_x: float = 0.25 if team == "blue" else float(game.COLS) - 1.25
	for i in TUNING.recruit_count:
		game.troop_system._queue_troop_spawn(team, lane, spawn_x, troop_type, TUNING.recruit_level, float(i) * 0.8, band)


func _show_done(team: String, recipe: String, amount: int) -> void:
	if amount <= 0 or not DONE_TEXT.has(recipe):
		return
	var color: Color = game.BLUE if team == "blue" else game.RED
	game.ritual_contest._show_floating_alert(str(DONE_TEXT[recipe]) % amount, color, HeroBase.cauldron_cell(game, team))


## ─────────────────────────── LEITURA ───────────────────────────

## Tem preparo no fogo? (Os dois lados sabem que tem; só o dono sabe o quê.)
func brewing(team: String) -> bool:
	return not game.hero_prepare_state.get(team, {}).is_empty()


## O herói está em casa mexendo o caldeirão agora? (Pose do renderer.)
func stirring(team: String) -> bool:
	if not on() or not brewing(team):
		return false
	return game._hero_cell(team) == HeroBase.home_cell(game, team)


## Do fim de MatchUIHud._update_ui: a caixinha do preparo no fogo, só do
## jogador local (o texto some no quadro em que o preparo cai).
func tick_notice() -> void:
	if not on():
		return
	if _notice == null:
		_notice = NoticeScript.new(game)
	_notice.tick(notice_text(game._local_build_team()))


## "+1 TROPA PROX. TURNO" — o que o preparo no fogo vai dar. "" sem preparo.
func notice_text(team: String) -> String:
	# +OURO com barra: a barra já conta a história, a caixinha seria texto a mais.
	if timed():
		return ""
	var recipe := str(game.hero_prepare_state.get(team, {}).get("recipe", ""))
	match recipe:
		"sharpen": return TUNING.notice_sharpen % TUNING.sharpen_pips
		"recruit": return TUNING.notice_recruit % TUNING.recruit_count
		"save": return TUNING.notice_save % save_amount(team)
	return ""


## O anel da base abriu/fechou: a panela do time pulsa enquanto ele está aberto.
func highlight_cauldron(team: String, on: bool) -> void:
	var node = _cauldrons.get(team)
	if node != null and is_instance_valid(node):
		node.set_highlight(on, TUNING.highlight_strength, TUNING.highlight_seconds)


## A panela deste time (o renderer vira o herói pra ela).
func cauldron_cell(team: String) -> Vector2i:
	return HeroBase.cauldron_cell(game, team)


## ─────────────────────────── VISUAL ───────────────────────────

## Cria os caldeirões (1x) e liga/desliga as bolhas. Chamada quando o estado
## muda — nunca por quadro.
func sync_visuals() -> void:
	if not on() or not game.is_inside_tree():
		return
	for team in ["blue", "red"]:
		var node = _cauldrons.get(team)
		if node == null or not is_instance_valid(node):
			node = CauldronScript.new()
			node.name = "BaseCauldron_" + team
			# Mesma camada Y-ordenada das torres e tropas: o pé decide quem passa na frente.
			var layer: Node2D = game.troop_body_layer if game.troop_body_layer != null else game
			layer.add_child(node)
			node.setup(TUNING, HeroBase.cauldron_pos(game, team), team == "red")
			_cauldrons[team] = node
		node.set_brewing(brewing(team))
		node.set_progress(progress(team))


## ─────────────────────────── ONLINE ───────────────────────────

## Pro retrato: do HOST (azul) vai só "tem preparo"; do cliente (vermelho), o
## preparo inteiro, que é dele mesmo. O cliente nunca recebe o QUÊ do rival.
func net_state() -> Dictionary:
	var out := {}
	var blue: Dictionary = game.hero_prepare_state.get("blue", {})
	if not blue.is_empty():
		out["blue"] = {"beat": int(blue.get("beat", 0))}
		if blue.has("left"):
			out["blue"]["left"] = snappedf(float(blue.left), 0.1)
	var red: Dictionary = game.hero_prepare_state.get("red", {})
	if not red.is_empty():
		out["red"] = red.duplicate()
	return out


## CLIENTE: aplica o retrato. O preparo DELE sumiu = caiu agora: mostra o aviso
## aqui mesmo (o host não manda o texto flutuante).
func load_net_state(snap: Dictionary) -> void:
	var mine: String = game._local_build_team()
	var before: Dictionary = game.hero_prepare_state.get(mine, {})
	game.hero_prepare_state = snap.duplicate(true)
	if not before.is_empty() and not brewing(mine):
		var recipe := str(before.get("recipe", ""))
		_show_done(mine, recipe, _expected_amount(recipe))
	sync_visuals()
	for team in ["blue", "red"]:
		_set_bar(team, progress(team))


## O que o preparo deu, lido pelo cliente só pra escrever o aviso.
func _expected_amount(recipe: String) -> int:
	if timed() and recipe == "save":
		return int(TUNING.fixed_gold)
	match recipe:
		"sharpen": return TUNING.sharpen_pips
		"recruit": return TUNING.recruit_count
	return 0

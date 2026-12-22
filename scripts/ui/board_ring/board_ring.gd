extends RefCounted
## board_ring.gd — O ANEL NO TABULEIRO (2026-09-24, pedido dele depois de jogar
## Kingdom Rush): toca no chão do seu lado, na sua torre, na Forja ou no seu
## herói e as opções abrem EM VOLTA do toque. A escolha cai nos MESMOS
## caminhos da dock (mira + barra VERDADE/MENTIRA), então regra e online não
## mudam. Desligado em BoardRingTuning.enabled = a dock volta inteira.
## ver docs/notas/ui__board_ring__board_ring.md#cabecalho
const TUNING = preload("res://tuning/board_ring_tuning.tres")
const ViewScript = preload("res://scripts/ui/board_ring/board_ring_view.gd")
const Options = preload("res://scripts/ui/board_ring/board_ring_options.gd")
const DocklessHud = preload("res://scripts/ui/board_ring/dockless_hud.gd")
const Mode = preload("res://scripts/ui/board_ring/board_ring_mode.gd")
const HeroBase = preload("res://scripts/heroes/base/hero_base.gd")
const SkillButton = preload("res://scripts/ui/hero_skill_button.gd")
const InterruptSite = preload("res://scripts/ui/interrupt_on_site.gd")
const InviteScript = preload("res://scripts/ui/board_ring/invite/invite_wave.gd")
const ShieldQueue = preload("res://scripts/ui/board_ring/shield_queue.gd")
const ASSAULT_TUNING = preload("res://tuning/tower_assault_tuning.tres")
const SideHud = preload("res://scripts/ui/side_resources_hud.gd")
const SpecialTowerCap = preload("res://scripts/towers/special_tower_cap.gd")
const MarkedTowerLock = preload("res://scripts/towers/marked_tower_lock.gd")
const CardHand = preload("res://scripts/ui/card_hand/card_hand.gd")

## O toque de verdade e o emulado (mouse<->dedo) chegam juntos: um anel só.
const DEDUPE_MS := 250
const DEDUPE_PX := 30.0

var game: Node2D
var view = null
var _active := false
## Qual anel está aberto: "build", "tower", "capture", "hero", "base" ou "".
var _kind := ""
## A célula servida: a crua do toque (build) ou a âncora da torre.
var _cell := Vector2i(-1, -1)
## Onde o anel nasceu (tela) — o leque do EMOTE abre ali.
var _anchor := Vector2.ZERO
var _last_press_ms := -100000
var _last_press_pos := Vector2(-9999.0, -9999.0)
## De quantos em quantos quadros o anel aberto confere se a mana já paga o ATACAR.
const MANA_CHECK_FRAMES := 5
## A escolha GUARDADA que a marca no chão representa: [tipo, valor].
var _mark_key: Array = []
## O CONVITE DA JANELA (onda saindo do herói, brilho do que o ouro paga, chão
## sem cor) — ver invite/invite_wave.gd. null com o anel desligado.
var invite = null
## BOTÃO DE SKILL acima do ULTIMATE e INTERROMPER em cima da obra (2026-09-27).
var skill_button = null
var interrupt_site = null
## ESCUDO AGENDADO: tocou sem mana, sobe sozinho quando der (ver shield_queue.gd).
var shield_queue = null
## MÃO DE CARTAS (2026-09-28): ATAQUE/DEFESA/ROMPER/SKILL/ULTIMATE; null = desligada.
var card_hand = null


func _init(match_node: Node2D) -> void:
	game = match_node
	_active = is_on()


## A mesma pergunta sem instância (ver board_ring_mode.gd).
static func is_on() -> bool:
	return Mode.on()


## O anel manda nesta partida? (Decidido 1x no nascimento: o layout não troca
## no meio da partida.)
func active() -> bool:
	return _active


func tuning():
	return TUNING


## O jogador tem ENVIAR? (sem anel é a dock, que tem). A IA pergunta aqui.
func send_offered() -> bool:
	return not _active or bool(TUNING.send_in_ring)


## Monta a vista e tira as docks. Chamada 1x, no fim do MatchUI._make_ui.
func build() -> void:
	if not _active or game.hud == null:
		return
	view = ViewScript.new()
	view.name = "BoardRing"
	view.game = game
	game.hud.add_child(view)
	view.chosen.connect(_on_chosen)
	DocklessHud.apply(game, TUNING)
	invite = InviteScript.new(game)
	skill_button = SkillButton.new(game)
	skill_button.build()
	interrupt_site = InterruptSite.new(game)
	shield_queue = ShieldQueue.new()
	shield_queue.name = "ShieldQueue"
	shield_queue.game = game
	shield_queue.raise = _raise_shield
	game.hud.add_child(shield_queue)
	if CardHand.on():
		card_hand = CardHand.build(game, skill_button)
		game.hud.move_child(card_hand, view.get_index())


## O INTERROMPER saiu do canto e mora em cima da obra inimiga? (ver interrupt_on_site.gd)
func interrupt_moved() -> bool:
	return _active and InterruptSite.on()


func is_open() -> bool:
	return view != null and view.is_open()


## A casa exata escolhida no anel; a zona dela fica vermelha e esta casa azul
## (ver build_zone_relight_layer).
func build_confirmation_cell() -> Vector2i:
	if not _active or _kind != "build" or not is_open():
		return Vector2i(-1, -1)
	return _cell


## A opção `id` do anel aberto, na tela (pra setona da aula).
func option_rect(id: String) -> Rect2:
	return view.option_rect(id) if is_open() else Rect2()


func ring_rect() -> Rect2:
	return view.ring_rect() if is_open() else Rect2()


## A GUIA DA AULA libera este verbo agora? (Mesma trava que apagava o botão da
## dock, ver FirstMatchCoach.ring_allows.)
func _coach_allows(action: String) -> bool:
	return game.first_match_coach == null or game.first_match_coach.ring_allows(action)


func close() -> void:
	if view != null:
		view.close()
	if _kind == "base" and game.hero_prepare != null:
		game.hero_prepare.highlight_cauldron(game._local_build_team(), false)
	_kind = ""
	_cell = Vector2i(-1, -1)


## O PASSAR (reveal_skip_button) virou a porta do caldeirão: abre o anel da base.
## false = não há base/anel, quem chamou segue o PASSAR de antes.
func open_base() -> bool:
	var team: String = game._local_build_team()
	if not _active or view == null or game.hero_prepare == null or not game.hero_prepare.on():
		return false
	if not _coach_allows("prepare"):
		return false
	var center: Vector2 = _open_base_ring(team)
	_last_press_ms = Time.get_ticks_msec()
	_last_press_pos = center
	return true


## ESPAÇO/ENTER no PC (2026-09-25): o atalho faz o mesmo que o PASSAR — abre o
## caldeirão, e fecha se ele já está aberto. false = sem base, passa a vez como antes.
func toggle_base() -> bool:
	if _kind == "base" and is_open():
		close()
		return true
	return open_base()


## O anel da base abre AO LADO do herói (pro lado do campo), com os cantos no
## caldeirão: herói e plaquinha de ouro ficam à vista enquanto se escolhe.
func _open_base_ring(team: String) -> Vector2:
	var pot: Vector2i = HeroBase.cauldron_cell(game, team)
	var hero: Vector2 = game.get_global_transform_with_canvas() * HeroMotion.draw_pos(game, team)
	var off: Vector2 = TUNING.base_ring_offset
	var center := hero + Vector2(off.x if team == "blue" else -off.x, off.y)
	# Sem cantos amarelos: quem marca a panela é ela mesma pulsando.
	_open("base", pot, center, Rect2(), Options.prepare(game, team), TUNING.base_angles)
	game.hero_prepare.highlight_cauldron(team, true)
	return center


## O relógio da janela sem dock (ver TurnPhaseDock._timer_rects).
func timer_rect() -> Rect2:
	return DocklessHud.timer_rect(game, TUNING)


## Uma vez por quadro, do fim de MatchUIHud._update_ui.
func tick() -> void:
	if view == null:
		return
	if is_open() and (game.game_over or not game.capture_contest.is_empty() or not game.selected_action.is_empty()):
		close()
	if view.has_mark():
		var still: bool = _mark_key.size() == 2 and game.turn_phase != null \
			and game.turn_phase.buffered_matches(str(_mark_key[0]), str(_mark_key[1]))
		if not still:
			view.clear_mark()
			_mark_key = []
	view.tick()
	if skill_button != null:
		skill_button.tick()
	if interrupt_site != null:
		interrupt_site.tick()
	# MANA (ou OURO) CHEGOU com o anel aberto: a opção acende (a cada 5 quadros, não todo quadro).
	if is_open() and Engine.get_process_frames() % MANA_CHECK_FRAMES == 0:
		_refresh_paid_options()


## Reavalia as opções pagas do anel aberto: ATACAR (mana) e, desde 2026-10-01,
## CONSTRUIR/EVOLUIR (ouro). ver docs/notas/ui__board_ring__board_ring.md#acende-mana
func _refresh_paid_options() -> void:
	var fresh: Array = _fresh_options()
	var states := {}
	var prices := {}
	var shorts := {}
	for opt in fresh:
		var id: String = str(opt.get("id", ""))
		states[id] = bool(opt.get("enabled", false))
		if opt.has("price_color"):
			prices[id] = opt.price_color
		# Quanto falta de ouro: zerou com o anel aberto = a moeda voa do cofre (ring_gold_core.gd).
		if opt.has("short"):
			shorts[id] = int(opt.get("short", 0))
	if not states.is_empty():
		view.set_enabled(states, prices, shorts)


## As opções do anel aberto recalculadas agora (vazio nos anéis sem preço que muda).
func _fresh_options() -> Array:
	var team: String = game._local_build_team()
	match _kind:
		"assault":
			return Options.assault(game, team) if game.tower_assault != null else []
		"build":
			return Options.build(game, _cell, team)
		"tower":
			return Options.tower(game, _cell, team)
	return []


## Toque no tabuleiro que sobrou pro _unhandled_input. true = o anel ficou com
## ele (abriu, fechou, ou era o eco do mesmo toque).
func on_board_press(event: InputEvent) -> bool:
	return _handle_board_press(game.order_planning._pointer_screen_position(event))


func _handle_board_press(screen: Vector2) -> bool:
	if not _active or view == null:
		return false
	var now: int = Time.get_ticks_msec()
	if now - _last_press_ms < DEDUPE_MS and screen.distance_to(_last_press_pos) < DEDUPE_PX:
		return true
	# Carta tirada: o toque é a torre do ATAQUE, ou guarda a carta (ver card_hand.gd).
	if card_hand != null and card_hand.board_tap(screen):
		close()
		_last_press_ms = now
		_last_press_pos = screen
		return true
	# O vazio do leque também pertence ao anel: não deixa o clique atingir o chão atrás.
	if is_open():
		var world: Vector2 = game.get_global_transform_with_canvas().affine_inverse() * screen
		var clicked_cell: Vector2i = game._world_to_cell(world)
		if view.blocks_board_press(screen) or (_kind == "build" and _same_column(clicked_cell)):
			_last_press_ms = now
			_last_press_pos = screen
			return true
	# Mira no ar (fantasma ou verbo marcado): o toque é dela — reposicionar,
	# trocar de torre ou largar. O anel só abre com a mão livre.
	if (game.touch_place_aim != null and game.touch_place_aim.armed()) \
			or (game.target_verb_aim != null and game.target_verb_aim.armed()):
		return false
	var was_open: bool = is_open()
	close()
	var handled: bool = _try_open(screen)
	if handled or was_open:
		_last_press_ms = now
		_last_press_pos = screen
	return handled or was_open


func _try_open(screen: Vector2) -> bool:
	if game.game_over or not game.capture_contest.is_empty() or game.teaching_board_locked():
		return false
	var team: String = game._local_build_team()
	var world: Vector2 = game.get_global_transform_with_canvas().affine_inverse() * screen
	# HERÓI: abre direto o leque de EMOTES (2026-09-24). O ULTIMATE virou botão
	# fixo no canto, então o anel do herói teria uma opção só.
	if _hero_hit(world, team):
		game.order_planning._cancel_targeting(false)
		game.emote_system._open_flyout(game.get_global_transform_with_canvas() * _hero_center(team))
		return true
	var raw: Vector2i = game._world_to_cell(world)
	# A BASE (colunas que a dock liberou): PREPARAR, com o caldeirão no centro.
	if game.hero_prepare != null and game.hero_prepare.on() and HeroBase.is_base_cell(game, raw, team):
		if not _coach_allows("prepare"):
			return false
		_open_base_ring(team)
		return true
	if not game._valid_cell(raw):
		return false
	var cell: Vector2i = game._resolve_cell(raw)
	if game.towers.has(cell):
		return _try_open_tower(cell, team, screen)
	if not _is_free_build_cell(raw, team) or game.coach_menu_blocked(raw):
		return false
	var options: Array = Options.build(game, raw, team)
	if not Options.any_enabled(options):
		return false
	var box: Rect2 = _cells_rect(_column_cells(raw))
	# MINA (5ª opção): os 4 ângulos de sempre + o dela; sem lista, o anel reparte sozinho.
	var build_angles: PackedFloat32Array = TUNING.build_angles
	if options.size() > build_angles.size() and build_angles.size() == 4:
		build_angles = build_angles.duplicate()
		var mine_deg: Variant = TUNING.get("mine_angle")
		build_angles.append(float(mine_deg) if mine_deg != null else 90.0)
	_open("build", raw, box.get_center(), box, options, build_angles, TUNING.build_ring_hangs)
	return true


## Torre de pé: a sua abre EVOLUIR/ENVIAR/VENDER; a Forja abre CAPTURAR quando
## dá; a do rival segue abrindo a ficha (quem responde é o resto do input).
func _try_open_tower(cell: Vector2i, team: String, screen: Vector2) -> bool:
	if cell == game.neutral_tower_cell or str(game.towers.get(cell, "")) != team:
		# HERÓI ATACA TORRE: UM toque na torre do rival já ataca e mostra a ficha.
		# Com a MÃO DE CARTAS quem ataca é a carta; o toque só abre a ficha.
		if game.tower_assault != null and game.tower_assault.can_target(team, cell) and _coach_allows("assault"):
			if CardHand.owns(game, "attack"):
				game.order_planning._cancel_targeting(false)
				AudioManager.play_ui("Clique")
				game.tower_system._open_tower_menu(cell, team, screen)
			else:
				_tap_enemy_tower(cell, team, screen)
			return true
		if not game.order_planning.is_valid_target("capture", cell) or not _coach_allows("capture"):
			return false
		var cap_box: Rect2 = _tower_rect(cell)
		_open("capture", cell, cap_box.get_center(), cap_box, Options.capture(game), TUNING.capture_angles)
		return true
	# AULA: torre sua só abre na etapa que manda tocar nela (EVOLUIR).
	if game.coach_menu_blocked(cell):
		return false
	# Rival batendo (ou vindo bater) nela: o toque já defende, sem anel. Sem mana,
	# o painel de mana treme (ou AGENDA, com a chave shield_queue ligada).
	var foe := "red" if team == "blue" else "blue"
	var health = game.tower_health
	if not CardHand.owns(game, "defend") and game.tower_assault != null and health != null and game.tower_assault.engaged(foe, cell) \
			and health.can_be_hit(cell) and not health.shielded(cell):
		if health.can_shield(team, cell):
			_raise_shield(cell)
			return true
		if shield_queue != null and ASSAULT_TUNING.shield_queue:
			shield_queue.queue(cell)
			return true
		SideHud.refuse_mana(game, team, int(ASSAULT_TUNING.shield_cost))
		return true
	# TORRE MARCADA (09-30): sob ataque o anel nem abre — só a DEFESA responde.
	if MarkedTowerLock.locked(game, cell):
		MarkedTowerLock.alert(game, cell)
		return true
	var box: Rect2 = _tower_rect(cell)
	var opts: Array = Options.tower(game, cell, team)
	var angles: PackedFloat32Array = TUNING.tower_angles
	if not TUNING.send_in_ring:
		var cut: Array = Options.without(opts, angles, "verb:send")
		opts = cut[0]
		angles = cut[1]
	_open("tower", cell, box.get_center(), box, opts, angles)
	return true


## UM toque na torre do rival: com mana (e sem já estar nela) ataca; sempre abre a ficha (nível, alcance).
## ver docs/notas/ui__board_ring__board_ring.md#um-toque
func _tap_enemy_tower(cell: Vector2i, team: String, screen: Vector2) -> void:
	game.order_planning._cancel_targeting(false)
	# +MANA PRESO: meditando não ataca ("Erro" + o MEDITANDO treme).
	if Options.meditating(game, team):
		game.hero_home_task.refuse_tap(team)
		AudioManager.play_ui("Erro")
		return
	if not game.tower_assault.engaged(team, cell):
		if game.tower_assault.can_afford(team):
			_seal_assault(cell)
		else:
			SideHud.refuse_mana(game, team, int(ASSAULT_TUNING.attack_cost))
	AudioManager.play_ui("Clique")
	game.tower_system._open_tower_menu(cell, team, screen)


func _open(kind: String, cell: Vector2i, center: Vector2, target: Rect2, options: Array, angles: PackedFloat32Array, hang := false) -> void:
	# Uma coisa por vez: menu da torre, leque de emote e mira velha fecham.
	game.order_planning._cancel_targeting(false)
	_kind = kind
	_cell = cell
	_anchor = center
	# O ENVIAR aponta pro inimigo: no vermelho o anel da torre sai espelhado.
	var mirror: bool = kind in ["tower", "base"] and game._local_build_team() == "red"
	view.open(center, target, options, angles, mirror, hang)
	AudioManager.play_ui("Clique")


## Uma opção foi tocada. Apagada = só o "não"; acesa = mesmo caminho da dock.
func _on_chosen(id: String, enabled: bool, rect: Rect2) -> void:
	_last_press_ms = Time.get_ticks_msec()
	_last_press_pos = rect.get_center()
	if not enabled:
		# +MANA PRESO (10-02): meditando = "Erro" + o MEDITANDO treme (ver hero_home_task.gd).
		if Options.held_of(_fresh_options(), id) and game.hero_home_task != null:
			game.hero_home_task.refuse_tap(game._local_build_team())
			AudioManager.play_ui("Erro")
			return
		if id == "hero:ultimate" and game.match_ui.ultimate_lock_notice != null \
				and game.match_ui.ultimate_lock_notice.show_at(rect):
			return
		# A especial apagada por já ter uma: diz o porquê (ver special_tower_cap.gd).
		if id == "build:especial" and not SpecialTowerCap.allows(game, game._local_build_team(), "especial"):
			game.ritual_contest._show_floating_alert("SÓ 1 ESPECIAL", game.GOLD, _cell)
		else:
			# SEM OURO (2026-10-01): o painel de ouro treme e diz quanto falta (já toca o "Erro").
			var missing: int = Options.short_of(_fresh_options(), id)
			if missing > 0:
				SideHud.refuse_gold(game, game._local_build_team(), missing)
				return
		AudioManager.play_ui("Erro")
		return
	var kind: String = _kind
	var cell: Vector2i = _cell
	var anchor: Vector2 = _anchor
	close()
	var parts: PackedStringArray = id.split(":")
	var group: String = parts[0]
	var value: String = parts[1] if parts.size() > 1 else ""
	match group:
		"build":
			game.touch_place_aim.want(cell)
			game.match_ui._on_tower_slot_pressed(value)
			if not TUNING.confirm_bar:
				_commit_build_direct()
			_mark_if_buffered("tower", value, cell, ProgressionCatalog.archetype_icon_path(value))
		"verb":
			if value == "upgrade":
				_action_hint_clicked("evolve")
			elif value == "capture":
				_action_hint_clicked("capture")
			game.touch_place_aim.want(Vector2i(-1, -1))
			game.target_verb_aim.arm_on(value, cell)
			# CAPTURAR sem a barra (2026-09-28, pedido do usuário: a Forja abria a
			# barra do meio pra confirmar — MENTIR já não existe, então ela só
			# repetia o toque que já escolheu CAPTURAR no anel). Mesmo caminho do
			# EVOLUIR abaixo.
			if (value == "upgrade" or value == "capture") and not TUNING.confirm_bar:
				_commit_verb_direct()
			_mark_if_buffered("action", value, cell, str(game.ACTION_ICONS.get(value, "")))
		"prep":
			game.touch_place_aim.want(Vector2i(-1, -1))
			var action: String = "prepare_" + value
			game.order_planning._select_action(action)
			_mark_if_buffered("action", action, cell, "")
		"assault":
			_seal_assault(cell)
		"hero":
			if value == "ultimate":
				game.hero_ultimate_system._try_ultimate()
			elif value == "emote":
				game.emote_system._open_flyout(anchor)
	if kind != "":
		game.match_ui._update_ui()


## EVOLUIR e CAPTURAR sem a barra (TUNING.confirm_bar desligado): a torre já
## ficou marcada pelo arm_on, sela a VERDADE na hora; sem ouro, fica agendada.
## ENVIAR e VENDER continuam passando pela barra (não pedido).
func _commit_verb_direct() -> void:
	var aim = game.target_verb_aim
	if not aim.aiming():
		return # guardada pro combate: a janela abre e ela entra sozinha
	aim.commit(false)


## CONSTRUIR sem a barra: a ordem fica selada na célula tocada no anel. A aula do
## MENTIR ainda precisa da barra (VERDADE trancada), então lá ela fica.
func _commit_build_direct() -> void:
	var place = game.touch_place_aim
	if game.first_match_coach != null and game.first_match_coach.bar_truth_locked():
		return
	place.ensure_initial_aim()
	if not place.aiming():
		return # guardada pro combate ou SEM ESPAÇO (o aviso já saiu)
	place.confirm()


## ATACAR: sela a ordem direto, sem barra (1 toque na opção). ver tower_assault.gd.
## `sabotage` = a carta SABOTAGEM (10-03): o mesmo caminho, a ordem leva a marca.
func _seal_assault(cell: Vector2i, sabotage: bool = false) -> void:
	_action_hint_clicked("attack")
	game.touch_place_aim.want(Vector2i(-1, -1))
	game.selected_action = "sabotage" if sabotage else "assault"
	game.queued_order = {}
	game.order_sealed = false
	if game.net_match != null and game.net_match.is_client():
		game.net_match.client_send_click(game.selected_action, cell)
		return
	game.order_planning._plan_at(cell)


## ESCUDO: sai na hora, o herói não anda. O cliente pede ao host.
func _raise_shield(cell: Vector2i) -> void:
	_action_hint_clicked("defend")
	if game.net_match != null and game.net_match.is_client():
		game.net_match.client_send_tower_shield(cell)
		AudioManager.play_ui("Clique")
		return
	var ok: bool = game.tower_health != null and game.tower_health.try_shield(game._local_build_team(), cell)
	AudioManager.play_ui("Sucesso" if ok else "Erro")


func _action_hint_clicked(verb: String) -> void:
	if game.hud == null:
		return
	var hints = game.hud.get_node_or_null("ActionHints")
	if hints != null:
		hints.action_clicked(verb)


## Escolhida no combate, a jogada fica GUARDADA (ver TurnPhase.buffer): marca
## o chão até a janela abrir e ela entrar sozinha.
func _mark_if_buffered(kind: String, value: String, cell: Vector2i, icon: String) -> void:
	if game.turn_phase == null or not game.turn_phase.buffered_matches(kind, value):
		return
	_mark_key = [kind, value]
	view.set_mark(game._cell_to_pos(game._resolve_cell(cell)), icon)


## Célula vazia do SEU lado da zona de construção, sem obra sua em cima.
func _is_free_build_cell(raw: Vector2i, team: String) -> bool:
	if not game.tower_system._is_tower_cell(raw):
		return false
	var own_side: bool = game.in_build_zone_x(raw.x, team)
	if not own_side or game.towers.has(raw) or game.tower_footprint_owner.has(raw):
		return false
	for project in [game.ritual_system._project(team), game.ritual_system._paused_project(team)]:
		if not project.is_empty() and project.get("target", Vector2i(-1, -1)) == raw:
			return false
	return true


func _hero_center(team: String) -> Vector2:
	return HeroMotion.draw_pos(game, team) + TUNING.hero_hit_offset


func _hero_hit(world: Vector2, team: String) -> bool:
	return world.distance_to(_hero_center(team)) <= TUNING.hero_hit_radius


## As duas casas da coluna tocada: toda torre ocupa as duas fileiras da zona.
func _column_cells(raw: Vector2i) -> Array:
	var base: int = game.tower_system._tower_zone_base_row(raw.y)
	if base < 0:
		return [raw]
	return [Vector2i(raw.x, base), Vector2i(raw.x, base + 1)]


## O toque caiu na mesma coluna do anel de construção aberto (qualquer das duas casas)?
func _same_column(cell: Vector2i) -> bool:
	var base: int = game.tower_system._tower_zone_base_row(_cell.y)
	return base >= 0 and cell.x == _cell.x and game.tower_system._tower_zone_base_row(cell.y) == base


## Retângulo (tela) das células, pros cantos do alvo.
func _cells_rect(cells: Array) -> Rect2:
	var half := Vector2(game.CELL, game.CELL) * 0.5
	var box := Rect2()
	for i in cells.size():
		var c: Rect2 = Rect2(game._cell_to_pos(cells[i]) - half, half * 2.0)
		box = c if i == 0 else box.merge(c)
	var xform: Transform2D = game.get_global_transform_with_canvas()
	return Rect2(xform * box.position, box.size * xform.get_scale().abs())


## O chão inteiro da torre (todas as células do footprint dela).
func _tower_rect(anchor: Vector2i) -> Rect2:
	var cells: Array = [anchor]
	for c in game.tower_footprint_owner:
		if game.tower_footprint_owner[c] == anchor and c != anchor:
			cells.append(c)
	return _cells_rect(cells)

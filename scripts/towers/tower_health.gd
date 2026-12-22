extends RefCounted
## tower_health.gd — VIDA e ESCUDO da torre (2026-09-26, core novo: herói ataca
## torre). Vida é fração 0..1 guardada só pras feridas; a zero vira RUÍNA (a
## torre sai e a casa volta livre pro dono). Preload, não class_name.
## ver docs/notas/towers__tower_health.md#cabecalho
const TUNING = preload("res://tuning/tower_assault_tuning.tres")
## Varredura de limpeza (torre vendida/enviada/caída sai do mapa) — nunca por quadro.
const SWEEP_SECONDS := 0.5

var game: Node2D
## célula-âncora -> vida (fração). Ausente = cheia.
var _hp := {}
## célula-âncora -> segundos de escudo que faltam.
var _shield := {}
## célula-âncora -> segundos restantes do clarão/tremida de um impacto real.
var _hit_feedback := {}
## célula-âncora -> segundos desde a última pancada (regen só depois de regen_delay_seconds).
var _since_hit := {}
var _sweep_left := 0.0
## O herói arremessando o escudo na torre (ver tower_shield_cast.gd).
var cast
## DEFESA EM PESSOA (09-29): o herói corre até a torre e segura a pancada (ver tower_guard.gd).
const Guard = preload("res://scripts/towers/tower_guard.gd")
var guard


func _init(match_node: Node2D) -> void:
	game = match_node
	cast = preload("res://scripts/towers/tower_shield_cast.gd").new(match_node)
	guard = Guard.new(match_node)


static func enabled() -> bool:
	return bool(TUNING.enabled)


## Torre de jogador, de pé e no lugar: a única que tem vida. Forja e neutras
## conquistadas são peça do mapa; a enviada não está mais ali.
func can_be_hit(cell: Vector2i) -> bool:
	var owner := str(game.towers.get(cell, ""))
	if owner != "blue" and owner != "red":
		return false
	if cell == game.neutral_tower_cell or game.captured_towers.has(cell):
		return false
	return game.tower_march == null or not game.tower_march.away(cell)


func life(cell: Vector2i) -> float:
	return float(_hp.get(cell, 1.0))


func shielded(cell: Vector2i) -> bool:
	return float(_shield.get(cell, 0.0)) > 0.0


func shield_left(cell: Vector2i) -> float:
	return float(_shield.get(cell, 0.0))


## Tem barra/bolha pra desenhar? A camada dorme sem nada marcado.
func any_marked() -> bool:
	return not _hp.is_empty() or not _shield.is_empty()


func marked_cells() -> Array:
	var out: Array = _hp.keys()
	for cell in _shield:
		if not _hp.has(cell):
			out.append(cell)
	return out


## HOST. Tira `fraction` (em vidas de nível 1) da vida; com escudo não entra nada. true = caiu.
func damage(cell: Vector2i, fraction: float) -> bool:
	if not enabled() or fraction <= 0.0 or not can_be_hit(cell):
		return false
	_since_hit[cell] = 0.0
	if shielded(cell):
		return false
	var next: float = life(cell) - fraction / level_life(cell)
	if next <= 0.0001:
		_fall(cell)
		return true
	_hp[cell] = next
	return false


## Quantas vidas de nível 1 a torre tem (nível 2/3 sentem menos cada pancada).
## ver docs/notas/towers__tower_health.md#vida-por-nivel
func level_life(cell: Vector2i) -> float:
	return _life_for_level(game.tower_system._tower_level(cell))


func _life_for_level(level: int) -> float:
	var mult: float = float(TUNING.life_lv3) if level >= 3 else (float(TUNING.life_lv2) if level == 2 else float(TUNING.life_lv1))
	return maxf(mult, 0.05)


## Ao concluir a evolução, soma à vida atual todo o aumento da vida máxima.
## ver docs/notas/towers__tower_health.md#vida-por-nivel
func level_up(cell: Vector2i, previous_level: int) -> void:
	if not can_be_hit(cell) or not _hp.has(cell):
		return
	var previous_max: float = _life_for_level(previous_level)
	var next_max: float = level_life(cell)
	if next_max <= previous_max:
		return
	var current: float = life(cell) * previous_max
	_hp[cell] = clampf((current + next_max - previous_max) / next_max, 0.0, 1.0)


## ESCUDO dá pra pôr agora? Torre sua, de pé, sem escudo e com mana.
func can_shield(team: String, cell: Vector2i) -> bool:
	if not enabled() or game.game_over:
		return false
	# +MANA preso no cast: meditando não defende (ver hero_home_task.gd#preso).
	if game.hero_home_task != null and game.hero_home_task.locked(team, true):
		return false
	if Guard.on():
		return guard.can_guard(team, cell)
	if str(game.towers.get(cell, "")) != team or not can_be_hit(cell) or shielded(cell):
		return false
	return mana_ok(game, team, int(TUNING.shield_cost))


## HOST. Sai na hora — o herói não anda. false = não deu (sem mana, torre errada).
func try_shield(team: String, cell: Vector2i) -> bool:
	if game.hero_home_task != null and game.hero_home_task.locked(team, true):
		return false
	# DEFESA EM PESSOA: a mesma entrada (carta, anel, IA, cliente) manda o herói correr.
	if Guard.on():
		return guard.try_guard(team, cell)
	if not can_shield(team, cell):
		return false
	spend_mana(game, team, int(TUNING.shield_cost))
	_shield[cell] = float(TUNING.shield_seconds)
	cast.begin(team, cell)
	game.status = "%s ergueu um ESCUDO na torre %s." % [game._team_name(team), game._cell_name(cell)]
	return true


## HOST: o escudo que já está de pé dura pelo menos mais `seconds` (ataque carregado, ver assault_charge.gd).
func hold_shield(cell: Vector2i, seconds: float) -> void:
	if shielded(cell):
		_shield[cell] = maxf(float(_shield[cell]), seconds)


## HOST, todo quadro de simulação com o mundo andando (MatchLoop).
func tick(delta: float) -> void:
	if not enabled() or delta <= 0.0:
		return
	cast.tick(delta)
	guard.tick(delta)
	_regen(delta)
	_tick_hit_feedback(delta)
	for cell in _shield.keys():
		var left: float = float(_shield[cell]) - delta
		if left <= 0.0:
			_shield.erase(cell)
		else:
			_shield[cell] = left
	_sweep_left -= delta
	if _sweep_left > 0.0:
		return
	_sweep_left = SWEEP_SECONDS
	for book in [_hp, _shield, _since_hit]:
		for cell in book.keys():
			if not can_be_hit(cell):
				book.erase(cell)
	for cell in _hit_feedback.keys():
		if not can_be_hit(cell):
			_hit_feedback.erase(cell)


## Chamado só quando a pancada realmente reduziu vida (escudo absorve sem flash vermelho).
func hit_feedback(cell: Vector2i) -> void:
	if not can_be_hit(cell):
		return
	var span: float = maxf(float(TUNING.hit_shake_seconds), float(TUNING.hit_flash_seconds))
	_hit_feedback[cell] = {"left": span, "span": span}
	_apply_hit_feedback(cell, span, span)


## O cliente só anima o feedback recebido no retrato; a vida/dano continuam no host.
func client_visual_tick(delta: float) -> void:
	if delta > 0.0:
		_tick_hit_feedback(delta)


func _tick_hit_feedback(delta: float) -> void:
	for cell in _hit_feedback.keys():
		if not game.towers.has(cell):
			_hit_feedback.erase(cell)
			continue
		var pulse: Dictionary = _hit_feedback[cell]
		pulse.left = float(pulse.left) - delta
		if float(pulse.left) <= 0.0:
			_hit_feedback.erase(cell)
			_restore_hit_feedback(cell)
			continue
		_apply_hit_feedback(cell, float(pulse.left), float(pulse.span))


func _apply_hit_feedback(cell: Vector2i, left: float, span: float) -> void:
	var node := game.tower_nodes.get(cell) as Node2D
	if node == null:
		return
	var base: Vector2 = game.tower_system._tower_visual_position(
		cell, game.tower_system._tower_slot(cell), game.tower_system._tower_level(cell)
	)
	var shake_span: float = maxf(float(TUNING.hit_shake_seconds), 0.001)
	var shake_t: float = clampf(left / shake_span, 0.0, 1.0)
	var age: float = span - left
	var amplitude: float = float(TUNING.hit_shake_pixels) * shake_t
	var shake := Vector2(sin(age * TAU * 24.0) * amplitude, cos(age * TAU * 19.0) * amplitude * 0.35)
	node.position = base + shake
	var flash_span: float = maxf(float(TUNING.hit_flash_seconds), 0.001)
	var flash_t: float = clampf(left / flash_span, 0.0, 1.0)
	# Estouro BRANCO nos primeiros 0,08 s, depois vermelho forte que apaga (HDR: brilha).
	if age < 0.08:
		node.modulate = Color(2.2, 2.2, 2.2, 1.0)
	else:
		node.modulate = Color.WHITE.lerp(Color(1.8, 0.15, 0.12, 1.0), flash_t)


func _restore_hit_feedback(cell: Vector2i) -> void:
	var node := game.tower_nodes.get(cell) as Node2D
	if node == null or not game.towers.has(cell):
		return
	node.position = game.tower_system._tower_visual_position(
		cell, game.tower_system._tower_slot(cell), game.tower_system._tower_level(cell)
	)
	node.modulate = game.tower_system.nodes.base_modulate(cell)


## Regeneração lenta: a torre ferida sobe um tiquinho por segundo, sem escudo nem mana.
func _regen(delta: float) -> void:
	var rate: float = float(TUNING.regen_per_second)
	if rate <= 0.0 or _hp.is_empty():
		return
	var wait: float = float(TUNING.regen_delay_seconds)
	for cell in _hp.keys():
		var calm: float = float(_since_hit.get(cell, wait)) + delta
		_since_hit[cell] = calm
		if calm < wait:
			continue
		# Pontos de vida, não %: torre de nível alto enche a barra mais devagar.
		var next: float = float(_hp[cell]) + rate * delta / level_life(cell)
		if next >= 0.999:
			_hp.erase(cell)
			_since_hit.erase(cell)
		else:
			_hp[cell] = next


## A torre chegou a zero: poeira, onda e a casa volta livre pro dono.
## ver docs/notas/towers__tower_health.md#ruina
func _fall(cell: Vector2i) -> void:
	var owner := str(game.towers.get(cell, ""))
	var at: Vector2 = game.ritual_system._project_footprint_center({"target": cell})
	var color: Color = game.BLUE if owner == "blue" else game.RED
	for path in [str(TUNING.fall_shockwave), str(TUNING.fall_fx)]:
		if path != "" and ResourceLoader.exists(path):
			HeroUltimateFx.spawn(game, load(path), at, HeroUltimateFx.Z_HIT, 1.0, color)
	AudioManager.play_gnoll_boulder_impact()
	_forget_orders_on(owner, cell)
	TowerSell.demolish(game, cell)
	_hp.erase(cell)
	_shield.erase(cell)
	_since_hit.erase(cell)
	game.status = "A torre %s de %s caiu!" % [game._cell_name(cell), game._team_name(owner)]


## O dono tinha obra/ordem NESTA torre (evoluir, vender, enviar): some junto.
func _forget_orders_on(owner: String, cell: Vector2i) -> void:
	if owner != "blue" and owner != "red":
		return
	var rs = game.ritual_system
	if rs._project(owner).get("target", Vector2i(-1, -1)) == cell:
		rs._set_project(owner, {})
	if rs._paused_project(owner).get("target", Vector2i(-1, -1)) == cell:
		rs._set_paused_project(owner, {})
	var active: Dictionary = game.blue_active if owner == "blue" else game.red_active
	if active.get("target", Vector2i(-1, -1)) == cell:
		rs._clear_active_order(owner)
	if owner == "blue" and game.queued_order.get("target", Vector2i(-1, -1)) == cell:
		game.queued_order = {}
		game.order_sealed = false


## A mana manda? Com a barra desligada, ATACAR e ESCUDO saem de graça.
static func mana_ok(match_node: Node2D, team: String, cost: int) -> bool:
	var mana = match_node.hero_mana
	if cost <= 0 or mana == null or not mana.tuning.enabled:
		return true
	return mana.has(team, cost)


static func spend_mana(match_node: Node2D, team: String, cost: int) -> void:
	var mana = match_node.hero_mana
	if cost > 0 and mana != null and mana.tuning.enabled:
		mana.spend(team, cost)


## Retrato: [x, y, valor] por torre marcada (Vector2i como chave não viaja bem).
func net_state() -> Dictionary:
	var hp: Array = []
	for cell in _hp:
		hp.append([cell.x, cell.y, snappedf(float(_hp[cell]), 0.01)])
	var sh: Array = []
	for cell in _shield:
		sh.append([cell.x, cell.y, snappedf(float(_shield[cell]), 0.1)])
	var out := {"t_hp": hp, "t_sh": sh}
	out.merge(cast.net_state())
	out.merge(guard.net_state())
	return out


func load_net_state(snap: Dictionary) -> void:
	if snap.has("t_hp"):
		var previous_hp: Dictionary = _hp
		_hp = _unpack(snap.get("t_hp", []))
		for cell in _hp:
			if float(_hp[cell]) < float(previous_hp.get(cell, 1.0)) - 0.005:
				hit_feedback(cell)
	if snap.has("t_sh"):
		_shield = _unpack(snap.get("t_sh", []))
	cast.load_net_state(snap)
	guard.load_net_state(snap)


static func _unpack(rows: Variant) -> Dictionary:
	var out := {}
	if not (rows is Array):
		return out
	for row in rows:
		if row is Array and row.size() >= 3:
			out[Vector2i(int(row[0]), int(row[1]))] = float(row[2])
	return out

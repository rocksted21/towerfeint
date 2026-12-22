extends RefCounted
## tower_guard.gd — a DEFESA EM PESSOA, estilo Dragon Ball (2026-09-29). O rival carrega a pancada
## (6 s); até 1,5 s antes dela dá pra tocar DEFESA (fica ARMADA, escudinho na cabeça). A 1 s do
## impacto o herói larga o que estiver fazendo, trava (nenhuma ação) e sai na INVESTIDA do antigo
## INTERROMPER — sem parar o tempo — calculada pra POUSAR no quadro do impacto. A pancada quica.
## Mora no TowerHealth (tick e retrato). Preload, não class_name. ver docs/notas/towers__tower_guard.md
const TUNING = preload("res://tuning/tower_assault_tuning.tres")
const MOVE = preload("res://tuning/hero_movement_tuning.tres")
const ActionLocks = preload("res://scripts/match/action_locks.gd")
const NONE := Vector2i(-1, -1)
## Sem investida (já está do lado), ele ainda assume a guarda um tico antes da pancada.
const MIN_LEAD := 0.3

var game: Node2D
## time -> defesa ARMADA: {cell, locked, stand, depart_at, travel} ({} = nenhuma).
var _armed := {"blue": {}, "red": {}}
## time -> guarda EM PÉ (saiu correndo): {cell, stand, dash {from, to, travel, hold}, dash_at}.
var _guards := {"blue": {}, "red": {}}
## time -> pancadas seguradas (o cliente pisca o escudo quando o número sobe).
var _blocks := {"blue": 0, "red": 0}
## time -> relógio de parede do último bloqueio (o brilho do escudo).
var _block_ms := {"blue": -100000, "red": -100000}


func _init(match_node: Node2D) -> void:
	game = match_node


## Ligado? (`.get`: editor aberto com o recurso velho em cache lê null)
static func on() -> bool:
	return bool(TUNING.enabled) and TUNING.get("guard_enabled") != false


static func _num(key: String, fallback: float) -> float:
	var value: Variant = TUNING.get(key)
	return float(value) if value != null else fallback


# ─────────────────────────── PERGUNTAS ───────────────────────────

## Pode ARMAR a defesa de `cell`? Vale com o herói ocupado (obra, skill, ULT) — só não atacando
## nem atordoado — do grito do rival até `guard_click_cutoff` segundos antes da pancada.
func can_guard(team: String, cell: Vector2i) -> bool:
	if not on() or game.game_over or game.tower_health == null or game.tower_assault == null:
		return false
	var foe := "red" if team == "blue" else "blue"
	if str(game.towers.get(cell, "")) != team or not game.tower_health.can_be_hit(cell):
		return false
	if not game.tower_assault.engaged(foe, cell) or game.tower_assault.struck(foe):
		return false
	if armed(team) or guarding(team):
		return false
	var impact: float = game.tower_assault.impact_time(foe)
	if impact >= 0.0 and float(game.animation_clock) > impact - _num("guard_click_cutoff", 1.5):
		return false
	# TRAVA 09-30: herói no ULT não defende (ver action_locks.gd).
	if ActionLocks.defense_blocked(game, team):
		return false
	return can_leave(team) and _mana_ok(team)


## Dá pra largar o que está fazendo? Atacando (ou indo atacar) não; atordoado não.
func can_leave(team: String) -> bool:
	if game.hero_stun != null and game.hero_stun.stunned(team):
		return false
	if game.tower_assault != null and game.tower_assault.busy(team):
		return false
	var active: Dictionary = game.blue_active if team == "blue" else game.red_active
	return str(active.get("type", "")) != "assault"


func armed(team: String) -> bool:
	return not _armed.get(team, {}).is_empty()


## Ele está de guarda (correndo pra ela ou já lá)?
func guarding(team: String) -> bool:
	return not _guards.get(team, {}).is_empty()


## TRAVADO: do último segundo antes da pancada até a guarda acabar, nenhuma ação.
func locked(team: String) -> bool:
	return guarding(team) or bool(_armed.get(team, {}).get("locked", false))


## Escudinho na cabeça: {} sem defesa armada; {"locked": bool} armada (travada pisca mais rápido).
func mark(team: String) -> Dictionary:
	var armed_now: Dictionary = _armed.get(team, {})
	if armed_now.is_empty():
		return {}
	return {"locked": bool(armed_now.get("locked", false))}


## Defensor de pé EMBAIXO da torre `cell` (lado norte): a barra de vida sai enquanto ele está lá,
## pra não cobrir a pose de defesa (09-29). ver docs/notas/towers__tower_guard.md#barra-no-norte
func covers_bar(cell: Vector2i) -> bool:
	for team in ["blue", "red"]:
		var guard: Dictionary = _guards[team]
		if not guard.is_empty() and guard.cell == cell and guard.stand.y > cell.y:
			return true
	return false


## A DEFESA de `team` é desta torre (armada, correndo ou de guarda)? A pancada vai quicar:
## a prévia do golpe na barra some (tower_hit_preview.gd). Vale no cliente pelo retrato.
func defends(team: String, cell: Vector2i) -> bool:
	var plan: Dictionary = _armed.get(team, {})
	var guard: Dictionary = _guards.get(team, {})
	return (not plan.is_empty() and plan.get("cell") == cell) or (not guard.is_empty() and guard.get("cell") == cell)


## Torre que a DEFESA de `team` segura (armada, correndo ou de guarda); (-1,-1) = nenhuma.
func cell_of(team: String) -> Vector2i:
	var plan: Dictionary = _armed.get(team, {})
	if not plan.is_empty():
		return plan.get("cell", Vector2i(-1, -1))
	var guard: Dictionary = _guards.get(team, {})
	return guard.get("cell", Vector2i(-1, -1)) if not guard.is_empty() else Vector2i(-1, -1)


## Quem está segurando `cell` agora, já pousado do lado dela ("" = ninguém).
func keeper_of(cell: Vector2i) -> String:
	for team in ["blue", "red"]:
		var guard: Dictionary = _guards[team]
		if not guard.is_empty() and guard.cell == cell and game._hero_cell(team) == guard.stand:
			return team
	return ""


## A corrida ainda no ar: {dash, elapsed} ({} = já pousou). O desenho do herói lê.
func run(team: String) -> Dictionary:
	var guard: Dictionary = _guards.get(team, {})
	if guard.is_empty() or guard.get("dash", {}).is_empty():
		return {}
	var dash: Dictionary = guard.dash
	var elapsed: float = float(game.animation_clock) - float(guard.get("dash_at", 0.0))
	if elapsed >= float(dash.travel) + float(dash.hold):
		return {}
	return {"dash": dash, "elapsed": maxf(elapsed, 0.0)}


## Pose de guarda: pra onde o escudo aponta (o herói rival, ou a torre). {} = sem guarda.
func pose(team: String) -> Dictionary:
	var guard: Dictionary = _guards.get(team, {})
	if guard.is_empty() or game._hero_cell(team) != guard.stand:
		return {}
	var dash: Dictionary = guard.get("dash", {})
	if not dash.is_empty() and float(game.animation_clock) - float(guard.get("dash_at", 0.0)) < float(dash.travel):
		return {}
	var foe := "red" if team == "blue" else "blue"
	var me: Vector2 = HeroMotion.draw_pos(game, team)
	var toward: Vector2 = HeroMotion.draw_pos(game, foe) - me
	if toward.length() < 4.0:
		toward = game._cell_to_pos(guard.cell) - me
	return {"toward": toward.normalized() if toward.length() > 0.01 else Vector2.LEFT, "flash": block_flash(team)}


## Quadro da folha de DEFESA: sobe até a rebatida (`contact`), congela nela durante o estouro
## e termina depois. -1 sem guarda. ver docs/notas/towers__tower_guard.md#animacao-de-defesa
func guard_frame(team: String, n: int, contact: int) -> int:
	var guard: Dictionary = _guards.get(team, {})
	if guard.is_empty():
		return -1
	var dash: Dictionary = guard.get("dash", {})
	var travel: float = 0.0 if dash.is_empty() else float(dash.travel)
	var landed: float = maxf(float(game.animation_clock) - float(guard.dash_at) - travel, 0.0)
	var fps: float = maxf(float(game.SPRITE_FPS), 0.1)
	var age: float = block_age(team)
	if age <= landed + 0.2:  # a pancada já bateu nesta guarda
		if age < block_span():
			return contact
		return mini(contact + 1 + int((age - block_span()) * fps), n - 1)
	return clampi(int(landed * fps), 0, contact)


## Brilho do escudo logo depois de segurar uma pancada (1 → 0 durante o hit stop, relógio de parede).
func block_flash(team: String) -> float:
	return clampf(1.0 - block_age(team) / block_span(), 0.0, 1.0)


## Segundos desde a última pancada segurada por `team` (grande = faz tempo).
func block_age(team: String) -> float:
	return float(Time.get_ticks_msec() - int(_block_ms.get(team, -100000))) / 1000.0


## Quanto dura o estouro da defesa: o mesmo hit stop do ataque (mínimo 0,35 s).
func block_span() -> float:
	return maxf(_num("charge_hit_stop", 0.5), 0.35)


# ─────────────────────────── VERBOS (HOST) ───────────────────────────

## HOST: ARMA a defesa (paga a mana na hora). A saída é o tick que decide. false = não deu.
func try_guard(team: String, cell: Vector2i) -> bool:
	if not can_guard(team, cell):
		return false
	_spend_mana(team)
	_armed[team] = {"cell": cell, "locked": false}
	game.status = "%s vai defender a torre %s!" % [game._team_name(team), game._cell_name(cell)]
	return true


## HOST (TowerAssault._tick_charge): a pancada bateu no escudo de `team`.
func on_block(team: String) -> void:
	if game.hero_mana != null:
		game.hero_mana.reveal(team)
	_blocks[team] = int(_blocks.get(team, 0)) + 1
	_block_ms[team] = Time.get_ticks_msec()


## Onde a pancada encosta no escudo de `team` (mundo) — pra faísca nascer nele.
func shield_point(team: String) -> Vector2:
	var toward: Vector2 = pose(team).get("toward", Vector2.ZERO)
	return HeroMotion.draw_pos(game, team) + Vector2(0.0, -12.0) + toward * 12.0


## HOST, todo quadro com o mundo andando (TowerHealth.tick): trava, sai na hora certa, e solta
## a guarda quando o ataque acaba — aí ele volta pro que fazia (obra) ou pra casa.
func tick(_delta: float) -> void:
	for team in ["blue", "red"]:
		if armed(team):
			_tick_armed(team)
		var guard: Dictionary = _guards[team]
		if not guard.is_empty() and _broken(team, guard):
			_guards[team] = {}
		if not armed(team) and not guarding(team) and game.hero_mana != null:
			game.hero_mana.reveal(team)


func _tick_armed(team: String) -> void:
	var plan: Dictionary = _armed[team]
	var foe := "red" if team == "blue" else "blue"
	var cell: Vector2i = plan.cell
	# O ataque sumiu (herói rival saiu, torre caiu) ou ele caiu atordoado: a defesa desarma.
	if not game.tower_assault.engaged(foe, cell) or str(game.towers.get(cell, "")) != team \
			or (game.hero_stun != null and game.hero_stun.stunned(team)):
		_armed[team] = {}
		return
	var impact: float = game.tower_assault.impact_time(foe)
	if impact < 0.0:
		return  # o rival ainda está vindo; a conta começa quando ele começar a carregar
	var now := float(game.animation_clock)
	if not bool(plan.locked):
		if now < impact - _num("guard_lock_seconds", 1.0):
			return
		# Pousa na hora do MARTELO (a onda nasce ali e bate no escudo dele), não na da torre.
		_lock(team, plan, game.tower_assault.slam_time(foe))
		if not armed(team):
			return  # sem lugar do lado da torre: desarmou
	if now >= float(plan.depart_at):
		_depart(team, plan)


## O ÚLTIMO SEGUNDO: larga tudo (sai da skill/ULT em campo, solta a ordem; a obra fica esperando)
## e calcula a saída pra chegar no quadro do impacto.
func _lock(team: String, plan: Dictionary, impact: float) -> void:
	plan.locked = true
	if game.hero_lane_unit != null and game.hero_lane_unit.deployed(team):
		game.hero_lane_unit.retire(team)
	game.ritual_system._clear_active_order(team)
	var stand := _stand_cell(team, plan.cell)
	if stand == NONE:
		_armed[team] = {}
		game.ritual_system._report_no_space(team, plan.cell)
		return
	var from: Vector2i = game._hero_cell(team)
	var travel := 0.0
	if from != stand:
		var distance := float(absi(stand.x - from.x) + absi(stand.y - from.y))
		var base := float(MOVE.dash_seconds_by_hero.get(game._hero_id_for_team(team), MOVE.dash_seconds))
		travel = minf(base + distance * MOVE.dash_seconds_per_cell, MOVE.dash_seconds_max)
	plan.stand = stand
	plan.travel = travel
	plan.depart_at = impact - maxf(travel, MIN_LEAD)


## A SAÍDA: a célula vira a do lado da torre e a investida corre até ela (o desenho alcança).
func _depart(team: String, plan: Dictionary) -> void:
	_armed[team] = {}
	var stand: Vector2i = plan.stand
	var from: Vector2i = game._hero_cell(team)
	game.ritual_system._clear_active_order(team)
	if team == "blue":
		game.blue_cell = stand
	else:
		game.red_cell = stand
	var dash := {} if from == stand else {"from": from, "to": stand, "travel": float(plan.travel), "hold": MOVE.dash_hold_seconds}
	# Relógio da corrida = a hora PLANEJADA (não a do quadro): a chegada cai no impacto.
	_guards[team] = {"cell": plan.cell, "stand": stand, "dash": dash, "dash_at": float(plan.depart_at)}
	_settle(team, from, stand)
	if not dash.is_empty():
		AudioManager.play_ui("CancelarPuxao")


func _broken(team: String, guard: Dictionary) -> bool:
	var foe := "red" if team == "blue" else "blue"
	if game._hero_cell(team) != guard.stand or str(game.towers.get(guard.cell, "")) != team:
		return true
	if game.hero_stun != null and game.hero_stun.stunned(team):
		return true
	return game.tower_assault == null or not game.tower_assault.engaged(foe, guard.cell)


## Onde ele pousa: no FLANCO da torre (mesma fileira, até 2 casas pro lado), do lado de quem bate —
## como a investida do INTERROMPER. Em cima/embaixo só se o flanco estiver todo tomado, e nunca na
## borda do mapa (09-29: no norte a casa de cima caía fora da tela).
func _stand_cell(team: String, cell: Vector2i) -> Vector2i:
	var foe := "red" if team == "blue" else "blue"
	var threat: Vector2i = game.tower_assault.stand_of(foe)
	# CARA A CARA (09-29): pousa colado no atacante, na direção em que ele mira — mesmo que caia
	# em cima da torre (é só meio segundo). ver docs/notas/towers__tower_guard.md#cara-a-cara
	var face := _face_cell(threat, cell)
	if face != NONE:
		return face
	var footprint: Array[Vector2i] = game.ritual_targeting._order_footprint_cells({"type": "guard", "target": cell})
	var here: Vector2i = game._hero_cell(team)
	var candidates: Array = []
	for body in footprint:
		for step in range(1, 3):
			for side in [-1, 1]:
				candidates.append([body + Vector2i(side * step, 0), float(step - 1) * 50.0])
		# Em cima/embaixo custam mais que o flanco; a borda do mapa nem entra.
		for next in [body + Vector2i.UP, body + Vector2i.DOWN]:
			var c: Vector2i = next
			if c.y > 0 and c.y < int(game.ROWS) - 1:
				candidates.append([c, 80.0])
	return _best_stand(team, foe, cell, footprint, candidates, threat, here)


## A casa colada no atacante (`threat`) na direção da torre `cell` — o eixo dominante, como a
## pose de carga (`_facing_from_vector`). NONE sem atacante ou fora do mapa (aí volta o flanco).
func _face_cell(threat: Vector2i, cell: Vector2i) -> Vector2i:
	if threat == NONE or threat == cell:
		return NONE
	var aim := cell - threat
	var step := Vector2i(signi(aim.x), 0) if absi(aim.x) > absi(aim.y) else Vector2i(0, signi(aim.y))
	var c := threat + step
	return c if game._valid_cell(c) else NONE


## A melhor das `candidates` ([célula, custo extra]): livre, perto de quem bate, com o custo de pé
## de sempre (RitualColumn.stand_cost: torre vizinha, lane).
func _best_stand(team: String, foe: String, cell: Vector2i, footprint: Array[Vector2i], candidates: Array, threat: Vector2i, here: Vector2i) -> Vector2i:
	var best := NONE
	var best_score := 1.0e20
	for entry in candidates:
		var c: Vector2i = entry[0]
		if c in footprint or not game._valid_cell(c) or game.towers.has(c) or game.tower_footprint_owner.has(c):
			continue
		if c == game._hero_cell(foe) or game.ritual_targeting._cell_reserved_by_other_hero(c, team):
			continue
		# Perto de quem bate pesa 10 por casa; o custo de pé (inclui o FORA DO QUADRO, em pixels) manda.
		var score: float = float(entry[1]) + float(absi(here.x - c.x) + absi(here.y - c.y))
		if threat != NONE:
			score += float(absi(threat.x - c.x) + absi(threat.y - c.y)) * 10.0
		score += float(game.ritual_system.RitualColumn.stand_cost(game, team, c, footprint, cell))
		if score < best_score:
			best = c
			best_score = score
	return best


## O sprite pousa sem resto de caminhada, virado pra onde correu (o desenho vira pro rival depois).
func _settle(team: String, from: Vector2i, to: Vector2i) -> void:
	var state: Dictionary = game.hero_animation.get(team, {}).duplicate()
	state.erase("walk_from")
	state.erase("walk_until")
	state.erase("walk_started")
	var delta := Vector2(to - from)
	if delta.length() > 0.0:
		state.facing = game._facing_from_vector(delta)
		if delta.x != 0.0:
			state.flip_h = delta.x > 0.0
	state.mode = "idle"
	state.mode_started = game.animation_clock
	game.hero_animation[team] = state


func _mana_ok(team: String) -> bool:
	var mana = game.hero_mana
	var cost := int(TUNING.shield_cost)
	return cost <= 0 or mana == null or not mana.tuning.enabled or mana.has(team, cost)


func _spend_mana(team: String) -> void:
	var mana = game.hero_mana
	if int(TUNING.shield_cost) > 0 and mana != null and mana.tuning.enabled:
		mana.spend_concealed(team, int(TUNING.shield_cost))


# ─────────────────────────── ONLINE ───────────────────────────

## Retrato: `tga_*` = [torre, travada] da defesa armada; `tg_*` = [torre, pé, de onde saiu, viagem,
## pouso, segundos desde a saída] da guarda; `tgk_*` = pancadas seguradas.
func net_state() -> Dictionary:
	var out := {}
	for team in ["blue", "red"]:
		var key: String = str(team).substr(0, 1)
		var plan: Dictionary = _armed[team]
		out["tga_" + key] = [] if plan.is_empty() else [plan.cell.x, plan.cell.y, 1 if bool(plan.locked) else 0]
		var guard: Dictionary = _guards[team]
		var row: Array = []
		if not guard.is_empty():
			var dash: Dictionary = guard.get("dash", {})
			var from: Vector2i = dash.get("from", guard.stand)
			row = [guard.cell.x, guard.cell.y, guard.stand.x, guard.stand.y, from.x, from.y,
				float(dash.get("travel", 0.0)), float(dash.get("hold", 0.0)),
				float(game.animation_clock) - float(guard.get("dash_at", 0.0))]
		out["tg_" + key] = row
		out["tgk_" + key] = int(_blocks[team])
	return out


func load_net_state(snap: Dictionary) -> void:
	for team in ["blue", "red"]:
		var key: String = str(team).substr(0, 1)
		if snap.has("tga_" + key):
			var plan: Variant = snap.get("tga_" + key, [])
			_armed[team] = {"cell": Vector2i(int(plan[0]), int(plan[1])), "locked": int(plan[2]) == 1} \
				if plan is Array and plan.size() >= 3 else {}
		if snap.has("tg_" + key):
			var row: Variant = snap.get("tg_" + key, [])
			if row is Array and row.size() >= 9:
				var stand := Vector2i(int(row[2]), int(row[3]))
				var from := Vector2i(int(row[4]), int(row[5]))
				var dash := {} if from == stand else {"from": from, "to": stand, "travel": float(row[6]), "hold": float(row[7])}
				_guards[team] = {"cell": Vector2i(int(row[0]), int(row[1])), "stand": stand, "dash": dash,
					"dash_at": float(game.animation_clock) - float(row[8])}
			else:
				_guards[team] = {}
		if snap.has("tgk_" + key):
			var blocks: int = int(snap.get("tgk_" + key, 0))
			if blocks > int(_blocks[team]):
				_block_ms[team] = Time.get_ticks_msec()
			_blocks[team] = blocks

extends RefCounted
## tower_assault.gd — HERÓI ATACA TORRE (2026-09-26, core novo). ATACAR no anel
## da torre inimiga manda o herói pro lado dela; ali ele intercala golpes e
## pausas idle durante `attack_seconds`. O dano entra no frame de impacto
## configurado. Sair de perto acaba o ataque. Não é ritual:
## sem andaime, sem barra de cast, INTERROMPER não pega. Preload, não class_name.
## Desde 09-29 o padrão é o CARREGADO: ergue, segura e solta UMA pancada (assault_charge.gd).
## ver docs/notas/towers__tower_assault.md#cabecalho
const TUNING = preload("res://tuning/tower_assault_tuning.tres")
const Health = preload("res://scripts/towers/tower_health.gd")
const SwingClock = preload("res://scripts/heroes/hero_swing_clock.gd")
const CallScript = preload("res://scripts/towers/tower_assault_call.gd")
const Charge = preload("res://scripts/towers/assault_charge.gd")
## SABOTAR (10-03): o mesmo ataque com a pancada que APAGA (tower_sabotage.gd).
const Sabotage = preload("res://scripts/towers/tower_sabotage.gd")

var game: Node2D
## time -> relógio, alvo e dano por impacto do ataque em curso ({} = nenhum).
var _attacks := {"blue": {}, "red": {}}
## time -> {"dest", "left"} do PRÉ-AVISO: herói ainda parado, linha e marcador já à vista.
## ver docs/notas/towers__tower_assault.md#pre-aviso
var _warn := {"blue": {}, "red": {}}
## time -> faísca da pancada já carregada (arte carregada no nascimento, nunca no golpe).
var _hit_scene := {}
## O BALÃO do ataque (09-29, tower_assault_call.gd): o herói fala quando o ataque sai.
var announcer = null


func _init(match_node: Node2D) -> void:
	game = match_node
	announcer = CallScript.new(match_node)
	for team in ["blue", "red"]:
		var path := str(TUNING.hit_fx_by_hero.get(game._hero_id_for_team(team), ""))
		if path != "" and ResourceLoader.exists(path):
			_hit_scene[team] = load(path)


static func enabled() -> bool:
	return bool(TUNING.enabled)


func order_for(cell: Vector2i, sabotage: bool = false) -> Dictionary:
	var order := {"type": "assault", "target": cell, "cost": 0}
	if sabotage:
		order["sabotage"] = true
	return order


func cost() -> int:
	return int(TUNING.attack_cost)


## Mana desta ordem: a do ATAQUE ou a da SABOTAGEM.
func cost_of(order: Dictionary) -> int:
	return Sabotage.cost() if Sabotage.is_order(order) else cost()


## `cell` é torre do rival que o herói de `team` pode atacar agora?
func can_target(team: String, cell: Vector2i) -> bool:
	if not enabled() or game.tower_health == null or game.game_over:
		return false
	# Venda/blefe já iniciados têm prioridade, tanto no caminho quanto no cast.
	# Esta consulta serve ao clique, IA, online e à revalidação antes de pagar mana.
	if TowerSell.being_sold(game, cell):
		return false
	var foe := "red" if team == "blue" else "blue"
	return str(game.towers.get(cell, "")) == foe and game.tower_health.can_be_hit(cell)


func can_afford(team: String, sabotage: bool = false) -> bool:
	return Health.mana_ok(game, team, Sabotage.cost() if sabotage else cost())


## HOST (RitualOrders.begin_order): cobra a mana e manda o herói pro lado da torre.
func begin(order: Dictionary, team: String) -> bool:
	var rs = game.ritual_system
	var cell: Vector2i = order.get("target", Vector2i(-1, -1))
	var sabotage: bool = Sabotage.is_order(order)
	var legal: bool = Sabotage.can_target(game, team, cell) if sabotage else can_target(team, cell)
	if not legal or not can_afford(team, sabotage):
		game.status = "%s não pode atacar essa torre agora." % game._team_name(team)
		rs._clear_active_order(team)
		return false
	var destination: Vector2i = _vertical_stand(team, order)
	if destination == Vector2i(-1, -1) and TUNING.get("assault_vertical_only") == false:
		destination = rs._find_free_adjacent_cell(team, order)
	if destination == Vector2i(-1, -1):
		rs._report_no_space(team, cell)
		rs._clear_active_order(team)
		return false
	Health.spend_mana(game, team, cost_of(order))
	_attacks[team] = {}
	_warn[team] = {}
	# Uma ordem anterior pode ter deixado um caminho de retorno/construção.
	# O pré-aviso precisa manter o herói parado; sem limpar esse caminho, ele
	# ainda pode avançar e concluir a nova ordem antes do fim das linhas tracejadas.
	var empty_path: Array[Vector2i] = []
	if team == "blue":
		game.blue_path = empty_path
	else:
		game.red_path = empty_path
	game.status = "%s vai %s a torre %s." % [game._team_name(team), "sabotar" if sabotage else "atacar", game._cell_name(cell)]
	# Anúncio: o herói fala (balão com o ícone do ATAQUE/SABOTAGEM) — é o aviso pra quem defende.
	announcer.announce(team, sabotage)
	if float(TUNING.warn_seconds) <= 0.0:
		rs._set_path(team, game._manhattan_path(game._hero_cell(team), destination))
		return true
	# PRÉ-AVISO: herói parado com a ordem ativa; o tick manda andar quando acabar.
	_warn[team] = {"dest": destination, "left": float(TUNING.warn_seconds)}
	return true


## SÓ NORTE/SUL: a casa colada em cima ou embaixo da torre, na coluna dela, preferindo o lado
## da lane (o do meio do mapa). NONE com a chave desligada ou sem casa livre.
## ver docs/notas/towers__tower_assault.md#so-norte-sul
func _vertical_stand(team: String, order: Dictionary) -> Vector2i:
	if TUNING.get("assault_vertical_only") == false:
		return Vector2i(-1, -1)
	var target: Vector2i = order.get("target", Vector2i(-1, -1))
	var footprint: Array[Vector2i] = game.ritual_targeting._order_footprint_cells(order)
	var middle: float = float(int(game.ROWS) - 1) * 0.5
	var here: Vector2i = game._hero_cell(team)
	# 1 CASA VAZIA entre ele e a ARTE da torre (a casa do defensor), do lado da lane. A arte fica
	# na fileira de baixo da zona nos DOIS lados: sem isto o norte colava nela e o sul não.
	var ts = game.tower_system
	var foot: Vector2i = ts.geometry._tower_foot_cell(target, ts._tower_slot(target), ts._tower_level(target))
	var toward_lane: int = 1 if float(foot.y) < middle else -1
	var gap_stand := Vector2i(foot.x, foot.y + 2 * toward_lane)
	if game._valid_cell(gap_stand) and not game.towers.has(gap_stand) and not game.tower_footprint_owner.has(gap_stand) \
			and not game.ritual_targeting._cell_reserved_by_other_hero(gap_stand, team):
		return gap_stand
	var best := Vector2i(-1, -1)
	var best_score := 1.0e20
	for body in footprint:
		for cell in [body + Vector2i.UP, body + Vector2i.DOWN]:
			if cell in footprint or not game._valid_cell(cell):
				continue
			if game.towers.has(cell) or game.tower_footprint_owner.has(cell):
				continue
			if game.ritual_targeting._cell_reserved_by_other_hero(cell, team):
				continue
			# Lado da lane manda; depois a coluna da torre; depois o mais perto do herói.
			var score: float = absf(float(cell.y) - middle) * 1000.0 + float(absi(cell.x - target.x)) * 100.0
			score += float(absi(here.x - cell.x) + absi(here.y - cell.y))
			if score < best_score:
				best = cell
				best_score = score
	return best


## HOST (RitualOrders.finish_order): chegou do lado — a pancada começa.
func arrive(team: String, order: Dictionary) -> void:
	var cell: Vector2i = order.get("target", Vector2i(-1, -1))
	# Uma chegada antiga não pode transformar um caminho anterior num ataque
	# instantâneo durante o pré-aviso. E só se bate estando junto da torre.
	if not _warn.get(team, {}).is_empty() or not can_target(team, cell):
		return
	# Ataque À DISTÂNCIA: no norte ele para a 2 casas do corpo da torre (ver #so-norte-sul).
	if not game.ritual_targeting._hero_near(team, cell, "", 2):
		game.status = "%s não chegou ao lado da torre %s." % [
			game._team_name(team), game._cell_name(cell)
		]
		return
	var hero_id: String = game._hero_id_for_team(team)
	var swing_seconds: float = SwingClock.swing_seconds(game, hero_id, game.SPRITE_FPS)
	var impact_delay: float = SwingClock.impact_delay(game, hero_id, game.SPRITE_FPS)
	var duration: float = maxf(float(TUNING.attack_seconds), 0.1)
	var swing_interval: float = swing_seconds + maxf(float(TUNING.attack_idle_seconds), 0.0)
	var hit_count: int = _hit_count(duration, impact_delay, swing_interval)
	var started: float = float(game.animation_clock)
	# A fase do sprite começa no mesmo instante em que o ataque passa a valer,
	# para que o dano acompanhe o frame realmente desenhado.
	var hero_anim: Dictionary = game.hero_animation.get(team, {}).duplicate()
	hero_anim["mode_started"] = started
	hero_anim["walk_until"] = started
	hero_anim["mode"] = "idle"
	game.hero_animation[team] = hero_anim
	if Charge.on():
		_attacks[team] = _charge_attack(team, cell, game._hero_cell(team), started, 0.0)
		_attacks[team]["sabotage"] = Sabotage.is_order(order)
		game.status = "%s está carregando o golpe na torre %s!" % [game._team_name(team), game._cell_name(cell)]
		return
	_attacks[team] = {
		"target": cell,
		"stand": game._hero_cell(team),
		"started": started,
		"ends_at": started + duration,
		"next_hit_at": started + impact_delay,
		"swing_seconds": swing_seconds,
		"swing_interval": maxf(swing_interval, 0.01),
		"hit_damage": _damage(team) / float(hit_count),
		"sabotage": Sabotage.is_order(order),
	}
	game.status = "%s está batendo na torre %s!" % [game._team_name(team), game._cell_name(cell)]


## HOST, todo quadro de simulação com o mundo andando (MatchLoop). Dois heróis no máximo.
func tick(delta: float) -> void:
	if not enabled() or delta <= 0.0:
		return
	_tick_warning(delta)
	for team in ["blue", "red"]:
		var attack: Dictionary = _attacks[team]
		if not attack.is_empty() and _broken(team, attack):
			_attacks[team] = {}
			attack = {}
		_hold_shield(team, attack)
		if attack.is_empty():
			continue
		var cell: Vector2i = attack.target
		var now: float = float(game.animation_clock)
		if attack.has("tl"):
			if _tick_charge(team, attack, now):
				_attacks[team] = {}
			continue
		_sync_swing_pose(team, attack, now)
		var fell := false
		# Pode haver mais de um contato entre atualizações em uma queda de FPS;
		# resolvemos cada frame de impacto agendado, sem perder nem antecipar dano.
		while float(attack.next_hit_at) <= minf(now, float(attack.ends_at)):
			# SABOTAR no jeito picado: o primeiro contato apaga e o ataque acaba.
			if bool(attack.get("sabotage", false)):
				_land_sabotage(team, cell)
				fell = true
				break
			var life_before: float = game.tower_health.life(cell)
			fell = game.tower_health.damage(cell, float(attack.hit_damage))
			if not fell and game.tower_health.life(cell) < life_before:
				game.tower_health.hit_feedback(cell)
			if fell or game.tower_health.life(cell) < life_before:
				_paid_hit(team, attack)
			AudioManager.play_hero_tower_impact()
			_spawn_hit(team, cell)
			if fell:
				break
			attack.next_hit_at = float(attack.next_hit_at) + float(attack.swing_interval)
		if fell or now >= float(attack.ends_at):
			_attacks[team] = {}


## ATAQUE CARREGADO: o registro com a linha do tempo (`tl`); `elapsed` > 0 no cliente.
func _charge_attack(team: String, cell: Vector2i, stand: Vector2i, started: float, elapsed: float) -> Dictionary:
	# A direção muda os quadros (a folha de cada lado tem o seu "segurar"); a mesma conta do desenho.
	var facing: String = game._facing_from_vector(Vector2(cell - stand))
	var tl: Dictionary = Charge.timeline(game, game._hero_id_for_team(team), facing)
	return {"target": cell, "stand": stand, "started": started, "tl": tl,
		"impact_at": started + float(tl.impact_at), "ends_at": started + float(tl.ends_at),
		"struck": elapsed >= float(tl.impact_at)}


## HOST: UMA pancada no contato (com escudo ela quica, sem dano). true = o ataque acabou.
## ver docs/notas/towers__assault_charge.md#pancada
func _tick_charge(team: String, attack: Dictionary, now: float) -> bool:
	# DISPARO: o golpe sai (martelo no chão / enxame solto), antes de chegar.
	if not bool(attack.get("slammed", false)) and now >= float(attack.started) + float(attack.tl.get("slam_at", attack.tl.impact_at)):
		attack.slammed = true
		AudioManager.play_tower_attack(_hero_name(team), "Disparo")
	if bool(attack.struck) or now < float(attack.impact_at):
		return now >= float(attack.ends_at)
	attack.struck = true
	var cell: Vector2i = attack.target
	var bursts: Variant = TUNING.get("charge_hit_bursts")
	var burst_count: int = maxi(int(bursts) if bursts != null else 3, 1)
	# DEFESA EM PESSOA: o herói rival está do lado segurando — a pancada quica no escudo dele.
	var keeper: String = game.tower_health.guard.keeper_of(cell) if game.tower_health.guard != null else ""
	if keeper != "":
		game.tower_health.guard.on_block(keeper)
		AudioManager.play_tower_attack(_hero_name(keeper), "Defesa")
		for _burst in burst_count:
			_spawn_hit_at(team, game.tower_health.guard.shield_point(keeper))
		return now >= float(attack.ends_at)
	if bool(attack.get("sabotage", false)):
		_land_sabotage(team, cell)
		for _burst in burst_count:
			_spawn_hit(team, cell)
		return now >= float(attack.ends_at)
	var life_before: float = game.tower_health.life(cell)
	var fell: bool = game.tower_health.damage(cell, _damage(team))
	if not fell and game.tower_health.life(cell) < life_before:
		game.tower_health.hit_feedback(cell)
	if fell or game.tower_health.life(cell) < life_before:
		_paid_hit(team, attack)
	AudioManager.play_tower_attack(_hero_name(team), "Hit")
	for _burst in burst_count:
		_spawn_hit(team, cell)
	return fell or now >= float(attack.ends_at)


## HOST: a pancada da SABOTAGEM chegou. Escudo de pé segura (quica, nada apaga).
func _land_sabotage(team: String, cell: Vector2i) -> void:
	AudioManager.play_tower_attack(_hero_name(team), "Hit")
	if game.tower_health.shielded(cell):
		return
	Sabotage.land(game, cell)
	game.tower_health.hit_feedback(cell)


## Dano de um ATAQUE inteiro de `team`, em vidas de nível 1: o de sempre × o nível do herói (XP, 10-01).
## ver docs/notas/match__hero_xp.md#dano
func _damage(team: String) -> float:
	var mult: float = game.hero_xp.attack_mult(team) if game.hero_xp != null else 1.0
	return float(TUNING.attack_damage) * mult


## HOST: o ATAQUE tirou vida (ou derrubou) — XP pro herói, uma vez por ataque.
func _paid_hit(team: String, attack: Dictionary) -> void:
	if bool(attack.get("xp_paid", false)) or game.hero_xp == null:
		return
	attack["xp_paid"] = true
	game.hero_xp.note_hit(team)


## HOST: escudo erguido na torre atacada não acaba antes da pancada — ela quica nele.
## ver docs/notas/towers__assault_charge.md#escudo
func _hold_shield(team: String, attack: Dictionary) -> void:
	if game.tower_health == null or not Charge.on() or TUNING.get("charge_shield_holds") == false:
		return
	var cell: Vector2i = target(team) if not attack.is_empty() else _approach_target(team)
	if cell == Vector2i(-1, -1) or not game.tower_health.shielded(cell):
		return
	var need := 1.0
	if not attack.is_empty():
		if not attack.has("tl") or bool(attack.get("struck", true)):
			return
		need = float(attack.get("impact_at", 0.0)) - float(game.animation_clock) + 0.25
	game.tower_health.hold_shield(cell, need)


## Torre que o herói ainda está indo atacar (pré-aviso ou caminho); (-1,-1) = nenhuma.
func _approach_target(team: String) -> Vector2i:
	var active: Dictionary = game.blue_active if team == "blue" else game.red_active
	if str(active.get("type", "")) != "assault":
		return Vector2i(-1, -1)
	var at: Variant = active.get("target", Vector2i(-1, -1))
	return at if at is Vector2i else Vector2i(-1, -1)


## A pose do ataque carregado deste time ({} sem ele). O desenho do herói pergunta; vale no cliente.
func charge_pose(team: String) -> Dictionary:
	var attack: Dictionary = _attacks.get(team, {})
	if not attack.has("tl") or game._hero_cell(team) != attack.get("stand", Vector2i(-1, -1)):
		return {}
	return Charge.pose(attack.tl, float(game.animation_clock) - float(attack.started))


## ONDA do ataque à distância deste time: {t 0..1, from, to} em mundo ({} fora dela). Vale no cliente.
func wave_of(team: String) -> Dictionary:
	var attack: Dictionary = _attacks.get(team, {})
	if not attack.has("tl"):
		return {}
	var t: float = Charge.wave_t(attack.tl, float(game.animation_clock) - float(attack.started))
	if t < 0.0:
		return {}
	var cell: Vector2i = attack.target
	var ts = game.tower_system
	var to: Vector2 = ts._tower_visual_position(cell, ts._tower_slot(cell), ts._tower_level(cell))
	# Com defensor de guarda a onda morre no escudo dele (é onde a pancada quica).
	var guard = game.tower_health.guard if game.tower_health != null else null
	var keeper: String = guard.keeper_of(cell) if guard != null else ""
	if keeper != "":
		to = guard.shield_point(keeper) + Vector2(0.0, 12.0)
	return {"t": t, "hero": game._hero_id_for_team(team), "from": HeroMotion.draw_pos(game, team), "to": to}


## Quantos frames de impacto cabem no ataque; o dano total segue o ajuste atual,
## mas só entra na vida da torre em contatos visíveis da animação.
func _hit_count(duration: float, impact_delay: float, swing_interval: float) -> int:
	if impact_delay > duration:
		return 1
	return maxi(int(floor((duration - impact_delay) / maxf(swing_interval, 0.01))) + 1, 1)


## Marca o começo de cada ciclo de ataque como início da animação do herói.
## Durante a pausa, o renderer sai do ataque e mostra idle.
func _sync_swing_pose(team: String, attack: Dictionary, now: float) -> void:
	var elapsed: float = maxf(now - float(attack.started), 0.0)
	var cycle: float = maxf(float(attack.swing_interval), 0.01)
	var swing_index: int = int(floor(elapsed / cycle))
	var swing_started: float = float(attack.started) + float(swing_index) * cycle
	if now < swing_started + float(attack.swing_seconds):
		var hero_anim: Dictionary = game.hero_animation.get(team, {})
		if not is_equal_approx(float(hero_anim.get("mode_started", -1.0)), swing_started):
			hero_anim = hero_anim.duplicate()
			hero_anim["mode_started"] = swing_started
			hero_anim["walk_until"] = swing_started
			game.hero_animation[team] = hero_anim


## O pré-aviso corre; acabou, o herói sai andando (torre que sumiu cancela, sem devolver a mana).
func _tick_warning(delta: float) -> void:
	for team in ["blue", "red"]:
		var warn: Dictionary = _warn[team]
		if warn.is_empty():
			continue
		var active: Dictionary = game.blue_active if team == "blue" else game.red_active
		if str(active.get("type", "")) != "assault":
			_warn[team] = {}
			continue
		warn.left = float(warn.left) - delta
		if float(warn.left) > 0.0:
			continue
		_warn[team] = {}
		if not can_target(team, active.get("target", Vector2i(-1, -1))):
			game.status = "%s perdeu o alvo do ataque." % game._team_name(team)
			game.ritual_system._clear_active_order(team)
			continue
		game.ritual_system._set_path(team, game._manhattan_path(game._hero_cell(team), warn.dest))


## O ataque acaba sozinho: torre sumiu, herói saiu do lugar ou recebeu outra ordem.
func _broken(team: String, attack: Dictionary) -> bool:
	if not can_target(team, attack.target) or game._hero_cell(team) != attack.stand:
		return true
	var active: Dictionary = game.blue_active if team == "blue" else game.red_active
	var path: Array = game.blue_path if team == "blue" else game.red_path
	if not active.is_empty() or not path.is_empty():
		return true
	return game.hero_stun != null and game.hero_stun.stunned(team)


func _spawn_hit(team: String, cell: Vector2i) -> void:
	var at: Vector2 = game.ritual_system._project_footprint_center({"target": cell})
	var jitter := Vector2(randf_range(-0.25, 0.25), randf_range(-0.35, 0.1)) * float(game.CELL)
	_spawn_hit_at(team, at + jitter)


## A faísca da pancada de `team` num ponto do mundo (na torre, ou no escudo de quem defendeu).
func _spawn_hit_at(team: String, at: Vector2) -> void:
	var scene: PackedScene = _hit_scene.get(team, null)
	if scene == null:
		return
	HeroUltimateFx.spawn(game, scene, at, HeroUltimateFx.Z_HIT)


## Traço do herói até o lado da torre durante o pré-aviso ([] fora dele). O desenho da rota lê aqui.
func warn_path(team: String) -> Array[Vector2i]:
	var warn: Dictionary = _warn.get(team, {})
	if warn.is_empty():
		return []
	return game._manhattan_path(game._hero_cell(team), warn.dest)


## Ataque em curso (andando pra lá não conta — só do lado da torre).
func busy(team: String) -> bool:
	return not _attacks.get(team, {}).is_empty()


## O golpe de `team` (indo, avisando ou carregando) é uma SABOTAGEM? Vale no cliente pelo retrato.
func sabotaging(team: String) -> bool:
	var attack: Dictionary = _attacks.get(team, {})
	if not attack.is_empty():
		return bool(attack.get("sabotage", false))
	var active: Dictionary = game.blue_active if team == "blue" else game.red_active
	return str(active.get("type", "")) == "assault" and Sabotage.is_order(active)


## Batendo AGORA (o desenho do herói pergunta; vale no cliente pelo retrato).
func hitting(team: String) -> bool:
	if not busy(team) or game._hero_cell(team) != _attacks[team].get("stand", Vector2i(-1, -1)):
		return false
	var attack: Dictionary = _attacks[team]
	var now: float = float(game.animation_clock)
	if now >= float(attack.get("ends_at", 0.0)):
		return false
	# CARREGADO: a carga inteira até a pancada conta (a IA ergue o escudo vendo o herói carregar).
	if attack.has("tl"):
		return now < float(attack.get("impact_at", 0.0))
	var elapsed: float = maxf(now - float(attack.get("started", now)), 0.0)
	var swing_interval: float = maxf(float(attack.get("swing_interval", 0.01)), 0.01)
	var phase: float = fposmod(elapsed, swing_interval)
	return phase < float(attack.get("swing_seconds", 0.0))


## CLIENTE: mantém o frame da animação na mesma fase do relógio de ataque recebido.
## Não avança golpes nem aplica dano; o host continua sendo a autoridade.
func client_visual_tick() -> void:
	var now: float = float(game.animation_clock)
	for team in ["blue", "red"]:
		var attack: Dictionary = _attacks[team]
		if not attack.is_empty() and not attack.has("tl"):
			_sync_swing_pose(team, attack, now)


func target(team: String) -> Vector2i:
	return _attacks.get(team, {}).get("target", Vector2i(-1, -1))


## Relógio (animation_clock) da pancada do ataque carregado de `team`; -1 = ainda não está carregando.
func impact_time(team: String) -> float:
	var attack: Dictionary = _attacks.get(team, {})
	return float(attack.get("impact_at", -1.0)) if attack.has("tl") else -1.0


## Hora do martelo no chão (a onda nasce ali); sem onda = a do impacto. -1 sem carga.
func slam_time(team: String) -> float:
	var attack: Dictionary = _attacks.get(team, {})
	if not attack.has("tl"):
		return -1.0
	return float(attack.started) + float(attack.tl.get("slam_at", attack.tl.impact_at))


## A pancada do ataque carregado de `team` já saiu? (depois dela não adianta mais defender)
func struck(team: String) -> bool:
	return bool(_attacks.get(team, {}).get("struck", false))


## O herói de `team` está CARREGANDO a pancada em `cell` (do lado dela, antes do contato)?
## A prévia na barra da torre pergunta (tower_hit_preview.gd); vale no cliente pelo retrato.
func charging_on(team: String, cell: Vector2i) -> bool:
	var attack: Dictionary = _attacks.get(team, {})
	if not attack.has("tl") or attack.get("target", Vector2i(-1, -1)) != cell or bool(attack.get("struck", false)):
		return false
	return game._hero_cell(team) == attack.get("stand", Vector2i(-1, -1)) \
		and float(game.animation_clock) < float(attack.get("impact_at", 0.0))


## Nome do herói do time como está no AudioManager ("ATAQUE TORRES/<nome>").
func _hero_name(team: String) -> String:
	var hero_id: String = game._hero_id_for_team(team)
	return str(MatchConfig.HERO_DISPLAY_NAMES.get(hero_id, hero_id))


## Onde o herói de `team` bate (ou vai bater): o pé do ataque, o destino do aviso ou o fim do caminho.
func stand_of(team: String) -> Vector2i:
	var attack: Dictionary = _attacks.get(team, {})
	if not attack.is_empty():
		return attack.get("stand", Vector2i(-1, -1))
	var warn: Dictionary = _warn.get(team, {})
	if not warn.is_empty():
		return warn.get("dest", Vector2i(-1, -1))
	var active: Dictionary = game.blue_active if team == "blue" else game.red_active
	var path: Array = game.blue_path if team == "blue" else game.red_path
	if str(active.get("type", "")) == "assault" and not path.is_empty():
		return path.back()
	return Vector2i(-1, -1)


## O herói de `team` já vai/está batendo em `cell` (aviso, caminho ou pancada)? Vale no cliente pelo retrato.
func engaged(team: String, cell: Vector2i) -> bool:
	if target(team) == cell:
		return true
	var active: Dictionary = game.blue_active if team == "blue" else game.red_active
	if str(active.get("type", "")) != "assault":
		return false
	var at: Variant = active.get("target", Vector2i(-1, -1))
	if at is Array and at.size() >= 2:
		at = Vector2i(int(at[0]), int(at[1]))
	return at == cell


## Retrato: [alvo.x, alvo.y, pé.x, pé.y, decorrido, falta, sabotagem 0/1] por time, [] sem ataque.
func net_state() -> Dictionary:
	var out := {}
	for team in ["blue", "red"]:
		var attack: Dictionary = _attacks[team]
		var now: float = float(game.animation_clock)
		out["asl_" + str(team).substr(0, 1)] = [] if attack.is_empty() else [
			attack.target.x, attack.target.y, attack.stand.x, attack.stand.y,
			maxf(now - float(attack.started), 0.0), maxf(float(attack.ends_at) - now, 0.0),
			1 if bool(attack.get("sabotage", false)) else 0,
		]
		var warn: Dictionary = _warn[team]
		out["asw_" + str(team).substr(0, 1)] = [] if warn.is_empty() else [warn.dest.x, warn.dest.y]
	return out


func load_net_state(snap: Dictionary) -> void:
	for team in ["blue", "red"]:
		var wkey: String = "asw_" + str(team).substr(0, 1)
		if snap.has(wkey):
			var wrow: Variant = snap.get(wkey, [])
			_warn[team] = {"dest": Vector2i(int(wrow[0]), int(wrow[1])), "left": 0.0} if wrow is Array and wrow.size() >= 2 else {}
		var key: String = "asl_" + str(team).substr(0, 1)
		if not snap.has(key):
			continue
		var row: Variant = snap.get(key, [])
		if row is Array and row.size() >= 4 and Charge.on():
			# CARREGADO: basta o começo; a pose sai do mesmo relógio do host.
			var charged_for: float = float(row[4]) if row.size() >= 6 else 0.0
			_attacks[team] = _charge_attack(team, Vector2i(int(row[0]), int(row[1])),
				Vector2i(int(row[2]), int(row[3])), float(game.animation_clock) - charged_for, charged_for)
			_attacks[team]["sabotage"] = row.size() >= 7 and int(row[6]) == 1
		elif row is Array and row.size() >= 4:
			var hero_id: String = game._hero_id_for_team(team)
			var swing_seconds: float = SwingClock.swing_seconds(game, hero_id, game.SPRITE_FPS)
			var impact_delay: float = SwingClock.impact_delay(game, hero_id, game.SPRITE_FPS)
			var swing_interval: float = swing_seconds + maxf(float(TUNING.attack_idle_seconds), 0.0)
			var elapsed: float = float(row[4]) if row.size() >= 6 else 0.0
			var remaining: float = float(row[5]) if row.size() >= 6 else float(TUNING.attack_seconds)
			var started: float = float(game.animation_clock) - elapsed
			var next_hit_elapsed: float = impact_delay
			if elapsed >= impact_delay:
				next_hit_elapsed += (floor((elapsed - impact_delay) / maxf(swing_interval, 0.01)) + 1.0) * swing_interval
			var hit_count: int = _hit_count(maxf(float(TUNING.attack_seconds), 0.1), impact_delay, swing_interval)
			var attack := {
				"target": Vector2i(int(row[0]), int(row[1])),
				"stand": Vector2i(int(row[2]), int(row[3])),
				"started": started,
				"ends_at": float(game.animation_clock) + remaining,
				"next_hit_at": started + next_hit_elapsed,
				"swing_seconds": swing_seconds,
				"swing_interval": maxf(swing_interval, 0.01),
				"hit_damage": _damage(team) / float(hit_count),
				"sabotage": row.size() >= 7 and int(row[6]) == 1,
			}
			_attacks[team] = attack
			_sync_swing_pose(team, attack, float(game.animation_clock))
		else:
			_attacks[team] = {}

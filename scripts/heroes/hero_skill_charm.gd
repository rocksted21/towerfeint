extends RefCounted
## hero_skill_charm.gd — a SKILL da VELARA, o ENCANTO (2026-09-27): ela desce até a tropa
## INIMIGA mais forte, para na frente dela e conjura; a tropa vira dela e briga pelos dela até
## morrer ou alcançar o núcleo. A marca viaja no retrato.
## Quem faz ela descer é hero_skills.gd. Preload, não class_name.
## ver docs/notas/heroes__hero_skill_charm.md#cabecalho
const TUNING = preload("res://tuning/hero_skill_tuning.tres")
const MarksScript = preload("res://scripts/heroes/hero_charm_marks.gd")
## Na tropa encantada: time de origem. A presença da chave marca um encanto ativo.
const KEY_FROM := "charm_from"
## Na tropa-herói: net_id do alvo (o cliente desenha o fio e o anel por ele).
const KEY_TARGET := "charm_target_id"
## Estado de briga que aponta pra quem era inimigo e vira lixo quando o time troca.
const FIGHT_KEYS := [
	"combat_target_lock", "combat_target_lock_index", "attack_locked_enemy", "casting_locked_enemy",
	"flank_target_ref", "flank_back_ref", "dobra_briga_target_ref", "dobra_briga_goal_offset",
	"dobra_briga_back_distance", "charge_target", "engaged_tick", "attack_started",
]

var game: Node2D
var hub
var fail := ""
## time -> a tropa inimiga que ela vai encantar (referência de game.troops).
var _target := {"blue": {}, "red": {}}
## time -> "" / "approach" (andando até o alvo) / "cast" (conjurando no lugar).
var _phase := {"blue": "", "red": ""}
var _deadline := {"blue": 0.0, "red": 0.0}
var _cast_until := {"blue": 0.0, "red": 0.0}
## HOST: tropas encantadas agora (lista curta, conferida a 0,5 s pra desfazer).
var _charmed: Array = []
var _scan_left := 0.0
var _marks: Node2D = null


func _init(match_node: Node2D, skills) -> void:
	game = match_node
	hub = skills


## Esta tropa está encantada agora? (lido também pela camada de marcas)
func is_charmed(troop: Dictionary) -> bool:
	return troop.has(KEY_FROM)


## O efeito da skill segue ativo enquanto uma tropa controlada por esse time existir.
func has_active_charm(team: String) -> bool:
	for troop in game.troops:
		if str(troop.get("team", "")) == team and troop.has(KEY_FROM) \
				and game.troop_system._group_count(troop) > 0:
			return true
	return false


## Consulta pura compartilhada com a IA: a saída do spawn fica protegida.
## O azul captura vermelhas que vieram da direita; o vermelho captura azuis
## que vieram da esquerda. COLS - 1 preserva a mesma margem nos dois lados.
func in_target_grid(team: String, troop: Dictionary) -> bool:
	if team != "blue" and team != "red":
		return false
	var x := float(troop.get("x", -1.0))
	if not is_finite(x) or x < 0.0 or x > float(game.COLS):
		return false
	var advance := float(game.COLS - 1) - x if team == "blue" else x
	return advance >= float(TUNING.charm_min_advance_cells) and hub.in_target_grid(team, troop)


func no_target_text() -> String:
	return "Sem inimiga elegível: respeite %d grids do spawn e mais de %s grids dos núcleos." % [int(TUNING.charm_min_advance_cells), str(TUNING.target_core_exclusion_cells)]


## Prévia da carta: basta uma candidata; não altera a lane ou o nível da skill.
func has_target(team: String, band: float = -1.0) -> bool:
	var current_level: int = hub.level(team)
	for troop in game.troops:
		if _can_target(team, troop, current_level, band):
			return true
	return false


## A mesma validação na escolha e na chegada: nunca converte um alvo que
## voltou para a zona protegida enquanto Velara caminhava até ele.
func _can_target(team: String, troop: Dictionary, at_level: int = -1, chosen: float = NAN) -> bool:
	var side := str(troop.get("team", ""))
	if side == team or (side != "blue" and side != "red") or is_charmed(troop):
		return false
	if not in_target_grid(team, troop) or not hub.eligible(team, troop, at_level):
		return false
	if game.troop_system._group_count(troop) <= 0:
		return false
	if str(troop.get("intro", "")) != "" or str(troop.get("outro", "")) != "":
		return false
	var band: float = hub.chosen_band(team) if is_nan(chosen) else chosen
	var home := float(troop.get("home_band", troop.get("wide_offset", 0.5)))
	return band < 0.0 or not game.wide_central_lane or MarchBand.band_index_for(home) == MarchBand.band_index_for(band)


## HOST: escolhe a inimiga mais forte e manda a Velara até a frente dela.
func use(team: String) -> bool:
	fail = ""
	var target := _strongest_enemy(team, -1)
	if target.is_empty():
		fail = no_target_text()
		return false
	var band := TroopBandLock.home(target)
	var troop: Dictionary = hub.send(team, band, _lead_x(team, target, band), "charm")
	if troop.is_empty():
		return false
	_target[team] = target
	_phase[team] = "approach"
	_deadline[team] = float(game.animation_clock) + float(TUNING.charm_approach_max_seconds)
	troop[KEY_TARGET] = int(target.get("net_id", 0))
	game.status = "%s vai encantar uma tropa!" % game._team_name(team)
	return true


## Onde ela para: `charm_reach_cells` na frente do alvo, do lado de casa.
func _stand_x(team: String, target: Dictionary) -> float:
	var reach := float(TUNING.charm_reach_cells)
	var x := float(target.get("x", 0.0))
	return clampf(x - reach if team == "blue" else x + reach, 0.0, float(game.COLS))


## Onde parar DESCENDO: o alvo anda na direção dela enquanto ela desce, então ela mira onde
## ele vai estar (sem isso passava dele e conjurava de costas). Parado brigando, mira onde está.
func _lead_x(team: String, target: Dictionary, band: float) -> float:
	var ts = game.troop_system
	var speed := 0.0
	if not ts._is_engaged(target) and not ts._troop_is_attacking(target):
		speed = float(ts._troop_stats(target).get("move_speed", game.TROOP_SPEED)) * float(target.get("move_speed_scale", 1.0))
	var toward := -1.0 if team == "blue" else 1.0
	var stand := _stand_x(team, target)
	for i in 2:
		stand = _stand_x(team, target) + toward * speed * hub.walk_seconds(team, band, stand)
	return stand


## Até onde ela pode avançar (via hub, todo quadro): até a frente do alvo; conjurando, fica.
func follow_limit(troop: Dictionary) -> float:
	var team := str(troop.get("team", ""))
	var target: Dictionary = _target.get(team, {})
	if target.is_empty() or bool(troop.get("hero_skill_cast", false)) or game.troop_system._group_count(target) <= 0:
		return float(troop.get("x", 0.0))
	return _stand_x(team, target)


## Todo quadro (host e cliente). O teste de chegada é O(1) por time; a varredura de 0,5 s
## limpa tropas que morreram/chegaram ao núcleo e renova a lista da camada de marcas.
func tick(delta: float) -> void:
	var client: bool = game.net_match != null and game.net_match.is_client()
	var now := float(game.animation_clock)
	for team in ["blue", "red"]:
		var hero: Dictionary = game.hero_lane_unit.unit(team)
		var active: bool = not hero.is_empty() and str(hero.get("hero_skill", "")) == "charm" and int(hero.get("hp", 0)) > 0
		if not active:
			_target[team] = {}
			_phase[team] = ""
			continue
		if client:
			_target[team] = game.net_match._client_troops_by_id.get(int(hero.get(KEY_TARGET, 0)), {})
			continue
		_step(team, hero, now)
	_scan_left -= delta
	if _scan_left > 0.0:
		return
	_scan_left = float(TUNING.drum_scan_seconds)
	if not client:
		_expire()
	_sync_marks(client)


## HOST: a máquina de uma Velara em campo (andando -> conjurando -> volta).
func _step(team: String, hero: Dictionary, now: float) -> void:
	match str(_phase[team]):
		"approach":
			var target: Dictionary = _target[team]
			if target.is_empty() or not _can_target(team, target):
				target = _strongest_enemy(team, MarchBand.band_index_for(TroopBandLock.home(hero)))
				_target[team] = target
			if target.is_empty() or now > float(_deadline[team]):
				_end(team)
				return
			hero[KEY_TARGET] = int(target.get("net_id", 0))
			var gap := absf(float(hero.get("x", 0.0)) - float(target.get("x", 0.0)))
			if hub.arrived(hero) and gap <= float(TUNING.charm_reach_cells) + 0.35:
				_charm(team, target)
				_phase[team] = "cast"
				_cast_until[team] = now + float(TUNING.charm_cast_seconds)
				hero["hero_skill_cast"] = true
		"cast":
			if now >= float(_cast_until[team]):
				_end(team)
		_:
			_end(team)


func _end(team: String) -> void:
	_phase[team] = ""
	_target[team] = {}
	hub.finish(team)


## A TROCA DE LADO: solta a briga que ela tinha (par e travas apontando pra ela) e vira o time.
func _charm(team: String, troop: Dictionary) -> void:
	var from := str(troop.get("team", ""))
	_drop_fight(troop)
	troop["team"] = team
	troop[KEY_FROM] = from
	_charmed.append(troop)
	game.troop_system.combat.targeting.invalidate()
	game.status = "%s encantou uma tropa!" % game._team_name(team)


## HOST, a 0,5 s: tropa morta ou que chegou ao núcleo sai da lista de encantadas.
func _expire() -> void:
	for troop in _charmed.duplicate():
		var alive: bool = game.troop_system._group_count(troop) > 0 and _in_field(troop)
		if alive and is_charmed(troop):
			continue
		_charmed.erase(troop)
		troop.erase(KEY_FROM)


func _drop_fight(troop: Dictionary) -> void:
	var ts = game.troop_system
	ts.pairing.on_removed(troop)
	# load() em vez da classe: citar TroopBandDodge aqui fecha um ciclo de dependência que
	# quebra a compilação na abertura do jogo (visto na bancada 09-27).
	load("res://scripts/troops/troop_band_dodge.gd").clear(troop)
	for key in FIGHT_KEYS:
		troop.erase(key)
	# Quem estava travado NELA (golpe, flanco, carga) solta — agora pode ser aliada. Por evento.
	for other in game.troops:
		for key in FIGHT_KEYS:
			var ref: Variant = other.get(key)
			if ref is Dictionary and is_same(ref, troop):
				other.erase(key)


func _in_field(troop: Dictionary) -> bool:
	for other in game.troops:
		if is_same(other, troop):
			return true
	return false


## A INIMIGA MAIS FORTE: mais vida agora; empate = a mais perto do meu núcleo. `band` >= 0
## restringe à faixa (troca de alvo no caminho). Herói, torre marchando e encantada ficam fora.
func _strongest_enemy(team: String, band: int) -> Dictionary:
	var best: Dictionary = {}
	var best_hp := -1
	var best_progress := -INF
	for troop in game.troops:
		if not _can_target(team, troop):
			continue
		var x := float(troop.get("x", -1.0))
		var home := float(troop.get("home_band", troop.get("wide_offset", 0.5)))
		if band >= 0 and game.wide_central_lane and MarchBand.band_index_for(home) != band:
			continue
		var hp := int(troop.get("hp", 0))
		var progress := float(game.COLS) - x if team == "blue" else x
		if hp > best_hp or (hp == best_hp and progress > best_progress):
			best_hp = hp
			best_progress = progress
			best = troop
	return best


## A camada de marcas (fio até o alvo, anel no chão, símbolo na cabeça) recebe a lista curta
## de quem desenhar. Host: da própria lista; cliente: das chaves que vieram no retrato.
func _sync_marks(client: bool) -> void:
	var charmed: Array = []
	if client:
		for troop in game.troops:
			if is_charmed(troop):
				charmed.append(troop)
	else:
		charmed = _charmed.duplicate()
	var aims: Array = []
	for team in ["blue", "red"]:
		var target: Dictionary = _target[team]
		var hero: Dictionary = game.hero_lane_unit.unit(team)
		if not target.is_empty() and not hero.is_empty():
			aims.append({"team": team, "target": target})
	if charmed.is_empty() and aims.is_empty():
		if _marks != null and is_instance_valid(_marks):
			_marks.queue_free()
		_marks = null
		return
	if _marks == null or not is_instance_valid(_marks):
		_marks = MarksScript.new()
		_marks.setup(game)
		game.add_child(_marks)
	_marks.charmed = charmed
	_marks.aims = aims

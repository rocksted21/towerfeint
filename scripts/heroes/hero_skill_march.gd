extends RefCounted
## hero_skill_march.gd — a SKILL do GORLAS, o TAMBOR (2026-09-27): o herói vai até uma TROPA
## ALIADA, marcha colado atrás dela por `march_seconds` SEM brigar e as aliadas dentro do raio
## ficam mais rápidas (andar e ritmo de ataque). Um círculo marca a área. Quem escolhe o efeito
## pelo herói e faz ele descer é hero_skills.gd. Preload, não class_name.
## ver docs/notas/heroes__hero_skill_march.md#cabecalho
const TUNING = preload("res://tuning/hero_skill_tuning.tres")
const AuraScript = preload("res://scripts/heroes/hero_drum_aura.gd")
## Carimbo na tropa-herói: "este corpo é o tambor". Bool simples, viaja no retrato.
const KEY := "hero_drummer"
## Carimbo nas tropas aliadas buffadas: relógio de jogo em que o buff acaba.
const KEY_BUFF := "drum_until"
## net_id da tropa que ele acompanha, na tropa-herói: é assim que o cliente sabe quem seguir.
const KEY_ANCHOR := "drum_anchor_id"

var game: Node2D
var hub
## Por que o último use() falhou ("" = motivo padrão do hub).
var fail := ""
## time -> relógio de jogo (animation_clock) em que ele volta.
var _until := {"blue": 0.0, "red": 0.0}
var _scan_left := 0.0
## time -> círculo da área (nasce e morre com o tambor, host e cliente).
var _aura := {}
## time -> a tropa ALIADA que ele acompanha (a mesma referência de game.troops). ver #segue-tropa
var _anchor := {"blue": {}, "red": {}}


func _init(match_node: Node2D, skills) -> void:
	game = match_node
	hub = skills


## Esta tropa é o herói tocando o tambor?
static func is_drummer(troop: Dictionary) -> bool:
	return bool(troop.get(KEY, false))


## Fator de velocidade que o tambor dá a esta tropa agora (1.0 = sem buff).
static func speed_mult(troop: Dictionary, now: float) -> float:
	if float(troop.get(KEY_BUFF, 0.0)) > now:
		return float(TUNING.drum_speed_mult)
	return 1.0


## HOST: escolhe a tropa aliada e manda o herói até ela. A faixa é a DA TROPA, não a do
## ULTIMATE (a de mais inimigos) — era o bug de 09-27. ver #segue-tropa
func use(team: String) -> bool:
	fail = ""
	if float(TUNING.march_seconds) <= 0.0:
		return false
	var anchor := _pick_anchor(team)
	if anchor.is_empty():
		fail = "Sem tropa aliada em campo pro tambor."
		return false
	var band := TroopBandLock.home(anchor)
	var troop: Dictionary = hub.send(team, band, _meet_x(team, anchor, band), "drum")
	if troop.is_empty():
		return false
	troop[KEY] = true
	_anchor[team] = anchor
	_until[team] = float(game.animation_clock) + float(TUNING.march_seconds)
	_scan_left = 0.0
	game.status = "%s toca o tambor!" % game._team_name(team)
	return true


## Onde ele para: `follow_gap_cells` atrás da tropa, do lado de casa.
func _follow_x(team: String, anchor: Dictionary) -> float:
	var gap := float(TUNING.follow_gap_cells)
	var x := float(anchor.get("x", 0.0))
	return clampf(x - gap if team == "blue" else x + gap, 0.0, float(game.COLS))


## Onde ele DESCE: o mesmo vão atrás da tropa, mas de onde ela VAI estar quando ele chegar
## (mesma conta do _lead_x da Velara). ver docs/notas/heroes__hero_skill_march.md#encontro
func _meet_x(team: String, anchor: Dictionary, band: float) -> float:
	var ts = game.troop_system
	var speed := 0.0
	if not ts._is_engaged(anchor) and not ts._troop_is_attacking(anchor):
		speed = float(ts._troop_stats(anchor).get("move_speed", game.TROOP_SPEED)) * float(anchor.get("move_speed_scale", 1.0))
	var ahead := 1.0 if team == "blue" else -1.0
	var x := float(anchor.get("x", 0.0))
	var gap := float(TUNING.follow_gap_cells)
	var stand := _follow_x(team, anchor)
	for i in 2:
		var arrive: float = x + ahead * speed * hub.walk_seconds(team, band, stand)
		stand = clampf(arrive - ahead * gap, 0.0, float(game.COLS))
	return stand


## Até onde o tambor pode avançar (via hub, todo quadro). Sem tropa pra seguir, fica onde está.
func follow_limit(troop: Dictionary) -> float:
	var team := str(troop.get("team", ""))
	var anchor: Dictionary = _anchor.get(team, {})
	if anchor.is_empty() or game.troop_system._group_count(anchor) <= 0:
		return float(troop.get("x", 0.0))
	return _follow_x(team, anchor)


## Todo quadro de simulação (host e cliente). Host: fim do tempo, troca de tropa seguida e
## buff a cada `drum_scan_seconds`. Os dois: o círculo segue o herói enquanto ele toca.
func tick(delta: float) -> void:
	var client: bool = game.net_match != null and game.net_match.is_client()
	for team in ["blue", "red"]:
		var troop: Dictionary = game.hero_lane_unit.unit(team)
		var drumming: bool = not troop.is_empty() and is_drummer(troop) and int(troop.get("hp", 0)) > 0
		_sync_aura(team, drumming)
		if not drumming:
			_anchor[team] = {}
			continue
		if client:
			# O cliente não escolhe: lê do retrato quem o host está seguindo (busca por id, O(1)).
			_anchor[team] = game.net_match._client_troops_by_id.get(int(troop.get(KEY_ANCHOR, 0)), {})
			continue
		if float(_until[team]) > 0.0 and float(game.animation_clock) >= float(_until[team]):
			_until[team] = 0.0
			_anchor[team] = {}
			# A tropa-heroi continua viva durante a caminhada de volta (ver
			# hero_skills.gd#volta-andando): apaga o carimbo do tambor aqui, senao o circulo
			# seguia grudado nele ate chegar em casa (drumming ficava true o tempo todo).
			troop.erase(KEY)
			hub.finish(team)
	if client:
		return
	_scan_left -= delta
	if _scan_left > 0.0:
		return
	_scan_left = float(TUNING.drum_scan_seconds)
	for team in ["blue", "red"]:
		var troop: Dictionary = game.hero_lane_unit.unit(team)
		if troop.is_empty() or not is_drummer(troop) or int(troop.get("hp", 0)) <= 0:
			continue
		_keep_anchor(team, troop)
		if game.hero_lane_unit.deployed(team):
			_buff_around(team, game.hero_lane_unit.world_pos(team))


## A tropa seguida morreu ou pontuou: pega a aliada mais perto NA MESMA FAIXA (trocar de
## faixa andando brigaria com a TroopBandLock). Nenhuma, ou só lá atrás (fora do raio): ele
## acaba o tambor e volta pra base, em vez de ficar parado sozinho na frente. ver #segue-tropa
func _keep_anchor(team: String, troop: Dictionary) -> void:
	var anchor: Dictionary = _anchor.get(team, {})
	if anchor.is_empty() or not _followable(anchor, team) or not _in_field(anchor):
		anchor = _nearest_in_band(team, troop)
		var behind := float(troop.get("x", 0.0)) - float(anchor.get("x", 0.0))
		if team == "red":
			behind = -behind
		if anchor.is_empty() or behind > hub.drum_radius(team):
			_until[team] = 0.0
			_anchor[team] = {}
			# Mesma limpeza do carimbo do tambor antes do finish (ver comentario acima).
			troop.erase(KEY)
			hub.finish(team)
			return
		_anchor[team] = anchor
	troop[KEY_ANCHOR] = int(anchor.get("net_id", 0))


func _in_field(anchor: Dictionary) -> bool:
	if game.troop_system._group_count(anchor) <= 0:
		return false
	for troop in game.troops:
		if is_same(troop, anchor):
			return true
	return false


## Aliada que dá pra acompanhar: viva, já dentro do tabuleiro, e não é herói.
func _followable(troop: Dictionary, team: String) -> bool:
	if not hub.eligible(team, troop) or not hub.in_chosen_lane(team, troop):
		return false
	# "hero_lane_team" = HeroLaneUnit.KEY_TEAM (sem citar a classe: ela já dá preload aqui).
	if str(troop.get("team", "")) != team or troop.has("hero_lane_team"):
		return false
	if game.troop_system._group_count(troop) <= 0 or str(troop.get("outro", "")) != "":
		return false
	var x := float(troop.get("x", -1.0))
	return x >= 0.0 and x <= float(game.COLS)


## QUEM ELE VAI ACOMPANHAR: escolhe uma concentração aliada que renda buff sem mandar o
## Gorlas atravessar primeiro até a tropa mais distante. A distância é medida da casa até o
## ponto em que ele vai parar; cada aliada extra no raio só compensa um desvio curto. ver #segue-tropa
func _pick_anchor(team: String) -> Dictionary:
	var ts = game.troop_system
	var radius: float = hub.drum_radius(team) * float(game.CELL)
	var allies: Array = []
	var spots: Array = []
	for troop in game.troops:
		if _followable(troop, team):
			allies.append(troop)
			spots.append(ts._troop_world_position(troop))
	var home: Vector2i = game._hero_cell(team)
	var launch := Vector2(float(home.x), float(home.y))
	var best: Dictionary = {}
	var best_score := INF
	var best_progress := -INF
	for i in allies.size():
		var count := 0
		for j in allies.size():
			if (spots[i] as Vector2).distance_to(spots[j]) <= radius:
				count += 1
		var x := float(allies[i].get("x", 0.0))
		var progress := x if team == "blue" else float(game.COLS) - x
		var band := TroopBandLock.home(allies[i])
		var row := HeroUltimateBand.row_of(game, band) if game.wide_central_lane else float(allies[i].get("lane", game.FIELD_LANE))
		var approach := Vector2(_meet_x(team, allies[i], band), row)
		# A rota curta evita a ida inicial até o núcleo. Um grupo um pouco maior
		# pode justificar um desvio pequeno, mas não uma marcha longa para trás.
		var score := launch.distance_to(approach) - float(count - 1) * 0.2
		if score < best_score - 0.001 or (is_equal_approx(score, best_score) and progress > best_progress):
			best_score = score
			best_progress = progress
			best = allies[i]
	return best


func _nearest_in_band(team: String, troop: Dictionary) -> Dictionary:
	var ts = game.troop_system
	var mine := MarchBand.band_index_for(TroopBandLock.home(troop))
	var center: Vector2 = ts._troop_world_position(troop)
	var best: Dictionary = {}
	var best_dist := INF
	for ally in game.troops:
		if not _followable(ally, team):
			continue
		if game.wide_central_lane and MarchBand.band_index_for(TroopBandLock.home(ally)) != mine:
			continue
		var dist: float = center.distance_to(ts._troop_world_position(ally))
		if dist < best_dist:
			best_dist = dist
			best = ally
	return best


## Marca as tropas aliadas (menos o herói) dentro do raio; o buff expira sozinho se elas saírem.
func _buff_around(team: String, center: Vector2) -> void:
	var radius: float = hub.drum_radius(team) * float(game.CELL)
	var until: float = float(game.animation_clock) + float(TUNING.drum_scan_seconds) * 2.0
	var ts = game.troop_system
	for troop in game.troops:
		if str(troop.get("team", "")) != team or is_drummer(troop) or ts._group_count(troop) <= 0:
			continue
		if not hub.eligible(team, troop):
			continue
		if ts._troop_world_position(troop).distance_to(center) <= radius:
			troop[KEY_BUFF] = until


func _sync_aura(team: String, drumming: bool) -> void:
	var node: Node2D = _aura.get(team, null)
	if drumming and (node == null or not is_instance_valid(node)):
		node = AuraScript.new()
		node.setup(game, team)
		game.add_child(node)
		_aura[team] = node
	elif not drumming and node != null:
		if is_instance_valid(node):
			node.queue_free()
		_aura.erase(team)

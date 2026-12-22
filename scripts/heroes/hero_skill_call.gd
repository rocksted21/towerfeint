extends RefCounted
## Chamado do Zarak: uma tropa até o nível do herói; nv4 chama a leva inteira.
## ver docs/notas/heroes__hero_skill_call.md#progressao
const TUNING = preload("res://tuning/hero_skill_tuning.tres")
const MarksScript = preload("res://scripts/heroes/hero_call_marks.gd")
const BOLT_PATH := "res://scenes/effects/ZarakCallBolt.tscn"
const NO_CELL := Vector2i(-1, -1)
## Na tropa-herói: [x, y] da torre chamada e pra onde ele olha conjurando (viajam no retrato).
const KEY_CELL := "call_cell"
const KEY_FACE := "hero_skill_face"

var game: Node2D
var hub
var fail := ""
## time -> "" / "approach" (descendo) / "cast" (conjurando de frente pra torre).
var _phase := {"blue": "", "red": ""}
var _cell := {"blue": NO_CELL, "red": NO_CELL}
var _deadline := {"blue": 0.0, "red": 0.0}
var _cast_until := {"blue": 0.0, "red": 0.0}
## time -> nó do círculo de fogo na torre (host e cliente).
var _marks := {}
## HOST: bolas de fogo no ar — {team, cell, at}; a leva nasce quando `at` chega.
var _bolts: Array = []


func _init(match_node: Node2D, skills) -> void:
	game = match_node
	hub = skills


## HOST: escolhe a torre e manda o Zarak pra frente dela.
func use(team: String) -> bool:
	fail = ""
	if game.wave_hold != null and game.wave_hold.multiplier(team) <= 0:
		fail = "Leva guardada (JUNTAR): nada pra chamar agora."
		return false
	var cell := _pick_tower(team)
	if cell == NO_CELL:
		fail = "Sem torre pra chamar reforço."
		return false
	var stand_row := _stand_row(cell)
	var band := _stand_band(stand_row)
	var troop: Dictionary = hub.send(team, band, _stand_x(cell), "call")
	if troop.is_empty():
		return false
	troop[KEY_CELL] = [cell.x, cell.y]
	troop[KEY_FACE] = "up" if float(cell.y) < stand_row else "down"
	_cell[team] = cell
	_phase[team] = "approach"
	_deadline[team] = float(game.animation_clock) + float(TUNING.skill_walk_in_max_seconds) + 1.0
	game.status = "%s chama reforço!" % game._team_name(team)
	return true


## A coluna em que ele para: a da torre, presa dentro do tabuleiro (igual ao MAESTRO).
func _stand_x(cell: Vector2i) -> float:
	return float(clampi(int(cell.x), 1, int(game.COLS) - 2))


## A FILEIRA em que ele para: sempre `call_stand_rows_from_tower` fileiras pra DENTRO da lane,
## contadas a partir da PRÓPRIA torre — não da faixa canônica de reforço (MarchBand sempre
## arredonda pra fileira de FORA da zona, ver march_band.gd#feeder-row-of), que fazia o norte e o
## sul pararem a distâncias diferentes da torre quando ela não estava nessa fileira de fora.
## ver docs/notas/heroes__hero_skill_call.md#distancia-simetrica
func _stand_row(cell: Vector2i) -> float:
	var top_row := float(game.FIELD_LANE)
	var bottom_row := top_row + float(game.FIELD_SPAN)
	var offset := float(TUNING.call_stand_rows_from_tower)
	if float(cell.y) < top_row:
		return clampf(float(cell.y) + offset, top_row, bottom_row)
	return clampf(float(cell.y) - offset, top_row, bottom_row)


## Converte a fileira acima na "faixa" (0..1) que `HeroSkills.send`/`HeroLaneUnit.deploy` esperam.
func _stand_band(stand_row: float) -> float:
	if not game.wide_central_lane or float(game.FIELD_SPAN) <= 0.0:
		return 0.0
	return clampf((stand_row - float(game.FIELD_LANE)) / float(game.FIELD_SPAN), 0.0, 1.0)


## Depois da descida ele não anda mais: fica plantado de frente pra torre.
func follow_limit(troop: Dictionary) -> float:
	return float(troop.get("x", 0.0))


## QUAL TORRE: a de nível mais alto (leva maior); empate = a que alimenta a faixa com mais
## inimigos (é onde o reforço defende). A ESPECIAL só se não houver outra (ela tem teto de 1 viva).
func _pick_tower(team: String) -> Vector2i:
	var state = game.tower_system.state
	var threat := HeroUltimateBand.threat_band(game, team)
	var chosen: float = hub.chosen_band(team)
	var level: int = hub.used_level(team)
	var best := NO_CELL
	var best_score := -1
	for cell in game.towers:
		if str(game.towers[cell]) != team or state._is_tower_disabled(cell):
			continue
		var slot: String = state._tower_slot(cell)
		if slot == "mina":
			continue
		if TowerSell.being_sold(game, cell) or (slot == "especial" and level < int(hub.PROGRESSION.special_level)):
			continue
		if chosen >= 0.0 and game.wide_central_lane and MarchBand.band_index_for(MarchBand.for_tower(game, cell)) != MarchBand.band_index_for(chosen):
			continue
		var levels: Array = game.tower_system._tower_reinforcement_levels(cell, slot)
		if not levels.any(func(lv): return int(lv) <= hub.PROGRESSION.max_troop_level(level)):
			continue
		var score: int = int(state._tower_level(cell)) * 10
		if is_equal_approx(MarchBand.nearest_band(MarchBand.for_tower(game, cell)), MarchBand.nearest_band(threat)):
			score += 5
		if str(state._tower_slot(cell)) != "especial":
			score += 100
		if score > best_score:
			best_score = score
			best = cell
	return best


## Todo quadro (host e cliente): a máquina do Zarak em campo (host) e o círculo na torre.
func tick(_delta: float) -> void:
	var client: bool = game.net_match != null and game.net_match.is_client()
	var now := float(game.animation_clock)
	if not client:
		_land_bolts(now)
	for team in ["blue", "red"]:
		var hero: Dictionary = game.hero_lane_unit.unit(team)
		var active: bool = not hero.is_empty() and str(hero.get("hero_skill", "")) == "call" and int(hero.get("hp", 0)) > 0
		_sync_marks(team, hero if active else {})
		if client:
			continue
		if not active:
			_phase[team] = ""
			_cell[team] = NO_CELL
			continue
		_step(team, hero, now)


func _step(team: String, hero: Dictionary, now: float) -> void:
	var cell: Vector2i = _cell[team]
	if str(game.towers.get(cell, "")) != team:
		# A torre caiu ou mudou de dono no caminho: ele volta sem chamar nada.
		_end(team)
		return
	match str(_phase[team]):
		"approach":
			if hub.arrived(hero) or now > float(_deadline[team]):
				_phase[team] = "cast"
				_cast_until[team] = now + float(TUNING.call_cast_seconds)
				hero["hero_skill_cast"] = true
				# A FALA só agora, virado pra torre — como uma conjuração (2026-09-28).
				# ver docs/notas/heroes__hero_skill_call.md#fala-na-conjuracao
				hub.callout(team)
				if game.net_match != null:
					game.net_match.record_skill_callout(team)
		"cast":
			if now >= float(_cast_until[team]):
				_release(team, cell)
				_end(team)
		_:
			_end(team)


## A torre acende e cospe a BOLA DE FOGO até a borda da própria faixa; a leva só nasce quando
## ela chega ali, no MESMO grid (2026-09-28, pedido do usuário: "o spawn da tropa tem que
## nascer no mesmo grid onde a bola de fogo caiu"). ALCANCE alimenta as duas lanes desde o
## início, então manda DUAS bolas — uma por lane (`_reinforcement_landing_spots`).
## ver docs/notas/heroes__hero_skill_call.md#leva-no-mesmo-grid
func _release(team: String, cell: Vector2i) -> void:
	if game.tower_system.state._is_tower_disabled(cell):
		return
	var spots: Array = game.tower_system._reinforcement_landing_spots(cell)
	if spots.is_empty():
		return
	# 1 TROPA SÓ: uma bola, na lane da própria torre (ver #uma-tropa).
	var level: int = hub.used_level(team)
	var single: bool = hub.PROGRESSION.call_single(level)
	if single:
		spots = [spots[0]]
	var from: Vector2 = game.ritual_system._project_footprint_center({"target": cell})
	var dur := float(TUNING.call_bolt_seconds)
	var landings: Array = []
	for spot in spots:
		var to: Vector2 = _spot_world(spot)
		landings.append(to)
		var scene := load(BOLT_PATH) as PackedScene
		var bolt := scene.instantiate() as Node2D if scene != null else null
		if bolt != null:
			bolt.position = from
			game.add_child(bolt)
			var tween := game.create_tween()
			tween.tween_property(bolt, "position", to, dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			tween.tween_callback(bolt.queue_free)
		if game.net_match != null:
			game.net_match.record_ultimate_travel(BOLT_PATH, from, to, dur, 20)
	_bolts.append({"team": team, "cell": cell, "at": float(game.animation_clock) + dur, "spots": spots, "to": landings, "single": single, "level": level})


## O ponto de aterrissagem (coluna + faixa, ver TowerReinforcements._reinforcement_landing_spots)
## em posição de mundo, pra bola de fogo voar até lá.
func _spot_world(spot: Dictionary) -> Vector2:
	var row := MarchBand.row_for_band(game, float(spot.band))
	return game.ORIGIN + Vector2(float(spot.col), row) * game.CELL


## A LEVA EXTRA: a mesma que a torre solta na virada, nascendo em cima do(s) ponto(s) onde a(s)
## bola(s) de fogo caiu/caíram (`cluster_at`, ver tower_reinforcements.gd) — não mais na fila
## comprida da borda.
func _land_bolts(now: float) -> void:
	for i in range(_bolts.size() - 1, -1, -1):
		var b: Dictionary = _bolts[i]
		if now < float(b["at"]):
			continue
		_bolts.remove_at(i)
		var team := str(b["team"])
		var cell: Vector2i = b["cell"]
		# A torre caiu com a bola no ar: a bola chega, mas não tem leva.
		if str(game.towers.get(cell, "")) != team or game.tower_system.state._is_tower_disabled(cell):
			continue
		var pending_before: int = game.pending_troop_spawns.size()
		game.tower_system._spawn_tower_reinforcements([cell], {cell: b.get("spots", [])}, bool(b.get("single", false)), {"skill": true, "max_level": mini(int(b.get("level", 1)), 3)})
		# Marca quem nasceu do CHAMADO: não conta pra reta final (ver hero_skill_final_stretch.gd).
		for p in range(pending_before, game.pending_troop_spawns.size()):
			game.pending_troop_spawns[p]["skill_call"] = true
		if game.match_effects != null:
			for landing in b.get("to", []):
				game.match_effects.spawn_wave_release_shockwave(Vector2(landing), team)
		game.status = "%s chamou uma leva da torre %s!" % [game._team_name(team), game._cell_name(cell)]


func _end(team: String) -> void:
	_phase[team] = ""
	_cell[team] = NO_CELL
	# Apaga o marcador da torre (raio/círculo/chamas) já aqui: a tropa-herói continua viva
	# durante a caminhada de volta (ver hero_skills.gd#volta-andando), e sem isto o KEY_CELL
	# ficava plantado nela e o efeito seguia grudado nele até chegar em casa.
	var hero: Dictionary = game.hero_lane_unit.unit(team)
	if not hero.is_empty():
		hero.erase(KEY_CELL)
	hub.finish(team)


## O círculo de fogo na torre chamada: nasce e morre com o Zarak em campo (host e cliente).
func _sync_marks(team: String, hero: Dictionary) -> void:
	var node: Node2D = _marks.get(team, null)
	var raw: Variant = hero.get(KEY_CELL, [])
	var alive: bool = not hero.is_empty() and raw is Array and (raw as Array).size() >= 2
	if alive and (node == null or not is_instance_valid(node)):
		node = MarksScript.new()
		node.setup(game, team, Vector2i(int(raw[0]), int(raw[1])))
		game.add_child(node)
		_marks[team] = node
	elif not alive and node != null:
		if is_instance_valid(node):
			node.queue_free()
		_marks.erase(team)

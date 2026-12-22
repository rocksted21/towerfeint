extends RefCounted
## hero_skills.gd — A SKILL DE CADA HERÓI (2026-09-27). Um botão só; aqui se decide qual efeito
## ele dispara pelo herói do time (Gorlas TAMBOR, Velara ENCANTO, Zarak CHAMADO, Lumali FUSÃO, Vossan MÁRTIR, Natureza CASCA, Reino Humano ESCUDO REAL) e mora o que os
## três dividem: o herói descer pra lane sem brigar, parar onde a skill manda e a pose.
## Zarak era PORTAL (tirava as tropas da frente do núcleo, recusado) e virou CHAMADO.
## Preload, não class_name. ver docs/notas/heroes__hero_skills.md#cabecalho
const TUNING = preload("res://tuning/hero_skill_tuning.tres")
const PROGRESSION = preload("res://tuning/hero_skill_progression.tres")
const Drum = preload("res://scripts/heroes/hero_skill_march.gd")
const Charm = preload("res://scripts/heroes/hero_skill_charm.gd")
const Call = preload("res://scripts/heroes/hero_skill_call.gd")
const Fuse = preload("res://scripts/heroes/hero_skill_fuse.gd")
const Martyr = preload("res://scripts/heroes/hero_skill_martyr.gd")
const Bark = preload("res://scripts/heroes/hero_skill_bark.gd")
const Royal = preload("res://scripts/heroes/hero_skill_royal_shield.gd")
const FinalStretch = preload("res://scripts/heroes/hero_skill_final_stretch.gd")
const Bubble = preload("res://scripts/ui/skill_callout_bubble.gd")
## Na tropa-herói: qual skill ele está fazendo ("drum"/"charm"/"call"/"fuse"/"martyr"/"bark"/"royal"). Viaja no retrato.
const KEY := "hero_skill"
## Na tropa-herói: pose de conjurar (golpe no lugar). Viaja no retrato pro cliente posar igual.
const KEY_CAST := "hero_skill_cast"
## Herói -> skill. Herói fora da lista ainda não tem skill (o botão fica apagado).
const BY_HERO := {"orc": "drum", "vampire": "charm", "infernal": "call", "slime": "fuse", "religiosos": "martyr", "natureza": "bark", "reino_humano": "royal"}

## A VOLTA PRA BASE anda (2026-09-28, pedido do usuário: "quando a skill termina ele
## teleporta pra base... faça ele retornar andando, natural" — valia pros 4 heróis, não só o
## Zarak). Fica marcado enquanto ele caminha; some quando chega e HeroLaneUnit.retire tira a
## tropa de vez. ver docs/notas/heroes__hero_skills.md#volta-andando
const KEY_RETURNING := "hero_skill_returning"
const KEY_RETURN_FROM_X := "hero_skill_return_from_x"
const KEY_RETURN_FROM_ROW := "hero_skill_return_from_row"
const KEY_RETURN_TARGET_X := "hero_skill_return_target_x"
const KEY_RETURN_TARGET_ROW := "hero_skill_return_target_row"
const KEY_RETURN_DURATION := "hero_skill_return_duration"
const KEY_RETURN_STARTED := "hero_skill_return_started"
const KEY_RETURN_SETTLED := "hero_skill_return_settled"

var game: Node2D
var drum
var charm
var summon
var fuse
var martyr
var bark
var royal
## RETA FINAL do CHAMADO (ver hero_skill_final_stretch.gd).
var final_stretch
var _fail := ""
## Posição do quadro anterior e até quando ele ainda conta como andando (sem piscar).
var _last_pos := {"blue": Vector2.ZERO, "red": Vector2.ZERO}
var _walk_until := {"blue": 0.0, "red": 0.0}
## Balão vivo por time (um novo derruba o velho).
var _bubbles := {}
var _chosen_band := {"blue": -1.0, "red": -1.0}
var _cast_level := {"blue": 1, "red": 1}
var _special_types := {}


func level(team: String) -> int:
	return game.hero_xp.level(team) if game.hero_xp != null else game.hero_lane_unit.tuning.level_for_turn(int(game.beat))


## O degrau e a lane ficam carimbados no uso e viajam na tropa-herói.
func used_level(team: String) -> int:
	var hero: Dictionary = game.hero_lane_unit.unit(team) if game.hero_lane_unit != null else {}
	if is_unit(hero) and int(hero.get("hp", 0)) > 0:
		return int(hero.get("hero_skill_level", _cast_level.get(team, 1)))
	return int(_cast_level.get(team, 1))


func chosen_band(team: String) -> float:
	var hero: Dictionary = game.hero_lane_unit.unit(team) if game.hero_lane_unit != null else {}
	if is_unit(hero) and int(hero.get("hp", 0)) > 0:
		return float(hero.get("hero_skill_band", _chosen_band.get(team, -1.0)))
	return float(_chosen_band.get(team, -1.0))


func eligible(team: String, troop: Dictionary, at_level: int = -1) -> bool:
	if troop.has("hero_lane_team") or troop.has("hero_skill") or troop.has("tower_march_cell"):
		return false
	if not in_target_grid(team, troop):
		return false
	var special: bool = _special_types.has(str(troop.get("type", "")))
	return PROGRESSION.allows(used_level(team) if at_level < 0 else at_level, int(troop.get("visual_level", 1)), special)


## Consulta pura, na escolha e na chegada. A margem usa a linha real de impacto
## do núcleo. Casca, Mártir e Escudo Real continuam podendo defender em casa.
func in_target_grid(team: String, troop: Dictionary) -> bool:
	if team not in ["blue", "red"]:
		return false
	var x := float(troop.get("x", NAN))
	if not is_finite(x) or x < 0.0 or x > float(game.COLS):
		return false
	var movement = game.troop_system.movement
	var enemy_goal: float = movement._score_goal_x(troop, team == "blue")
	var enemy_distance: float = enemy_goal - x if team == "blue" else x - enemy_goal
	if enemy_distance <= float(TUNING.target_core_exclusion_cells):
		return false
	if skill_of(team) in ["bark", "martyr", "royal"]:
		return true
	var home_goal: float = movement._score_goal_x(troop, team != "blue")
	var home_distance: float = x - home_goal if team == "blue" else home_goal - x
	return home_distance > float(TUNING.target_core_exclusion_cells)


## Consulta pura: não aplica TroopBandLock.home dentro das buscas.
func in_chosen_lane(team: String, troop: Dictionary) -> bool:
	var band := chosen_band(team)
	if band < 0.0 or not game.wide_central_lane:
		return true
	var home := float(troop.get("home_band", troop.get("wide_offset", 0.5)))
	return MarchBand.band_index_for(home) == MarchBand.band_index_for(band)


func drum_radius(team: String) -> float:
	return PROGRESSION.drum_radius(used_level(team), float(TUNING.drum_radius_cells))


func _init(match_node: Node2D) -> void:
	game = match_node
	for roster in MatchConfig.HERO_ROSTERS.values():
		_special_types[str(roster.get("especial", ""))] = true
	drum = Drum.new(game, self)
	charm = Charm.new(game, self)
	summon = Call.new(game, self)
	fuse = Fuse.new(game, self)
	martyr = Martyr.new(game, self)
	bark = Bark.new(game, self)
	royal = Royal.new(game, self)
	final_stretch = FinalStretch.new(game)


## Esta tropa é um herói fazendo skill? (não briga, não pontua, não segura a virada)
static func is_unit(troop: Dictionary) -> bool:
	return troop.has(KEY)


func skill_of(team: String) -> String:
	return str(BY_HERO.get(game._hero_id_for_team(team), ""))


func _module(skill: String):
	match skill:
		"drum":
			return drum
		"charm":
			return charm
		"call":
			return summon
		"fuse":
			return fuse
		"martyr":
			return martyr
		"bark":
			return bark
		"royal":
			return royal
	return null


## O EFEITO da skill ainda está no ar? (herói em campo fazendo skill, ou tropa ainda encantada)
## No encanto, a recarga começa depois que a tropa morre ou alcança o núcleo.
func effect_active(team: String) -> bool:
	var hero: Dictionary = game.hero_lane_unit.unit(team) if game.hero_lane_unit != null else {}
	if is_unit(hero):
		return true
	return charm.has_active_charm(team)


## Preço da skill em mana (09-29); 0 = mana desligada, vale a recarga de tempo.
## ver docs/notas/heroes__hero_skills.md#mana
func mana_cost() -> int:
	var mana = game.hero_mana
	if mana == null or not mana.tuning.enabled:
		return 0
	var cost: Variant = mana.tuning.get("skill_cost")
	return maxi(int(cost), 0) if cost != null else 0


## Tem mana pra skill? (sempre sim sem preço)
func mana_ok(team: String) -> bool:
	var cost := mana_cost()
	return cost <= 0 or game.hero_mana.has(team, cost)


## Recarga do herói do time (depois do efeito acabar). Com preço em mana, não há recarga.
func cooldown(team: String) -> float:
	if mana_cost() > 0:
		return 0.0
	match skill_of(team):
		"drum":
			return float(TUNING.cooldown_drum)
		"charm":
			return float(TUNING.cooldown_charm)
		"call":
			return float(TUNING.cooldown_call)
		"fuse":
			return float(TUNING.cooldown_fuse)
		"martyr":
			return float(TUNING.cooldown_martyr)
		"bark":
			return float(TUNING.cooldown_bark)
		"royal":
			return float(TUNING.cooldown_royal)
	return float(TUNING.cooldown_seconds)


func fail_text() -> String:
	return _fail


## Dá pra usar agora? Herói com skill, combate rodando, herói livre em casa e fora de outro show.
func can_use(team: String) -> bool:
	_fail = ""
	if not TUNING.enabled or skill_of(team) == "":
		_fail = "Este herói não tem skill disponível."
		return false
	if game.game_over:
		_fail = "A partida já terminou."
		return false
	if game.hero_lane_unit == null:
		_fail = "SKILL indisponível agora."
		return false
	# live(): no cliente online o combate nunca é armado (ver combat_phase.gd#live).
	if game.combat_phase == null or not game.combat_phase.live() or game.combat_phase.settling():
		_fail = "A SKILL só pode ser usada durante o combate."
		return false
	# RETA FINAL: a leva normal já está chegando no núcleo; um CHAMADO agora só seguraria a virada.
	if skill_of(team) == "call" and final_stretch.closed():
		_fail = "Reta final: CHAMADO só na próxima virada."
		return false
	if game.hero_lane_unit.deployed(team):
		_fail = "Herói já está em campo."
		return false
	if not game.ritual_system._hero_is_idle(team):
		_fail = "Herói ocupado com outra ação."
		return false
	if game.hero_stun != null and game.hero_stun.stunned(team):
		_fail = "Herói está atordoado."
		return false
	if game.hero_ultimate_system != null and game.hero_ultimate_system.is_showing(team):
		_fail = "Aguarde o Ultimate terminar."
		return false
	if not mana_ok(team):
		_fail = "Sem mana pra SKILL."
		return false
	if game.tower_health != null and game.tower_health.guard != null and game.tower_health.guard.locked(team):
		_fail = "Herói indo defender."
		return false
	if game.hero_home_task != null and game.hero_home_task.locked(team):
		_fail = "Herói meditando."
		return false
	# Consulta do botão/carta/IA: nível de agora e qualquer lane, sem reutilizar o
	# degrau ou a lane carimbados no encanto anterior. O host revalida no uso.
	if skill_of(team) == "charm" and not charm.has_target(team):
		_fail = charm.no_target_text()
		return false
	return true


## HOST: dispara a skill do herói do time. false = não deu (`fail_text` diz por quê).
func use(team: String, band: float = -1.0) -> bool:
	_fail = "SKILL indisponível agora — herói ocupado."
	if not can_use(team):
		_show_fuse_failure(team, _fail)
		return false
	if not is_finite(band) or (band != -1.0 and not HeroUltimateBand.choices(game).has(band)):
		_fail = "Lane inválida para a SKILL."
		return false
	_chosen_band[team] = band
	_cast_level[team] = level(team)
	var module = _module(skill_of(team))
	if module == null or not module.use(team):
		if module != null and module.fail != "":
			_fail = module.fail
		_show_fuse_failure(team, _fail)
		return false
	# Paga só depois de a skill sair de verdade (o módulo pode recusar sem alvo).
	if mana_cost() > 0:
		game.hero_mana.spend(team, mana_cost())
	# CHAMADO fala só quando vira pra torre e começa a conjurar, não já ao sair
	# (pedido do usuário: "como se fosse uma conjuração") — ver hero_skill_call.gd#fala-na-conjuracao.
	if skill_of(team) != "call":
		callout(team)
		if game.net_match != null:
			game.net_match.record_skill_callout(team)
	return true


## A FUSÃO não tinha motivo visível ao falhar: o som tocava, mas `game.status` não aparece na HUD.
## Mostra a causa perto da Lumali; no online o alerta também segue no retrato do host.
func _show_fuse_failure(team: String, message: String) -> void:
	if skill_of(team) != "fuse" or game.ritual_system == null or message == "":
		return
	var color: Color = game.BLUE if team == "blue" else game.RED
	game.ritual_system._show_floating_alert("FUSÃO: " + message, color, game._hero_cell(team))


## O BALÃO DA FALA em cima do herói (host aqui; cliente pelo retrato, "skcall").
## ver docs/notas/ui__skill_callout_bubble.md#cabecalho
func callout(team: String) -> void:
	var text := str(TUNING.callout_lines.get(skill_of(team), ""))
	if not TUNING.callout_enabled or text == "" or game.hud == null:
		return
	if is_instance_valid(_bubbles.get(team)):
		_bubbles[team].queue_free()
	var bubble = Bubble.new()
	bubble.life = float(TUNING.callout_seconds)
	bubble.lift = TUNING.callout_lift
	bubble.setup(game, team, text, int(TUNING.callout_font_size), game.BLUE if team == "blue" else game.RED)
	game.hud.add_child(bubble)
	_bubbles[team] = bubble


## HOST: o herói desce do platô direto até `stand_x` na faixa `band`, sem brigar. A duração da
## descida sai da distância, com teto. Devolve a tropa-herói ({} = não desceu).
func send(team: String, band: float, stand_x: float, skill: String, target_lane: int = -1) -> Dictionary:
	if not game.hero_lane_unit.deploy(team, band):
		return {}
	var troop: Dictionary = game.hero_lane_unit.unit(team)
	troop[KEY] = skill
	troop["hero_skill_level"] = int(_cast_level[team])
	troop["hero_skill_band"] = float(_chosen_band[team])
	troop["move_speed_scale"] = float(troop.get("move_speed_scale", 1.0)) * float(TUNING.skill_hero_speed_mult)
	stand_x = clampf(stand_x, 0.0, float(game.COLS))
	var from_x := float(troop.get("intro_walk_from_x", troop.get("x", 0.0)))
	var from_row := float(troop.get("intro_walk_from_lane", troop.get("lane", 0.0)))
	var to_lane: float = float(game.FIELD_LANE) if game.wide_central_lane or target_lane < 0 else float(target_lane)
	var to_row := HeroUltimateBand.row_of(game, band) if game.wide_central_lane else to_lane
	var dist := Vector2(stand_x - from_x, to_row - from_row).length()
	var speed := maxf(float(game.TROOP_SPEED) * float(troop.get("move_speed_scale", 1.0)), 0.01)
	troop["intro_target_lane"] = int(round(to_lane))
	troop["intro_walk_target_x"] = stand_x
	troop["intro_walk_duration"] = clampf(dist / speed, 0.25, float(TUNING.skill_walk_in_max_seconds))
	return troop


## Quanto a descida do platô até `stand_x` vai levar (mesma conta do `send`, sem descer).
## O ENCANTO usa pra mirar onde o alvo VAI estar quando ela chegar.
func walk_seconds(team: String, band: float, stand_x: float) -> float:
	var from: Vector2i = game._hero_cell(team)
	var to_row := HeroUltimateBand.row_of(game, band)
	var dist := Vector2(clampf(stand_x, 0.0, float(game.COLS)) - float(from.x), to_row - float(from.y)).length()
	var speed := maxf(float(game.TROOP_SPEED) * float(game.hero_lane_unit.tuning.speed_mult) * float(TUNING.skill_hero_speed_mult), 0.01)
	return clampf(dist / speed, 0.25, float(TUNING.skill_walk_in_max_seconds))


## A descida do platô já acabou? (antes disso o herói não conta como "chegou")
static func arrived(troop: Dictionary) -> bool:
	return str(troop.get("intro", "")) != "walking_in"


## TroopMovement pergunta todo quadro (host e cliente): até onde o herói da skill pode avançar.
func follow_limit(troop: Dictionary) -> float:
	var module = _module(str(troop.get(KEY, "")))
	if module == null:
		return float(troop.get("x", 0.0))
	return module.follow_limit(troop)


## HeroLaneUnit._is_marching: ele anda quando o x anda (folga curta pra não piscar).
func walking(team: String, troop: Dictionary) -> bool:
	var now := float(game.animation_clock)
	var pos := Vector2(float(troop.get("x", 0.0)), game._troop_visual_row(troop))
	if pos.distance_to(_last_pos[team]) > 0.004:
		_walk_until[team] = now + 0.15
	_last_pos[team] = pos
	return now < float(_walk_until[team])


## HeroLaneUnit._drive_pose: conjurando = golpe no lugar (até ter a folha própria).
static func casting(troop: Dictionary) -> bool:
	return bool(troop.get(KEY_CAST, false))


## Todo quadro de simulação (host e cliente).
func tick(delta: float) -> void:
	if game.hero_lane_unit == null:
		return
	drum.tick(delta)
	charm.tick(delta)
	summon.tick(delta)
	fuse.tick(delta)
	martyr.tick(delta)
	bark.tick(delta)
	royal.tick(delta)
	final_stretch.tick()
	_advance_returns()


## Fim da skill: NÃO tira o herói de campo na hora — ele fica marcado "voltando" e
## HeroLaneUnit.retire só roda quando a caminhada de _advance_returns chega em casa (senão
## ele sumia da faixa e reaparecia teleportado na base, sem passo nenhum).
## ver docs/notas/heroes__hero_skills.md#volta-andando
func finish(team: String) -> void:
	var troop: Dictionary = game.hero_lane_unit.unit(team)
	if troop.is_empty():
		game.hero_lane_unit.retire(team)
		return
	# IDEMPOTENTE: com a tropa-herói ainda em campo (de propósito, durante a caminhada — ver
	# abaixo), o `_step` de cada skill cai no `_` (fase "") e chama `finish` de novo TODO quadro.
	# Sem esta trava, cada chamada reiniciava o cronômetro da volta e ele nunca chegava (t sempre 0).
	if bool(troop.get(KEY_RETURNING, false)):
		return
	troop.erase(KEY_CAST)
	var home: Vector2i = HeroMotion.home_cell(game, team)
	var from_row: float = game._troop_visual_row(troop)
	var troop_grid_pos := Vector2(
		game.ORIGIN.x + float(troop.get("x", 0.0)) * float(game.CELL),
		game.ORIGIN.y + from_row * float(game.CELL)
	)
	var formation_offset: Vector2 = game.troop_system._troop_world_position(troop) - troop_grid_pos
	var target_world: Vector2 = HeroMotion.lane_body_home_troop_pos(
		game,
		team,
		float(game.hero_lane_unit.tuning.lane_body_lift_px),
		formation_offset
	)
	var target_grid: Vector2 = (target_world - game.ORIGIN) / float(game.CELL)
	# Ele já era uma fileira ABSOLUTA fora da lane larga (fora de FIELD_LANE, sem faixa/offset).
	troop["lane"] = from_row
	troop["wide_offset"] = 0.0
	troop[KEY_RETURN_FROM_X] = float(troop.get("x", 0.0))
	troop[KEY_RETURN_FROM_ROW] = from_row
	troop[KEY_RETURN_TARGET_X] = target_grid.x
	troop[KEY_RETURN_TARGET_ROW] = target_grid.y
	var dist := Vector2(target_grid.x - float(troop.get("x", 0.0)), target_grid.y - from_row).length()
	var speed := maxf(float(game.TROOP_SPEED) * float(troop.get("move_speed_scale", 1.0)), 0.01)
	troop[KEY_RETURN_DURATION] = clampf(dist / speed, 0.25, float(TUNING.skill_walk_in_max_seconds))
	troop[KEY_RETURN_STARTED] = float(game.animation_clock)
	troop[KEY_RETURNING] = true


## HOST: avança o passo da volta pra casa de quem terminou a skill (ver `finish`). O cliente
## não mexe em posição própria — ela chega pelo retrato, igual à ida (`intro_walk_*`).
func _advance_returns() -> void:
	if game.net_match != null and game.net_match.is_client():
		return
	var now := float(game.animation_clock)
	for team in ["blue", "red"]:
		var troop: Dictionary = game.hero_lane_unit.unit(team)
		if troop.is_empty() or not bool(troop.get(KEY_RETURNING, false)):
			continue
		var duration: float = maxf(float(troop.get(KEY_RETURN_DURATION, 0.25)), 0.001)
		var t: float = clampf((now - float(troop.get(KEY_RETURN_STARTED, now))) / duration, 0.0, 1.0)
		troop.x = lerpf(float(troop.get(KEY_RETURN_FROM_X, troop.x)), float(troop.get(KEY_RETURN_TARGET_X, troop.x)), t)
		troop.lane = lerpf(float(troop.get(KEY_RETURN_FROM_ROW, troop.lane)), float(troop.get(KEY_RETURN_TARGET_ROW, troop.lane)), t)
		if t >= 1.0:
			# Deixa HeroLaneUnit.sync desenhar um quadro no ponto exato antes de
			# trocar o corpo-cena pela arte parada da base. Sem essa passada, a
			# troca acontecia logo depois de atualizar a coordenada e podia parecer
			# um último teleporte perto de casa.
			if bool(troop.get(KEY_RETURN_SETTLED, false)):
				troop.erase(KEY_RETURN_SETTLED)
				game.hero_lane_unit.retire(team)
			else:
				troop[KEY_RETURN_SETTLED] = true

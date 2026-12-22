extends RefCounted
class_name HeroLaneUnit
## hero_lane_unit.gd — O HERÓI EM CAMPO (2026-09-18). O ULTIMATE deixou de ser
## um apagador de virada e virou a ENTRADA do herói na faixa escolhida como
## uma unidade de combate de verdade: uma PORRADA do próprio exército no
## NÍVEL 4 (pedido do usuário: "o herói entra realmente ali no campo de
## batalha, vira mais uma tropa... tropa nível 4").
##
## POR QUE ISTO NERFA SOZINHO: virando tropa ele cai na VAGA DE BRIGA
## (TroopPairing/TroopBandDodge) — segura UM inimigo por vez e o resto passa
## ao lado. O nerf sai da regra que já existe, não de número novo; a virada
## continua fechando porque ninguém mais é apagado do campo.
##
## Mesmo molde da TORRE MARCHANDO (scripts/towers/tower_march.gd): uma tropa
## de verdade em game.troops carrega vida, marcha e briga, e o CORPO do herói
## — que continua sendo desenhado pela HeroLayer de sempre, não por um corpo
## de tropa — é colado em cima dela todo quadro. Por isso `visual_nodes` fica
## vazio: quem desenha é HeroMotion.draw_pos -> renderer._draw_hero.
##
## Números em res://tuning/hero_lane_unit_tuning.tres.
## ver docs/notas/heroes__hero_lane_unit.md#cabecalho
const DEFAULT_TUNING: HeroLaneUnitTuning = preload("res://tuning/hero_lane_unit_tuning.tres")

## Carimbo na tropa: "este corpo é o herói de tal time". String simples de
## propósito — assim ela viaja no retrato sem entrar em NetMatch._SKIP_KEYS e
## o cliente reconhece o herói pelo mesmo teste que o host.
## ver docs/notas/heroes__hero_lane_unit.md#key-team
const KEY_TEAM := "hero_lane_team"
const HeroSkills = preload("res://scripts/heroes/hero_skills.gd")
## ENTRADA TRIUNFAL do ULT: salto, pouso e golpe de entrada (hero_ult_entry.gd).
const UltEntry = preload("res://scripts/heroes/hero_ult_entry.gd")
## Identidade visual autoritativa do herói. O cliente não deve depender do
## MatchConfig local para desenhar o herói remoto: em salas online o loadout
## pode ser atualizado depois que a cena já foi criada.
const KEY_HERO := "hero_lane_hero_id"

var game: Node2D
var tuning: HeroLaneUnitTuning

## time -> tropa (a MESMA referência que está em game.troops).
var _units: Dictionary = {}
## time -> motivo ("death"/"score"/"clear"): fim pedido de dentro de um laço,
## fechado no próximo tick. Mesmo padrão de TowerMarch._finish_pending.
var _finish_pending: Dictionary = {}
var _next_sweep_at := 0.0
## time -> instante em que ele ficou SOZINHO no campo (ver #corrida-sozinho).
var _solo_since: Dictionary = {}
## PASSO COM FOLGA (2026-09-30): o lado só vira depois de andar isto (células) pro outro
## lado, e a última direção vale por MOTION_HOLD s parado. ver docs/notas/heroes__hero_lane_unit.md#passo-com-folga
const MOTION_DEADBAND := 0.04
const MOTION_HOLD := 0.2
## time -> {pos, dir, at}. Memória LOCAL do passo: em game.hero_animation o retrato do
## host a sobrescrevia no cliente (a posição do HOST, adiantada) e ele virava 1 quadro por retrato.
var _motion: Dictionary = {}
## O CORPO DELE EM CAMPO é a cena pronta do herói, não o recorte de folha na
## unha (2026-09-18, ver scripts/heroes/hero_lane_body.gd).
var body: HeroLaneBody
## O MAESTRO (ultimate de LOJA, 2026-09-21): quando ele está equipado o herói
## não marcha — para na coluna de entrada e rege uma torre da própria faixa.
## Todo o vínculo mora em scripts/heroes/hero_maestro.gd; aqui só entram os
## quatro pontos em que a unidade muda de comportamento.
var maestro: HeroMaestro
## O SAQUE (ultimate de loja): o baú salta no começo do ultimate; ele atravessa,
## recolhe-o perto do núcleo, rouba ouro e volta. Ver hero_looter.gd.
var looter: HeroLooter
## O salto/pouso/golpe de entrada do ULT (ver hero_ult_entry.gd).
var entry: UltEntry


func _init(match_node: Node2D, custom_tuning: HeroLaneUnitTuning = null) -> void:
	game = match_node
	tuning = custom_tuning if custom_tuning != null else DEFAULT_TUNING
	body = HeroLaneBody.new(game, tuning)
	maestro = HeroMaestro.new(game)
	looter = HeroLooter.new(game)
	entry = UltEntry.new(game)


## RenderHeroes pergunta isto antes de desenhar o herói na unha: com o
## corpo-cena em campo, quem desenha é o nó.
func body_active(team: String) -> bool:
	return body != null and body.active(team)


## Esta tropa é um herói? Teste de uma chave, usado por todo mundo que precisa
## tratar o herói diferente (morte sem corpo caído, corpo que não é da tropa).
static func is_unit(troop: Dictionary) -> bool:
	return troop.has(KEY_TEAM)


static func team_of(troop: Dictionary) -> String:
	return str(troop.get(KEY_TEAM, ""))


# ─────────────────────────── leitura ───────────────────────────

## O herói de `team` está na faixa agora? Pergunta feita por HeroMotion
## (posição de desenho), HeroBody (ele para de empurrar) e pelo contorno.
func deployed(team: String) -> bool:
	var troop: Variant = _units.get(team)
	return troop is Dictionary and int((troop as Dictionary).get("hp", 0)) > 0


## A tropa dele, ou {}.
func unit(team: String) -> Dictionary:
	var troop: Variant = _units.get(team)
	return troop if troop is Dictionary else {}


## HOST: SUBIU DE NÍVEL EM CAMPO (XP, 10-01) — a tropa dele troca de degrau na hora.
## ver docs/notas/match__hero_xp.md#ult-ao-vivo
func relevel(team: String, level: int) -> void:
	if deployed(team):
		HeroLanePower.relevel(game, unit(team), level, tuning)


## Onde o corpo dele tem que ser desenhado: a posição da TROPA, não a da
## célula. É isto que faz o herói deslizar junto da linha em vez de saltar de
## célula em célula (ver HeroMotion.draw_pos).
func world_pos(team: String) -> Vector2:
	var troop := unit(team)
	if troop.is_empty():
		return Vector2.ZERO
	return game.troop_system._troop_world_position(troop)


## Alguém em campo? (atalho pra quem só quer saber se tem herói na faixa)
func any_deployed() -> bool:
	return deployed("blue") or deployed("red")


# ─────────────────────────── entrada ───────────────────────────

## A coluna onde ele pousa na faixa `band` — a mesma do deploy; a carta do ULTIMATE
## desenha o pino aqui (card_lane_pick.gd).
func landing_col(team: String, band: float, mode: String = "") -> float:
	# GUERREIRO e ATIRADOR entram na mesma coluna nas duas faixas, um grid à
	# frente da base (pedido do usuário 2026-10-01).
	var entry_col: int
	if mode == HeroUltimateMode.NORMAL or mode == HeroUltimateMode.GUNNER:
		entry_col = tuning.warrior_entry_column
	else:
		# Os outros modos conservam suas colunas: norte e sul ainda podem diferir
		# até revisarmos os pontos de entrada deles.
		entry_col = tuning.entry_column_south if band > 0.5 else tuning.entry_column
	# MAESTRO nasce mais à frente para tomar a torre (ver #frente-da-batalha).
	if mode == HeroUltimateMode.MAESTRO:
		entry_col += tuning.front_advance_columns
	return float(entry_col) if team == "blue" else float(game.COLS - 1 - entry_col)


## O herói desce pra faixa `band` (0..1 dentro da lane larga — ver MarchBand).
## Chamado pelo fim da apresentação do ultimate, com o mundo já andando.
## ver docs/notas/heroes__hero_lane_unit.md#deploy
## `ult_entry`: veio do ULT (não da skill/campo) — com o modo normal ele entra SALTANDO.
func deploy(team: String, band: float, mode: String = "", ult_entry: bool = false) -> bool:
	if not tuning.enabled or deployed(team):
		return false
	if team != "blue" and team != "red":
		return false
	var roster: Dictionary = game.HERO_TROOP_ROSTER.get(team, {})
	# ATIRADOR (ultimate de loja): ele veste o ALCANCE do exército em vez da
	# PORRADA, e com isso herda mira, distância de parada, escolta e tiro sem
	# uma linha de combate nova (ver HeroGunner).
	var gunner := mode == HeroUltimateMode.GUNNER
	var troop_type := HeroGunner.troop_type(game, team) if gunner else str(roster.get("melee_base", "skeleton"))
	# De onde ele sai: a célula em que o herói está AGORA (o platô), pra descida
	# até a faixa ser andada e não teletransportada.
	var from_cell: Vector2i = game._hero_cell(team)
	var from_world: Vector2 = HeroMotion.draw_pos(game, team)
	var from_row: float = float(from_cell.y)
	var col := landing_col(team, band, mode)
	# MAESTRO: nasce na coluna do GUERREIRO e anda até a torre inimiga. A torre
	# é escolhida aqui só pra saber se o item vale nesta faixa — sem torre
	# inimiga nela, a entrada segue sendo a normal.
	var maestro_cells: Array = []
	if mode == HeroUltimateMode.MAESTRO:
		maestro_cells = maestro.plan(team, band)
	# Nível do herói (XP, 2026-10-01). Sem o XP: pela virada (1-4 nv1, 5-9 nv2, 10-14 nv3, 15+ nv4).
	var level: int = game.hero_xp.level(team) if game.hero_xp != null else tuning.level_for_turn(int(game.beat))
	var troop: Dictionary = game.troop_system.movement._make_troop(team, int(game.FIELD_LANE), col, troop_type, level, band)
	# A descida do platô até a faixa, igual à da TORRE MARCHANDO.
	var target_row: float = float(game.FIELD_LANE) + (float(game.FIELD_SPAN) * band if game.wide_central_lane else 0.0)
	var speed: float = maxf(float(game.TROOP_SPEED) * tuning.speed_mult, 0.01)
	# `_make_troop` começa na coluna de entrada. A posição visual precisa nascer
	# na casa real antes do primeiro tick de movimento, senão o corpo pisca na
	# coluna da lane e parece sair pelo núcleo antes de seguir até o alvo.
	troop.x = float(from_cell.x)
	troop.lane = from_row
	troop["intro"] = "walking_in"
	troop["intro_walk_started"] = game.animation_clock
	troop["intro_walk_from_lane"] = from_row
	# A entrada vai direto da coluna atual até a coluna da tropa. Sem arco ou
	# balanço: a direção vertical fica por conta da animação up/down e o corpo
	# não pode perder velocidade por causa de uma trajetória decorativa.
	troop["intro_walk_from_x"] = float(from_cell.x)
	troop["intro_walk_target_x"] = col
	troop["intro_walk_arc_x"] = 0.0
	troop["intro_target_lane"] = int(game.FIELD_LANE)
	troop["intro_target_wide_offset"] = band
	troop["intro_walk_duration"] = clampf(absf(target_row - from_row) / speed, tuning.walk_in_min_seconds, tuning.walk_in_max_seconds)
	troop["move_speed_scale"] = tuning.speed_mult
	if mode == HeroUltimateMode.MAESTRO:
		# O pé nasce exatamente onde o corpo estava, incluindo o offset da casa.
		var formation_offset: Vector2 = game.troop_system._group_formation_offset(troop)
		var from_grid: Vector2 = (from_world - formation_offset - Vector2(0.0, tuning.lane_body_lift_px) - game.ORIGIN) / float(game.CELL)
		var middle_x := float(game.COLS - 1) * 0.5
		var middle_row := float(game.FIELD_LANE) + (float(game.FIELD_SPAN) * 0.5 if game.wide_central_lane else 0.0)
		troop.x = from_grid.x
		troop.lane = from_grid.y
		troop["intro_walk_from_x"] = from_grid.x
		troop["intro_walk_from_lane"] = from_grid.y
		troop["intro_walk_via_x"] = middle_x
		troop["intro_walk_via_lane"] = middle_row
		troop["intro_walk_target_x"] = middle_x
		troop["intro_walk_duration"] = HeroMaestro.tuning().entry_seconds
		troop["move_speed_scale"] = HeroMaestro.tuning().travel_speed_mult
	troop[KEY_TEAM] = team
	# A identidade viaja junto com a unidade. O `team` continua sendo a marca
	# de regra, mas o id evita que o cliente caia no fallback visual (esqueleto)
	# quando o retrato remoto chega antes da configuração local.
	troop[KEY_HERO] = game._hero_id_for_team(team)
	if ult_entry and mode == HeroUltimateMode.NORMAL:
		var alias := str(game.troop_system._troop_render_alias(str(troop[KEY_HERO])))
		if UltEntry.available(alias):
			entry.begin(troop, alias)
	# Ele ocupa espaço de verdade: sem isto usaria o raio do esqueleto (12px) e
	# a linha inteira andaria por cima do corpo dele.
	troop["separation_radius_px"] = tuning.body_radius_pixels
	# A barra de vida sobe: o sprite do herói é bem mais alto que o de uma
	# tropa e os 24px padrão caíam na cara dele (ver RenderTroops.
	# _draw_troop_health_bar e #barra-de-vida na nota).
	troop["hp_bar_lift_px"] = tuning.hp_bar_lift_px
	# A BARRA DA TROPA ESPECIAL (2026-09-19, pedido do usuário): larga, grossa,
	# com moldura e tracinhos. Sem isto ele herdaria a barrinha de 20px da
	# PORRADA, que é o tipo com que ele entra em campo.
	# ver docs/notas/heroes__hero_lane_unit.md#barra-de-vida
	troop["hp_bar_especial"] = tuning.hp_bar_especial
	# Vida e ataque da escada PRÓPRIA do herói, acima da tropa do mesmo nível.
	HeroLanePower.apply(game, troop, troop_type, level, tuning)
	# SEM CORPO DE TROPA: quem desenha o herói é a HeroLayer (ver o cabeçalho).
	# _make_troop já instanciou um corpo do tipo da porrada — ele sai agora,
	# senão o jogador veria DOIS sprites no mesmo ponto.
	game.troop_system._free_troop_visual(troop)
	troop["visual_nodes"] = []
	game.troops.append(troop)
	_units[team] = troop
	# O vínculo fecha DEPOIS da tropa montada, porque ele mexe nela (freia,
	# engrossa a vida e carimba). Sem torre na faixa `maestro_cells` ficou vazia
	# lá em cima e a entrada segue sendo a marcha normal.
	if not maestro_cells.is_empty():
		maestro.begin(team, troop, maestro_cells)
	if gunner:
		HeroGunner.apply(troop)
	if mode == HeroUltimateMode.LOOTER:
		looter.begin(troop)
	_set_outline(team, false)
	body.spawn(team)
	return true


# ─────────────────────────── o quadro ───────────────────────────

func tick(delta: float) -> void:
	entry.tick_camera()
	var client: bool = game.net_match != null and game.net_match.is_client()
	if client and not game.hero_ultimate_active.is_empty():
		looter.sync_ultimate_flight(game.hero_ultimate_active)
	if not _finish_pending.is_empty():
		if client:
			# CLIENTE: quem tira o herói do campo é o HOST — o retrato apaga a
			# tropa e _sweep(client) despeja o corpo. _finish mexeria em
			# game.troops por conta própria e brigaria com o retrato seguinte.
			_finish_pending.clear()
		else:
			var pending := _finish_pending.duplicate()
			_finish_pending.clear()
			for team in pending:
				_finish(str(team), str(pending[team]))
	if _units.is_empty():
		# Ele saiu de campo sem passar por _finish (o cliente apaga o registro
		# na varredura): o arco do MAESTRO tem que morrer junto.
		if maestro.any_active():
			maestro.sweep(_units)
		# O baú do SAQUE segue o herói DEPOIS dele sair de campo — é justo
		# quando _units está vazio que ele está voltando pra casa.
		looter.sweep()
		return
	var now := float(game.animation_clock)
	if now >= _next_sweep_at:
		_next_sweep_at = now + tuning.sweep_seconds
		_sweep(client)
		maestro.sweep(_units, client)
		looter.sweep()
	for team in _units.keys():
		_place(str(team), _units[team], delta)


## O CORPO DO HERÓI EM CIMA DA TROPA. A célula (game.blue_cell/red_cell) segue
## junto porque ela continua sendo a verdade de regra pro resto do jogo
## (câmera, ritual, alcance); o desenho sai da posição contínua da tropa, por
## HeroMotion.draw_pos.
## ver docs/notas/heroes__hero_lane_unit.md#place
func _place(team: String, troop: Dictionary, delta: float = 0.0) -> void:
	var pos: Vector2 = game.troop_system._troop_world_position(troop)
	var cell := Vector2i(
		clampi(int(round((pos.x - game.ORIGIN.x) / float(game.CELL))), 0, game.COLS - 1),
		clampi(int(round((pos.y - game.ORIGIN.y) / float(game.CELL))), 0, game.ROWS - 1)
	)
	if team == "blue":
		game.blue_cell = cell
	else:
		game.red_cell = cell
	# CHEGOU NA TORRE? Só o herói passa por aqui (uma tropa), e medir isto na
	# varredura de 0,5 s faria ele passar direto pela torre.
	maestro.check_arrival(team, troop, delta)
	# SAQUE: rouba no núcleo e recolhe o baú que já pousou no último grid da lane.
	if looter.check_arrival(team, troop):
		_finish_pending[team] = "score"
	_drive_pose(team, troop)


## Mantido como opção experimental de tuning, mas desligado por padrão: a
## marcha principal do herói deve ser a mesma da unidade de combate, sem um
## movimento visual extra brigando com o pathing da tropa.
func _apply_lane_weave(team: String, troop: Dictionary) -> void:
	if not tuning.weave_enabled or not game.wide_central_lane:
		return
	if str(troop.get("intro", "")) == "walking_in":
		return
	if game.troop_system._is_engaged(troop):
		return
	var phase := 0.0 if team == "blue" else PI
	var visual_phase := float(troop.get("hero_weave_phase", 0.0))
	var home_band := float(troop.get("home_band", troop.get("wide_offset", 0.5)))
	var desired := home_band + sin(float(game.animation_clock) * tuning.weave_speed + phase + visual_phase) * tuning.weave_amplitude
	troop["wide_offset"] = TroopBandLock.clamp_to_home(game, game.troop_system, troop, desired)


## A POSE. O herói não tem corpo de tropa, então nada dentro do sistema de
## tropas anima ele — quem escolhe walk/attack/idle é isto aqui, lendo o
## estado da tropa e escrevendo em game.hero_animation (a mesma bandeja que
## renderer._draw_hero já lê pro herói andando pelo tabuleiro).
## ver docs/notas/heroes__hero_lane_unit.md#pose
func _drive_pose(team: String, troop: Dictionary) -> void:
	var state: Dictionary = game.hero_animation.get(team, {})
	var now: float = float(game.animation_clock)
	# ENTRADA TRIUNFAL: enquanto salta/pousa/golpeia, a pose é dela (ver hero_ult_entry.gd).
	if entry.drive(team, troop, body):
		return
	# OU ELE BATE, OU ELE ANDA (2026-09-18, relato do usuário: "ela tá fazendo o
	# ataque e andando ao mesmo tempo... depois que acabou a briga ela foi
	# direto pro núcleo com a animação de ataque rodando").
	#
	# `attack_started` NÃO é zerado quando a briga acaba — o sistema de tropas
	# usa o carimbo como INÍCIO de uma janela e considera "atacando" só
	# enquanto a animação dura (ver TroopVisuals._build_visual_state). Aqui o
	# teste era `>= 0`, então o primeiro golpe da partida prendia ele na pose
	# de ataque pra sempre. Mesma régua da tropa agora, medida na folha DELE:
	# passada a janela, a marcha volta a mandar.
	# ver docs/notas/heroes__hero_lane_unit.md#pose
	var marching := _is_marching(troop)
	var mode := "walk" if marching else "idle"
	if not marching and _attack_window_open(team, troop, now):
		mode = "attack"
	# SKILL conjurando (encanto/chamado/fusão): pose própria; sem ela, golpe no lugar.
	# CHAMADO tem alvo direcional (hero_skill_face, ver hero_skill_call.gd) e a pose de
	# skill só existe de lado (hero_skill_frames.gd) — pra ele virar pra torre de verdade,
	# fica sempre no "attack" (que já tem attack_up/down) em vez da pose skill_side.
	elif HeroSkills.casting(troop):
		mode = "skill" if body.has_skill(team) and not troop.has("hero_skill_face") else "attack"
	# REGENDO: a pose de comando, escolhida no .tres (HeroMaestroTuning.
	# pose_mode). Hoje "attack" — a folha "maestro_side" ainda não existe, e
	# parado em idle ele parecia travado em vez de canalizando.
	elif HeroMaestro.is_holding(troop):
		mode = HeroMaestro.pose_mode()
	# TAMBOR: a skill inteira é a pose (puxa o tambor e marcha tocando), andando ou parado.
	if str(troop.get(HeroSkills.KEY, "")) == "drum" and body.has_skill(team):
		mode = "skill"
	# A volta da skill usa a animação de caminhada normal. A pose do tambor fica
	# reservada para a ida e o período em que ele acompanha as tropas.
	if bool(troop.get(HeroSkills.KEY_RETURNING, false)):
		mode = "walk"
	if str(state.get("mode", "")) != mode:
		state["mode"] = mode
		state["mode_started"] = now
	# `walk_until` é o que renderer._draw_hero testa pra escolher a folha de
	# caminhada; renovado todo quadro enquanto ele anda, como um prazo curto.
	state["walk_until"] = now + 0.2 if mode == "walk" else 0.0
	if mode == "walk":
		state["walk_started"] = float(state.get("walk_started", now))
	# Ele encara o inimigo: é uma tropa na linha, não o herói virado pra tela.
	# Segurando a torre, encara A TORRE (up/down) — ver hero_maestro.hold_facing.
	var facing := maestro.hold_facing(team) if HeroMaestro.is_holding(troop) else _intro_facing(troop)
	# SKILL conjurando virada pra algo fora da lane (CHAMADO olha pra torre, ver hero_skill_call.gd).
	if HeroSkills.casting(troop) and troop.has("hero_skill_face"):
		facing = str(troop["hero_skill_face"])
	# A pose de skill só existe de lado: encara o lado do inimigo.
	if mode == "skill":
		facing = "side"
	state["facing"] = facing
	var side_flip: bool = team == "blue"
	if HeroLooter.is_returning(troop):
		side_flip = not side_flip
	# O lado acompanha o deslocamento real. As casas atuais ficam no meio do tabuleiro,
	# então voltar para casa pode significar andar no mesmo sentido do avanço do time.
	# Usar o time para inverter o sprite causava moonwalk em parte das lanes.
	var movement := _lane_movement_vector(troop, state)
	if not HeroSkills.casting(troop) and (mode == "walk" or mode == "skill"):
		if mode == "skill":
			if absf(movement.x) > 0.001:
				side_flip = movement.x > 0.0
		elif absf(movement.x) >= absf(movement.y) and absf(movement.x) > 0.001:
			facing = "side"
			side_flip = movement.x > 0.0
		elif absf(movement.y) > 0.001:
			facing = "down" if movement.y > 0.0 else "up"
			side_flip = false
	state["flip_h"] = side_flip if facing == "side" else false
	# Sem `walk_from`: a interpolação célula-a-célula de HeroMotion._walk_base
	# não vale aqui — a posição já vem contínua da tropa.
	state.erase("walk_from")
	game.hero_animation[team] = state
	# O CORPO-CENA: a mesma pose, tocada por um AnimatedSprite2D de verdade.
	# `game.hero_animation` continua sendo escrito acima porque o resto do jogo
	# (placa, retrato de rede, desenho na unha se o corpo-cena for desligado)
	# lê dali.
	body.sync(team, mode, facing, bool(state.get("flip_h", team == "blue")))


## Direção real do herói em campo. A descida e a volta têm pontos finais conhecidos,
## então a pose já olha para o lado certo no primeiro quadro; no restante, mede o passo.
func _lane_movement_vector(troop: Dictionary, _state: Dictionary) -> Vector2:
	var team := team_of(troop)
	if bool(troop.get(HeroSkills.KEY_RETURNING, false)):
		_motion.erase(team)
		return Vector2(
			float(troop.get(HeroSkills.KEY_RETURN_TARGET_X, troop.get("x", 0.0)))
				- float(troop.get(HeroSkills.KEY_RETURN_FROM_X, troop.get("x", 0.0))),
			float(troop.get(HeroSkills.KEY_RETURN_TARGET_ROW, game._troop_visual_row(troop)))
				- float(troop.get(HeroSkills.KEY_RETURN_FROM_ROW, game._troop_visual_row(troop)))
		)
	if str(troop.get("intro", "")) == "walking_in":
		_motion.erase(team)
		var from_x := float(troop.get("intro_walk_from_x", troop.get("x", 0.0)))
		var target_x := float(troop.get("intro_walk_target_x", troop.get("x", 0.0)))
		var from_row := float(troop.get("intro_walk_from_lane", troop.get("lane", 0.0)))
		var target_row := float(troop.get("intro_target_lane", troop.get("lane", 0.0)))
		var target_offset := float(troop.get("intro_target_wide_offset", -1.0))
		if game.wide_central_lane and int(round(target_row)) == int(game.FIELD_LANE) and target_offset >= 0.0:
			target_row = float(game.FIELD_LANE) + float(game.FIELD_SPAN) * target_offset
		if troop.has("intro_walk_via_x"):
			return HeroMaestro.entry_direction(troop, Vector2(target_x, target_row), float(game.animation_clock))
		return Vector2(target_x - from_x, target_row - from_row)
	var current := Vector2(float(troop.get("x", 0.0)), game._troop_visual_row(troop))
	var now := float(game.animation_clock)
	var memo: Dictionary = _motion.get(team, {})
	if memo.is_empty():
		_motion[team] = {"pos": current, "dir": Vector2.ZERO, "at": now}
		return Vector2.ZERO
	var step: Vector2 = current - (memo.pos as Vector2)
	if absf(step.x) >= MOTION_DEADBAND or absf(step.y) >= MOTION_DEADBAND:
		memo.pos = current
		memo.dir = step
		memo.at = now
	elif now - float(memo.at) > MOTION_HOLD:
		memo.dir = Vector2.ZERO
	return memo.dir


## Enquanto desce do platô, a cena usa a direção vertical real. Assim que a
## entrada termina, a unidade vira de lado para marchar e lutar na lane.
func _intro_facing(troop: Dictionary) -> String:
	if str(troop.get("intro", "")) != "walking_in":
		return "side"
	if troop.has("intro_walk_via_x"):
		var direction := _lane_movement_vector(troop, {})
		if absf(direction.x) > absf(direction.y):
			return "side"
		return "up" if direction.y < 0.0 else "down"
	var current_lane := float(troop.get("lane", 0.0))
	var target_lane := float(troop.get("intro_target_lane", current_lane))
	var target_offset := float(troop.get("intro_target_wide_offset", -1.0))
	if game.wide_central_lane and int(round(target_lane)) == int(game.FIELD_LANE) and target_offset >= 0.0:
		target_lane = float(game.FIELD_LANE) + float(game.FIELD_SPAN) * target_offset
	# SKILL: a descida vai até o ponto da skill, quase sempre mais de lado que de cima pra baixo.
	if HeroSkills.is_unit(troop):
		var dx := absf(float(troop.get("intro_walk_target_x", troop.get("x", 0.0))) - float(troop.get("x", 0.0)))
		if dx > absf(target_lane - current_lane):
			return "side"
	if target_lane < current_lane - 0.01:
		return "up"
	if target_lane > current_lane + 0.01:
		return "down"
	return "side"


## A JANELA DO GOLPE ainda está aberta? Conta os quadros da folha de ataque do
## HERÓI (não a da tropa: o corpo em campo é o dele) no ritmo do jogo.
## ver docs/notas/heroes__hero_lane_unit.md#pose
func _attack_window_open(team: String, troop: Dictionary, now: float) -> bool:
	var started := float(troop.get("attack_started", -1.0))
	if started < 0.0:
		return false
	var character_type := str(MatchConfig.player_hero if team == "blue" else MatchConfig.ai_hero)
	var frames: int = maxi(game.troop_system._animation_frame_count(character_type, "attack"), 1)
	var speed: float = maxf(float(troop.get("variant_animation_speed", 1.0)), 0.01)
	return now - started < (float(frames) / float(game.SPRITE_FPS)) / speed


## Ele está marchando (e não travado numa briga)? O mesmo teste que a tropa
## usa: com par de briga ele para, sem par ele anda.
func _is_marching(troop: Dictionary) -> bool:
	# MAESTRO que já chegou na torre: plantado, não anda nem com o campo vazio.
	# Antes disso ele marcha como qualquer entrada de herói.
	if HeroMaestro.is_holding(troop):
		return false
	# CLIENTE ONLINE: briga e bloqueio são perguntas do HOST (vizinhança, vagas e caches só
	# existem lá) e davam "parado" com o corpo andando. Aqui vale o passo do corpo desenhado
	# (a mesma memória com folga do lado do sprite). ver docs/notas/heroes__hero_lane_unit.md#passo-com-folga
	if game.net_match != null and game.net_match.is_client():
		if str(troop.get("intro", "")) == "walking_in":
			return true
		if HeroSkills.is_unit(troop) and game.hero_skills != null:
			return game.hero_skills.walking(team_of(troop), troop)
		var memo: Dictionary = _motion.get(team_of(troop), {})
		return not memo.is_empty() and (memo.dir as Vector2) != Vector2.ZERO
	if game.troop_system._is_engaged(troop):
		return false
	if str(troop.get("intro", "")) == "walking_in":
		return true
	# SKILL: ele não trava em inimigo, trava onde a skill manda — a pose segue o x real.
	if HeroSkills.is_unit(troop) and game.hero_skills != null:
		return game.hero_skills.walking(team_of(troop), troop)
	return not game.troop_system._troop_is_blocked(troop)


# ─────────────────────────── o fim ───────────────────────────

## A cada `sweep_seconds` (nunca por quadro — regra do projeto): herói que
## sumiu do campo sem avisar fecha aqui, e no cliente o herói que chegou pelo
## retrato entra no registro.
func _sweep(client: bool) -> void:
	var alive := {}
	for troop in game.troops:
		if not is_unit(troop):
			continue
		var team := team_of(troop)
		if team.is_empty():
			continue
		alive[team] = true
		if client and not is_same(_units.get(team), troop):
			adopt(troop)
	for team in _units.keys():
		var troop: Dictionary = _units[team]
		if alive.has(team) and game.troop_system._group_count(troop) > 0:
			continue
		if client:
			_units.erase(team)
			_set_outline(str(team), true)
			body.despawn(str(team))
			entry.clear(str(team))
		else:
			_finish(str(team), "death")
	# FIM DA VIRADA. Ele sai junto, igual à TORRE MARCHANDO — senão o herói
	# sozinho em campo seguraria a virada aberta pra sempre.
	if client or _units.is_empty() or not tuning.leaves_when_field_clears:
		return
	if not _field_clear_besides_heroes():
		_solo_since.clear()
		return
	# ...MAS ELE TERMINA A CORRIDA (2026-09-18, relato do usuário: "no turno 2
	# ou 3, que quase não tem tropa, ele mata as poucas tropas e depois não
	# continua pra pontuar no núcleo, só volta pra base"). Limpou o campo antes
	# da hora, ele segue marchando e cobra no núcleo; a virada só fecha quando
	# ele pontua, morre ou estoura `solo_run_seconds` (o teto que impede a
	# virada de ficar aberta caso ele emperre no caminho).
	# ver docs/notas/heroes__hero_lane_unit.md#corrida-sozinho
	if not tuning.stays_to_score:
		for team in _units.keys():
			_finish_pending[str(team)] = "clear"
		return
	var now := float(game.animation_clock)
	for team in _units.keys():
		var since: float = float(_solo_since.get(team, now))
		_solo_since[team] = since
		if now - since >= tuning.solo_run_seconds:
			_finish_pending[str(team)] = "clear"


## A PLACA DELE SOME? (nome + ouro + cargas de interromper). Lido por
## HeroNameplateLayer: na faixa ele é uma tropa, e a placa do dock não tem o que
## fazer flutuando em cima de uma unidade em combate (pedido do usuário
## 2026-09-19).
func hides_nameplate(team: String) -> bool:
	return tuning.hide_nameplate and deployed(team)


## O INTERROMPER ESTÁ TRANCADO? Enquanto ele é tropa não dá pra cancelar nada —
## o herói não está em casa. Lido por quem oferece a ação (ver
## RitualSystem/MatchUI) e pela própria checagem de disponibilidade.
func blocks_interrupt(team: String) -> bool:
	return tuning.blocks_interrupt and deployed(team)


## A VIRADA FICA ABERTA POR CAUSA DELE? Lido por CombatPhase.field_clear, que
## por padrão ignora o herói. Vale só enquanto ele ainda pode chegar no núcleo:
## passado o teto de `solo_run_seconds` ele volta a não segurar nada.
## ver docs/notas/heroes__hero_lane_unit.md#corrida-sozinho
func holds_turn(troop: Dictionary) -> bool:
	# O SAQUE roubou e está voltando: a virada precisa continuar aberta até ele
	# realmente chegar à base com o baú. Não é mais uma corrida até o núcleo.
	if HeroLooter.is_returning(troop):
		return true
	# MAESTRO parado na torre nunca segura a virada: ele não vai chegar no
	# núcleo, então esperar por ele seria esperar pra sempre. ATIRADOR, pelo
	# mesmo motivo: ele não pontua.
	if HeroMaestro.is_holding(troop) or HeroGunner.is_gunner(troop) or HeroSkills.is_unit(troop):
		return false
	if not tuning.stays_to_score or not tuning.scores_on_core:
		return false
	if not is_unit(troop) or int(troop.get("hp", 0)) <= 0:
		return false
	var team := team_of(troop)
	if team.is_empty() or _finish_pending.has(team):
		return false
	if not _solo_since.has(team):
		return true
	return float(game.animation_clock) - float(_solo_since[team]) < tuning.solo_run_seconds


## Igual a CombatPhase.field_clear, mas sem contar os heróis — eles não fecham
## a própria virada, o resto do campo decide por eles.
func _field_clear_besides_heroes() -> bool:
	if not game.pending_troop_spawns.is_empty():
		return false
	for troop in game.troops:
		if is_unit(troop):
			continue
		if game.troop_system._group_count(troop) > 0:
			return false
	return true


## A VIRADA FECHOU: os dois heróis saem de campo e voltam pra base. Chamado
## por CombatPhase no instante do fecho — sem isto eles só sairiam na próxima
## varredura, até meio segundo depois.
## ver docs/notas/heroes__hero_lane_unit.md#withdraw-all
func withdraw_all() -> void:
	if not tuning.leaves_when_field_clears:
		return
	for team in _units.keys():
		_finish_pending[str(team)] = "clear"


## TroopSpawn._queue_troop_death: true = era o herói, não deixa corpo caído.
## O herói não morre — ele sai de campo e volta pra base.
## ver docs/notas/heroes__hero_lane_unit.md#sem-corpo-caido
func on_troop_death(troop: Dictionary) -> bool:
	if not is_unit(troop):
		return false
	var team := team_of(troop)
	if team != "":
		_finish_pending[team] = "death"
	return true


## TroopMovement._score_on_core: o extra que a chegada DELE vale por cima do
## nível. Fecha a passagem dele pelo campo no mesmo movimento.
func on_scored(troop: Dictionary) -> int:
	if not is_unit(troop):
		return 0
	var team := team_of(troop)
	if team != "":
		_finish_pending[team] = "score"
	return tuning.core_damage_bonus


## Ele pode encostar no núcleo? Lido por TroopMovement antes de deixar a tropa
## pontuar — desligado, ele só para na borda como a torre marchando.
func scores_on_core(troop: Dictionary) -> bool:
	if not is_unit(troop):
		return true
	# SKILL (tambor/encanto/chamado): não bate no núcleo.
	if HeroSkills.is_unit(troop):
		return false
	# ATIRADOR: não cobra no núcleo — é a troca do item (ver HeroGunner).
	if HeroGunner.is_gunner(troop):
		return HeroGunner.scores_on_core()
	# SAQUE: ele rouba em vez de bater. A chegada é tratada por
	# HeroLooter.check_arrival, antes de o núcleo levar qualquer dano.
	if HeroLooter.is_looter(troop):
		return false
	return tuning.scores_on_core


## HERÓI EM CAMPO: o ULTIMATE o tira da faixa sem contar como morte (ver hero_field.gd).
func retire(team: String) -> void:
	if _units.has(team):
		_finish_pending.erase(team)
		_finish(team, "ultimate")


func _finish(team: String, reason: String) -> void:
	var troop: Variant = _units.get(team)
	if game.hero_field != null:
		game.hero_field.on_unit_finished(team, reason)
	maestro.end(team, troop if troop is Dictionary else {})
	_units.erase(team)
	_solo_since.erase(team)
	_motion.erase(team)
	_set_outline(team, true)
	body.despawn(team)
	entry.clear(team)
	if troop is Dictionary:
		var body: Dictionary = troop
		body["hp"] = 0
		var index := -1
		for i in game.troops.size():
			if is_same(game.troops[i], body):
				index = i
				break
		if index >= 0:
			game.troop_system.pairing.on_removed(body)
			game.troops.remove_at(index)
			game.troop_system.combat.targeting.invalidate()
	# De volta pra base andando: a célula vira a de casa e o herói caminha até
	# lá com a lógica de sempre (ver HeroMotion/HeroHomecoming).
	var home: Vector2i = HeroMotion.home_cell(game, team)
	if team == "blue":
		game.blue_cell = home
	else:
		game.red_cell = home
	var state: Dictionary = game.hero_animation.get(team, {})
	state["mode"] = "idle"
	state["mode_started"] = float(game.animation_clock)
	state["walk_until"] = 0.0
	game.hero_animation[team] = state


# ─────────────────────────── o contorno ───────────────────────────

## APAGA O CONTORNO DE TIME enquanto ele está na faixa (pedido do usuário
## 2026-09-18: "pra ele se parecer melhor com as tropas"). Não troca material
## nem mexe na HeroLayer: só zera `outline_width` do shader, que é reversível
## e não custa nada.
## ver docs/notas/heroes__hero_lane_unit.md#contorno
func _set_outline(team: String, visible_outline: bool) -> void:
	if not tuning.hide_outline:
		return
	if game.hero_layer == null:
		return
	var node := game.hero_layer.get_node_or_null("Hero_%s" % team.capitalize()) as CanvasItem
	if node == null:
		return
	var material := node.material as ShaderMaterial
	if material == null:
		return
	# ZERAR A LARGURA NÃO BASTA. Com outline_width 0 o shader continua entrando
	# no ramo `else` pra todo pixel de alpha <= 0.5 e, como os vizinhos viram o
	# próprio pixel, `neighbor_alpha > 0.0` dá TRUE em qualquer borda
	# semitransparente — o contorno reaparecia num contorno de 1px colado no
	# corpo. Quem apaga de verdade é o ALPHA da cor (o ramo escreve
	# `vec4(outline_color.rgb, outline_color.a)`).
	# ver docs/notas/heroes__hero_lane_unit.md#contorno
	var tint: Color = game.BLUE if team == "blue" else game.RED
	tint.a = 1.0 if visible_outline else 0.0
	material.set_shader_parameter("outline_color", tint)
	material.set_shader_parameter("outline_width", 1.0 if visible_outline else 0.0)


# ─────────────────────────── rede ───────────────────────────

## CLIENTE: o herói chegou no retrato (NetMatch._reconcile_troops).
func adopt(troop: Dictionary) -> void:
	var team := team_of(troop)
	if team.is_empty():
		return
	_units[team] = troop
	_motion.erase(team)
	if HeroLooter.is_looter(troop):
		looter.sync_troop_chest_flight(team, troop)
	_set_outline(team, false)
	body.spawn(team)


## CLIENTE: a tropa-herói saiu do retrato (NetMatch._reconcile_troops). Solta o corpo NA
## HORA: esperar a varredura (até sweep_seconds) congelava o corpo no último ponto e o
## herói do tabuleiro nascia 1 quadro na célula velha. ver docs/notas/heroes__hero_lane_unit.md#passo-com-folga
func client_drop(troop: Dictionary) -> void:
	var team := team_of(troop)
	if team.is_empty() or not is_same(_units.get(team), troop):
		return
	_units.erase(team)
	_motion.erase(team)
	_set_outline(team, true)
	body.despawn(team)
	entry.clear(team)


## O registro inteiro cabe na própria tropa (KEY_TEAM viaja com ela), então
## não há estado separado pra sincronizar — o cliente reconstrói em _sweep.
func net_state() -> Dictionary:
	return {}


func load_net_state(_snap: Dictionary) -> void:
	pass

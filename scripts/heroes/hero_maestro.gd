extends RefCounted
class_name HeroMaestro
## hero_maestro.gd — O MAESTRO (2026-09-21), o primeiro ultimate de LOJA
## (SKINS > ULTIMATE), e o primeiro item que muda REGRA em vez de roupa.
##
## O CAMINHO ATÉ AQUI (guardado porque três versões foram recusadas): a
## primeira punha o herói regendo uma torre DELE, plantado na coluna de
## entrada — e isso lê como defeito, não como escolha: *"o herói nasce e fica
## parado"*. A correção do usuário foi direta: **ele nasce onde sempre nasceu
## e CAMINHA até a torre inimiga**; não nasce lá.
##
## O QUE ELE FAZ: entra na faixa como em todo ultimate, mas ATRAVESSA o campo
## sem brigar (não bate, não para, ninguém para nele). O alvo não é o núcleo: é
## o MEIO da zona de construção inimiga (a 3ª das 5 colunas). Chegando, planta
## os pés, solta um raio de luz pra cada uma de até 3 TORRES INIMIGAS
## ALEATÓRIAS daquela metade do campo (`tower_count`) e **todas passam a ser
## dele**: atiram contra quem as construiu enquanto ele estiver vivo ali. Ele
## cai, todas voltam pro dono na mesma hora. (2026-09-30: eram 1 torre, a mais
## perto — "muito fraco, deveria pegar pelo menos 3 torres da lane".)
##
## O QUE ELE PAGA: ele para no meio da zona, então **não chega no núcleo** —
## abre mão da pontuação que é o ganho do ultimate normal. E fica parado em
## território inimigo, onde qualquer tropa engaja nele 1x1 pela regra de
## sempre. Morreu, as torres voltam a falar na hora.
##
## SEM TORRE INIMIGA NAQUELA METADE, SEM MAESTRO: o ultimate cai no normal
## (ele marcha até o núcleo). Regra, não exceção. Com menos de 3 torres lá, ele
## toma as que houver.
##
## Este módulo NÃO é dono do herói: quem manda na unidade continua sendo
## HeroLaneUnit. Números em res://tuning/hero_maestro_tuning.tres.
## ver docs/notas/heroes__hero_maestro.md#cabecalho

## Os números. Carregados na PRIMEIRA leitura, e não por `preload`: o .tres
## foi escrito à mão e, enquanto o editor não registra a classe nova, um
## preload devolve um recurso sem nenhuma propriedade (todo campo vira null e
## o parser reclama em oito linhas de uma vez). Assim o arquivo continua
## editável no Inspector e, se ele sumir ou não abrir, valem os padrões do
## próprio script em vez de o ultimate quebrar.
## ver docs/notas/heroes__hero_maestro.md#tuning
const TUNING_PATH := "res://tuning/hero_maestro_tuning.tres"
static var _tuning: HeroMaestroTuning = null

static func tuning() -> HeroMaestroTuning:
	if _tuning == null:
		_tuning = ResourceLoader.load(TUNING_PATH) as HeroMaestroTuning
		if _tuning == null:
			_tuning = HeroMaestroTuning.new()
	return _tuning

const LINK_SCENE_PATH := "res://scenes/events/conexao_evento.tscn"
## O carregador sob demanda não é autoload — cada arquivo traz o seu (mesmo
## preload de map_event_system.gd, que é quem já usa esta cena).
const LazyArt := preload("res://scripts/data/lazy_art.gd")

## Carimbos na tropa do herói. `KEY` é "este é um maestro" e vale desde o
## pouso, enquanto ele ainda caminha; `KEY_HOLDING` é "chegou e está segurando
## a torre". Strings simples pelo mesmo motivo de HeroLaneUnit.KEY_TEAM: viajam
## no retrato online e o cliente reconhece pelo mesmo teste que o host.
const KEY := "hero_maestro"
const KEY_HOLDING := "hero_maestro_hold"
## As torres alvo, ints x*100+y (ver _stamp_cells).
const KEY_CELLS := "hero_maestro_cells"

## O id da skin de ultimate que liga isto (ver UltimateSkinCatalog).
const SKIN_ID := "maestro"

## Célula "nenhuma torre".
const NO_CELL := Vector2i(-1, -1)

var game: Node2D
## time -> Array[Vector2i] das torres inimigas que ele foi tomar (antes e depois
## de chegar)
var _targets: Dictionary = {}
## time -> true quando ele já chegou e está segurando a torre
var _holding: Dictionary = {}
## time -> {célula -> dono ORIGINAL} das torres tomadas (pra devolver quando ele
## cair)
var _stolen: Dictionary = {}
## time -> {célula -> nó do arco (ConexaoEvento)}
var _links: Dictionary = {}
## time -> {célula -> Tween do pulso}; e time -> {célula -> {node, modulate}} do
## que ela era ANTES do pulso (guarda o NÓ, não a célula: na hora de desfazer,
## o alvo já pode ter saído do registro).
var _pulses: Dictionary = {}
var _pulse_base: Dictionary = {}
## time -> {célula -> HeroMaestroSeal}: a plaquinha "DOMINADA" de cada torre
var _seals: Dictionary = {}


func _init(match_node: Node2D) -> void:
	game = match_node


# ─────────────────────────── leitura ───────────────────────────

const HeroSkills = preload("res://scripts/heroes/hero_skills.gd")

## Esta tropa é o herói com o MAESTRO equipado? (vale já na caminhada)
static func is_maestro(troop: Dictionary) -> bool:
	return bool(troop.get(KEY, false))


## A CAMINHO DA TORRE: atravessa o campo SEM BRIGAR (pedido do usuário
## 2026-09-21: "o herói ainda está atacando inimigos durante o caminho até a
## torre, não pode"). Mesmo contrato da TORRE MARCHANDO (TowerMarch.is_walker):
## não bate, não disputa vaga de briga e ninguém para nele — ele tem um
## compromisso do outro lado do campo. Chegando, vira alvo parado como
## qualquer um.
## ver docs/notas/heroes__hero_maestro.md#travessia
static func walks_through(troop: Dictionary) -> bool:
	return is_maestro(troop) and not is_holding(troop)


## ATRAVESSA SEM BRIGAR — o teste único que os três pontos de combate fazem
## (TroopCombat, TroopPairing._eligible, TroopMovement). Hoje valem o MAESTRO
## a caminho da torre e o SAQUE a caminho do cofre; o próximo item que
## atravessar entra aqui, e não num quarto `or` espalhado pelo sistema de
## tropas.
static func passes_by(troop: Dictionary) -> bool:
	return walks_through(troop) or HeroLooter.walks_through(troop) or HeroSkills.is_unit(troop)


## E já chegou na torre? Só aqui ele congela e troca de pose.
static func is_holding(troop: Dictionary) -> bool:
	return bool(troop.get(KEY_HOLDING, false))


## A pose dele enquanto segura a torre (ver HeroMaestroTuning.pose_mode). Fica
## aqui, e não no HeroLaneUnit, pra a troca pela animação nova ser um clique
## no Inspector e não uma linha de código.
static func pose_mode() -> String:
	return tuning().pose_mode


## O jogador deste time comprou e equipou o MAESTRO?
## PENDENTE (online/IA): hoje só o lado azul lê a compra — a escolha do
## adversário não viaja pela rede e a IA nunca usa. A chave de obra
## MatchDebug.maestro_always liga pros dois pra dar pra testar.
## ver docs/notas/heroes__hero_maestro.md#escolha
static func selected(team: String) -> bool:
	if not tuning().enabled:
		return false
	if MatchDebug.maestro_always:
		return true
	if team != "blue":
		return false
	var hero := str(MatchConfig.player_hero)
	var index: int = int(MatchConfig.player_ultimate_index)
	return Progression.selected_cosmetic(UltimateSkinCatalog.kind(index), hero) == SKIN_ID


## Tem alvo em jogo? Pergunta de uma linha pra HeroLaneUnit só chamar a
## varredura quando há o que fechar (o caso comum é não haver nenhum).
func any_active() -> bool:
	return not _targets.is_empty()


## As torres que este time foi tomar (vazio se nenhuma).
func cells_of(team: String) -> Array:
	return _targets.get(team, [])


# ─────────────────────────── o alvo ───────────────────────────

## AS TORRES INIMIGAS da faixa em que ele vai descer (até `tower_count`,
## sorteadas), ou [] se não há nenhuma — aí o ultimate segue sendo o normal.
## Perguntado ANTES da tropa existir, só pra saber se vale carimbar.
func plan(team: String, band: float) -> Array:
	if not tuning().enabled:
		return []
	return _pick_towers(team, band > 0.5)


## Fração da entrada reservada ao trecho casa -> centro.
static func entry_split(troop: Dictionary, target: Vector2) -> float:
	var origin := Vector2(float(troop.intro_walk_from_x), float(troop.intro_walk_from_lane))
	var via := Vector2(float(troop.intro_walk_via_x), float(troop.intro_walk_via_lane))
	var first := origin.distance_to(via)
	return first / maxf(first + via.distance_to(target), 0.001)


static func entry_progress(troop: Dictionary, now: float) -> float:
	return clampf((now - float(troop.intro_walk_started)) / maxf(float(troop.intro_walk_duration), 0.01), 0.0, 1.0)


## Dois trechos retos, com a mesma velocidade e sem pausa no centro.
static func entry_position(troop: Dictionary, target: Vector2, now: float) -> Vector2:
	var origin := Vector2(float(troop.intro_walk_from_x), float(troop.intro_walk_from_lane))
	var via := Vector2(float(troop.intro_walk_via_x), float(troop.intro_walk_via_lane))
	var split := entry_split(troop, target)
	var progress := entry_progress(troop, now)
	if progress < split:
		return origin.lerp(via, progress / maxf(split, 0.001))
	return via.lerp(target, (progress - split) / maxf(1.0 - split, 0.001))


static func entry_direction(troop: Dictionary, target: Vector2, now: float) -> Vector2:
	var via := Vector2(float(troop.intro_walk_via_x), float(troop.intro_walk_via_lane))
	if entry_progress(troop, now) < entry_split(troop, target):
		return via - Vector2(float(troop.intro_walk_from_x), float(troop.intro_walk_from_lane))
	return target - via


## Sai andando; o domínio só começa ao chegar à zona inimiga.
## ver docs/notas/heroes__hero_maestro.md#begin
func begin(team: String, troop: Dictionary, cells: Array) -> bool:
	if not tuning().enabled or cells.is_empty():
		return false
	troop[KEY] = true
	# Ele vai atravessar o campo e parar de pé em território inimigo. O
	# multiplicador compensa isso sem tocar no ultimate normal.
	if not is_equal_approx(tuning().hp_mult, 1.0):
		troop["hp"] = maxi(roundi(float(troop.get("hp", 1)) * tuning().hp_mult), 1)
		troop["variant_hp_scale"] = float(troop.get("variant_hp_scale", 1.0)) * tuning().hp_mult
	_targets[team] = cells.duplicate()
	_stamp_cells(troop, cells)
	return true


## AS CÉLULAS VIAJAM NA TROPA (ints codificados x*100+y, que atravessam o
## _sanitize do retrato): é assim que o CLIENTE sabe quais torres acender sem
## simular nada.
func _stamp_cells(troop: Dictionary, cells: Array) -> void:
	var coded: Array = []
	for cell in cells:
		coded.append(int((cell as Vector2i).x) * 100 + int((cell as Vector2i).y))
	troop[KEY_CELLS] = coded


## CHEGOU? Medido por quadro, mas só pro herói (uma tropa, dois floats) — não
## dá pra jogar na varredura de 0,5 s: meio segundo de marcha passa direto pelo
## ponto e ele plantaria os pés do outro lado.
## ver docs/notas/heroes__hero_maestro.md#chegada
func check_arrival(team: String, troop: Dictionary, delta: float = 0.0) -> void:
	if not is_maestro(troop):
		return
	# Quem decide que chegou é o HOST. No cliente o carimbo vem no retrato e
	# quem acende o arco é a varredura (ver sweep).
	if game.net_match != null and game.net_match.is_client():
		return
	var cells: Array = _targets.get(team, [])
	if cells.is_empty():
		return
	if is_holding(troop):
		_step_to_edge(troop, delta)
		return
	if str(troop.get("intro", "")) == "walking_in":
		return
	if absf(float(troop.get("x", 0.0)) - stop_column(team)) > tuning().stop_slack_cells:
		return
	_hold(team, troop, cells)


## O PASSO ATÉ A BEIRADA. Chegando na coluna da torre ele ainda está no meio
## da faixa, a duas ou três células dela — o usuário quis ele COLADO, "a 1
## grid". A faixa é 0..1 dentro do campo, então a beirada virada pra zona da
## torre (0 pro norte, 1 pro sul) é o mais perto que dá sem sair da lane.
## Andado, e não teleportado: um passo de `hold_step_seconds`.
## ver docs/notas/heroes__hero_maestro.md#encosto
func _step_to_edge(troop: Dictionary, delta: float) -> void:
	var target := float(troop.get("hero_maestro_band", -1.0))
	if target < 0.0 or delta <= 0.0:
		return
	var current := float(troop.get("wide_offset", 0.5))
	if is_equal_approx(current, target):
		troop.erase("hero_maestro_band")
		return
	var speed: float = 1.0 / maxf(tuning().hold_step_seconds, 0.05)
	var next: float = move_toward(current, target, speed * delta)
	troop["wide_offset"] = next
	# home_band junto, senão a coleira da faixa (TroopBandLock) puxa ele de
	# volta pro meio no quadro seguinte.
	troop["home_band"] = next


## PRA ONDE ELE OLHA enquanto segura a torre: pra ela. As folhas up/down
## existem nos quatro heróis (attack_up/attack_down/idle_up/idle_down) — ficar
## de lado batendo no vazio foi a queixa do usuário.
## ver docs/notas/heroes__hero_maestro.md#cara
func hold_facing(team: String) -> String:
	var cells: Array = _targets.get(team, [])
	if cells.is_empty():
		return "side"
	return "up" if _tower_side(cells[0]) < 0 else "down"


## A coluna em que ele PARA: o MEIO da zona de construção INIMIGA (a 3ª das 5
## colunas, `ZONE_COLS / 2`) — de onde os raios alcançam as três torres.
func stop_column(team: String) -> float:
	var first: int = game.red_zone_min_x() if team == "blue" else 0
	return float(first + int(game.ZONE_COLS) / 2)


## ELE CHEGOU: planta os pés, solta os raios e TOMA as torres.
func _hold(team: String, troop: Dictionary, cells: Array) -> void:
	troop[KEY_HOLDING] = true
	if tuning().hold_steps_to_edge:
		troop["hero_maestro_band"] = 0.0 if _tower_side(cells[0]) < 0 else 1.0
	# A velocidade de antes fica guardada: se as torres caírem debaixo dele, ele
	# volta a marchar no passo do herói (1,15x a tropa), não num 1.0 chutado.
	troop["hero_maestro_speed"] = float(troop.get("move_speed_scale", 1.0))
	troop["move_speed_scale"] = 0.0
	_holding[team] = true
	for cell in cells:
		_spawn_link(team, cell)
		_spawn_seal(team, cell)
		_start_pulse(team, cell)
		_take(team, cell)


## O FIM: ele morreu, a virada fechou ou a torre sumiu. A torre volta a falar e
## os carimbos saem da tropa — senão o corpo dela viajaria pelo retrato ainda
## segurando alguma coisa.
func end(team: String, troop: Dictionary = {}) -> void:
	var cells: Array = _targets.get(team, [])
	_targets.erase(team)
	_holding.erase(team)
	for cell in cells:
		_drop_link(team, cell)
		_drop_seal(team, cell)
		_stop_pulse(team, cell)
		_give_back(team, cell)
	_stolen.erase(team)
	if not troop.is_empty():
		troop.erase(KEY)
		troop.erase(KEY_HOLDING)
		troop.erase(KEY_CELLS)
		troop.erase("hero_maestro_speed")
		troop.erase("hero_maestro_band")


## A VARREDURA (0,5 s, nunca por quadro): fecha o vínculo de quem saiu de
## campo, devolve o herói pra marcha se a torre sumiu debaixo dele, e mantém
## arco e pulso de pé.
## ver docs/notas/heroes__hero_maestro.md#sweep
func sweep(units: Dictionary, client: bool = false) -> void:
	for team in ["blue", "red"]:
		var troop: Variant = units.get(team)
		var alive: bool = troop is Dictionary and is_maestro(troop) and int((troop as Dictionary).get("hp", 0)) > 0
		if not alive:
			if _targets.has(team):
				end(str(team))
			continue
		var unit: Dictionary = troop
		if client:
			# O cliente não simula: ele só acende o que o carimbo manda.
			var stamped := _cells_from_troop(unit)
			if stamped.is_empty():
				continue
			_targets[team] = stamped
			if is_holding(unit):
				_holding[team] = true
				_sync_visuals(str(team), stamped)
			continue
		var cells: Array = _targets.get(team, [])
		if cells.is_empty():
			# Host relendo um retrato: o alvo veio na tropa, não de uma decisão
			# daqui. Ver #cabecalho, item 1 do checklist online.
			cells = _cells_from_troop(unit)
			if cells.is_empty():
				continue
			_targets[team] = cells
		var keep: Array = []
		for cell in cells:
			# JÁ TOMOU: a torre agora é DELE, então o teste de alvo inimigo não
			# vale mais — o que vale é ela continuar de pé e nas mãos dele. Antes
			# de chegar, vale o teste normal (ainda é inimiga?).
			var ok: bool = _held_alive(str(team), cell) if _holding.has(team) else _tower_alive(str(team), cell)
			if ok:
				keep.append(cell)
			else:
				_drop_link(str(team), cell)
				_drop_seal(str(team), cell)
				_stop_pulse(str(team), cell)
				_give_back(str(team), cell)
		if keep.is_empty():
			# Nenhuma sobrou (caíram, foram vendidas ou mudaram de dono): ele
			# volta a ser a entrada normal e marcha pro núcleo.
			_release(str(team), unit)
			continue
		if keep.size() != cells.size():
			_targets[team] = keep
			_stamp_cells(unit, keep)
		if _holding.has(team):
			if not tuning().steal_tower:
				for cell in keep:
					_take(str(team), cell)
			_sync_visuals(str(team), keep)


## As células alvo carimbadas na tropa (o caminho do cliente).
func _cells_from_troop(troop: Dictionary) -> Array:
	var out: Array = []
	for coded in troop.get(KEY_CELLS, []):
		out.append(Vector2i(int(coded) / 100, int(coded) % 100))
	return out


## Soltou a torre e voltou a andar (ela sumiu debaixo dele). O contrário de
## `end`: o herói CONTINUA em campo, agora como a entrada de sempre.
func _release(team: String, troop: Dictionary) -> void:
	var speed := float(troop.get("hero_maestro_speed", troop.get("move_speed_scale", 1.0)))
	end(team, troop)
	troop["move_speed_scale"] = speed


## A TORRE VIRA DELE. Toda a artilharia sai de `game.towers[cell]` — quem ela
## mira, de que cor ela é, quem ela reforça —, então trocar o dono é o jeito de
## ela "atirar pra ele", em vez de um caso especial novo espalhado pelo
## TowerCombat. Volta ao dono original em `_give_back`.
## ver docs/notas/heroes__hero_maestro.md#tomada
func _take(team: String, cell: Vector2i) -> void:
	if cell == NO_CELL:
		return
	if not tuning().steal_tower:
		# Modo antigo: ela só CALA (o selo do Surto Arcano, descontado por
		# virada — por isso renovado a cada varredura).
		game.disabled_towers[cell] = maxi(tuning().silence_beats, 1)
		return
	var stolen: Dictionary = _stolen.get(team, {})
	if stolen.has(cell):
		return
	stolen[cell] = str(game.towers.get(cell, "neutral"))
	_stolen[team] = stolen
	game.towers[cell] = team
	_resync_tower()


## DEVOLVE: o dono original de volta (ou o selo apagado, no modo de calar). Só
## desfaz se a torre ainda for a que ele tomou — caiu ou mudou de mão no meio,
## não há o que desfazer.
func _give_back(team: String, cell: Vector2i) -> void:
	var stolen: Dictionary = _stolen.get(team, {})
	var previous: Variant = stolen.get(cell)
	stolen.erase(cell)
	if cell == NO_CELL:
		return
	if previous == null:
		game.disabled_towers.erase(cell)
		return
	if game.towers.has(cell) and str(game.towers[cell]) == team:
		game.towers[cell] = str(previous)
		_resync_tower()


## A torre trocou de dono: a cena dela reaprende a cara (cor de time,
## contorno). Uma chamada por torre tomada/devolvida — nunca por quadro.
func _resync_tower() -> void:
	if game.tower_system != null and game.tower_system.has_method("_sync_tower_nodes"):
		game.tower_system._sync_tower_nodes()


## A torre que ele JÁ tomou ainda está de pé? (tomada, ela é dele; calada, ela
## continua sendo do inimigo — os dois casos num teste só)
func _held_alive(team: String, cell: Vector2i) -> bool:
	if cell == NO_CELL or not game.towers.has(cell):
		return false
	if (_stolen.get(team, {}) as Dictionary).has(cell):
		return str(game.towers[cell]) == team
	return _tower_alive(team, cell)


## Arcos e pulsos de pé, um por torre: apaga o de quem saiu da lista e acende o
## de quem falta — a torre troca de nó ao subir de nível e leva o Tween junto.
func _sync_visuals(team: String, cells: Array) -> void:
	var shown: Array = (_links.get(team, {}) as Dictionary).keys() + (_seals.get(team, {}) as Dictionary).keys()
	for cell in shown:
		if not cells.has(cell):
			_drop_link(team, cell)
			_drop_seal(team, cell)
			_stop_pulse(team, cell)
	for cell in cells:
		_spawn_link(team, cell)
		_spawn_seal(team, cell)
		var pulse: Variant = (_pulses.get(team, {}) as Dictionary).get(cell)
		if not (pulse is Tween and (pulse as Tween).is_valid()):
			_start_pulse(team, cell)


## A torre alvo ainda é uma torre inimiga de verdade?
func _tower_alive(team: String, cell: Vector2i) -> bool:
	if cell == NO_CELL or not game.towers.has(cell):
		return false
	var owner := str(game.towers[cell])
	return owner != team and owner != "neutral"


## Quais torres ele vai tomar: até `tower_count` SORTEADAS entre as torres
## INIMIGAS da mesma metade do campo em que ele desceu (a neutra não entra).
## ver docs/notas/heroes__hero_maestro.md#pick
func _pick_towers(team: String, south: bool) -> Array:
	var pool: Array = []
	for cell in game.towers:
		if not _tower_alive(team, cell) or cell == game.neutral_tower_cell:
			continue
		var side := _tower_side(cell)
		if side == 0 or (side > 0) != south:
			continue
		pool.append(cell)
	pool.shuffle()
	return pool.slice(0, maxi(tuning().tower_count, 1))


## -1 = zona NORTE (metade de cima), 1 = SUL, 0 = nem uma nem outra (o campo no
## meio: nada que pertença a uma faixa).
func _tower_side(cell: Vector2i) -> int:
	if int(cell.y) < int(game.FIELD_LANE):
		return -1
	if int(cell.y) > int(game.FIELD_LANE + game.FIELD_SPAN):
		return 1
	return 0


# ─────────────────────────── o arco de luz ───────────────────────────

## O MESMO arco da relíquia (ConexaoEvento): uma ponta é o nó da torre, a outra
## é o herói, que não é nó de cena e por isso entra como Callable. Um raio por
## torre tomada.
func _spawn_link(team: String, cell: Vector2i) -> void:
	var links: Dictionary = _links.get(team, {})
	if not tuning().link_enabled or links.has(cell):
		return
	var anchor := game.tower_nodes.get(cell) as Node2D
	if anchor == null:
		return
	var scene: PackedScene = LazyArt.scene(LINK_SCENE_PATH)
	if scene == null:
		return
	var link := scene.instantiate()
	link.from_node = anchor
	link.to_point = Callable(self, "_hero_point").bind(team)
	if tuning().link_uses_hero_color:
		link.tint = HeroUltimates.color_for(game._hero_id_for_team(team))
	links[cell] = link
	_links[team] = links
	_attach_link.call_deferred(link)


## O PULSO DA TORRE TOMADA: ela respira na cor do herói. Um Tween por torre,
## preso ao nó dela (morre com ela) e morto na mão quando o vínculo fecha —
## regra 9 do CLAUDE.md, "tween nasce com prazo de morte".
func _start_pulse(team: String, cell: Vector2i) -> void:
	if not tuning().tower_pulse_enabled:
		return
	_stop_pulse(team, cell)
	var node := game.tower_nodes.get(cell) as Node2D
	if node == null:
		return
	var base: Color = node.modulate
	var tint: Color = HeroUltimates.color_for(game._hero_id_for_team(team))
	var lit: Color = base.lerp(Color(tint.r, tint.g, tint.b, base.a), tuning().tower_pulse_strength)
	var half: float = maxf(tuning().tower_pulse_seconds, 0.1) * 0.5
	var tween := node.create_tween().set_loops()
	tween.tween_property(node, "modulate", lit, half)
	tween.tween_property(node, "modulate", base, half)
	var pulses: Dictionary = _pulses.get(team, {})
	pulses[cell] = tween
	_pulses[team] = pulses
	var bases: Dictionary = _pulse_base.get(team, {})
	bases[cell] = {"node": node, "modulate": base}
	_pulse_base[team] = bases


func _stop_pulse(team: String, cell: Vector2i) -> void:
	var pulses: Dictionary = _pulses.get(team, {})
	var tween: Variant = pulses.get(cell)
	pulses.erase(cell)
	if tween is Tween and (tween as Tween).is_valid():
		(tween as Tween).kill()
	var bases: Dictionary = _pulse_base.get(team, {})
	var base: Variant = bases.get(cell)
	bases.erase(cell)
	if not (base is Dictionary):
		return
	var node: Variant = (base as Dictionary).get("node")
	if node is Node2D and is_instance_valid(node):
		(node as Node2D).modulate = (base as Dictionary).get("modulate", Color.WHITE)


## A PLAQUINHA "DOMINADA": UMA só por time, na cor do herói, em cima da
## primeira torre tomada — o raio sozinho não explica o ultimate pra quem nunca
## viu, e as outras já se denunciam pela barra de vida que troca de dono. Se a
## torre dela cair, a próxima `_sync_visuals` pendura em outra. Filha do jogo
## (não da torre: o pulso mexe no modulate dela e apagaria o texto).
## ver docs/notas/heroes__hero_maestro.md#selo
func _spawn_seal(team: String, cell: Vector2i) -> void:
	var seals: Dictionary = _seals.get(team, {})
	if not tuning().seal_enabled or not seals.is_empty():
		return
	var anchor := game.tower_nodes.get(cell) as Node2D
	if anchor == null:
		return
	var seal := HeroMaestroSeal.new()
	seal.z_index = 30
	seal.setup(Lang.t("DOMINADA"), HeroUltimates.color_for(game._hero_id_for_team(team)), tuning().seal_font_size)
	game.add_child(seal)
	seal.global_position = anchor.global_position + Vector2(0.0, tuning().seal_lift_px)
	seal.pop()
	seals[cell] = seal
	_seals[team] = seals


func _drop_seal(team: String, cell: Vector2i) -> void:
	var seals: Dictionary = _seals.get(team, {})
	var seal: Variant = seals.get(cell)
	seals.erase(cell)
	if seal is Node and is_instance_valid(seal):
		(seal as Node).queue_free()


func _attach_link(link: Node) -> void:
	if is_instance_valid(link) and not link.is_queued_for_deletion():
		game.add_child(link)


func _drop_link(team: String, cell: Vector2i) -> void:
	var links: Dictionary = _links.get(team, {})
	var link: Variant = links.get(cell)
	links.erase(cell)
	if link is Node and is_instance_valid(link):
		(link as Node).queue_free()


## Ponta do arco no lado do herói (mundo). Mesmo offset do evento de mapa: a
## posição da tropa é o PÉ dele, e o arco tem que sair do tronco.
func _hero_point(team: String) -> Vector2:
	return HeroMotion.draw_pos(game, team) + Vector2(0.0, tuning().link_hero_lift_px)

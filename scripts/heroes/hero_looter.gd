extends RefCounted
class_name HeroLooter
## hero_looter.gd — O SAQUE (2026-09-21), o quarto ultimate de LOJA e o
## favorito do usuário quando as ideias foram pro papel: *"saque, adorei!"*.
##
## O QUE ELE FAZ: o herói desce na faixa e ATRAVESSA a linha inimiga sem
## brigar — é assalto, não avanço. Assim que o ultimate começa, o herói rival
## arremessa o baú até o último grid da lane. O SAQUE tenta recolhê-lo ao
## chegar, rouba uma fatia do ouro no núcleo e volta para casa.
##
## O QUE ELE PAGA: **zero dano no núcleo**. O ultimate normal chega e cobra
## (nível 4 + bônus de chegada); este troca a pancada por dinheiro, e ainda
## corre o risco do caminho: ele atravessa sem revidar, então toda torre da
## rota atira de graça nele. Morreu antes de encostar no núcleo, não veio
## nada.
##
## Números em res://tuning/hero_looter_tuning.tres.
## ver docs/notas/heroes__hero_looter.md#cabecalho

## Carregado na primeira leitura, e não por `preload` — mesmo motivo do
## MAESTRO (ver hero_maestro.gd#tuning).
const TUNING_PATH := "res://tuning/hero_looter_tuning.tres"
static var _tuning: HeroLooterTuning = null

static func tuning() -> HeroLooterTuning:
	if _tuning == null:
		_tuning = ResourceLoader.load(TUNING_PATH) as HeroLooterTuning
		if _tuning == null:
			_tuning = HeroLooterTuning.new()
	return _tuning

const ChestScript := preload("res://scripts/heroes/hero_loot_chest.gd")

## Carimbo na tropa: "este herói está indo saquear".
const KEY := "hero_looter"
## Carimbo de que o roubo já aconteceu e o herói está voltando para casa.
const RETURNING_KEY := "hero_looter_returning"
## Posição do arremesso viaja no retrato para a animação ficar igual nos peers.
const CHEST_FROM_KEY := "hero_looter_chest_from"
const CHEST_TO_KEY := "hero_looter_chest_to"
const CHEST_PICKED_KEY := "hero_looter_chest_picked"
## O id da skin de ultimate que liga isto (ver UltimateSkinCatalog).
const SKIN_ID := "saque"

var game: Node2D
## time -> o baú que ele carrega na volta
var _chests: Dictionary = {}
## time -> início e pouso preparados no clique do ultimate, antes da entrada.
var _pending_flights: Dictionary = {}


func _init(match_node: Node2D) -> void:
	game = match_node


# ─────────────────────────── leitura ───────────────────────────

static func is_looter(troop: Dictionary) -> bool:
	return bool(troop.get(KEY, false))


static func is_returning(troop: Dictionary) -> bool:
	return is_looter(troop) and bool(troop.get(RETURNING_KEY, false))


## Ele atravessa a linha sem brigar? (mesmo contrato do MAESTRO em trânsito)
static func walks_through(troop: Dictionary) -> bool:
	return is_looter(troop) and tuning().walks_through


## O jogador deste time comprou e equipou o SAQUE?
## Mesmas ressalvas de online/IA do MAESTRO (ver heroes__hero_maestro.md#escolha).
static func selected(team: String) -> bool:
	if not tuning().enabled:
		return false
	if MatchDebug.looter_always:
		return true
	if team != "blue":
		return false
	var hero := str(MatchConfig.player_hero)
	var index: int = int(MatchConfig.player_ultimate_index)
	return Progression.selected_cosmetic(UltimateSkinCatalog.kind(index), hero) == SKIN_ID


# ─────────────────────────── a invasão ───────────────────────────

## O POUSO: carimba e reduz o HP à metade. Ele sai andando como qualquer
## entrada de herói — o que muda é que ninguém o segura e que a chegada não é pancada.
func begin(troop: Dictionary) -> void:
	if not tuning().enabled:
		return
	var team := str(troop.get("team", ""))
	troop[KEY] = true
	if not is_equal_approx(tuning().hp_mult, 1.0):
		troop["hp"] = maxi(roundi(float(troop.get("hp", 1)) * tuning().hp_mult), 1)
		troop["variant_hp_scale"] = float(troop.get("variant_hp_scale", 1.0)) * tuning().hp_mult
	var flight: Dictionary = _pending_flights.get(team, {})
	if flight.is_empty():
		flight = _flight_for_troop(team, troop)
	var origin: Vector2 = flight.get(CHEST_FROM_KEY, Vector2.ZERO)
	var landing: Vector2 = flight.get(CHEST_TO_KEY, Vector2.ZERO)
	troop[CHEST_FROM_KEY] = origin
	troop[CHEST_TO_KEY] = landing
	_pending_flights.erase(team)
	_spawn_chest_flight(team, origin, landing)


## Dispara o baú junto com o começo do ultimate, antes de o herói pousar na lane.
## Os pontos também entram no estado do ultimate para os clientes espelharem o voo.
func prepare_ultimate(team: String, band: float) -> Dictionary:
	var flight := _flight_for_band(team, band)
	_pending_flights[team] = flight
	var origin: Vector2 = flight[CHEST_FROM_KEY]
	var landing: Vector2 = flight[CHEST_TO_KEY]
	_spawn_chest_flight(team, origin, landing)
	return flight


## Cliente online: reproduz o mesmo arremesso enquanto a apresentação do ultimate toca.
func sync_ultimate_flight(state: Dictionary) -> void:
	var team := str(state.get("team", ""))
	if team.is_empty() or not state.has(CHEST_FROM_KEY) or not state.has(CHEST_TO_KEY):
		return
	var origin: Vector2 = state[CHEST_FROM_KEY]
	var landing: Vector2 = state[CHEST_TO_KEY]
	_spawn_chest_flight(team, origin, landing)


func sync_troop_chest_flight(team: String, troop: Dictionary) -> void:
	_ensure_chest_flight(team, troop)


## CHEGOU NO COFRE? Medido por quadro, mas só pro herói (uma tropa, dois
## floats) — a varredura de 0,5 s deixaria ele encostado no núcleo meio
## segundo sem nada acontecer, e a chegada é o clímax do item.
## Devolve true quando ele alcança a base depois do saque: só então o chamador
## tira ele de campo.
## ver docs/notas/heroes__hero_looter.md#chegada
func check_arrival(team: String, troop: Dictionary) -> bool:
	if not is_looter(troop):
		return false
	if game.net_match != null and game.net_match.is_client():
		# O host resolve o ouro e a coleta. O cliente espelha o arremesso pelas
		# posições que viajam no retrato da tropa, e só prende o baú ao herói
		# quando recebe o carimbo de coleta.
		if is_returning(troop):
			_ensure_chest_flight(team, troop)
			if bool(troop.get(CHEST_PICKED_KEY, false)):
				_carry_chest(team)
		return false
	_ensure_chest_flight(team, troop)
	if not bool(troop.get(CHEST_PICKED_KEY, false)):
		var chest: Variant = _chests.get(team)
		var has_landed := not tuning().chest_enabled or not is_instance_valid(chest) or (chest as HeroLootChest).landed()
		if has_landed and _at_pickup_column(team, troop, is_returning(troop)):
			troop[CHEST_PICKED_KEY] = true
			_carry_chest(team)
	# Depois do roubo, o herói continua sendo uma tropa e só termina ao
	# alcançar a célula de casa — nunca no primeiro toque do núcleo.
	if is_returning(troop):
		var home: Vector2i = HeroMotion.home_cell(game, team)
		return absf(float(troop.get("x", 0.0)) - float(home.x)) <= tuning().reach_cells
	if str(troop.get("intro", "")) == "walking_in":
		return false
	var target_col := float(game.COLS - 1) if team == "blue" else 0.0
	if absf(float(troop.get("x", 0.0)) - target_col) > tuning().reach_cells:
		return false
	_rob(team)
	troop[RETURNING_KEY] = true
	return false


## O ROUBO. Uma fatia do cofre inimigo, com piso e teto — sem isto o item
## seria irrelevante contra quem acabou de gastar tudo e decisivo contra quem
## estava juntando.
	## ver docs/notas/heroes__hero_looter.md#roubo
func _rob(team: String) -> int:
	var victim := "red" if team == "blue" else "blue"
	var pool: int = int(game.red_gold if victim == "red" else game.blue_gold)
	if pool <= 0:
		game.status = "%s achou o cofre vazio." % game._team_name(team)
		return 0
	# Valor fixo: tenta levar o teto configurado, limitado pelo saldo disponível.
	var amount: int = mini(tuning().steal_max, pool)
	if victim == "red":
		game.red_gold -= amount
	else:
		game.blue_gold -= amount
	if team == "blue":
		game.blue_gold += amount
	else:
		game.red_gold += amount
	game.cue_gold_reel(team)
	game.cue_gold_reel(victim)
	if tuning().gold_sfx_event != "":
		AudioManager.play_ui_local(tuning().gold_sfx_event)
	game.status = "%s saqueou %d de ouro." % [game._team_name(team), amount]
	return amount


# ─────────────────────────── o baú ───────────────────────────

## O herói rival perde o baú; ele voa até o último grid da lane. As coordenadas
## no retrato deixam a trajetória consistente no cliente online.
func _ensure_chest_flight(team: String, troop: Dictionary) -> void:
	if not troop.has(CHEST_FROM_KEY) or not troop.has(CHEST_TO_KEY):
		var flight := _flight_for_troop(team, troop)
		troop[CHEST_FROM_KEY] = flight[CHEST_FROM_KEY]
		troop[CHEST_TO_KEY] = flight[CHEST_TO_KEY]
	var origin: Vector2 = troop.get(CHEST_FROM_KEY, Vector2.ZERO)
	var landing: Vector2 = troop.get(CHEST_TO_KEY, Vector2.ZERO)
	_spawn_chest_flight(team, origin, landing)


func _flight_for_troop(team: String, troop: Dictionary) -> Dictionary:
	var band := float(troop.get("intro_target_wide_offset", troop.get("wide_offset", 0.5)))
	return _flight_for_band(team, band)


func _flight_for_band(team: String, band: float) -> Dictionary:
	var enemy := "red" if team == "blue" else "blue"
	var last_grid_col := int(game.COLS) - 2 if team == "blue" else 1
	var origin := HeroMotion.draw_pos(game, enemy) + tuning().chest_offset
	var landing := HeroUltimateBand.world_point(game, team, band, float(last_grid_col))
	return {CHEST_FROM_KEY: origin, CHEST_TO_KEY: landing}


func _spawn_chest_flight(team: String, origin: Vector2, landing: Vector2) -> void:
	if not tuning().chest_enabled or game.hero_layer == null:
		return
	if _chests.has(team):
		var existing: Variant = _chests[team]
		if is_instance_valid(existing):
			return
	var chest := ChestScript.new()
	chest.name = "HeroLootChest_%s" % team.capitalize()
	chest.setup(tuning())
	chest.launch(origin, landing)
	_chests[team] = chest
	game.hero_layer.add_child.call_deferred(chest)


func _at_pickup_column(team: String, troop: Dictionary, returning: bool) -> bool:
	var target_col := float(game.COLS - 1) if team == "blue" else 0.0
	var pickup_col := target_col - 1.0 if team == "blue" else target_col + 1.0
	var x := float(troop.get("x", 0.0))
	# Tenta pegar ao cruzar o último grid na ida; se o baú ainda estiver no ar,
	# tenta de novo ao cruzá-lo na volta, sem coletar desde o ponto de entrada.
	if team == "blue":
		return x <= pickup_col + 0.05 if returning else x >= pickup_col - 0.05
	return x >= pickup_col - 0.05 if returning else x <= pickup_col + 0.05


func _carry_chest(team: String) -> void:
	var chest: Variant = _chests.get(team)
	if is_instance_valid(chest) and chest is HeroLootChest:
		(chest as HeroLootChest).carry(Callable(self, "_hero_point").bind(team))


## Depois da coleta, o baú segue grudado no herói até ele chegar em casa.
func spawn_chest(team: String) -> void:
	_carry_chest(team)


## Ele chegou em casa (ou a partida acabou): o baú pousa e some.
func drop_chest(team: String) -> void:
	var chest: Variant = _chests.get(team)
	_chests.erase(team)
	# O baú também se libera sozinho pelo prazo em hero_loot_chest._process.
	# is_instance_valid precisa vir antes de qualquer `is`: testar o tipo de uma
	# referência já liberada gera "Left operand of 'is' is a previously freed instance".
	if is_instance_valid(chest):
		(chest as Node).queue_free()


## Chegou em casa? Varredura de 0,5 s (o baú tem prazo próprio, então mesmo
## que isto falhe ele não fica pra sempre).
func sweep() -> void:
	if _chests.is_empty():
		return
	for team in _chests.keys():
		var chest: Variant = _chests[team]
		# O prazo do baú pode vencer antes da chegada do herói.
		if not is_instance_valid(chest):
			_chests.erase(team)
			continue
		var home: Vector2i = HeroMotion.home_cell(game, str(team))
		if game._hero_cell(str(team)) == home:
			if chest.has_method("land"):
				chest.call("land")
			_chests.erase(team)


func _hero_point(team: String) -> Vector2:
	return HeroMotion.draw_pos(game, team)

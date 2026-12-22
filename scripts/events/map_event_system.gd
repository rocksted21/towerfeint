extends RefCounted
class_name MapEventSystem
## map_event_system.gd — RELÍQUIA (evento aleatório de mapa), 2026-08-26.
## Ver GAME_DESIGN.md seção 9.1.
## ver docs/notas/events__map_event_system.md#cabecalho

var game: Node2D

## Não pré-carregar arte de eventos na entrada da partida: a relíquia só pode
## aparecer a partir do turno 6. O mesmo carregador registra o caminho no
## MemProbe e solta a referência no retorno ao menu.
const LazyArt := preload("res://scripts/data/lazy_art.gd")

## Todo prêmio é DE GRAÇA (price = 0 pra todo mundo, decisão 2026-08-26).
## ver docs/notas/events__map_event_system.md#prizes
const PRIZES: Array[Dictionary] = [
	# 2026-08-30 (pedido do usuário): as DUAS torres saíram e a WAVE DUPLA voltou.
	# ver docs/notas/events__map_event_system.md#bloco-3
	{"id": "wave", "label": "WAVE GRÁTIS", "price": 0, "wave_count": 2},
	# BAÚ DE OURO reativado em 2026-08-30 (pedido do usuário), agora com 30 de
	# ouro (era 18). Os dois prêmios comuns ALTERNAM, não sorteiam — ver
	# _next_common_prize / _common_prize_index.
	{"id": "gold", "label": "BAÚ DE OURO", "price": 0, "gold": 30},
]

## Célula de atributo (GAME_DESIGN.md §9.2.1, implementada 2026-08-28, redesenhada…
## ver docs/notas/events__map_event_system.md#attribute-prizes
const ATTRIBUTE_PRIZES: Array[Dictionary] = [
	{"id": "attr_forca", "label": "CÉLULA DE FORÇA", "price": 0, "attribute": {"attr": "forca", "value": 30}},
	{"id": "attr_defesa", "label": "CÉLULA DE DEFESA", "price": 0, "attribute": {"attr": "defesa", "value": 30}},
	{"id": "attr_velocidade", "label": "CÉLULA DE VELOCIDADE", "price": 0, "attribute": {"attr": "velocidade", "value": 1.6}},
]

## As 3 janelas da agenda própria da célula (ver ATTRIBUTE_PRIZES acima) — cada uma É…
## ver docs/notas/events__map_event_system.md#attribute-windows
const ATTRIBUTE_WINDOWS: Array[Vector2i] = [
	Vector2i(6, 7),
	Vector2i(10, 11),
	Vector2i(13, 14),
]

## As células de atributo são uma coleção fechada de três aparições por
## partida. Não reagendar depois da terceira: o contador antigo de repetição
## fazia a Força voltar e podia dar a impressão de que ela tinha mudado para o
## P2.
const ATTRIBUTE_CELL_MAX_SPAWNS := 3

## A 3ª janela (índice 2, "late game") NÃO usa mais ATTRIBUTE_WINDOWS[2] (2026-09-08…
## ver docs/notas/events__map_event_system.md#late-game-stage
const LATE_GAME_STAGE := 2
const LATE_GAME_LANE_OFFSET_MIN := 2
const LATE_GAME_LANE_OFFSET_MAX := 4

## Rajada de atenção tocada quando uma célula de atributo aparece (ver…
## ver docs/notas/events__map_event_system.md#attribute-spawn-fx-scene
const ATTRIBUTE_SPAWN_FX_PATH := "res://scenes/effects/AttributeCellSpawnFX.tscn"

## Janela de sorteio da batida em que a relíquia aparece.
## ver docs/notas/events__map_event_system.md#first-beat-min
const FIRST_BEAT_MIN := 6
const FIRST_BEAT_MAX := 7

## Janela de reaparição depois da primeira relíquia (2026-08-26, pedido do usuário…
## ver docs/notas/events__map_event_system.md#repeat-beat-min
const REPEAT_BEAT_MIN := 5
const REPEAT_BEAT_MAX := 7

## Quanto tempo o mundo congela quando a relíquia acende (ver _announce_prize).
## ver docs/notas/events__map_event_system.md#event-freeze-seconds
const EVENT_FREEZE_SECONDS := 1.5

## Distância mínima (em turnos) entre um evento de mapa sorteado e um turno de
## auto-evolução da Forja (ver _shift_clear_of_reserved).
const EVENT_MIN_SPACING := 3

## Espera entre a 1ª e a 2ª sub-wave da WAVE DUPLA (ver _grant).
## ver docs/notas/events__map_event_system.md#wave-stagger-delay
const WAVE_STAGGER_DELAY := 1.6

## Deslocamento em Y do aviso flutuante de RESULTADO do leilão de relíquia (pedido do…
## ver docs/notas/events__map_event_system.md#result-alert-y-shift
const RESULT_ALERT_Y_SHIFT := -22.0

## Cena do marcador dos prêmios comuns (2026-08-26, pedido do usuário: antes era um…
## ver docs/notas/events__map_event_system.md#event-marker-scene
const EVENT_MARKER_PATH := "res://scenes/EventMarker.tscn"

## id do prêmio (ver PRIZES) -> nome do nó dentro de EVENT_MARKER_SCENE que
## deve ficar visível.
const EVENT_ICON_NODE := {
	"gold": "IconGold",
	"tower_1": "IconTower1",
	"tower_2": "IconTower2",
	"wave": "IconWave",
}

## Cena da célula de atributo (GAME_DESIGN.md §9.2.1, 2026-08-28) — pedido do usuário…
## ver docs/notas/events__map_event_system.md#attribute-cell-scene
const ATTRIBUTE_CELL_PATH := "res://scenes/events/AttributeCell.tscn"

## attr (ver PRIZES) -> nome do nó dentro de ATTRIBUTE_CELL_SCENE que deve
## ficar visível.
const ATTRIBUTE_ICON_NODE := {
	"defesa": "IconDefesa",
	"forca": "IconForca",
	"velocidade": "IconVelocidade",
}

## Nó vivo do marcador enquanto uma relíquia está no mapa; null quando não há nenhuma.
## ver docs/notas/events__map_event_system.md#marker-node
var marker_node: Node2D = null

## O brilho embaixo da célula do evento (ver event_cell_spotlight.gd).
var spotlight := EventCellSpotlight.new()

## Círculo dourado (mesma cena do ritual de torre, ver game.CAST_RING_SCENE e…
## ver docs/notas/events__map_event_system.md#cell-ring-should-show
func _cell_ring_should_show() -> bool:
	if game.map_event.is_empty():
		return false
	if not _grant_flash_team.is_empty():
		return false
	# O anel marca o próprio evento no mapa. Deve existir para qualquer prêmio
	# enquanto ele estiver vivo — inclusive APAGÃO e WAVE DUPLA — e não depender
	# de o palco estar na fase de cartaz ou de decisão local.
	return true

func _sync_cell_ring() -> void:
	var should_show := _cell_ring_should_show()
	if not should_show:
		if game.event_cell_ring_node != null:
			game.event_cell_ring_node.queue_free()
			game.event_cell_ring_node = null
		return
	if game.event_cell_ring_node == null:
		var ring := game.CAST_RING_SCENE.instantiate() as Node2D
		ring.z_index = 0
		# add_child PRIMEIRO: set_particles_active só acha o @onready _particles depois que…
		# ver docs/notas/events__map_event_system.md#bloco-18
		game.add_child(ring)
		ring.set_particles_active(true)
		game.event_cell_ring_node = ring
	game.event_cell_ring_node.position = game._cell_to_pos(game.map_event.cell)
	game.event_cell_ring_node.apply(game.GOLD, 1.0, false)

## ESTOURO DE VITÓRIA (2026-09-05, pedido do usuário: "não quero texto quero algo…
## ver docs/notas/events__map_event_system.md#grant-flash-team
var _grant_flash_team := ""
var _grant_flash_left := 0.0
const GRANT_FLASH_SECONDS := 0.7

## Arco elétrico marcador<->herói enquanto um herói está parado ao lado do evento…
## ver docs/notas/events__map_event_system.md#conexao-evento-scene
const CONEXAO_EVENTO_PATH := "res://scenes/events/conexao_evento.tscn"

## Deslocamento da ponta do arco no lado do herói: o herói é desenhado com
## -12 de offset e ~64px de altura (ver match_renderer._draw_hero), então
## -20 a partir da posição da célula cai no tronco dele, não nos pés.
const HERO_LINK_OFFSET := Vector2(0.0, -20.0)

var _links: Dictionary = {}

## Alterna os dois prêmios comuns (ver PRIZES: "wave" GRÁTIS e "gold" BAÚ) —
## 2026-08-30, pedido do usuário: eles se REVEZAM, não sorteiam. Avança a cada
## _spawn_event. Começa em 0 → primeiro prêmio comum da partida é a WAVE GRÁTIS.
var _common_prize_index: int = 0

## UPGRADE DA WAVE GRÁTIS (2026-09-08, pedido do usuário): conta quantas vezes a WAVE…
## ver docs/notas/events__map_event_system.md#wave-spawn-count
var _wave_spawn_count: int = 0
const WAVE_LEVEL_MAX := 3

## COMEMORAÇÃO DE CONQUISTA (2026-09-05, ver scripts/events/event_grab.gd): o herói…
## ver docs/notas/events__map_event_system.md#event-grab
var event_grab: EventGrab

func _init(match_node: Node2D) -> void:
	game = match_node
	event_grab = EventGrab.new(match_node)

## A célula da relíquia: coluna do meio, fileira de cima da zona de construção do SUL.
## ver docs/notas/events__map_event_system.md#event-cell
func event_cell() -> Vector2i:
	return Vector2i(int(game.COLS / 2), int(game.tower_rows[2]))

## Onde cada herói PARA pra buscar a relíquia — um de cada lado da célula, pra os dois…
## ver docs/notas/events__map_event_system.md#stand-cell
func stand_cell(team: String) -> Vector2i:
	var cell := event_cell()
	var spot: Vector2i = cell + (Vector2i(0, 1) if team == "blue" else Vector2i(0, -1))
	if not game._valid_cell(spot) or game.towers.has(spot) or game.tower_footprint_owner.has(spot):
		return cell
	return spot

## Sorteia a batida da primeira relíquia (e da 1ª janela de célula, agenda própria…
## ver docs/notas/events__map_event_system.md#setup
func setup() -> void:
	game.map_event = {}
	_attribute_race_first_team = ""
	var relic_on: bool = _run_allows("wave")
	var cells_on: bool = _run_allows("celulas")
	game.map_event_next_beat = 0
	if relic_on:
		game.map_event_next_beat = _shift_clear_of_reserved(randi_range(FIRST_BEAT_MIN, FIRST_BEAT_MAX))
	_common_prize_index = 0
	game.attribute_cell_stage = 0
	# Ordem embaralhada, sorteada UMA VEZ pra partida inteira — corrige bug
 	# 2026-08-28 (ver comentário em game.attribute_cell_order): sem isto cada
	# janela sorteava o atributo sozinha e podia repetir.
	game.attribute_cell_order = ["forca", "defesa", "velocidade"]
	game.attribute_cell_order.shuffle()
	game.attribute_cell_next_beat = 0
	if cells_on:
		_schedule_next_attribute_window()

## Este evento roda na run sorteada?
## ver docs/notas/events__map_event_system.md#run-allows
func _run_allows(kind: String) -> bool:
	var drawn := str(game.turn_zero_event_id)
	return drawn == "all" or drawn == kind

## Chamado no COMEÇO de game._start_beat, antes de qualquer ordem ser revelada.
## ver docs/notas/events__map_event_system.md#on-beat-start
func on_beat_start() -> void:
	# A 3ª célula está esperando a FAIXA DE VIRADA abrir (ver _schedule_late_game_cell)…
	# ver docs/notas/events__map_event_system.md#bloco-28
	if _cell_waiting_for_lane:
		_schedule_late_game_cell()
	if not game.map_event.is_empty():
		return
	# PALCO OCUPADO (2026-08-30, pedido do usuário: "esses eventos não podem coincidir no…
	# ver docs/notas/events__map_event_system.md#bloco-29
	var chest_spawn_due: bool = game.ult_chest != null and game.ult_chest.spawn_due_this_beat()
	if game.event_stage_beat == game.beat or _blackout_holds_cell() or chest_spawn_due:
		if game.map_event_next_beat > 0 and game.beat >= game.map_event_next_beat:
			game.map_event_next_beat = game.beat + 1
		if game.attribute_cell_next_beat > 0 and game.beat >= game.attribute_cell_next_beat:
			game.attribute_cell_next_beat = game.beat + 1
		return
	if game.map_event_next_beat > 0 and game.beat >= game.map_event_next_beat:
		_spawn_event()
		return
	if game.attribute_cell_next_beat > 0 and game.beat >= game.attribute_cell_next_beat:
		_spawn_attribute_event()

## Chamado em game._start_beat LOGO depois de blue_active/red_active ficarem prontos…
## ver docs/notas/events__map_event_system.md#on-orders-committed
func on_orders_committed() -> void:
	if game.map_event.is_empty():
		return
	# Já resolvida por intenção — o herói vencedor está a caminho da célula pra
	# comemorar (ver _grant/event_grab.gd). Nada mais a decidir aqui até
	# _grant_apply zerar game.map_event no fim da comemoração.
	if game.map_event.has("won_by"):
		return
	# LEILÃO PENDENTE (ver _resolve): os dois já foram, os heróis estão andando até as…
	# ver docs/notas/events__map_event_system.md#bloco-31
	if bool(game.map_event.get("contest_pending", false)):
		return
	_resolve()

## Chamada TODO frame no HOST (arcane_feint_match._process, logo depois de…
## ver docs/notas/events__map_event_system.md#tick
func tick(_delta: float) -> void:
	EventGrab.sync_visuals(game)
	if not game.event_grab.is_empty():
		return
	if game.map_event.is_empty():
		return
	# LEILÃO ESPERANDO OS DOIS CHEGAREM (ver _resolve). Só o host decide: no
	# cliente game.capture_contest chega pronto no retrato.
	if bool(game.map_event.get("contest_pending", false)):
		if game.net_match == null or not game.net_match.is_client():
			_tick_pending_contest()
		return
	if not game.map_event.has("won_by"):
		return
	var team := str(game.map_event["won_by"])
	var cell: Vector2i = game.map_event.get("cell", event_cell())
	var prize: Dictionary = game.map_event.get("prize", {})
	# DESISTE DO DESFILE: o herói vencedor foi mandado pra outro canto (o jogador clicou…
	# ver docs/notas/events__map_event_system.md#bloco-33
	if game.beat - int(game.map_event.get("won_beat", game.beat)) >= 3:
		_grant_apply(team, prize, cell)
		return
	# Ainda a caminho, ou um congelamento de outra coisa está de pé: espera.
	if game.freeze_until_ms > 0:
		return
	if not _hero_adjacent(team, cell):
		return
	event_grab.begin(team, cell, prize)

## Quantas viradas o leilão pendente espera os heróis antes de abrir de qualquer jeito.
## ver docs/notas/events__map_event_system.md#contest-walk-max-beats
const CONTEST_WALK_MAX_BEATS := 1

## Primeiro herói que encostou numa célula de atributo em uma corrida. Células
## não usam o leilão da relíquia: o dono é decidido pela chegada física.
var _attribute_race_first_team := ""

## Abre o leilão quando os DOIS heróis chegam às faces da célula (ver _resolve
## e stand_cell). Chamada todo frame no host enquanto a disputa está pendente.
func _tick_pending_contest() -> void:
	var cell: Vector2i = game.map_event.get("cell", event_cell())
	var prize: Dictionary = game.map_event.get("prize", {})
	# CÉLULA DE ATRIBUTO: não converter uma corrida em leilão. O antigo caminho
	# abria lance com piso 0; assim o P2 ganhava sempre que o P1 ficava com lance
	# zero (qualquer lance positivo do P2 bastava).
	if prize.has("attribute"):
		if _attribute_race_first_team.is_empty():
			if _hero_adjacent("blue", cell):
				_attribute_race_first_team = "blue"
			elif _hero_adjacent("red", cell):
				_attribute_race_first_team = "red"
		if not _attribute_race_first_team.is_empty():
			game.map_event.erase("contest_pending")
			game.map_event.erase("contest_beat")
			_award(_attribute_race_first_team)
			_attribute_race_first_team = ""
		return
	var both_here: bool = _hero_adjacent("blue", cell) and _hero_adjacent("red", cell)
	var waited: int = int(game.beat) - int(game.map_event.get("contest_beat", game.beat))
	if not both_here and waited < CONTEST_WALK_MAX_BEATS:
		return
	game.map_event.erase("contest_pending")
	game.map_event.erase("contest_beat")
	_open_contest(cell)

## A ORDEM deste time, nesta virada, é ir buscar o evento?
## ver docs/notas/events__map_event_system.md#hero-going
func _hero_going(team: String, cell: Vector2i) -> bool:
	var order: Dictionary = game.blue_active if team == "blue" else game.red_active
	return str(order.get("type", "")) == "move" and order.get("target", Vector2i(-1, -1)) == cell

## A janela pra MANDAR (pela 1ª vez) um herói buscar o evento — só a virada em que ele…
## ver docs/notas/events__map_event_system.md#is-target-window-open
func _is_target_window_open(team: String) -> bool:
	if game.map_event.is_empty():
		return false
	return int(game.map_event.get("born_beat", -1)) == game.beat

## O apagão está com a célula do evento na mão?
## ver docs/notas/events__map_event_system.md#blackout-holds-cell
func _blackout_holds_cell() -> bool:
	if MatchConfig.simplified_run():
		return false
	return game.blackout_turns_left <= game.BLACKOUT_WARNING_TURNS or game.arcane_blackout_beats > 0

func _spawn_event() -> void:
	var cell := event_cell()
	# Uma torre em cima da célula (só acontece no tabuleiro clássico, onde a
	# zona de baixo é alcançável pelos dois) tornaria o prêmio impossível de
	# entregar. Adia uma batida em vez de cancelar a relíquia da partida.
	if game.towers.has(cell) or game.tower_footprint_owner.has(cell):
		game.map_event_next_beat = game.beat + 1
		return
	var prize: Dictionary = _next_common_prize()
	# A wave carrega o próprio nível: PRIZES é um Array[Dictionary] de CONSTANTES…
	# ver docs/notas/events__map_event_system.md#bloco-38
	if str(prize.get("id", "")) == "wave":
		_wave_spawn_count += 1
		prize = prize.duplicate()
		prize["wave_level"] = mini(_wave_spawn_count, WAVE_LEVEL_MAX)
	_begin_map_event(prize, cell)
	# Zerado enquanto ELA está viva no mapa — não marca "nunca mais" (ver…
	# ver docs/notas/events__map_event_system.md#bloco-39
	game.map_event_next_beat = 0

## Revezamento dos prêmios comuns (2026-08-30, pedido do usuário: "deve alternar entre…
## ver docs/notas/events__map_event_system.md#next-common-prize
func _next_common_prize() -> Dictionary:
	var pool: Array[Dictionary] = _allowed_common_prizes()
	var prize: Dictionary = pool[_common_prize_index % pool.size()]
	_common_prize_index += 1
	return prize

## PRIZES filtrado pelo evento sorteado. Cai no PRIZES inteiro se o filtro
## esvaziar a lista — uma relíquia com prêmio errado é melhor que uma divisão
## por zero.
func _allowed_common_prizes() -> Array[Dictionary]:
	# Revertido em 2026-09-08 junto com _run_allows (ver lá o porquê — a leitura de…
	# ver docs/notas/events__map_event_system.md#bloco-41
	if str(game.turn_zero_event_id) != "wave":
		return PRIZES
	var out: Array[Dictionary] = []
	for prize in PRIZES:
		if str(prize.get("id", "")) == "wave":
			out.append(prize)
	return out if not out.is_empty() else PRIZES

## Irmã de _spawn_event, mesma lógica, agenda própria (ver
## attribute_cell_next_beat/ATTRIBUTE_WINDOWS) — 2026-08-28.
func _spawn_attribute_event() -> void:
	if int(game.attribute_cell_stage) > ATTRIBUTE_CELL_MAX_SPAWNS:
		game.attribute_cell_next_beat = 0
		return
	var cell := event_cell()
	if game.towers.has(cell) or game.tower_footprint_owner.has(cell):
		game.attribute_cell_next_beat = game.beat + 1
		return
	# O atributo desta janela vem da ordem embaralhada de game.
	# ver docs/notas/events__map_event_system.md#order-index
	var order_index: int = (maxi(int(game.attribute_cell_stage) - 1, 0)) % int(game.attribute_cell_order.size())
	var attr: String = str(game.attribute_cell_order[order_index])
	var prize: Dictionary = _attribute_prize_for(attr)
	_begin_map_event(prize, cell)
	game.attribute_cell_next_beat = 0

## Acha a entrada de ATTRIBUTE_PRIZES pro atributo pedido (ver
## _spawn_attribute_event acima). Fallback pro primeiro item da lista se o
## nome não bater com nada — nunca deveria acontecer, mas evita crash.
func _attribute_prize_for(attr: String) -> Dictionary:
	for prize in ATTRIBUTE_PRIZES:
		if str(prize.attribute.get("attr", "")) == attr:
			return prize
	return ATTRIBUTE_PRIZES[0]

## Preenche game.map_event e liga marcador+aviso — compartilhado por _spawn_event…
## ver docs/notas/events__map_event_system.md#begin-map-event
func _begin_map_event(prize: Dictionary, cell: Vector2i) -> void:
	# Marco de auditoria: o evento pode ocorrer no turno seguinte à construção
	# das torres; medir aqui evita atribuir o delta de textura à torre por engano.
	if MemProbe.is_enabled():
		MemProbe.mark("evento criado: %s / turno %d" % [str(prize.get("id", prize.get("attribute", {}).get("attr", "?"))), int(game.beat)])
	game.map_event = {
		"cell": cell,
		"prize": prize,
		"born_beat": game.beat,
		# true a partir da virada em que alguém já foi mandado buscar e não
	}
	_show_marker(cell)
	_announce_prize(prize, cell)

## Sorteia QUANDO o próximo evento da AGENDA COMUM aparece depois que o atual se…
## ver docs/notas/events__map_event_system.md#schedule-next-relic
func _schedule_next_relic(prize: Dictionary) -> void:
	# GERADOR (ver blackout_shield.gd): quem marca a próxima aparição dele é o ciclo do…
	# ver docs/notas/events__map_event_system.md#bloco-45
	if BlackoutShield.is_shield(prize):
		return
	if prize.has("attribute"):
		_schedule_next_attribute_window()
		if int(game.attribute_cell_stage) > ATTRIBUTE_CELL_MAX_SPAWNS:
			# A 3ª célula já foi resolvida/perdida e não haverá outra nesta
			# partida. Solta o PackedScene e suas referências do cache lazy agora,
			# em vez de esperar sair para o menu.
			LazyArt.release_scene(ATTRIBUTE_CELL_PATH)
			LazyArt.debug_cache_report("células de atributo encerradas")
	else:
		game.map_event_next_beat = _shift_clear_of_reserved(game.beat + randi_range(REPEAT_BEAT_MIN, REPEAT_BEAT_MAX))

## Turnos "reservados" por outro evento de palco: a auto-evolução da Forja central…
## ver docs/notas/events__map_event_system.md#shift-clear-of-reserved
func _shift_clear_of_reserved(beat: int) -> int:
	var reserved_beats: Array = game.NEUTRAL_TOWER_EVOLVE_BEATS.duplicate()
	# O apagão não reserva só a virada em que cai: ele reserva a JANELA inteira
	# em que o marcador dele ocupa a célula (as BLACKOUT_WARNING_TURNS viradas
	# antes, mais a do apagão em si) — as duas coisas não cabem no mesmo grid.
	var blackout_beat: int = game.beat + game.blackout_turns_left
	for offset in range(game.BLACKOUT_WARNING_TURNS + 1):
		reserved_beats.append(blackout_beat - offset)
	var guarded := beat
	for _i in 20:
		var clash := false
		for reserved in reserved_beats:
			if absi(guarded - int(reserved)) < EVENT_MIN_SPACING:
				clash = true
				break
		if not clash:
			return guarded
		guarded += 1
	return guarded

## Avança pra próxima janela de ATTRIBUTE_WINDOWS e sorteia dentro dela (ver a const…
## ver docs/notas/events__map_event_system.md#schedule-next-attribute-window
func _schedule_next_attribute_window() -> void:
	if game.attribute_cell_stage < ATTRIBUTE_WINDOWS.size():
		var stage: int = game.attribute_cell_stage
		game.attribute_cell_stage += 1
		if stage == LATE_GAME_STAGE:
			_schedule_late_game_cell()
			return
		var window: Vector2i = ATTRIBUTE_WINDOWS[stage]
		game.attribute_cell_next_beat = _shift_clear_of_reserved(randi_range(window.x, window.y))
		return
	# Depois da 3ª célula, a agenda termina definitivamente.
	game.attribute_cell_stage = ATTRIBUTE_CELL_MAX_SPAWNS + 1
	game.attribute_cell_next_beat = 0

## HOST: agenda a 3ª célula (ver LATE_GAME_STAGE acima).
## ver docs/notas/events__map_event_system.md#cell-waiting-for-lane
var _cell_waiting_for_lane := false

func _schedule_late_game_cell() -> void:
	if not game.wide_central_lane:
		var window: Vector2i = ATTRIBUTE_WINDOWS[LATE_GAME_STAGE]
		game.attribute_cell_next_beat = _shift_clear_of_reserved(randi_range(window.x, window.y))
		return
	var lane: ComebackLaneSystem = game.comeback_lane_system
	if lane != null and lane.active and lane.open_beat >= 0:
		game.attribute_cell_next_beat = _shift_clear_of_reserved(
			lane.open_beat + randi_range(LATE_GAME_LANE_OFFSET_MIN, LATE_GAME_LANE_OFFSET_MAX)
		)
		_cell_waiting_for_lane = false
		return
	game.attribute_cell_next_beat = 0
	_cell_waiting_for_lane = true

## Nasce/reposiciona o marcador do evento vivo.
## ver docs/notas/events__map_event_system.md#show-marker
func _show_marker(cell: Vector2i) -> void:
	# O BRILHO da célula, antes de qualquer coisa: a janela do evento manda "CORRA
	# PRO BRILHO!" (ver EventStage.CALL_TO_ACTION) e até 2026-09-09 não brilhava
	# nada.
	spotlight.show_at(game, game._cell_to_pos(cell), _marker_z())
	# GERADOR do apagão: a célula já está desenhada — é o marcador próprio do
	# apagão, atualizado por TowerBadgeLayer.
	if BlackoutShield.is_shield(game.map_event.get("prize", {})):
		return
	if marker_node == null:
		var prize: Dictionary = game.map_event.get("prize", {})
		if prize.has("attribute"):
			var attribute_scene: PackedScene = LazyArt.scene(ATTRIBUTE_CELL_PATH)
			if attribute_scene == null:
				return
			marker_node = attribute_scene.instantiate() as Node2D
			marker_node.name = "AttributeCell"
			var attr := str(prize.attribute.get("attr", ""))
			var node_name: String = str(ATTRIBUTE_ICON_NODE.get(attr, ""))
			if not node_name.is_empty():
				var icon_node: Node2D = marker_node.get_node_or_null(node_name)
				if icon_node != null:
					icon_node.visible = true
		else:
			var marker_scene: PackedScene = LazyArt.scene(EVENT_MARKER_PATH)
			if marker_scene == null:
				return
			marker_node = marker_scene.instantiate() as Node2D
			marker_node.name = "EventMarker"
			var event_node_name: String = str(EVENT_ICON_NODE.get(str(prize.get("id", "")), ""))
			if not event_node_name.is_empty():
				var event_icon_node: Node2D = marker_node.get_node_or_null(event_node_name)
				if event_icon_node != null:
					event_icon_node.visible = true
		game.add_child(marker_node)
	marker_node.position = game._cell_to_pos(cell)
	marker_node.visible = true
	# Agora que o ícone existe, o brilho reencaixa uma casa abaixo do z DELE.
	spotlight.show_at(game, marker_node.position, _marker_z())

## Remove o marcador do mundo.
## ver docs/notas/events__map_event_system.md#hide-marker
func _hide_marker() -> void:
	if marker_node != null:
		marker_node.queue_free()
	marker_node = null
	spotlight.hide()
	_clear_links()


## z_index do ícone do evento — o brilho entra uma casa abaixo dele. O apagão não
## tem marker_node próprio, então cai no z do mundo (0), igual às outras células.
func _marker_z() -> int:
	if marker_node != null and is_instance_valid(marker_node):
		return marker_node.z_index
	return 0

## Começa o estouro de vitória (ver a var _grant_flash_team acima).
## ver docs/notas/events__map_event_system.md#start-grant-flash
func _start_grant_flash(team: String) -> void:
	_clear_links()
	_grant_flash_team = team
	_grant_flash_left = GRANT_FLASH_SECONDS
	if game.net_match != null:
		game.net_match.record_event_grant(team)

## O CLIENTE (net_match._apply_snapshot) espera este estouro terminar antes de
## esconder o marcador na marra — ver o comentário grande em net_match.gd
## sobre a ordem apply_snapshot -> replay_vfx -> _sync_map_event_marker_hide.
func is_grant_flash_active() -> bool:
	return not _grant_flash_team.is_empty()

## O congelamento pedido: o mundo para no instante em que a relíquia acende, logo no…
## ver docs/notas/events__map_event_system.md#announce-prize
func _announce_prize(prize: Dictionary, cell: Vector2i) -> void:
	# Som PRÓPRIO da relíquia (2026-08-26, pedido do usuário: "quero chamar mais atenção…
	# ver docs/notas/events__map_event_system.md#bloco-54
	AudioManager.play_ui("CelulaEnergia" if prize.has("attribute") else "Reliquia")
	# SEM AVISO FLUTUANTE (2026-09-07, 3ª passada — "remova esse quadro preto com borda…
	# ver docs/notas/events__map_event_system.md#bloco-55
	if prize.has("attribute"):
		game.status = "%s — buff pro EXÉRCITO INTEIRO. Vá AGORA, é de quem chegar primeiro!" % str(prize.label)
		var spawn_fx_scene: PackedScene = LazyArt.scene(ATTRIBUTE_SPAWN_FX_PATH)
		if spawn_fx_scene != null:
			var fx := spawn_fx_scene.instantiate() as Node2D
			game.add_child(fx)
			fx.position = game._cell_to_pos(cell)
			# map_event_system só roda no HOST (ver o cabeçalho do arquivo) e este estouro é…
			# ver docs/notas/events__map_event_system.md#bloco-56
			if game.net_match != null:
				game.net_match.record_ultimate_fx(spawn_fx_scene.resource_path, fx.position, fx.z_index, 1.0)
	else:
		game.status = "RELÍQUIA (%s) — mande o herói pra lá AGORA, senão ela se perde." % str(prize.label)
	# CHEGADA DE EVENTO (2026-09-07, ver scripts/events/event_stage.gd): cartaz "TURNO NN…
	# ver docs/notas/events__map_event_system.md#bloco-57
	if game.event_stage.begin(prize, cell):
		return
	game.ritual_system._begin_dramatic_freeze(cell, false, "", EVENT_FREEZE_SECONDS, "event")

## Decide o destino da relíquia nesta virada. Chamada por
## on_orders_committed, na virada seguinte à do aviso. Quem MANDOU o herói
## pra cá leva; se os dois mandaram, abre leilão; se nenhum, ela se perde.

func _resolve() -> void:
	var cell: Vector2i = game.map_event.cell
	var blue_here := _hero_going("blue", cell)
	var red_here := _hero_going("red", cell)
	if blue_here and red_here:
		# OS DOIS FORAM: o leilão não abre mais NA HORA (2026-09-07, queixa do usuário: "o…
		# ver docs/notas/events__map_event_system.md#bloco-58
		game.map_event["contest_pending"] = true
		game.map_event["contest_beat"] = int(game.beat)
		return
	if blue_here:
		_award("blue")
	elif red_here:
		_award("red")
	else:
		# Ninguém foi. A relíquia some sem alarde — não é punição, é só uma
		# oportunidade que os dois abriram mão de pagar.
		var prize: Dictionary = game.map_event.prize
		if BlackoutShield.is_shield(prize):
			game.blackout_shield.lost(cell)
		else:
			game.status = "Ninguém alcançou a relíquia: ela se desfez."
		game.map_event = {}
		_hide_marker()
		if game.net_match != null:
			game.net_match.record_event_lost()
		_schedule_next_relic(prize)

## Adjacência igual à do INTERROMPER: o herói precisa estar numa das quatro células…
## ver docs/notas/events__map_event_system.md#hero-adjacent
func _hero_adjacent(team: String, cell: Vector2i) -> bool:
	var hero: Vector2i = game._hero_cell(team)
	return absi(hero.x - cell.x) + absi(hero.y - cell.y) <= 1

## Liga/desliga o arco elétrico de cada time conforme o herói entra/sai da adjacência…
## ver docs/notas/events__map_event_system.md#update-links
func _update_links(cell: Vector2i) -> void:
	# O arco nasce do marcador da cena do evento; o fallback mantém compatibilidade
	# com partidas antigas em que o apagão ainda não tinha marker_node próprio.
	var host: Node2D = marker_node
	if host == null and BlackoutShield.is_shield(game.map_event.get("prize", {})):
		host = game.blackout_node
	if host == null:
		_clear_links()
		return
	var anchor := host.get_node_or_null("conexao") as Node2D
	if anchor == null:
		anchor = host
	for team in ["blue", "red"]:
		var connected := _hero_adjacent(team, cell)
		if connected and not _links.has(team):
			var link_scene: PackedScene = LazyArt.scene(CONEXAO_EVENTO_PATH)
			if link_scene == null:
				continue
			var link := link_scene.instantiate()
			link.from_node = anchor
			link.to_point = Callable(self, "_hero_link_point").bind(team)
			_links[team] = link
			_attach_link.call_deferred(link)
		elif not connected and _links.has(team):
			if is_instance_valid(_links[team]):
				_links[team].queue_free()
			_links.erase(team)

	# Disputa: os dois heróis do lado do evento (ou o leilão já aberto) —
	# nesse caso a corda do P2 (red) fica VERMELHA (pedido do usuário
	# 2026-08-30). A do P1 continua branca/azulada.
	var disputing: bool = (_links.has("blue") and _links.has("red")) \
		or (not game.capture_contest.is_empty() and bool(game.capture_contest.get("map_event", false)))
	for team in _links.keys():
		if is_instance_valid(_links[team]):
			_links[team].tint = Color(1.0, 0.28, 0.24) if (team == "red" and disputing) else Color.WHITE

func _attach_link(link: Node) -> void:
	if is_instance_valid(link) and not link.is_queued_for_deletion():
		game.add_child(link)

func _clear_links() -> void:
	for team in _links.keys():
		if is_instance_valid(_links[team]):
			_links[team].queue_free()
	_links.clear()

## Ponta do arco no lado do herói (mundo). Passado como Callable pro arco
## porque o herói não é um nó de cena — é redesenhado frame a frame.
func _hero_link_point(team: String) -> Vector2:
	return HeroMotion.draw_pos(game, team) + HERO_LINK_OFFSET

## Disputa: reusa a estrutura do leilão da torre neutra (game.capture_contest + o…
## ver docs/notas/events__map_event_system.md#open-contest
func _open_contest(cell: Vector2i) -> void:
	var price := int(game.map_event.prize.get("price", 0))
	game.capture_contest = {"target": cell, "map_event": true, "floor": price}
	game.blue_contest_bid = mini(price, game.blue_gold)
	game.red_contest_bid = _choose_enemy_bid(price)
	# A disputa ocupa a próxima batida inteira: uma ordem secreta preparada
	# antes de ela abrir não pode furar o leilão.
	if str(game.queued_order.get("type", "")) == "hero_ultimate":
		game.blue_hero_ultimate_armed = false
	game.queued_order = {}
	game.order_sealed = false
	game.selected_action = ""
	game.tower_system._close_tower_menu()
	# Descarta também o fantasma de construção que ficou parado no tabuleiro (ver…
	# ver docs/notas/events__map_event_system.md#bloco-63
	game.tower_system._clear_tower_ghost()
	if BlackoutShield.is_shield(game.map_event.get("prize", {})):
		game.blackout_shield.contest_status(cell)
	else:
		game.status = "Os dois heróis chegaram: lances secretos revelados no próximo turno."
	if not game.contest_intro_shown:
		game.match_ui._show_contest_intro()

## A IA aposta o piso mais um tanto proporcional ao valor do prêmio — torre nível 2…
## ver docs/notas/events__map_event_system.md#choose-enemy-bid
func _choose_enemy_bid(price: int) -> int:
	if MatchConfig.ai_is_hard() and game.ai_brain != null:
		return game.ai_brain.event_bid(price)
	var eagerness := 14 if game.map_event.prize.has("tower_level") else 6
	return game.snap_ai_bid(price + randi_range(0, eagerness), int(game.red_gold))

## Resolve o leilão da relíquia.
## ver docs/notas/events__map_event_system.md#resolve-contest
func resolve_contest() -> void:
	var cell: Vector2i = game.capture_contest.target
	game.blue_contest_bid = mini(game.blue_contest_bid, game.blue_gold)
	game.red_contest_bid = mini(game.red_contest_bid, game.red_gold)
	# Placar completo (forma longa) só na linha de status.
	# ver docs/notas/events__map_event_system.md#bid-score
	var bid_score := "(Azul %d x %d Vermelho)" % [game.blue_contest_bid, game.red_contest_bid]
	var alert_score := "AZUL %d x %d VERMELHO" % [game.blue_contest_bid, game.red_contest_bid]
	if game.blue_contest_bid > game.red_contest_bid:
		game.blue_gold -= game.blue_contest_bid
		game.red_gold -= game.red_contest_bid
		game.red_gold += game.blue_contest_bid
		game.ritual_system._show_floating_alert(alert_score, game.BLUE, cell, false, RESULT_ALERT_Y_SHIFT, false, true)
		# RISING SUN: o lance vencedor atravessa a tela da placa do Azul pra a do
		# Vermelho (mesma cena da torre neutra — ver auction_payout_scene.gd).
		game.ritual_system._begin_auction_payout("blue", "red", game.blue_contest_bid, cell)
		_grant("blue")
	elif game.red_contest_bid > game.blue_contest_bid:
		game.red_gold -= game.red_contest_bid
		game.blue_gold -= game.blue_contest_bid
		game.blue_gold += game.red_contest_bid
		game.ritual_system._show_floating_alert(alert_score, game.RED, cell, false, RESULT_ALERT_Y_SHIFT, false, true)
		game.ritual_system._begin_auction_payout("red", "blue", game.red_contest_bid, cell)
		_grant("red")
	elif game.blue_contest_bid == 0 and (game.blue_gold > 0 or game.red_gold > 0):
		# Lance 0 x 0 = alguém DESISTIU (mesma regra do leilão de torre, ver…
		# ver docs/notas/events__map_event_system.md#bloco-67
		game.ritual_system._show_floating_alert("VERMELHO LEVOU", game.RED, cell, false, RESULT_ALERT_Y_SHIFT, false, true)
		_grant("red")
	else:
		# Empate de verdade (lances iguais e diferentes de zero, ou 0 x 0 sem
		# ouro nenhum dos dois lados): os dois lances são queimados — ninguém
		# leva a relíquia, e ninguém sai favorecido por ter empatado.
		game.blue_gold -= game.blue_contest_bid
		game.red_gold -= game.red_contest_bid
		# Empate DE VERDADE (lances iguais e > 0): os dois queimam — pausa curta
		# com as moedas caindo. 0 x 0 sem ouro nenhum não mexeu em nada.
		if game.blue_contest_bid > 0:
			game.ritual_system._begin_auction_burn(cell)
		var prize: Dictionary = game.map_event.prize
		if BlackoutShield.is_shield(prize):
			# Empate no gerador = ninguém religou: o apagão cai nos dois, como
			# se nenhum dos heróis tivesse ido (ver blackout_shield.gd).
			game.ritual_system._show_floating_alert("EMPATE", game.GOLD, cell, false, RESULT_ALERT_Y_SHIFT, false, true)
			game.status = "Empate no leilão: o gerador ficou desligado e o apagão cai sobre os dois. %s" % bid_score
		else:
			game.ritual_system._show_floating_alert("EMPATE", game.GOLD, cell, false, RESULT_ALERT_Y_SHIFT, false, true)
			game.status = "Empate no leilão: a relíquia se desfez sem dono. %s" % bid_score
		game.map_event = {}
		_hide_marker()
		if game.net_match != null:
			game.net_match.record_event_lost()
		_schedule_next_relic(prize)
	game.capture_contest = {}
	game.blue_contest_bid = 0
	game.red_contest_bid = 0

## Entrega sem disputa. Todo prêmio é de graça (ver PRIZES, price sempre 0),
## então isto nunca nega hoje — o `price`/`gold < price` fica de propósito
## como rede de segurança, caso um dia volte a existir prêmio com custo.
func _award(team: String) -> void:
	var price := int(game.map_event.prize.get("price", 0))
	var gold: int = game.blue_gold if team == "blue" else game.red_gold
	if gold < price:
		game.ritual_system._show_floating_alert("OURO INSUFICIENTE", game.GOLD, game.map_event.cell)
		game.status = "%s alcançou a relíquia mas não tinha os %d de ouro." % [game._team_name(team), price]
		var lost_prize: Dictionary = game.map_event.prize
		game.map_event = {}
		_hide_marker()
		if game.net_match != null:
			game.net_match.record_event_lost()
		_schedule_next_relic(lost_prize)
		return
	if team == "blue":
		game.blue_gold -= price
	else:
		game.red_gold -= price
	_grant(team)

## Concede o prêmio a `team`.
## ver docs/notas/events__map_event_system.md#grant
func _grant(team: String) -> void:
	if game.map_event.is_empty() or game.map_event.has("won_by"):
		return
	var prize: Dictionary = game.map_event.prize
	var cell: Vector2i = game.map_event.cell
	if not MatchConfig.simplified_run():
		game.map_event["won_by"] = team
		game.map_event["won_beat"] = game.beat
		# GERADOR: a imunidade ao apagão é decidida por INTENÇÃO/leilão, AQUI — não na…
		# ver docs/notas/events__map_event_system.md#bloco-69
		if BlackoutShield.is_shield(prize):
			game.blackout_immune_team = team
		# Relíquia FORA do tabuleiro na hora (some o ícone + o arco elétrico).
		# ver docs/notas/events__map_event_system.md#bloco-70
		_hide_marker()
		return
	_grant_apply(team, prize, cell)

## Entrega o conteúdo do prêmio de verdade. Chamado no FIM da comemoração
## (EventGrab.finish), ou direto no tutorial / quando o herói vencedor desiste
## de ir até a célula (tick, guard de 3 viradas). Era o corpo antigo de _grant.
func _grant_apply(team: String, prize: Dictionary, cell: Vector2i) -> void:
	if game.map_event.is_empty():
		return
	var color: Color = game.BLUE if team == "blue" else game.RED
	# A relíquia sai do MAPA LÓGICO antes de o prêmio ser criado (2026-08-26):
	# uma torre nascendo na mesma célula não pode dividir o lugar com game.
	# map_event ainda ocupado.
	game.map_event = {}
	game.event_grab = {}
	# Sem o estouro de 0,7s do marcador aqui (_start_grant_flash): a comemoração já leu…
	# ver docs/notas/events__map_event_system.md#bloco-71
	_hide_marker()
	if game.net_match != null:
		game.net_match.record_event_grant(team)
	_schedule_next_relic(prize)
	# Fala do herói que levou o prêmio (2026-08-28) — "Celula" pra atributo,
	# "Reliquia" pra qualquer outro tipo (ouro/torre/wave), mesma distinção do
	# som de UI acima em _announce_prize.
	AudioManager.play_fala(game._hero_id_for_team(team), "Celula" if prize.has("attribute") else "Reliquia")
	if BlackoutShield.is_shield(prize):
		game.blackout_shield.grant(team, cell)
	elif prize.has("gold"):
		var amount := int(prize.gold)
		if team == "blue":
			game.blue_gold += amount
		else:
			game.red_gold += amount
		game.ritual_system._show_floating_alert("+%d OURO!" % amount, game.GOLD, cell)
		game.status = "%s levou a relíquia: +%d de ouro." % [game._team_name(team), amount]
	elif prize.has("tower_level"):
		_grant_tower(team, cell, int(prize.tower_level))
		game.ritual_system._show_floating_alert("TORRE NÍVEL %d!" % int(prize.tower_level), color, cell)
		game.status = "%s levou a relíquia: uma torre nível %d nasceu no centro." % [game._team_name(team), int(prize.tower_level)]
	elif prize.has("wave_count"):
		# Campo unico (ver FIELD_LANE): a wave da reliquia entra no campo como
		# qualquer outra tropa. No mapa classico continua saindo pela lane de
		# baixo, que e a que a propria celula da reliquia alimenta.
		var lane: int = int(game.FIELD_LANE) if game.wide_central_lane else int(game.CENTRAL_LANES[1])
		# A GRID por onde a wave grátis entra: a da FILEIRA da relíquia (ver
		# MarchBand.band_for_any_row). A wave passou a escolher grid em
		# 2026-09-14 e a relíquia não tem clique nenhum pra ler — a altura de
		# onde ela estava é a única escolha que o jogador fez.
		var wave_band: float = MarchBand.band_for_any_row(game, int(cell.y)) if game.wide_central_lane else -1.0
		# NÍVEL DA WAVE (2026-09-08): decidido no NASCIMENTO (ver _spawn_event), não aqui…
		# ver docs/notas/events__map_event_system.md#wave-level
		var wave_level: int = maxi(int(prize.get("wave_level", 1)), 1)
		# `wave_count` waves de 3 tropas cada.
		# ver docs/notas/events__map_event_system.md#bloco-73
		for _index in int(prize.wave_count):
			var wave_index := int(game.player_wave_number.get(team, 0))
			var wave_slot := "melee_base" if wave_index % 2 == 0 else "alcance"
			var troop_type := str(game.HERO_TROOP_ROSTER.get(team, {}).get(wave_slot, "skeleton"))
			game.player_wave_number[team] = wave_index + 1
			game.troop_system._spawn_wave(team, lane, troop_type, float(_index) * WAVE_STAGGER_DELAY, wave_level, wave_band)
		var wave_label: String = "WAVE GRÁTIS!" if wave_level <= 1 else "WAVE GRÁTIS NÍVEL %d!" % wave_level
		game.ritual_system._show_floating_alert(wave_label, color, cell)
		game.status = "%s levou a relíquia: uma wave grátis (nível %d) saiu pela rota de baixo." % [game._team_name(team), wave_level]
	elif prize.has("attribute"):
		_grant_attribute_buff(team, cell, prize.attribute)

## Aplica a célula de atributo carregada (ver PRIZES/ATTRIBUTE_SPAWN_FX_SCENE acima e…
## ver docs/notas/events__map_event_system.md#grant-attribute-buff
func _grant_attribute_buff(team: String, cell: Vector2i, attribute: Dictionary) -> void:
	var color: Color = game.BLUE if team == "blue" else game.RED
	var attr := str(attribute.get("attr", ""))
	var buffs: Dictionary = game.hero_buff.get(team, {})
	buffs[attr] = {"value": attribute.get("value", 0)}
	game.hero_buff[team] = buffs
	var rival := "red" if team == "blue" else "blue"
	var rival_buffs: Dictionary = game.hero_buff.get(rival, {})
	var taken_over: bool = rival_buffs.has(attr)
	if taken_over:
		rival_buffs.erase(attr)
		game.hero_buff[rival] = rival_buffs
	var label: String = {"forca": "FORÇA", "defesa": "DEFESA", "velocidade": "VELOCIDADE"}.get(attr, attr.to_upper())
	if taken_over:
		game.status = "%s tomou a célula de %s do rival — o buff trocou de exército." % [game._team_name(team), label.to_lower()]
	else:
		game.status = "%s pegou a célula de %s — o exército inteiro carrega o buff." % [game._team_name(team), label.to_lower()]

## Planta a torre do prêmio.
## ver docs/notas/events__map_event_system.md#grant-tower
func _grant_tower(team: String, cell: Vector2i, level: int) -> void:
	game.towers[cell] = team
	game.tower_levels[cell] = level
	game.tower_archetypes[cell] = "melee_base"
	# A fileira física da torre NÃO é a grid que ela alimenta (ver
	# MarchBand.feeder_row_of): a âncora é sempre a linha de dentro da zona.
	game.tower_feeder_row[cell] = MarchBand.outer_row_of_zone(game, int(cell.y))
	game.tower_system._register_tower_footprint(cell, "melee_base")
	game.tower_system._sync_tower_node(cell)
	# A relíquia é alcançada por um "move" comum (sem o desvio de célula adjacente que…
	# ver docs/notas/events__map_event_system.md#bloco-76
	if game._hero_cell(team) == cell:
		var destination: Vector2i = game.ritual_system._find_free_adjacent_cell(team, {"type": "capture", "target": cell})
		if destination != Vector2i(-1, -1):
			game.ritual_system._set_path(team, game._manhattan_path(cell, destination))

## Desenha o marcador. Chamado do match_renderer, junto com o resto do mundo.
## ver docs/notas/events__map_event_system.md#draw-marker
func draw_marker() -> void:
	_sync_cell_ring()
	# ESTOURO DE VITÓRIA em andamento (ver _start_grant_flash): roda mesmo com…
	# ver docs/notas/events__map_event_system.md#bloco-78
	if not _grant_flash_team.is_empty():
		_grant_flash_left -= game.get_process_delta_time()
		if _grant_flash_left <= 0.0 or marker_node == null:
			_grant_flash_team = ""
			_grant_flash_left = 0.0
			_hide_marker()
		else:
			# 1.0 -> 0.0 ao longo do estouro: nasce grande e na cor cheia de quem ganhou, encolhe…
			# ver docs/notas/events__map_event_system.md#flash-ratio
			var flash_ratio: float = clampf(_grant_flash_left / GRANT_FLASH_SECONDS, 0.0, 1.0)
			var team_color: Color = game.BLUE if _grant_flash_team == "blue" else game.RED
			marker_node.scale = Vector2.ONE * (1.0 + 0.9 * flash_ratio)
			marker_node.modulate = Color.WHITE.lerp(team_color, flash_ratio)
		return
	# map_event começa {} e só é preenchido em _spawn_event — nas batidas
	# anteriores à primeira relíquia esta é a saída normal, não um caso raro.
	if game.map_event.is_empty():
		return
	var cell: Vector2i = game.map_event.cell
	# Pulsa mais rápido na virada do aviso (única chance de clicar — ver
	# on_orders_committed): dá pra sentir a urgência com o olho na tropa, sem
	# precisar ler texto nenhum.
	var speed := 6.0 if int(game.map_event.get("born_beat", -1)) == game.beat else 3.0
	var pulse: float = 0.5 + 0.5 * sin(float(game.animation_clock) * speed)
	# O quadrado amarelo desenhado à mão (draw_rect) virou o Sprite2D de…
	# ver docs/notas/events__map_event_system.md#bloco-80
	if marker_node != null:
		marker_node.scale = Vector2.ONE * (1.0 + 0.16 * pulse)
	_update_links(cell)

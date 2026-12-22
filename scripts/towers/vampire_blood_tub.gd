extends RefCounted
class_name VampireBloodTub
## vampire_blood_tub.gd — a BANHEIRA DE SANGUE, especial do Vampiro
## (2026-09-21). Substitui o Olho do Beholder, que continua no código e volta
## desligando `enabled` no .tres.
##
## DOIS TEMPOS, um verbo só:
##   BEBE       — a cada `drain_interval` todo inimigo dentro do anel do
##                arquétipo perde um gole e um fio de sangue voa pra banheira.
##                Cada inimigo sugado ENCHE a banheira.
##   TRANSBORDA — cheia, ela se joga dentro: a faixa de marcha da torre inteira
##                leva a pancada e a banheira volta ao vazio.
## O nível não bate mais forte no gole — ele ENCHE mais rápido (fill_per_level),
## ou seja, transborda mais vezes.
## ver docs/notas/towers__vampire_blood_tub.md#cabecalho

const TUNING: VampireBloodTubTuning = preload("res://tuning/vampire_blood_tub_tuning.tres")
const OrcBruteSwingRef := preload("res://scripts/towers/orc_brute_swing.gd")
const THREAD_SCENE := preload("res://scenes/effects/VampireBloodThread.tscn")
const WAVE_SCENE := preload("res://scenes/effects/VampireBloodWave.tscn")

var game: Node2D
var core: TowerSystem

## O mergulho dela é o mesmo módulo de "toca o attack e segura o golpe até o
## quadro de contato" que o Ferreiro do Orc e a Poça do Slime usam — ele já
## manda a animação pro cliente no retrato (record_tower_anim).
var plunge: OrcBruteSwing = OrcBruteSwingRef.new(preload("res://tuning/vampire_blood_tub_swing_tuning.tres"))

## HOST: célula da banheira -> quanto ela está cheia (0..1).
var _fill: Dictionary = {}
## HOST: célula -> instante do próximo gole / fim do respiro pós-transbordo.
var _next_drain: Dictionary = {}
var _rest_until: Dictionary = {}


func _init(match_node: Node2D, tower_system: TowerSystem) -> void:
	game = match_node
	core = tower_system


## Esta torre é uma banheira? Chamado de fora (tower_combat/tower_state) pra
## desviar do Beholder sem repetir o teste de herói+slot em três lugares.
static func owns(game_node: Node2D, core_node: TowerSystem, cell: Vector2i) -> bool:
	if not TUNING.enabled:
		return false
	if core_node._tower_slot(cell) != "especial":
		return false
	return game_node._hero_id_for_team(str(game_node.towers.get(cell, "neutral"))) == "vampire"


## Quanto esta banheira está cheia (0..1) — é o que o medidor da cena desenha.
func fill_ratio(cell: Vector2i) -> float:
	return clampf(float(_fill.get(cell, 0.0)), 0.0, 1.0)


## Um passo de TODAS as banheiras em campo.
## ver docs/notas/towers__vampire_blood_tub.md#tick
func tick(_delta: float) -> void:
	if not TUNING.enabled:
		return
	var now: float = game.animation_clock
	for cell in game.towers:
		var owner: String = game.towers[cell]
		if owner == "neutral" or cell == game.neutral_tower_cell:
			continue
		if not owns(game, core, cell):
			continue
		# APAGÃO e obra: a banheira para de sugar, mas NÃO esvazia — o que ela
		# já bebeu fica lá esperando (é a leitura de "banheira cheia").
		if game.blackout_hits(owner) or core._is_tower_disabled(cell):
			continue
		if now < float(_rest_until.get(cell, 0.0)):
			continue
		if now < float(_next_drain.get(cell, 0.0)):
			continue
		_next_drain[cell] = now + maxf(TUNING.drain_interval, 0.05)
		_drink(cell, owner, now)


## Some com o registro quando a torre morre/é vendida — sem isto a banheira
## nova nasceria com o sangue da antiga.
func forget(cell: Vector2i) -> void:
	_fill.erase(cell)
	_next_drain.erase(cell)
	_rest_until.erase(cell)


## O GOLE: cobra de todo inimigo no anel e enche pelo tanto de gente sugada.
## ver docs/notas/towers__vampire_blood_tub.md#drink
func _drink(cell: Vector2i, owner: String, now: float) -> void:
	var tub_position: Vector2 = _tub_position(cell)
	var drained := 0
	for index in game.troops.size():
		var troop: Dictionary = game.troops[index]
		if str(troop.team) == owner or game.troop_system._group_count(troop) <= 0:
			continue
		# Tropa saindo de cena (caverna do Orc, etc.) não sangra — mesmo filtro
		# da mira das torres.
		if str(troop.get("outro", "")) != "":
			continue
		var troop_position: Vector2 = game.troop_system._troop_world_position(troop)
		if not core._tower_reaches(cell, troop_position):
			continue
		if not TowerVariantEffects.tower_can_target(troop, game.animation_clock):
			continue
		game.troop_system._damage_group(troop, core._tower_damage(0.0, cell, TUNING.drain_share))
		game.troops[index] = troop
		drained += 1
		# Teto de fios por gole: com a lane cheia isso viraria 20 efeitos (e 20
		# registros de retrato) a cada meio segundo. O dano continua em todos.
		if drained <= TUNING.max_threads:
			_spawn_thread(tub_position, troop_position)
	if drained <= 0:
		return
	core._purge_dead_troops()
	var per_enemy: float = TUNING.fill_per_enemy \
		+ TUNING.fill_per_level * float(core._tower_level(cell) - 1)
	var fill: float = fill_ratio(cell) + per_enemy * float(drained)
	if fill < 1.0:
		_fill[cell] = fill
		_sync_meter(cell)
		return
	_overflow(cell, owner, now)


## TRANSBORDA: ela se joga dentro e a faixa de marcha desta torre leva a
## pancada. A banheira zera AGORA; o estouro sai no quadro em que ela afunda.
## ver docs/notas/towers__vampire_blood_tub.md#overflow
func _overflow(cell: Vector2i, owner: String, now: float) -> void:
	_fill[cell] = 0.0
	_sync_meter(cell)
	_rest_until[cell] = now + maxf(TUNING.overflow_rest, 0.0)
	var level: int = core._tower_level(cell)
	var sprite := plunge.play_attack(core._tower_level_node(cell), game, cell, level, false)
	plunge.await_contact(sprite, _release_wave.bind(cell, owner), game.get_tree(), level)


## O estouro em si, no quadro de contato (ou na hora, se a cena não tiver a
## animação). Confere a torre de novo: entre o mergulho e o contato ela pode
## ter sido vendida ou capturada.
func _release_wave(cell: Vector2i, owner: String) -> void:
	if str(game.towers.get(cell, "")) != owner:
		return
	var band: float = MarchBand.for_tower(game, cell) if game.wide_central_lane else -1.0
	var hit_any := false
	for index in game.troops.size():
		var troop: Dictionary = game.troops[index]
		if str(troop.team) == owner or game.troop_system._group_count(troop) <= 0:
			continue
		if str(troop.get("outro", "")) != "":
			continue
		if not _in_wave(troop, cell, band):
			continue
		game.troop_system._damage_group(troop, core._tower_damage(0.0, cell, TUNING.overflow_share))
		game.troops[index] = troop
		hit_any = true
	if hit_any:
		core._purge_dead_troops()
	_spawn_wave(cell, band)
	var audio_manager := game.get_node_or_null("/root/AudioManager")
	if audio_manager != null and audio_manager.has_method("play_tower_impact"):
		audio_manager.call("play_tower_impact", "VampireEspecial", core._tower_level(cell))


## Quem a onda pega: a METADE do campo em que esta torre alimenta, e no máximo
## `overflow_length` grids de distância (0 = a faixa inteira).
func _in_wave(troop: Dictionary, cell: Vector2i, band: float) -> bool:
	if band >= 0.0:
		var theirs: float = float(troop.get("wide_offset", 0.5))
		if (band < 0.5) != (theirs < 0.5):
			return false
	if TUNING.overflow_length <= 0:
		return true
	return absf(float(troop.get("x", 0.0)) - float(cell.x)) <= float(TUNING.overflow_length)


## O ponto da banheira onde o sangue chega: o marcador "Sangue" da cena se
## existir, senão o centro da célula.
func _tub_position(cell: Vector2i) -> Vector2:
	var marker := core._tower_marker_node(cell, "Sangue")
	if marker != null:
		return marker.global_position
	return game._cell_to_pos(cell)


## Empurra o quanto está cheio pro nó "Medidor" da cena (ver
## vampire_blood_tub_meter.gd). SÓ NO HOST: o cliente não simula combate, então
## a banheira dele ainda não enche — ele vê os fios e o transbordo, que chegam
## pelo retrato. Ver a fila de bugs do online.
func _sync_meter(cell: Vector2i) -> void:
	var meter := core._tower_marker_node(cell, "Medidor")
	if meter == null:
		return
	meter.set("fill", fill_ratio(cell))


func _spawn_thread(tub_position: Vector2, troop_position: Vector2) -> void:
	if not TUNING.thread_enabled:
		return
	# spawn_ex já registra o efeito pro cliente (ver hero_ultimate_fx._record):
	# o cliente não simula combate, sem isto ele só vê a vida caindo do nada.
	HeroUltimateFx.spawn_ex(
		game,
		THREAD_SCENE,
		troop_position,
		{"tub": tub_position, "blood_color": TUNING.blood_color},
		HeroUltimateFx.Z_HIT)


func _spawn_wave(cell: Vector2i, band: float) -> void:
	HeroUltimateFx.spawn_ex(
		game,
		WAVE_SCENE,
		_wave_position(cell, band),
		{"blood_color": TUNING.blood_color, "band": band},
		HeroUltimateFx.Z_HIT)


## Onde a onda é DESENHADA: na faixa que ela machuca, na coluna da torre — não
## em cima da banheira. A banheira mora na zona de construção, lá no alto: a
## onda nascia fora do campo (bug do usuário, 2026-09-22 — "está aparecendo
## bem ao norte quase fora do jogo").
## ver docs/notas/towers__vampire_blood_tub.md#wave-position
func _wave_position(cell: Vector2i, band: float) -> Vector2:
	var row: float = float(game._nearest_lane(cell.y))
	if band >= 0.0:
		row = float(game.FIELD_LANE) + band * float(game.FIELD_SPAN)
	return Vector2(game.ORIGIN.x + float(cell.x) * game.CELL,
		game.ORIGIN.y + row * game.CELL)

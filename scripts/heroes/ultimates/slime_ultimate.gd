extends RefCounted
class_name SlimeUltimate
## slime_ultimate.gd — "ERUPÇÃO ÁCIDA". Uma das 4 receitas de ultimate de herói
## (registro em scripts/data/hero_ultimates.gd, contrato documentado em
## scripts/heroes/hero_ultimate_system.gd).
## ver docs/notas/heroes__ultimates__slime_ultimate.md#cabecalho
const LazyArt := preload("res://scripts/data/lazy_art.gd")
const SHOCKWAVE_PATH := "res://scenes/effects/TowerUpgradeShockwave.tscn"
const POOL_PATH := "res://scenes/Projectiles/ZonaImpactoSlime.tscn"
const SPLAT_PATH := "res://scenes/Projectiles/ImpactoSlime.tscn"
const SPIKE_PATH := "res://scenes/effects/SlimeCrystalSpikeBurst.tscn"
const BOMB_PATH := "res://scenes/effects/SlimeBombBurst.tscn"

## O mais rápido dos quatro: 6 golpes curtos. Andando 4 células com 6 golpes,
## sobra golpe pra ele bater mais de uma vez em cada pedaço do caminho.
const TICK_COUNT := 6
const TICK_INTERVAL := 0.5
const LEAD_IN := 0.28
const TAIL := 0.8
const RADIUS_CELLS := 2.1
const ADVANCE_CELLS := 4
const HERO_SCALE := 1.32
## Cai alto pra ESTOURAR no chão: a leitura da chegada dele é o splat.
const ENTRY_DROP := 70.0

## ─────────── O PASSEIO E O ESTOURO (2026-09-07) ─────────── A intro da música dela…
## ver docs/notas/heroes__ultimates__slime_ultimate.md#plant-count
const PLANT_COUNT := 4
## ONDE cada uma cai: [coluna, fileira] à frente dela.
## ver docs/notas/heroes__ultimates__slime_ultimate.md#plant-slots
const PLANT_SLOTS := [
	[0.9, -0.9],
	[1.9, 0.6],
	[2.9, -0.5],
	[3.9, 1.0],
]
## Intervalo entre uma e outra: o tempo da música dela. Lido do MESMO .tres que
## o motor usa pra marcar o golpe, pra nunca sair de compasso se o número mudar.
const BEAT_TUNING: HeroUltimateBeatTuning = preload("res://tuning/hero_ultimate_beat_tuning.tres")
const PLANT_FALLBACK_INTERVAL := 0.5
## Quanto ela anda a cada arremesso, em células. Com o mundo parado o passo é
## discreto (um por tempo da música) — e é isso mesmo: ela anda NA BATIDA.
const WALK_STEP_CELLS := 1.0
## O ESTOURO EM CADEIA: uma bomba a cada 80ms, não as quatro no mesmo quadro (pedido…
## ver docs/notas/heroes__ultimates__slime_ultimate.md#chain-stagger
const CHAIN_STAGGER := 0.08
## Raio do estouro de cada gosma plantada, em células/fileiras, e o estrago.
const BLAST_CELLS := 1.2
const BLAST_ROWS := 1.4
const BLAST_DAMAGE := 2.5

const TICK_DAMAGE := 3.0
## Prazo da lentidão aplicada a cada golpe; corrosão tem prazo fixo próprio.
const STATUS_DURATION := TICK_INTERVAL * 2.4
## Verde-lodo do respingo (o splat é a MESMA cena pras quatro torres de gosma,
## só muda cor e tamanho — ver impacto_slime.gd).
const SLIME_TINT := Color(0.45, 0.85, 0.32, 0.95)
## TAMANHO dos efeitos (2026-08-31, pedido do usuário: "as gosmas acho q deveriam ser…
## ver docs/notas/heroes__ultimates__slime_ultimate.md#pool-size
const POOL_SIZE := 3.0
const BOMB_SIZE := 3.0
const HIT_SIZE := 2.0
## Multiplicador INTERNO do respingo (scale_amount das partículas, ver
## impacto_slime.gd) — some com a escala do nó, então fica modesto.
const HIT_SPLAT_SCALE := 1.1
const TRAIL_SPLAT_SCALE := 1.5

## Onde ela largou gosma no passeio, em coluna/fileira. Mora na INSTÂNCIA da
## receita (uma por golpe, ver HeroUltimateSystem._begin) e não no `state`: é
## dado de host, não precisa viajar no retrato pro cliente.
var _planted: Array[Vector2] = []

## A CARGA — chamada no instante em que a cena abre, com o mundo AINDA PARADO (ver…
## ver docs/notas/heroes__ultimates__slime_ultimate.md#on-charge
func on_charge(game: Node2D, state: Dictionary) -> void:
	_planted.clear()
	var beat: float = BEAT_TUNING.beat_of("slime")
	var interval: float = beat if beat > 0.0 else PLANT_FALLBACK_INTERVAL
	# Começa quando o CARTÃO sai (ela pousa nesse instante, ver
	# HeroUltimateSystem._entry_progress) e vai até a batida forte.
	var start: float = float(state.get("card_seconds", 0.0))
	for index in PLANT_COUNT:
		var delay: float = start + float(index) * interval
		var slot := index
		# ignore_time_scale (4º argumento): o congelamento da cena é medido em tempo de…
		# ver docs/notas/heroes__ultimates__slime_ultimate.md#bloco-7
		game.get_tree().create_timer(delay, true, false, true).timeout.connect(
			func() -> void: _plant_bomb(game, state, slot)
		)

func on_entry(game: Node2D, state: Dictionary) -> void:
	# A BATIDA FORTE. Este é o frame em que o mundo destrava — e é aqui que tudo
	# que ela plantou sobe junto, uma gosma a cada CHAIN_STAGGER. A cadeia é a
	# passagem: a última coisa da cena e a primeira do jogo de novo.
	_detonate_chain(game, state)
	var here := HeroUltimateFx.hero_pos(game, state)
	AudioManager.play_tower_shot("SlimeEspecial", 3)
	_spill(game, here)
	# `apply_color` recolore o anel DENTRO de spawn() (era `ring.apply(...)` à
	# mão — mudou 2026-09-03 pro registro de rede saber a cor certa também).
	HeroUltimateFx.spawn(game, _scene(SHOCKWAVE_PATH), here, HeroUltimateFx.Z_GROUND, 1.8, HeroUltimates.color_for("slime"))
	HeroUltimateFx.shake(game, 5.0)
	# ...e já sai andando e plantando (ver PLANT_COUNT). O mundo está rodando a
	# partir daqui: o primeiro golpe dela só vem quando a batida forte entrar,
	# e até lá ela atravessa a lane largando gosma.
	_plant_walk(game, state)

## Uma gosma por tempo da música, na posição em que ela ESTIVER naquele instante…
## ver docs/notas/heroes__ultimates__slime_ultimate.md#plant-walk
func _plant_walk(game: Node2D, state: Dictionary) -> void:
	_planted.clear()
	var beat: float = BEAT_TUNING.beat_of("slime")
	var interval: float = beat if beat > 0.0 else PLANT_FALLBACK_INTERVAL
	for index in PLANT_COUNT:
		var delay: float = float(index) * interval
		if delay <= 0.0:
			_plant_bomb(game, state, index)
			continue
		var slot := index
		game.get_tree().create_timer(delay).timeout.connect(
			func() -> void: _plant_bomb(game, state, slot)
		)

## Uma gosma ARREMESSADA pra frente, no arco que o golpe dela já usa (ver…
## ver docs/notas/heroes__ultimates__slime_ultimate.md#step-forward
func _step_forward(game: Node2D, state: Dictionary) -> void:
	var dir: float = float(state.get("dir", 1.0))
	var team: String = str(state.team)
	var limit: float = float(HeroUltimateSystem.MAX_STRIKE_COLUMN)
	var raw: float = float(state.col) + WALK_STEP_CELLS * dir
	state.col = minf(raw, limit) if team == "blue" else maxf(raw, float(game.COLS - 1) - limit)
	var cell := Vector2i(
		clampi(int(round(float(state.col))), 0, game.COLS - 1),
		clampi(int(round(float(state.row))), 0, game.ROWS - 1)
	)
	if cell == state.cell:
		return
	state.cell = cell
	if team == "blue":
		game.blue_cell = cell
	else:
		game.red_cell = cell
	AudioManager.play_hero_step()

func _plant_bomb(game: Node2D, state: Dictionary, index: int) -> void:
	if not is_instance_valid(game) or not game.is_inside_tree():
		return
	# Se o golpe já acabou (herói morreu, partida terminou), não planta atrasado.
	if game.hero_ultimate_active.is_empty():
		return
	# Ela DÁ O PASSO e joga: o arremesso é o próprio andar dela (a animação de
	# "ataque" é um andar bobo — é ela inteira, ver o cabeçalho).
	_step_forward(game, state)
	var slot: Array = PLANT_SLOTS[index % PLANT_SLOTS.size()]
	var dir: float = float(state.get("dir", 1.0))
	# `* dir` espelha "à frente"; a fileira não espelha (em cima é em cima pros
	# dois times), e fica presa dentro da estrada.
	var column: float = clampf(float(state.col) + float(slot[0]) * dir, 0.0, float(game.COLS - 1))
	var row: float = clampf(
		float(state.row) + float(slot[1]),
		float(game.FIELD_LANE), float(game.FIELD_LANE) + float(game.FIELD_SPAN)
	)
	var cell := Vector2(column, row)
	_planted.append(cell)
	AudioManager.play_tower_impact("SlimeAlcance", 1)
	SlimeAcidBomb.lob(
		game, HeroUltimateFx.hero_pos(game, state), HeroUltimateFx.grid_pos(game, column, row),
		str(state.team), BOMB_SIZE * 0.7, _scene(POOL_PATH), POOL_SIZE
	)

## A BATIDA FORTE: tudo que ela plantou no passeio sobe junto, uma a cada
## CHAIN_STAGGER. Chamado no primeiro golpe (ver run_tick), que é o único que
## cai EXATAMENTE em cima do downbeat da música dela.
func _detonate_chain(game: Node2D, state: Dictionary) -> void:
	for index in _planted.size():
		var cell: Vector2 = _planted[index]
		var delay: float = float(index) * CHAIN_STAGGER
		if delay <= 0.0:
			_blast(game, state, cell)
			continue
		game.get_tree().create_timer(delay, true, false, true).timeout.connect(
			func() -> void: _blast(game, state, cell)
		)
	_planted.clear()

func _blast(game: Node2D, state: Dictionary, cell: Vector2) -> void:
	if not is_instance_valid(game) or not game.is_inside_tree():
		return
	var here := HeroUltimateFx.grid_pos(game, cell.x, cell.y)
	AudioManager.play_tower_shot("SlimeEspecial", 3)
	HeroUltimateFx.spawn(game, _scene(BOMB_PATH), here, HeroUltimateFx.Z_HIT, BOMB_SIZE)
	HeroUltimateFx.spawn(game, _scene(SPIKE_PATH), here, HeroUltimateFx.Z_HIT, HIT_SIZE)
	HeroUltimateFx.shake(game, 2.5)
	var enemy: String = str(state.get("enemy_team", "red" if str(state.team) == "blue" else "blue"))
	var ts = game.troop_system
	for troop in game.troops:
		if str(troop.get("team", "")) != enemy or ts._group_count(troop) <= 0:
			continue
		if absf(float(troop.get("x", 0.0)) - cell.x) > BLAST_CELLS:
			continue
		if absf(ts._troop_row(troop) - cell.y) > BLAST_ROWS:
			continue
		ts._damage_group(troop, BLAST_DAMAGE, false)
		var hit := HeroUltimateFx.troop_pos(game, troop)
		if ts._group_count(troop) > 0:
			ts._apply_acid(troop)
			ts._apply_goo(troop, STATUS_DURATION)

func run_tick(game: Node2D, state: Dictionary, targets: Array, tick_index: int) -> void:
	var here := HeroUltimateFx.hero_pos(game, state)
	AudioManager.play_tower_impact("SlimeAlcance", 3)
	HeroUltimateFx.shake(game, 3.0)
	# O RASTRO: a célula em que ele está agora vira poça. Como o motor o faz
	# deslizar pela lane enquanto golpeia (ver HeroUltimateSystem._advance), no
	# fim isto desenha a trilha inteira que ele percorreu.
	_spill(game, here)
	# SEM A BOMBA AVULSA de golpes alternados (2026-09-07, pedido do usuário: "remova os…
	# ver docs/notas/heroes__ultimates__slime_ultimate.md#bloco-10
	for troop in targets:
		game.troop_system._damage_group(troop, TICK_DAMAGE, false)
		var hit := HeroUltimateFx.troop_pos(game, troop)
		HeroUltimateFx.spawn(game, _scene(SPIKE_PATH), hit, HeroUltimateFx.Z_HIT, HIT_SIZE)
		_splat(game, hit, HIT_SPLAT_SCALE, HeroUltimateFx.Z_HIT, HIT_SIZE)
		# Só em quem sobreviveu ao golpe: aplicar status em grupo já zerado
		# acenderia bolha ácida num pelotão que está morrendo neste frame.
		if game.troop_system._group_count(troop) > 0:
			game.troop_system._apply_acid(troop)
			game.troop_system._apply_goo(troop, STATUS_DURATION)

## Fecha alagando: bomba grande e mais uma camada de poça no ponto final.
func on_finish(game: Node2D, state: Dictionary) -> void:
	var here := HeroUltimateFx.hero_pos(game, state)
	AudioManager.play_tower_shot("SlimeEspecial", 3)
	HeroUltimateFx.spawn(game, _scene(BOMB_PATH), here, HeroUltimateFx.Z_HIT, BOMB_SIZE)
	_spill(game, here)
	HeroUltimateFx.shake(game, 4.0)

## Uma camada de gosma no chão: a zona (poça + borda + pingos) mais um respingo
## grande por cima, os dois na camada de CHÃO — passam por baixo das tropas,
## que é onde gosma tem que estar.
func _spill(game: Node2D, world_position: Vector2) -> void:
	HeroUltimateFx.spawn(game, _scene(POOL_PATH), world_position, HeroUltimateFx.Z_GROUND, POOL_SIZE)
	_splat(game, world_position, TRAIL_SPLAT_SCALE, HeroUltimateFx.Z_GROUND, POOL_SIZE)

## O respingo tem dois campos que precisam entrar ANTES do add_child: o _ready dele é…
## ver docs/notas/heroes__ultimates__slime_ultimate.md#splat
func _splat(game: Node2D, world_position: Vector2, size_scale: float, z: int, node_size: float) -> void:
	HeroUltimateFx.spawn_ex(
		game, _scene(SPLAT_PATH), world_position,
		{"tint": SLIME_TINT, "impact_scale": size_scale}, z, node_size
	)

func _scene(path: String) -> PackedScene:
	return LazyArt.scene(path)

func release_art() -> void:
	for path in [SHOCKWAVE_PATH, POOL_PATH, SPLAT_PATH, SPIKE_PATH, BOMB_PATH]:
		LazyArt.release_scene(path)
	SlimeAcidBomb.release_art()

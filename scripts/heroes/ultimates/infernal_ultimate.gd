extends RefCounted
class_name InfernalUltimate
## infernal_ultimate.gd — "CHUVA DE FOGO". Uma das 4 receitas de ultimate de
## herói (registro em scripts/data/hero_ultimates.gd, contrato documentado em
## scripts/heroes/hero_ultimate_system.gd).
## ver docs/notas/heroes__ultimates__infernal_ultimate.md#cabecalho
const LazyArt := preload("res://scripts/data/lazy_art.gd")
const PROJECTILE_VISUAL_DEPTH := preload("res://scripts/rendering/projectile_visual_depth.gd")
const SHOCKWAVE_PATH := "res://scenes/effects/TowerUpgradeShockwave.tscn"
const DRAGON_BREATH_PATH := "res://scenes/Projectiles/InfernalDragonBreath.tscn"
const FIRE_BURST_PATH := "res://scenes/Projectiles/ExplosaoFogo.tscn"
const FIRE_PILLAR_PATH := "res://scenes/Tropas/Lich/FirePillarEffect.tscn"
const FIRE_WAVE_PATH := "res://scenes/Tropas/Lich/FirePillarWaveEffect.tscn"

## Mais lento que o Orc de propósito: cada rajada precisa de espaço pro
## meteoro dela cair antes da próxima sair. TAIL longo porque a última leva de
## meteoros ainda está no ar quando o último golpe termina.
const TICK_COUNT := 5
const TICK_INTERVAL := 0.74
const LEAD_IN := 0.3
## Mais longo desde 2026-09-07: a chuva do fecho leva METEORS_IN_FINALE x
## METEOR_STAGGER pra sair inteira, e a câmera não pode voltar pro tabuleiro
## com meteoro ainda no ar.
const TAIL := 1.7
const RADIUS_CELLS := 3.0
const ADVANCE_CELLS := 1
const HERO_SCALE := 1.26
## Zero: o Infernal NÃO cai, ele ACENDE no lugar. Com ENTRY_DROP 0 o motor
## troca a queda por uma materialização (o corpo tomando forma do nada, ver
## HeroUltimateSystem.hero_draw_scale) — a chegada dele é fogo, não baque.
const ENTRY_DROP := 0.0

## Dano da RAJADA (o sopro), por golpe. Menor que o do Orc: aqui metade do
## estrago é a queimadura acumulando por baixo.
const TICK_DAMAGE := 3.0
const BURN_DURATION := 3.4
const BURN_DAMAGE_PER_TICK := 1
## ─────────────── O GOLPE EM TRÊS ATOS (2026-09-07) ─────────────── Antes TODA batida…
## ver docs/notas/heroes__ultimates__infernal_ultimate.md#breath-ticks
const BREATH_TICKS := [0, 1]
const PILLAR_TICKS := [2, 3]
const METEOR_TICK := 4
## Cinco meteoros no fecho, contra os 15 espalhados pelo golpe inteiro.
const METEORS_IN_FINALE := 5
const METEOR_DAMAGE := 3.0
## Atraso entre um meteoro e o próximo da MESMA leva.
## ver docs/notas/heroes__ultimates__infernal_ultimate.md#meteor-stagger
const METEOR_STAGGER := 0.3
## ─────────────── ONDE O TEMPORAL CAI (2026-09-07) ─────────────── Meia-altura do…
## ver docs/notas/heroes__ultimates__infernal_ultimate.md#meteor-spread-rows
const METEOR_SPREAD_ROWS := 1.35
const METEOR_NEAR_COLUMN := 0.7
const GOLDEN_X := 0.6180339887
const GOLDEN_Y := 0.7548776662
## Nível do sopro (a cena tem 3 tamanhos, ver infernal_dragon_breath.gd) —
## sempre o maior: é o golpe único da partida.
const BREATH_LEVEL := 3
## Tamanho dos estouros de fogo (2026-08-31, pedido do usuário de aumentar os
## efeitos). O pilar em cima da vítima cresce menos que o do chão pelo mesmo
## motivo de sempre: colado num corpo, grande demais esconde quem apanha.
const PILLAR_SIZE := 2.4
const BURST_SIZE := 2.8
const BREATH_SIZE := 1.8

func on_entry(game: Node2D, state: Dictionary) -> void:
	var here := HeroUltimateFx.hero_pos(game, state)
	# Ele não cai nem pula: ACENDE no lugar. Coluna de fogo + anel.
	AudioManager.play_tower_shot("InfernalEspecial", 3)
	HeroUltimateFx.spawn(game, _scene(FIRE_PILLAR_PATH), here, HeroUltimateFx.Z_HIT, BURST_SIZE)
	HeroUltimateFx.spawn(game, _scene(FIRE_BURST_PATH), here, HeroUltimateFx.Z_HIT, BURST_SIZE)
	# `apply_color` recolore o anel DENTRO de spawn() (era `ring.apply(...)` à
	# mão — mudou 2026-09-03 pro registro de rede saber a cor certa também).
	HeroUltimateFx.spawn(game, _scene(SHOCKWAVE_PATH), here, HeroUltimateFx.Z_GROUND, 1.8, HeroUltimates.color_for("infernal"))
	HeroUltimateFx.shake(game, 5.0)

func run_tick(game: Node2D, state: Dictionary, targets: Array, tick_index: int) -> void:
	var here := HeroUltimateFx.hero_pos(game, state)
	AudioManager.play_tower_shot("InfernalAlcance", 3)
	# A PANCADA NO CHÃO, em toda batida.
	# ver docs/notas/heroes__ultimates__infernal_ultimate.md#bloco-5
	HeroUltimateFx.spawn(game, _scene(FIRE_BURST_PATH), here, HeroUltimateFx.Z_GROUND, BURST_SIZE)
	HeroUltimateFx.shake(game, 3.0)
	# ATO 1 — o sopro.
	if tick_index in BREATH_TICKS:
		_breathe(game, here, state, targets)
	# DANO E QUEIMADURA em todas as batidas (ver o comentário dos atos): é o
	# que empilha os 4 stacks que fazem a tropa estourar sozinha depois.
	for troop in targets:
		game.troop_system._damage_group(troop, TICK_DAMAGE, false)
		var hit := HeroUltimateFx.troop_pos(game, troop)
		# Lampejo de impacto (2026-09-01, pedido do usuário: luz no golpe, não
		# só o VFX) — mesmo pool/preset "elite" que o meteoro usa no pouso.
		# ATO 2 — os pilares. Fora do ato deles, o dano é marcado só pelo
		# lampejo: um pilar de fogo em cada alvo em toda batida era metade da
		# bagunça.
		if tick_index in PILLAR_TICKS:
			HeroUltimateFx.spawn(game, _scene(FIRE_PILLAR_PATH), hit, HeroUltimateFx.Z_HIT, PILLAR_SIZE)
		# is_infernal = true: é ESTA marca que faz o 4º stack estourar (ver o
		# cabeçalho). Fogo do Lich usa o mesmo status e nunca estoura.
		game.troop_system._apply_burn(troop, BURN_DURATION, BURN_DAMAGE_PER_TICK, true)
	# ATO 3 — a chuva. Os pontos já vêm ordenados do mais perto do herói pro mais longe…
	# ver docs/notas/heroes__ultimates__infernal_ultimate.md#bloco-6
	if tick_index == METEOR_TICK:
		var lane := int(state.lane)
		var spots := _landing_spots(game, state, targets, here, tick_index, METEORS_IN_FINALE)
		for index in spots.size():
			InfernalMeteor.drop(game, spots[index], lane, METEOR_DAMAGE, float(index) * METEOR_STAGGER, str(state.team))

## Fecha com a onda de fogo rolando lane afora — o mesmo passo triplo que o
## Lich usa, aqui como cortina de saída em cima do chão que já está queimando.
func on_finish(game: Node2D, state: Dictionary) -> void:
	var here := HeroUltimateFx.hero_pos(game, state)
	AudioManager.play_lich_fire_pillar()
	# "direction_x" é o SENTIDO da onda: `state.dir` já é +1 (azul, pro lado vermelho) ou…
	# ver docs/notas/heroes__ultimates__infernal_ultimate.md#bloco-7
	HeroUltimateFx.spawn_ex(game, _scene(FIRE_WAVE_PATH), here, {"direction_x": float(state.get("dir", 1.0))}, HeroUltimateFx.Z_GROUND, BURST_SIZE)
	HeroUltimateFx.shake(game, 4.0)

## O sopro sai do peito dele apontado pro inimigo mais DISTANTE ao alcance — assim o…
## ver docs/notas/heroes__ultimates__infernal_ultimate.md#breathe
func _breathe(game: Node2D, origin: Vector2, state: Dictionary, targets: Array) -> void:
	var dir: float = float(state.get("dir", 1.0))
	var aim := HeroUltimateFx.grid_pos(game, float(state.col) + RADIUS_CELLS * dir, float(state.row))
	var farthest := -INF
	for troop in targets:
		# `* dir` espelha "mais longe NO SENTIDO do ataque": pro azul isso é
		# x bem maior que col (dir=1), pro vermelho é x bem MENOR (dir=-1,
		# vira sinal positivo do mesmo jeito).
		var distance: float = (float(troop.get("x", 0.0)) - float(state.col)) * dir
		if distance > farthest:
			farthest = distance
			aim = HeroUltimateFx.troop_pos(game, troop)
	var breath_scene := _scene(DRAGON_BREATH_PATH)
	var breath := breath_scene.instantiate() as Node2D if breath_scene != null else null
	if breath == null:
		return
	breath.level = BREATH_LEVEL
	breath.position = origin
	PROJECTILE_VISUAL_DEPTH.set_below_actors(breath)
	breath.scale = Vector2(BREATH_SIZE, BREATH_SIZE)
	# aim_at ANTES do add_child: o _ready já dispara o jato, então a mira tem
	# que estar certa antes disso (mesma nota em infernal_tower.gd).
	breath.call("aim_at", aim)
	game.add_child(breath)
	# Mesma cena/evento do sopro da TORRE Infernal (record_cone, ver…
	# ver docs/notas/heroes__ultimates__infernal_ultimate.md#bloco-9
	if game.net_match != null:
		game.net_match.record_cone(breath_scene.resource_path, origin, aim, BREATH_LEVEL, BREATH_SIZE, PROJECTILE_VISUAL_DEPTH.PROJECTILE_Z_INDEX)

func _scene(path: String) -> PackedScene:
	return LazyArt.scene(path)

func release_art() -> void:
	for path in [SHOCKWAVE_PATH, DRAGON_BREATH_PATH, FIRE_BURST_PATH, FIRE_PILLAR_PATH, FIRE_WAVE_PATH]:
		LazyArt.release_scene(path)
	InfernalMeteor.release_art()

## Onde os meteoros desta leva caem.
## ver docs/notas/heroes__ultimates__infernal_ultimate.md#landing-spots
func _landing_spots(game: Node2D, state: Dictionary, targets: Array, origin: Vector2, tick_index: int, count: int) -> Array[Vector2]:
	var spots: Array[Vector2] = []
	var dir: float = float(state.get("dir", 1.0))
	var lane_top: float = float(game.FIELD_LANE)
	var lane_bottom: float = lane_top + float(game.FIELD_SPAN)
	for index in count:
		# O índice CONTÍNUO (batida x tamanho da leva): é ele que faz um
		# meteoro cair no buraco que o anterior deixou em vez de repetir ponto.
		var k := float(tick_index * count + index)
		var fx: float = fmod(k * GOLDEN_X + 0.31, 1.0)
		var fy: float = fmod(k * GOLDEN_Y + 0.17, 1.0)
		var reach: float = METEOR_NEAR_COLUMN + fx * maxf(RADIUS_CELLS - METEOR_NEAR_COLUMN, 0.5)
		# `* dir` espelha "à frente" (azul cresce em x, vermelho decresce); a
		# fileira NÃO espelha — em cima é em cima pros dois lados.
		var column: float = clampf(float(state.col) + reach * dir, 0.0, float(game.COLS - 1))
		var row: float = clampf(
			float(state.row) + (fy * 2.0 - 1.0) * METEOR_SPREAD_ROWS, lane_top, lane_bottom
		)
		spots.append(HeroUltimateFx.grid_pos(game, column, row))
	if not targets.is_empty() and not spots.is_empty():
		var victim: Dictionary = targets[tick_index % targets.size()]
		spots[0] = HeroUltimateFx.troop_pos(game, victim)
	spots.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.distance_to(origin) < b.distance_to(origin))
	return spots

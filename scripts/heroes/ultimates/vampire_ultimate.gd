extends RefCounted
class_name VampireUltimate
## vampire_ultimate.gd — "NOITE DE SANGUE". Uma das 4 receitas de ultimate de
## herói (registro em scripts/data/hero_ultimates.gd, contrato documentado em
## scripts/heroes/hero_ultimate_system.gd).
## ver docs/notas/heroes__ultimates__vampire_ultimate.md#cabecalho
const LazyArt := preload("res://scripts/data/lazy_art.gd")
const PROJECTILE_VISUAL_DEPTH := preload("res://scripts/rendering/projectile_visual_depth.gd")
const SHOCKWAVE_PATH := "res://scenes/effects/TowerUpgradeShockwave.tscn"
const COFFIN_PATH := "res://scenes/Projectiles/Projectile_Torre_Vamp1.tscn"
## O caixão do MEIO do X (slot 2, ver COFFIN_SLOTS) usa a arte de NÍVEL 3 da torre…
## ver docs/notas/heroes__ultimates__vampire_ultimate.md#coffin-scene-lvl3
const COFFIN_LVL3_PATH := "res://scenes/Projectiles/Projectile_Torre_Vamp3A.tscn"
const COFFIN_LVL3_SLOT := 2
const DRAIN_PATH := "res://scenes/Tropas/Vampire/VampireDrainHealEffect.tscn"

## Mais lento e mais pesado por golpe que o Orc: são 4 dentadas grandes, não 5…
## ver docs/notas/heroes__ultimates__vampire_ultimate.md#tick-count
const TICK_COUNT := 6
const TICK_INTERVAL := 0.52
const LEAD_IN := 0.36
const TAIL := 0.95
const RADIUS_CELLS := 2.4
## ELA NÃO ANDA (era 3 até 2026-09-07).
## ver docs/notas/heroes__ultimates__vampire_ultimate.md#advance-cells
const ADVANCE_CELLS := 0
const HERO_SCALE := 1.3
## Queda CURTA: ele não despenca como o Orc, desce da noite — o sopro de
## morcegos da chegada (ver on_entry) é que carrega o momento.
const ENTRY_DROP := 46.0

## MESMO ESTRAGO TOTAL, dividido em mais empurrões (4 x 5,5 = 22 ≈ 6 x 3,7):
## acelerar o gesto não podia virar 50% de dano de brinde.
const TICK_DAMAGE := 3.7
## Vida que volta pro núcleo por golpe que ACERTOU alguém.
## ver docs/notas/heroes__ultimates__vampire_ultimate.md#core-heal-per-tick
const CORE_HEAL_PER_TICK := 1

## Caixões: um por golpe, nos 3 primeiros.
## ver docs/notas/heroes__ultimates__vampire_ultimate.md#coffin-slots
const COFFIN_SLOTS := [
	[0.5, -1.15],
	[1.5, -0.40],
	[2.5, 0.35],
	[3.5, 1.10],
	[0.5, 1.10],
	[3.5, -1.15],
]
## Qual slot voa em cada empurrão — um por gesto, seis gestos.
## ver docs/notas/heroes__ultimates__vampire_ultimate.md#coffin-by-tick
const COFFIN_BY_TICK := [[0], [4], [1], [2], [5], [3]]
const COFFIN_DAMAGE_PER_TICK := 2
const COFFIN_TICK_COUNT := 4
## O caixão da torre pousa em escala 0,5 (metadata/travel_end_scale na cena, ver…
## ver docs/notas/heroes__ultimates__vampire_ultimate.md#coffin-scale
const COFFIN_SCALE := 1.5
## Tamanho dos sopros espectrais e do pulso de dreno.
const BURST_SIZE := 2.6
const DRAIN_SIZE := 2.0
## Tempo de VOO do caixão, da mão dela até o chão, e a altura do arco no meio do…
## ver docs/notas/heroes__ultimates__vampire_ultimate.md#coffin-flight-seconds
const COFFIN_FLIGHT_SECONDS := 0.21
const COFFIN_ARC_HEIGHT := 86.0
## De onde ele sai: a altura das MÃOS dela, não os pés.
const COFFIN_HAND_HEIGHT := 22.0
## Quanto o caixão roda no ar (radianos). Só o suficiente pra ler como
## arremessado, não como pião.
const COFFIN_SPIN := 0.5
## A marca no chão que avisa onde ele vai cair (raio em pixel).
const COFFIN_MARK_RADIUS := 30.0
## Quanto cada caixão FICA no chão depois de parar de bater (ver…
## ver docs/notas/heroes__ultimates__vampire_ultimate.md#coffin-linger-seconds
const COFFIN_LINGER_SECONDS := 4.5

## Gotas do fio de sangue que volta da vítima pro herói, e o intervalo entre
## elas — é a corrente viajando, não um estouro parado (ver
## HeroUltimateFx.stream).
const DRAIN_DROPS := 5
const DRAIN_STAGGER := 0.045

func on_entry(game: Node2D, state: Dictionary) -> void:
	var here := HeroUltimateFx.hero_pos(game, state)
	# Ele não pousa: MATERIALIZA. O anel marca a chegada.
	AudioManager.play_tower_shot("VampireEspecial", 3)
	HeroUltimateFx.spawn(game, _scene(DRAIN_PATH), here, HeroUltimateFx.Z_HIT, DRAIN_SIZE)
	# `apply_color` recolore o anel DENTRO de spawn() (era `ring.apply(...)` à
	# mão — mudou 2026-09-03 pro registro de rede saber a cor certa também).
	HeroUltimateFx.spawn(game, _scene(SHOCKWAVE_PATH), here, HeroUltimateFx.Z_GROUND, 1.8, HeroUltimates.color_for("vampire"))
	HeroUltimateFx.shake(game, 4.0)

func run_tick(game: Node2D, state: Dictionary, targets: Array, tick_index: int) -> void:
	var here := HeroUltimateFx.hero_pos(game, state)
	# play_tower_impact (e não play_troop_attack): a "voz de combate" das tropas às vezes…
	# ver docs/notas/heroes__ultimates__vampire_ultimate.md#bloco-11
	AudioManager.play_tower_impact("VampireAlcance", 3)
	HeroUltimateFx.shake(game, 3.0)
	if tick_index < COFFIN_BY_TICK.size():
		for slot_index in COFFIN_BY_TICK[tick_index]:
			_hurl_coffin(game, state, int(slot_index))
	var drained := false
	for troop in targets:
		game.troop_system._damage_group(troop, TICK_DAMAGE, false)
		var victim := HeroUltimateFx.troop_pos(game, troop)
		# O fio de sangue: gotas nascendo NA VÍTIMA e chegando NELE.
		HeroUltimateFx.stream(game, _scene(DRAIN_PATH), victim, here, DRAIN_DROPS, DRAIN_STAGGER, HeroUltimateFx.Z_HIT, DRAIN_SIZE)
		drained = true
	if drained:
		_heal_core(game, state, CORE_HEAL_PER_TICK)

## Último gole, com o que sobrou: mais um pulso de dreno e o tremor final…
## ver docs/notas/heroes__ultimates__vampire_ultimate.md#on-finish
func on_finish(game: Node2D, state: Dictionary) -> void:
	var here := HeroUltimateFx.hero_pos(game, state)
	AudioManager.play_tower_shot("VampireEspecial", 3)
	HeroUltimateFx.spawn(game, _scene(DRAIN_PATH), here, HeroUltimateFx.Z_HIT, DRAIN_SIZE)
	HeroUltimateFx.shake(game, 3.0)

## Vida de volta pro núcleo + o aviso flutuante em cima do herói (sem o aviso
## a cura acontece só no número do dock e passa despercebida no meio do
## estrago). mini() com CORE_MAX_HP: nunca passa do cheio.
func _heal_core(game: Node2D, state: Dictionary, amount: int) -> void:
	var team: String = str(state.team)
	var before: int = int(game.blue_core) if team == "blue" else int(game.red_core)
	var after: int = mini(int(game.CORE_MAX_HP), before + amount)
	if team == "blue":
		game.blue_core = after
	else:
		game.red_core = after
	var healed: int = after - before
	if healed <= 0:
		return
	game.ritual_system._show_floating_alert("+%d VIDA" % healed, HeroUltimates.color_for("vampire"), state.cell)

## UM CAIXÃO ARREMESSADO.
## ver docs/notas/heroes__ultimates__vampire_ultimate.md#hurl-coffin
func _hurl_coffin(game: Node2D, state: Dictionary, index: int) -> void:
	var team: String = str(state.team)
	var dir: float = float(state.get("dir", 1.0))
	# `* dir` espelha os offsets: pro azul é como escrito (à frente = x
	# crescente), pro vermelho vira o espelho.
	var slot: Array = COFFIN_SLOTS[index % COFFIN_SLOTS.size()]
	var offset: float = float(slot[0]) * dir
	var row_offset: float = float(slot[1])
	# SEM O TETO DE MEIO-CAMPO desde 2026-09-07 (pedido do usuário: "acho que podemos…
	# ver docs/notas/heroes__ultimates__vampire_ultimate.md#column
	var column: float = clampf(float(state.col) + offset, 0.0, float(game.COLS - 1))
	# A fileira NÃO é espelhada por `dir`: em cima é em cima pros dois times, e
	# a diagonal tem que atravessar a faixa do mesmo jeito de qualquer lado.
	# Presa dentro do campo pra nenhum caixão nascer fora da estrada.
	var row: float = clampf(float(state.row) + row_offset, float(game.FIELD_LANE), float(game.FIELD_LANE) + float(game.FIELD_SPAN))
	var landing := HeroUltimateFx.grid_pos(game, column, row)
	var from := HeroUltimateFx.hero_pos(game, state) - Vector2(0.0, COFFIN_HAND_HEIGHT)
	# O caixão do meio do X sai com a arte de nível 3; o resto, nível 1.
	var is_lvl3: bool = index == COFFIN_LVL3_SLOT
	var scene: PackedScene = _scene(COFFIN_LVL3_PATH if is_lvl3 else COFFIN_PATH)
	if scene == null:
		return
	var coffin := scene.instantiate() as Node2D
	if coffin == null:
		return
	coffin.position = from
	coffin.scale = Vector2(COFFIN_SCALE, COFFIN_SCALE) * 0.6
	PROJECTILE_VISUAL_DEPTH.set_below_actors(coffin)
	game.add_child(coffin)
	# A SOMBRA CHEGA ANTES. Ela abre agora e fecha exatamente quando o caixão
	# encosta — o voo inteiro desenhado no chão (ver CoffinLandingMark).
	CoffinLandingMark.open(
		game, landing, COFFIN_MARK_RADIUS,
		HeroUltimates.color_for("vampire"), COFFIN_FLIGHT_SECONDS, HeroUltimateFx.Z_GROUND
	)
	# Só o VOO (puramente decorativo — ver o comentário grande em…
	# ver docs/notas/heroes__ultimates__vampire_ultimate.md#bloco-15
	if game.net_match != null:
		game.net_match.record_ultimate_travel(scene.resource_path, from, landing, COFFIN_FLIGHT_SECONDS, PROJECTILE_VISUAL_DEPTH.PROJECTILE_Z_INDEX, COFFIN_SCALE)
	if coffin.has_method("setup_coffin"):
		coffin.call("setup_coffin", team, COFFIN_DAMAGE_PER_TICK, column, COFFIN_TICK_COUNT, 3 if is_lvl3 else 1, COFFIN_LINGER_SECONDS)
	# O ARCO. `tween_method` e não `tween_property` porque o caminho não é uma reta: é a…
	# ver docs/notas/heroes__ultimates__vampire_ultimate.md#fly
	var fly := func(t: float) -> void:
		if not is_instance_valid(coffin):
			return
		var lift: float = sin(t * PI)
		coffin.position = from.lerp(landing, t) - Vector2(0.0, lift * COFFIN_ARC_HEIGHT)
		coffin.rotation = lift * COFFIN_SPIN * dir
	var tween := coffin.create_tween()
	tween.set_parallel(true)
	tween.tween_method(fly, 0.0, 1.0, COFFIN_FLIGHT_SECONDS)
	tween.tween_property(coffin, "scale", Vector2(COFFIN_SCALE, COFFIN_SCALE), COFFIN_FLIGHT_SECONDS)
	tween.set_parallel(false)
	tween.tween_callback(func() -> void: _plant_coffin(game, coffin, landing))

## O caixão encostou no chão: baque e o gancho de impacto dele (que é quem
## começa o ciclo abrir/bater). Daqui pra frente o caixão não depende
## mais de ninguém.
func _plant_coffin(game: Node2D, coffin: Node2D, landing: Vector2) -> void:
	if not is_instance_valid(coffin):
		return
	HeroUltimateFx.shake(game, 2.5)
	if coffin.has_method("play_impact"):
		coffin.call("play_impact")

func _scene(path: String) -> PackedScene:
	return LazyArt.scene(path)

func release_art() -> void:
	for path in [SHOCKWAVE_PATH, COFFIN_PATH, COFFIN_LVL3_PATH, DRAIN_PATH]:
		LazyArt.release_scene(path)

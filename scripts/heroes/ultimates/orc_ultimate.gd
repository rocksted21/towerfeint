extends RefCounted
class_name OrcUltimate
## orc_ultimate.gd — "GIRO DE GUERRA". Uma das 4 receitas de ultimate de herói
## (registro em scripts/data/hero_ultimates.gd, motor em
## scripts/heroes/hero_ultimate_system.gd, que documenta o contrato de
## constantes/métodos que este arquivo cumpre).
## ver docs/notas/heroes__ultimates__orc_ultimate.md#cabecalho
const LazyArt := preload("res://scripts/data/lazy_art.gd")
const SHOCKWAVE_PATH := "res://scenes/effects/TowerUpgradeShockwave.tscn"
const GROUND_SLAM_PATH := "res://scenes/Projectiles/GroundSlamEffect.tscn"
const GAMMA_WAVE_PATH := "res://scenes/Projectiles/GammaWaveEffect.tscn"
const WEAPON_IMPACT_PATH := "res://scenes/effects/OrcWeaponImpact.tscn"
const X_SLASH_PATH := "res://scenes/Projectiles/XSlashEffect.tscn"
## O SCRIPT da onda (não a cena): as consts de alcance/degrau dela são lidas
## aqui pra sincronizar o pulo das vítimas com a chegada da crista — mesmo
## truque de troop_abilities._wave_hop_delay, sem duplicar os números.
const GammaWaveScript := preload("res://scenes/Projectiles/gamma_wave_effect.gd")

## Cadência: 5 cacetadas, uma a cada 0,62s — rápido e seco, o oposto do
## Infernal (que castiga devagar). Com LEAD_IN + TAIL o show inteiro dá ~4,2s,
## e com a entrada congelada cabe dentro de UMA virada (BEAT_LENGTH = 7s).
const TICK_COUNT := 5
const TICK_INTERVAL := 0.62
const LEAD_IN := 0.34
const TAIL := 0.7
## Alcance CURTO: é porrada de perto. Isto é o que segura o dano na volta do
## herói em vez de espalhar pela tela inteira (ver _targets_in_reach no motor).
const RADIUS_CELLS := 1.9
const ADVANCE_CELLS := 4
const HERO_SCALE := 1.34
## A queda mais alta dos quatro (~2,4 células): a chegada do Orc É o baque (ver…
## ver docs/notas/heroes__ultimates__orc_ultimate.md#entry-drop
const ENTRY_DROP := 78.0

## Dano CRU por golpe (mesma escala de troop_system._damage_group — pra
## referência de grandeza, um golpe de torre passa ~0.5-2 aqui; este bate bem
## mais forte de propósito, é o clímax da partida e acontece 1x só).
const TICK_DAMAGE := 5.0
## Tranco pra trás a cada golpe, em células. Meia célula por cacetada: ao fim
## das 5 o pelotão perdeu ~2 células de avanço além dos mortos.
const KNOCKBACK_GRIDS := 0.5
## LEQUE de 3 cristas por cacetada — uma reta e uma pra cada lado, exatamente o que a…
## ver docs/notas/heroes__ultimates__orc_ultimate.md#wave-fan-degrees
const WAVE_FAN_DEGREES := 40.0
## Tamanho dos estouros EM CIMA da vítima.
## ver docs/notas/heroes__ultimates__orc_ultimate.md#hit-size
const HIT_SIZE := 2.2
## Poeira/anel do soco no chão, no ponto onde ele está. Esse pode ser grande:
## é chão, passa por baixo de todo mundo.
const SLAM_SIZE := 2.6
## Empurrãozinho pro alto de quem a crista alcança (ver HeroUltimateFx.hit_hop)
## — mesmo valor do slam do Gnoll de Pedra.
const HOP_SHOVE := 7.0
## Dano do golpe de fecho, o que ele vira e desce nas costas (ver on_finish).
## Mais pesado que uma cacetada normal: é UM golpe só, em quem já devia estar
## morto antes de chegar ali.
const FINISHER_DAMAGE := 7.0

func on_entry(game: Node2D, state: Dictionary) -> void:
	var here := HeroUltimateFx.hero_pos(game, state)
	# Ele CAI na lane: baque no chão, anel de choque e a poeira subindo.
	AudioManager.play_gnoll_slam()
	HeroUltimateFx.spawn(game, _scene(GROUND_SLAM_PATH), here, HeroUltimateFx.Z_GROUND, SLAM_SIZE)
	# `apply_color` recolore o anel pela cor do herói DENTRO de spawn() (era
	# `ring.apply(...)` à mão aqui — mudou 2026-09-03 pro registro de rede
	# saber a cor certa também, ver hero_ultimate_fx.gd).
	HeroUltimateFx.spawn(game, _scene(SHOCKWAVE_PATH), here, HeroUltimateFx.Z_GROUND, 1.8, HeroUltimates.color_for("orc"))
	HeroUltimateFx.shake(game, 7.0)

func run_tick(game: Node2D, state: Dictionary, targets: Array, _tick_index: int) -> void:
	var here := HeroUltimateFx.hero_pos(game, state)
	AudioManager.play_gnoll_slam()
	HeroUltimateFx.shake(game, 5.0)
	# Os dois juntos, como o usuário pediu: o leque de cristas varrendo a lane
	# e o baque de poeira/anel no ponto do soco, que ancora "aqui começou".
	_spawn_wave_fan(game, state, here)
	HeroUltimateFx.spawn(game, _scene(GROUND_SLAM_PATH), here, HeroUltimateFx.Z_GROUND, SLAM_SIZE)
	for troop in targets:
		game.troop_system._damage_group(troop, TICK_DAMAGE, false)
		var hit := HeroUltimateFx.troop_pos(game, troop)
		HeroUltimateFx.spawn(game, _scene(WEAPON_IMPACT_PATH), hit, HeroUltimateFx.Z_HIT, HIT_SIZE)
		HeroUltimateFx.spawn(game, _scene(X_SLASH_PATH), hit, HeroUltimateFx.Z_HIT, HIT_SIZE)
		HeroUltimateFx.knockback(game, troop, KNOCKBACK_GRIDS)
		# Pulo pro alto no instante em que a CRISTA chega naquele corpo (não no frame do…
		# ver docs/notas/heroes__ultimates__orc_ultimate.md#bloco-5
		HeroUltimateFx.hit_hop(game, troop, Vector2(HOP_SHOVE * float(state.get("dir", 1.0)), 0.0), _wave_hop_delay(here, hit))

## O FECHO: ele VIRA e descarrega pra trás.
## ver docs/notas/heroes__ultimates__orc_ultimate.md#on-finish
func on_finish(game: Node2D, state: Dictionary) -> void:
	var here := HeroUltimateFx.hero_pos(game, state)
	# Espelha o sprite pro lado do próprio núcleo (ver
	# match_renderer._draw_hero); a estocada do golpe quem arma é o motor.
	state.facing_back = true
	AudioManager.play_gnoll_slam()
	HeroUltimateFx.shake(game, 6.0)
	# Cristas pro lado CONTRÁRIO ao de sempre — o leque inteiro varrendo de
	# volta rumo ao núcleo.
	_spawn_wave_fan(game, state, here, -1.0)
	HeroUltimateFx.spawn(game, _scene(GROUND_SLAM_PATH), here, HeroUltimateFx.Z_GROUND, SLAM_SIZE * 1.3)
	for troop in game.hero_ultimate_system.targets_behind(state):
		game.troop_system._damage_group(troop, FINISHER_DAMAGE, false)
		var hit := HeroUltimateFx.troop_pos(game, troop)
		HeroUltimateFx.spawn(game, _scene(WEAPON_IMPACT_PATH), hit, HeroUltimateFx.Z_HIT, HIT_SIZE)
		HeroUltimateFx.spawn(game, _scene(X_SLASH_PATH), hit, HeroUltimateFx.Z_HIT, HIT_SIZE)
		# knockback empurra sempre pro lado do núcleo DA VÍTIMA (ver
		# HeroUltimateFx.knockback), então este golpe joga o infiltrado de
		# volta pro campo dele — exatamente o que se quer aqui.
		HeroUltimateFx.knockback(game, troop, KNOCKBACK_GRIDS * 2.0)
		HeroUltimateFx.hit_hop(game, troop, Vector2(-HOP_SHOVE * float(state.get("dir", 1.0)), 0.0), _wave_hop_delay(here, hit))
	game.tower_system._purge_dead_troops()

## O LEQUE de cristas de terra: uma reta pro lado inimigo (+x, o azul avança pra…
## ver docs/notas/heroes__ultimates__orc_ultimate.md#spawn-wave-fan
func _spawn_wave_fan(game: Node2D, state: Dictionary, origin: Vector2, forward: float = 1.0) -> void:
	var fan := deg_to_rad(WAVE_FAN_DEGREES)
	var world_forward: float = forward * float(state.get("dir", 1.0))
	var base := Vector2(world_forward, 0.0)
	for direction in [base, base.rotated(fan), base.rotated(-fan)]:
		_spawn_wave(game, origin, direction)

## Uma crista. `direction` entra ANTES do add_child (o _ready da onda é quem lê e já…
## ver docs/notas/heroes__ultimates__orc_ultimate.md#spawn-wave
func _spawn_wave(game: Node2D, origin: Vector2, direction: Vector2) -> void:
	HeroUltimateFx.spawn_ex(game, _scene(GAMMA_WAVE_PATH), origin, {"direction": direction}, HeroUltimateFx.Z_GROUND)

func _scene(path: String) -> PackedScene:
	return LazyArt.scene(path)

func release_art() -> void:
	for path in [SHOCKWAVE_PATH, GROUND_SLAM_PATH, GAMMA_WAVE_PATH, WEAPON_IMPACT_PATH, X_SLASH_PATH]:
		LazyArt.release_scene(path)

## Quanto a crista demora pra CHEGAR neste ponto — copiado de
## troop_abilities._wave_hop_delay, que lê as consts de degrau da própria onda
## em vez de repetir os números.
func _wave_hop_delay(origin: Vector2, target: Vector2) -> float:
	var progress: float = clampf(origin.distance_to(target) / GammaWaveScript.WAVE_MAX_DISTANCE, 0.0, 1.0)
	var step_index: int = clampi(ceili(progress * GammaWaveScript.STEP_COUNT) - 1, 0, GammaWaveScript.STEP_COUNT - 1)
	return float(step_index) * GammaWaveScript.STEP_STAGGER

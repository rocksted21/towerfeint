extends RefCounted
class_name InfernalMeteor
## infernal_meteor.gd — UM meteoro caindo do céu na lane. Peça só da CHUVA DE
## FOGO (ver infernal_ultimate.gd), separada num arquivo próprio pelo mesmo
## motivo de earth_pillar.gd viver fora da gamma_wave_effect.gd: a receita
## manda "cai um meteoro ali", e o como-cai (altura, arco, estouro, dano do
## respingo) mora aqui.
## ver docs/notas/heroes__ultimates__infernal_meteor.md#cabecalho
const LazyArt := preload("res://scripts/data/lazy_art.gd")
const PROJECTILE_VISUAL_DEPTH := preload("res://scripts/rendering/projectile_visual_depth.gd")
const BODY_PATH := "res://scenes/Projectiles/Projectile_AltarDemonio.tscn"
const BURST_PATH := "res://scenes/Projectiles/ExplosaoFogo.tscn"
const SCORCH_PATH := "res://scenes/Tropas/Lich/FirePillarEffect.tscn"

## De onde ele nasce: bem acima e um pouco atrás do ponto de queda — a
## diagonal é o que faz ler como METEORO em vez de "a coisa apareceu em cima
## e desceu reta".
const FALL_SECONDS := 0.46
const FALL_HEIGHT := 190.0
const FALL_DRIFT := 52.0
## Respingo do impacto, em colunas. Pequeno de propósito: quem espalha o
## castigo pela lane é a QUANTIDADE de meteoros, não o tamanho de cada um.
const SPLASH_CELLS := 1.1
## Tamanho do corpo em queda e do estouro no chão (2026-08-31, pedido do
## usuário de aumentar os efeitos). O meteoro vem de FORA do tabuleiro: se ele
## chega do tamanho de um tiro de torre, não lê como meteoro.
const BODY_SIZE := 2.2
const BURST_SIZE := 2.8
## A queda continua no plano de combate, abaixo de tropas e heróis.
const FALLING_Z_INDEX := PROJECTILE_VISUAL_DEPTH.PROJECTILE_Z_INDEX

## Marca um meteoro pra cair em `landing` daqui a `delay` segundos.
## ver docs/notas/heroes__ultimates__infernal_meteor.md#drop
static func drop(game: Node2D, landing: Vector2, lane: int, damage: float, delay: float, team: String = "blue") -> void:
	if delay <= 0.0:
		_launch(game, landing, lane, damage, team)
		return
	game.get_tree().create_timer(delay).timeout.connect(func() -> void: _launch(game, landing, lane, damage, team))

static func _launch(game: Node2D, landing: Vector2, lane: int, damage: float, team: String) -> void:
	if not is_instance_valid(game) or not game.is_inside_tree():
		return
	var body_scene := _scene(BODY_PATH)
	var body := body_scene.instantiate() as Node2D if body_scene != null else null
	if body == null:
		# Sem corpo não tem queda, mas o estouro no chão ainda acontece — o
		# golpe nunca fica devendo o dano por causa de uma cena faltando.
		_land(game, landing, lane, damage, team)
		return
	body.position = landing + Vector2(-FALL_DRIFT, -FALL_HEIGHT)
	body.scale = Vector2(BODY_SIZE, BODY_SIZE)
	PROJECTILE_VISUAL_DEPTH.set_below_actors(body)
	game.add_child(body)
	# Luz de trajeto (2026-09-01, pedido do usuário: "infernal luz no impacto e na…
	# ver docs/notas/heroes__ultimates__infernal_meteor.md#bloco-3
	# Só o CORPO caindo (puramente decorativo — ver o comentário grande em
	# NetMatch.record_ultimate_travel). O estouro/queimadura do pouso, em
	# _land() logo abaixo, já viaja sozinho via HeroUltimateFx.spawn.
	if game.net_match != null:
		game.net_match.record_ultimate_travel(body_scene.resource_path, body.position, landing, FALL_SECONDS, FALLING_Z_INDEX, BODY_SIZE)
	var tween := body.create_tween()
	tween.tween_property(body, "position", landing, FALL_SECONDS).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_callback(func() -> void: _land(game, landing, lane, damage, team))
	tween.tween_callback(body.queue_free)

static func _land(game: Node2D, landing: Vector2, lane: int, damage: float, team: String) -> void:
	if not is_instance_valid(game) or not game.is_inside_tree():
		return
	AudioManager.play_imp_rojao_impact()
	# ver docs/notas/heroes__ultimates__infernal_meteor.md#bloco-5
	HeroUltimateFx.spawn(game, _scene(BURST_PATH), landing, HeroUltimateFx.Z_HIT, BURST_SIZE)
	HeroUltimateFx.spawn(game, _scene(SCORCH_PATH), landing, HeroUltimateFx.Z_GROUND, BURST_SIZE)
	HeroUltimateFx.shake(game, 3.5)
	# O respingo é resolvido AQUI (e não pela lista de alvos da receita) porque o meteoro…
	# ver docs/notas/heroes__ultimates__infernal_meteor.md#enemy-team
	var enemy_team: String = "red" if team == "blue" else "blue"
	var grid_x: float = (landing.x - game.ORIGIN.x) / game.CELL
	for troop in game.troops:
		if str(troop.get("team", "")) != enemy_team or int(troop.get("lane", -1)) != lane:
			continue
		if game.troop_system._group_count(troop) <= 0:
			continue
		if absf(float(troop.get("x", 0.0)) - grid_x) > SPLASH_CELLS:
			continue
		game.troop_system._damage_group(troop, damage, false)
	game.tower_system._purge_dead_troops()

static func _scene(path: String) -> PackedScene:
	return LazyArt.scene(path)

static func release_art() -> void:
	for path in [BODY_PATH, BURST_PATH, SCORCH_PATH]:
		LazyArt.release_scene(path)

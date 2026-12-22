extends RefCounted
class_name SlimeAcidBomb
## slime_acid_bomb.gd — UMA bomba de ácido arremessada pelo Slime, peça da
## ERUPÇÃO ÁCIDA (ver slime_ultimate.gd). Mesmo molde de infernal_meteor.gd:
## o arremesso de verdade (arco no ar + luz de trajeto) mora aqui, a receita
## só manda "joga uma bomba dali até ali" (ver SlimeUltimate._lob_bomb).
## ver docs/notas/heroes__ultimates__slime_acid_bomb.md#cabecalho
const LazyArt := preload("res://scripts/data/lazy_art.gd")
const PROJECTILE_VISUAL_DEPTH := preload("res://scripts/rendering/projectile_visual_depth.gd")
const BODY_PATH := "res://scenes/Projectiles/Projectile_Slime_Catapulta.tscn"

const FLIGHT_SECONDS := 0.3
## Altura do arco (sobe e desce) — pequeno de propósito: é um arremesso curto
## dentro da própria lane, não um obus vindo de longe como o meteoro.
const ARC_HEIGHT := 56.0

## `from`/`to` em pixel de mundo, `team` decide a cor da luz (P1/P2), `size` é a…
## ver docs/notas/heroes__ultimates__slime_acid_bomb.md#lob
static func lob(game: Node2D, from: Vector2, to: Vector2, team: String, size: float, burst_scene: PackedScene, burst_size: float) -> void:
	if not is_instance_valid(game) or not game.is_inside_tree():
		return
	var body_scene := LazyArt.scene(BODY_PATH)
	var body := body_scene.instantiate() as Node2D if body_scene != null else null
	if body == null:
		_land(game, to, team, burst_scene, burst_size)
		return
	body.position = from
	body.scale = Vector2(size, size)
	PROJECTILE_VISUAL_DEPTH.set_below_actors(body)
	game.add_child(body)
	# Luz de trajeto, filha do corpo — morre com ele, segue o arco inteiro
	# sem precisar de pool nem tracking por frame (mesma ideia de
	# attach_projectile_light nos projéteis de torre).
	# Só o CORPO voando (puramente decorativo — ver o comentário grande em…
	# ver docs/notas/heroes__ultimates__slime_acid_bomb.md#bloco-3
	if game.net_match != null:
		game.net_match.record_ultimate_travel(body_scene.resource_path, from, to, FLIGHT_SECONDS, PROJECTILE_VISUAL_DEPTH.PROJECTILE_Z_INDEX, size)
	var tween := body.create_tween()
	tween.set_parallel(true)
	tween.tween_property(body, "position:x", to.x, FLIGHT_SECONDS)
	tween.tween_method(_arc_y.bind(body, from.y, to.y), 0.0, 1.0, FLIGHT_SECONDS)
	tween.set_parallel(false)
	tween.tween_callback(body.queue_free)
	tween.tween_callback(func() -> void: _land(game, to, team, burst_scene, burst_size))

## Callback do tween_method acima: interpola Y linear entre `from_y`/`to_y` e
## subtrai um arco senoidal por cima — é isto que faz o voo LER como
## arremesso (sobe, desce) em vez de um deslize reto rumo ao alvo.
static func _arc_y(t: float, body: Node2D, from_y: float, to_y: float) -> void:
	if not is_instance_valid(body):
		return
	body.position.y = lerpf(from_y, to_y, t) - sin(t * PI) * ARC_HEIGHT

static func _land(game: Node2D, landing: Vector2, team: String, burst_scene: PackedScene, burst_size: float) -> void:
	if not is_instance_valid(game) or not game.is_inside_tree():
		return
	HeroUltimateFx.spawn(game, burst_scene, landing, HeroUltimateFx.Z_HIT, burst_size)

static func release_art() -> void:
	LazyArt.release_scene(BODY_PATH)

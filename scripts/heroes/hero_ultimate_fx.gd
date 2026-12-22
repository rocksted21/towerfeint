extends RefCounted
class_name HeroUltimateFx
const PROJECTILE_VISUAL_DEPTH := preload("res://scripts/rendering/projectile_visual_depth.gd")
## hero_ultimate_fx.gd — caixa de ferramentas COMPARTILHADA pelas 4 receitas de
## ultimate de herói (ver scripts/heroes/ultimates/*.gd). Só helper estático:
## converter grid em pixel, nascer um efeito no lugar certo, empurrar tropa,
## sacudir a câmera. Nenhuma decisão de "o que o herói faz" mora aqui (isso é
## de cada receita) nem de "quando" (isso é do motor, ver
## ver docs/notas/heroes__hero_ultimate_fx.md#cabecalho

## A partida usa z -3 na raiz; os FX de combate criados por este helper
## entram na faixa baixa comum, abaixo das tropas. Z_GROUND também posiciona
## o marcador do caixão no chão (ver CoffinLandingMark).
## ver docs/notas/heroes__hero_ultimate_fx.md#z-ground
const Z_GROUND := 1
const Z_HIT := 3
const Z_SKY := 6

## Centro em pixel de uma posição de tabuleiro. `grid_x`/`row` são FLOAT (não
## Vector2i) de propósito: tropa mora em x fracionário e, na lane larga, em
## fileira fracionária também (ver game._troop_visual_row).
static func grid_pos(game: Node2D, grid_x: float, row: float) -> Vector2:
	return Vector2(game.ORIGIN.x + grid_x * game.CELL, game.ORIGIN.y + row * game.CELL)

## Onde o HERÓI está agora, em pixel.
## ver docs/notas/heroes__hero_ultimate_fx.md#hero-pos
static func hero_pos(game: Node2D, state: Dictionary) -> Vector2:
	return grid_pos(game, float(state.col), float(state.row))

## Onde ESTA tropa está desenhada agora.
## ver docs/notas/heroes__hero_ultimate_fx.md#troop-pos
static func troop_pos(game: Node2D, troop: Dictionary) -> Vector2:
	return grid_pos(game, float(troop.get("x", 0.0)), game._troop_visual_row(troop))

## Nasce um efeito de tiro-único no ponto pedido.
## ver docs/notas/heroes__hero_ultimate_fx.md#spawn
static func spawn(game: Node2D, scene: PackedScene, world_position: Vector2, z: int = Z_HIT, size: float = 1.0, apply_color: Color = Color(0, 0, 0, 0)) -> Node2D:
	var effect := scene.instantiate() as Node2D
	if effect == null:
		return null
	effect.position = world_position
	var effect_z := _prepare_impact_depth(effect, scene, z)
	if not is_equal_approx(size, 1.0):
		effect.scale = Vector2(size, size)
	game.add_child(effect)
	_apply_color(effect, apply_color)
	_record(game, scene, world_position, effect_z, size, {}, apply_color)
	return effect

## Igual a spawn(), mas define PROPRIEDADES do nó ANTES do add_child — pra cenas cujo…
## ver docs/notas/heroes__hero_ultimate_fx.md#spawn-ex
static func spawn_ex(game: Node2D, scene: PackedScene, world_position: Vector2, props: Dictionary, z: int = Z_HIT, size: float = 1.0) -> Node2D:
	var effect := scene.instantiate() as Node2D
	if effect == null:
		return null
	for key in props:
		if key in effect:
			effect.set(key, props[key])
	effect.position = world_position
	var effect_z := _prepare_impact_depth(effect, scene, z)
	if not is_equal_approx(size, 1.0):
		effect.scale = Vector2(size, size)
	game.add_child(effect)
	_record(game, scene, world_position, effect_z, size, props)
	return effect

static func _prepare_impact_depth(effect: CanvasItem, scene: PackedScene, z: int) -> int:
	# Os efeitos de impacto e resíduos das ultimates também cobrem o chão;
	# mantém o z solicitado na API para compatibilidade, mas aplica a faixa
	# baixa comum para que tropas e heróis continuem legíveis. EXCETO as
	# cenas isentas (ver EXEMPT_SCENE_PATHS em projectile_visual_depth.gd,
	# ex.: XSlashEffect) — essas já trazem seu próprio z_index absoluto nos
	# nós que desenham de verdade (z_as_relative=false na própria .tscn,
	# pensado pra ficar NA FRENTE do corpo, troop_body_layer efetivo -1);
	# forçá-las pra -2 aqui era o motivo do X-Slash do ultimate nunca
	# aparecer (bug 2026-09-18). Não tocar em nada — nem no root (que não
	# desenha), deixa a cena decidir.
	if not PROJECTILE_VISUAL_DEPTH.handles_scene_path(scene.resource_path):
		return z
	PROJECTILE_VISUAL_DEPTH.set_below_actors(effect)
	return PROJECTILE_VISUAL_DEPTH.PROJECTILE_Z_INDEX

## `.apply(color)` só depois do add_child: o método lê nós @onready (Line2D/
## CPUParticles2D) que só existem a partir de _ready() — chamado antes, o
## corpo dele acha tudo nulo e não faz nada em silêncio.
static func _apply_color(effect: Node2D, color: Color) -> void:
	if color.a <= 0.0:
		return
	if effect.has_method("apply"):
		effect.call("apply", color)
	else:
		effect.modulate = color

## Repasse pra rede (item 4/18 da fila — ver CLAUDE.md "padrão 2/4"): as 4 receitas de…
## ver docs/notas/heroes__hero_ultimate_fx.md#record
static func _record(game: Node2D, scene: PackedScene, position: Vector2, z: int, size: float, props: Dictionary, apply_color: Color = Color(0, 0, 0, 0), delay: float = 0.0) -> void:
	if game.net_match != null:
		game.net_match.record_ultimate_fx(scene.resource_path, position, z, size, props, apply_color, delay)

## Igual a spawn(), com `delay` segundos de atraso.
## ver docs/notas/heroes__hero_ultimate_fx.md#spawn-after
static func spawn_after(game: Node2D, scene: PackedScene, world_position: Vector2, delay: float, z: int = Z_HIT, size: float = 1.0) -> void:
	if delay <= 0.0:
		spawn(game, scene, world_position, z, size)
		return
	var effect_z := _projectile_depth(scene, z)
	_record(game, scene, world_position, effect_z, size, {}, Color(0, 0, 0, 0), delay)
	game.get_tree().create_timer(delay).timeout.connect(func() -> void: _spawn_if_alive(game, scene, world_position, effect_z, size))

static func _projectile_depth(_scene: PackedScene, _z: int) -> int:
	return PROJECTILE_VISUAL_DEPTH.PROJECTILE_Z_INDEX

## Metade de dentro do spawn_after: a partida pode ter sido trocada de cena no meio do…
## ver docs/notas/heroes__hero_ultimate_fx.md#spawn-if-alive
static func _spawn_if_alive(game: Node2D, scene: PackedScene, world_position: Vector2, z: int, size: float) -> void:
	if not is_instance_valid(game) or not game.is_inside_tree():
		return
	var effect := scene.instantiate() as Node2D
	if effect == null:
		return
	effect.position = world_position
	_prepare_impact_depth(effect, scene, z)
	if not is_equal_approx(size, 1.0):
		effect.scale = Vector2(size, size)
	game.add_child(effect)

## Fileira de efeitos de `from` até `to`, um a cada `stagger` segundos — lê
## como uma CORRENTE viajando pelo segmento (o sangue voltando pro Vampiro,
## ver vampire_ultimate.gd) em vez de um estouro parado.
static func stream(game: Node2D, scene: PackedScene, from: Vector2, to: Vector2, count: int, stagger: float, z: int = Z_HIT, size: float = 1.0) -> void:
	for index in maxi(count, 1):
		var t: float = float(index) / float(maxi(count - 1, 1))
		spawn_after(game, scene, from.lerp(to, t), float(index) * stagger, z, size)

## Tranco pra TRÁS na tropa (pro lado do núcleo DELA, desfazendo o avanço).
## ver docs/notas/heroes__hero_ultimate_fx.md#knockback
static func knockback(game: Node2D, troop: Dictionary, grids: float, seconds: float = 0.16) -> void:
	var push_dir: float = -1.0 if str(troop.get("team", "")) == "blue" else 1.0
	troop["knockback_started"] = game.animation_clock
	troop["knockback_from_x"] = float(troop.get("x", 0.0))
	troop["knockback_target_x"] = clampf(float(troop.get("x", 0.0)) + push_dir * grids, 0.0, float(game.COLS))
	troop["knockback_duration"] = seconds

## Pulinho de quem foi pego por uma onda que veio VARRENDO o chão — as mesmas chaves…
## ver docs/notas/heroes__hero_ultimate_fx.md#hit-hop
static func hit_hop(game: Node2D, troop: Dictionary, shove: Vector2, delay: float = 0.0) -> void:
	troop["hit_hop_started"] = game.animation_clock + delay
	troop["hit_hop_shove"] = shove

## Tremor de câmera — repasse pra encenação (ver hero_ultimate_stage.gd). As
## receitas chamam por aqui pra não precisarem conhecer o `stage`.
static func shake(game: Node2D, amount: float) -> void:
	game.hero_ultimate_system.stage.punch(amount)

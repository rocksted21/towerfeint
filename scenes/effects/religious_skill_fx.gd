extends Node2D
class_name ReligiousSkillFx
## Luz do Decreto, bênção viajante e impacto. Pool local; rede pelo evento ufx.
## Ver docs/notas/troops__religious_leader.md#visual-e-online.

const SCENE_PATH := "res://scenes/effects/ReligiousSkillFx.tscn"
const POOL_KEY := &"religious_skill_fx_pool"
const GOLD := Color("ffd36b")
const WHITE := Color("fffbe2")
const BLUE := Color("a9eaff")
const SHADE := Color("653c23")
const DECREE_CROSS := preload("res://FX/religiosos/cruz_decreto.png")
const BLESSING_CROSS := preload("res://FX/religiosos/cruz_consagracao.png")
const DECREE_CLONES := 3
const DECREE_CLONE_GAP := 22.0
const DECREE_SPARKS := 6
const DECREE_SPARK_GAP := 16.0
var kind := "impact"
var duration := 0.4
var destination := Vector2.ZERO
var half_width := 14.0
var elapsed := 0.0
var follow_troop: Dictionary = {}
var _game: Node2D
var _origin := Vector2.ZERO
var _draw_clock := 0.0

static func emit_fx(game: Node2D, props: Dictionary, record: bool = true) -> Node2D:
	var pool: Array = game.get_meta(POOL_KEY, [])
	var fx: Node2D = null
	while not pool.is_empty() and not is_instance_valid(fx):
		fx = pool.pop_back()
	if not is_instance_valid(fx):
		fx = ReligiousSkillFx.new()
		game.add_child(fx)
	game.set_meta(POOL_KEY, pool)
	fx.configure(game, props)
	if record and game.net_match != null:
		game.net_match.record_ultimate_fx(SCENE_PATH, props.get("at", Vector2.ZERO), 4, 1.0, props)
	return fx

func configure(game: Node2D, props: Dictionary) -> void:
	_game = game
	kind = str(props.get("kind", "impact"))
	duration = maxf(float(props.get("duration", 0.4)), 0.01)
	_origin = props.get("at", Vector2.ZERO)
	position = _origin
	destination = props.get("to", _origin)
	half_width = float(props.get("half_width", 14.0))
	elapsed = 0.0
	_draw_clock = 0.0
	follow_troop = {}
	var target_id := int(props.get("target_id", 0))
	if target_id > 0 and game.net_match != null and game.net_match.is_client():
		follow_troop = game.net_match._client_troops_by_id.get(target_id, {})
	z_as_relative = false
	z_index = 4
	visible = true
	set_process(true)
	queue_redraw()

func _process(delta: float) -> void:
	elapsed += delta
	if elapsed >= duration:
		_retire()
		return
	if not follow_troop.is_empty() and int(follow_troop.get("hp", 0)) > 0:
		destination = _game.troop_system._troop_world_position(follow_troop) + Vector2(0, -14)
	# Desenho a 30 Hz; nenhuma busca de tropa/nó por quadro.
	_draw_clock += delta
	if _draw_clock >= 1.0 / 30.0:
		_draw_clock = 0.0
		queue_redraw()

func _retire() -> void:
	visible = false
	set_process(false)
	follow_troop = {}
	var pool: Array = _game.get_meta(POOL_KEY, [])
	if pool.size() < 32:
		pool.append(self)
		_game.set_meta(POOL_KEY, pool)
	else:
		queue_free()

func _draw() -> void:
	var t := clampf(elapsed / duration, 0.0, 1.0)
	match kind:
		"decree":
			_draw_decree(t)
		"blessing", "empowered":
			_draw_flight(t)
		"cast_decree", "cast_blessing":
			_draw_cast(t)
		"blessed":
			_draw_blessed(t)
		_:
			_draw_impact(t)

func _cross(at: Vector2, radius: float, color: Color, width: float) -> void:
	draw_line(at + Vector2(0, -radius), at + Vector2(0, radius), color, width)
	draw_line(at + Vector2(-radius * 0.7, -radius * 0.2), at + Vector2(radius * 0.7, -radius * 0.2), color, width)

func _diamond(at: Vector2, radius: float, color: Color) -> void:
	draw_colored_polygon(PackedVector2Array([at + Vector2(0, -radius), at + Vector2(radius * 0.65, 0), at + Vector2(0, radius), at + Vector2(-radius * 0.65, 0)]), color)

func _draw_decree(t: float) -> void:
	var span := destination - _origin
	var direction := signf(span.x)
	var front := Vector2(span.x * t, 0.0)
	var tail := front - Vector2(direction * minf(absf(front.x), 92.0), 0)
	draw_line(tail, front, Color(1.0, 0.63, 0.2, 0.18), half_width * 1.6)
	var travelled := absf(front.x)
	# Faíscas de passagem: ficam paradas no chão e somem conforme a cruz se afasta.
	for i in DECREE_SPARKS:
		var back := float(i) * DECREE_SPARK_GAP + fmod(travelled, DECREE_SPARK_GAP)
		if back > travelled:
			break
		var fade := 1.0 - back / (DECREE_SPARKS * DECREE_SPARK_GAP)
		var spark := front - Vector2(direction * back, 0) + Vector2(0, (float(((int(travelled / DECREE_SPARK_GAP) - i) * 7) % 5) - 2.0) * 4.0)
		_diamond(spark, 3.0 + 2.0 * fade, Color(GOLD, 0.8 * fade))
	# Clones atrás da cruz, cada um mais apagado; a cruz balança um pixel ou dois.
	var bob := roundf(sin(elapsed * TAU * 4.0) * 2.0)
	for i in range(DECREE_CLONES, -1, -1):
		var back := float(i) * DECREE_CLONE_GAP
		if back > travelled:
			continue
		var alpha := 1.0 if i == 0 else 0.5 / float(i)
		var lift := bob if i == 0 else 0.0
		_draw_decree_cross(front - Vector2(direction * back, -lift), direction, Color(1, 1, 1, alpha))

## Cruz em pé na arte, deitada no voo: o topo curto vai na frente.
func _draw_decree_cross(tip: Vector2, direction: float, tint: Color) -> void:
	var size := DECREE_CROSS.get_size()
	draw_set_transform(tip - Vector2(direction * size.y * 0.5, 0), direction * PI * 0.5)
	draw_texture(DECREE_CROSS, -size * 0.5, tint)
	draw_set_transform(Vector2.ZERO)

func _flight_position(t: float) -> Vector2:
	var at := (destination - _origin) * t
	if kind == "blessing":
		at.y -= sin(t * PI) * 20.0
	return at

func _draw_flight(t: float) -> void:
	var at := _flight_position(t)
	var tail := _flight_position(maxf(t - 0.23, 0.0))
	draw_line(tail, at, Color(1, 0.78, 0.3, 0.25), 8.0)
	draw_line(tail, at, GOLD, 3.0)
	if kind == "blessing":
		draw_texture(BLESSING_CROSS, at - BLESSING_CROSS.get_size() * 0.5)
	else:
		_diamond(at, 12, GOLD)
		_diamond(at, 7, WHITE)
		_cross(at, 16, Color(1, 0.89, 0.5, 0.75), 2)

func _draw_cast(t: float) -> void:
	var r := 6.0 + t * 10.0
	var at := Vector2(0, -13)
	if kind == "cast_blessing":
		draw_arc(at, r, 0, TAU, 24, BLUE, 2)
		_cross(at, 7.0 + t * 2, GOLD, 3)
	else:
		_diamond(at, r, Color(1, 0.78, 0.3, 0.25 + 0.4 * t))
		draw_line(at + Vector2(0, -r), at + Vector2(0, r), WHITE, 3)
	for i in 4:
		var angle := float(i) * TAU / 4.0 + PI / 4.0
		var ray := Vector2.from_angle(angle)
		draw_line(at + ray * (r + 4), at + ray * (r + 9), GOLD, 2)

func _draw_blessed(t: float) -> void:
	var c := Color(GOLD, 1.0 - t)
	draw_arc(Vector2.ZERO, 9.0 + t * 17.0, 0, TAU, 24, c, 2)
	_cross(Vector2(0, -9.0 - t * 10.0), 9, c, 3)

func _draw_impact(t: float) -> void:
	var c := Color(GOLD, 1.0 - t)
	_diamond(Vector2.ZERO, (1.0 - t) * 12.0, Color(WHITE, 1.0 - t))
	for i in 8:
		var direction := Vector2.from_angle(float(i) * TAU / 8.0)
		draw_line(direction * (4.0 + 10.0 * t), direction * (12.0 + 15.0 * t), c, 2)

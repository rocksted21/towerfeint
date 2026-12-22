extends Control
## board_ring_view.gd — o DESENHO do anel na HUD: o círculo de ritual, as
## opções em volta, os cantos na célula/torre servida e a marca da escolha
## GUARDADA.
## Quem decide o que abre e o que cada opção faz é o BoardRing.
## ver docs/notas/ui__board_ring__board_ring.md#vista
const TUNING = preload("res://tuning/board_ring_tuning.tres")
const OptionScript = preload("res://scripts/ui/board_ring/board_ring_option.gd")
const VisualTheme = preload("res://scripts/data/visual_theme.gd")
## O ouro no meio do anel + a moeda que voa até o preço destravado (2026-10-01).
const GoldCore = preload("res://scripts/ui/board_ring/ring_gold_core.gd")

signal chosen(id: String, enabled: bool, rect: Rect2)

var game: Node2D
## O círculo + as opções (filhas dele, pra escalar juntas na entrada).
var _ring: Control = null
var _tween: Tween = null
## Cantos em volta do que o anel está servindo, em pixel de tela. Vazio = sem.
var _target := Rect2()
## A escolha GUARDADA no combate: onde (MUNDO) e com que ícone.
var _mark_world := Vector2.INF
var _mark_tex: Texture2D = null
## Redesenho da marca a 20 Hz, nunca por quadro (a câmera pode andar).
var _refresh := UiRefresh.new()
## Anel PENDURADO no vão ao lado da zona (construção): +1 abaixo, -1 acima, 0 = em volta.
var _hang := 0
## Centro do anel aberto (tela, já empurrado pra dentro) — o fio chega nele.
var _center := Vector2.ZERO
## Os cantos travando na coluna: 1 = no lugar; maior = ainda chegando de fora.
var _lock_scale := 1.0
var _lock_tween: Tween = null
## O COFRE do anel aberto (null = anel sem preço em ouro, ou desligado).
var _gold_core: Control = null


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 15


func is_open() -> bool:
	return _ring != null


## A opção `id` na tela (Rect2 vazio = não está no anel aberto). A guia da aula
## usa pra pulsar a opção que manda tocar.
func option_rect(id: String) -> Rect2:
	if _ring == null:
		return Rect2()
	for child in _ring.get_children():
		if child is Button and str(child.get_meta("ring_id", "")) == id:
			return (child as Button).get_global_rect()
	return Rect2()


## O anel inteiro na tela (todas as opções) — o furo do véu da aula.
func ring_rect() -> Rect2:
	var out := Rect2()
	if _ring == null:
		return out
	for child in _ring.get_children():
		if child is Button:
			var r: Rect2 = (child as Button).get_global_rect()
			out = r if out.size.x <= 0.0 else out.merge(r)
	return out


## Área do anel incluindo o centro vazio; protege o tabuleiro sob as opções.
func blocks_board_press(screen: Vector2) -> bool:
	return _ring != null and _ring.get_global_rect().has_point(screen)


## Abre o anel em volta de `center` (tela). `angles` em graus, um por opção;
## `mirror` espelha na horizontal (o lado do vermelho); `hang` pendura o anel no
## vão ao lado de `target`, pro meio da tela (ver _hung_center).
func open(center: Vector2, target: Rect2, options: Array, angles: PackedFloat32Array, mirror: bool, hang := false) -> void:
	close()
	var radius: float = TUNING.ring_radius
	var placed: Array = []
	var radians := PackedFloat32Array()
	var box := Rect2()
	for i in options.size():
		var opt: Dictionary = options[i]
		var deg: float = angles[i] if i < angles.size() else -90.0 + 360.0 * float(i) / float(options.size())
		if mirror:
			deg = 180.0 - deg
		var side: float = TUNING.small_option_size if bool(opt.get("small", false)) else TUNING.option_size
		radians.append(deg_to_rad(deg))
		var offset: Vector2 = Vector2.from_angle(deg_to_rad(deg)) * radius - Vector2(side, side) * 0.5
		var rect := Rect2(offset, Vector2(side, side + (OptionScript.price_band(TUNING) if str(opt.get("price", "")) != "" else 0.0)))
		box = rect if placed.is_empty() else box.merge(rect)
		placed.append([opt, offset])
	# O círculo também tem que caber.
	var circle := Rect2(-Vector2.ONE * (radius + TUNING.circle_width), Vector2.ONE * (radius + TUNING.circle_width) * 2.0)
	box = circle if placed.is_empty() else box.merge(circle)
	_hang = 0
	if hang and target.size.x > 0.0:
		_hang = 1 if target.get_center().y < get_viewport_rect().size.y * 0.5 else -1
		center = _hung_center(target, box, _hang)
	center = _clamped_center(center, box)
	var ring := RitualCircle.new()
	ring.name = "Ring"
	ring.tuning = TUNING
	ring.radius = radius
	ring.angles = radians
	ring.color = VisualTheme.RED if game._local_build_team() == "red" else VisualTheme.BLUE
	# Camada transparente STOP do tamanho EXATO do leque (não um quadrado): o
	# centro vazio não deixa o toque cair no chão, e o anel pendurado não tampa a zona.
	ring.mouse_filter = Control.MOUSE_FILTER_STOP
	ring.origin = -box.position
	ring.size = box.size
	ring.position = center + box.position
	ring.pivot_offset = ring.origin
	add_child(ring)
	_ring = ring
	for entry in placed:
		var opt: Dictionary = entry[0]
		var btn: Button = OptionScript.build(opt, TUNING)
		btn.position = ring.origin + entry[1]
		ring.add_child(btn)
		btn.pressed.connect(_on_option_pressed.bind(btn))
		game.match_ui._add_ui_hover_sound(btn)
	# Por último: por cima das opções (a moeda voa por cima delas até o preço).
	_gold_core = GoldCore.make(game, ring, ring.origin)
	_target = target
	_center = center
	queue_redraw()
	_animate_in()


## O anel da construção desce (ou sobe) pro vão ao lado da zona: a coluna
## tocada fica à vista e o fio liga as duas. ver docs/notas/ui__board_ring__board_ring.md#pendurado
func _hung_center(target: Rect2, box: Rect2, dir: int) -> Vector2:
	var gap: float = TUNING.hang_gap
	var y: float = target.end.y + gap - box.position.y if dir > 0 else target.position.y - gap - box.end.y
	return Vector2(target.get_center().x, y)


func close() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = null
	if _lock_tween != null and _lock_tween.is_valid():
		_lock_tween.kill()
	_lock_tween = null
	_lock_scale = 1.0
	_hang = 0
	if _ring != null:
		_ring.queue_free()
		_ring = null
	_gold_core = null
	if _target.size.x > 0.0:
		_target = Rect2()
		queue_redraw()


## A escolha foi GUARDADA (combate): um alfinete no chão até a janela abrir.
func set_mark(world: Vector2, icon_path: String) -> void:
	_mark_world = world
	_mark_tex = load(icon_path) if icon_path != "" and ResourceLoader.exists(icon_path) else null
	queue_redraw()


func clear_mark() -> void:
	if _mark_world == Vector2.INF:
		return
	_mark_world = Vector2.INF
	_mark_tex = null
	queue_redraw()


func has_mark() -> bool:
	return _mark_world != Vector2.INF


## Do BoardRing.tick: a marca acompanha a câmera, em cadência.
func tick() -> void:
	if has_mark() and _refresh.due():
		queue_redraw()


## Acende/apaga opções JÁ abertas (a mana chegou com o anel na tela): id -> vale agora.
## `prices` (id -> cor) repinta o preço junto: sem OURO ele fica vermelho (2026-10-01).
## `shorts` (id -> ouro que falta): chegou a zero = o cofre faz a moeda voar até o preço.
func set_enabled(states: Dictionary, prices: Dictionary = {}, shorts: Dictionary = {}) -> void:
	if _ring == null:
		return
	var core = _gold_core if _gold_core != null and is_instance_valid(_gold_core) else null
	for child in _ring.get_children():
		var id := str(child.get_meta("ring_id", ""))
		if not (child is Button) or not states.has(id):
			continue
		var on := bool(states[id])
		var was_on := bool(child.get_meta("ring_enabled", true))
		var was_short := int(child.get_meta("ring_short", 0))
		child.set_meta("ring_enabled", on)
		if shorts.has(id):
			child.set_meta("ring_short", int(shorts[id]))
		# O OURO alcançou o preço com o anel aberto: quem acende (no pouso da moeda) é o cofre.
		if core != null:
			if on and not was_on and was_short > 0 and core.ignite(id):
				continue
			if core.igniting(id):
				continue
		OptionScript.set_locked(child as Button, not on, TUNING)
		var price := child.get_node_or_null("Price") as Label
		if price != null and prices.has(id) and price.get_theme_color("font_color") != prices[id]:
			price.add_theme_color_override("font_color", prices[id])


func _on_option_pressed(btn: Button) -> void:
	chosen.emit(str(btn.get_meta("ring_id", "")), bool(btn.get_meta("ring_enabled", true)), btn.get_global_rect())


## Escala + alfa na entrada, em relógio de parede (o mundo pode estar parado),
## e SÓ NO FIM as opções passam a aceitar toque — o mesmo toque que abriu o
## anel não pode cair numa opção que nasceu debaixo do dedo.
func _animate_in() -> void:
	var seconds: float = maxf(TUNING.open_seconds, 0.0)
	_ring.scale = Vector2.ONE * 0.6
	_ring.modulate.a = 0.0
	_tween = create_tween()
	_tween.set_ignore_time_scale(true)
	_tween.set_parallel(true)
	_tween.tween_property(_ring, "scale", Vector2.ONE, maxf(seconds, 0.01)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween.tween_property(_ring, "modulate:a", 1.0, maxf(seconds, 0.01))
	_tween.set_parallel(false)
	# Piso de ~0,12 s antes do toque valer, mesmo com a entrada desligada.
	if seconds < 0.12:
		_tween.tween_interval(0.12 - seconds)
	_tween.tween_callback(_arm_options)
	# Os cantos TRAVAM na coluna (tween à parte: não atrasa o toque nas opções).
	if _hang != 0 and TUNING.lock_on_seconds > 0.0:
		_lock_scale = TUNING.lock_on_from
		_lock_tween = create_tween()
		_lock_tween.set_ignore_time_scale(true)
		_lock_tween.tween_method(_set_lock_scale, TUNING.lock_on_from, 1.0, TUNING.lock_on_seconds) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _set_lock_scale(value: float) -> void:
	_lock_scale = value
	queue_redraw()


func _arm_options() -> void:
	if _ring == null:
		return
	for child in _ring.get_children():
		if child is Button:
			child.mouse_filter = Control.MOUSE_FILTER_STOP


## Empurra o centro pra dentro até a caixa inteira caber na tela.
func _clamped_center(center: Vector2, box: Rect2) -> Vector2:
	var view: Vector2 = get_viewport_rect().size
	var m: float = TUNING.screen_margin
	var lo := Vector2(m, m) - box.position
	var hi := view - Vector2(m, m) - box.end
	return Vector2(clampf(center.x, lo.x, maxf(lo.x, hi.x)), clampf(center.y, lo.y, maxf(lo.y, hi.y)))


func _draw() -> void:
	if _target.size.x > 0.0:
		if _hang != 0:
			_draw_tether()
		var grow: Vector2 = _target.size * (_lock_scale - 1.0) * 0.5
		_draw_corners(Rect2(_target.position - grow, _target.size + grow * 2.0), TUNING.target_color, TUNING.target_width)
	if has_mark() and game != null:
		var screen: Vector2 = game.get_global_transform_with_canvas() * _mark_world
		var color: Color = TUNING.buffered_color
		draw_arc(screen, 22.0, 0.0, TAU, 32, Color(0, 0, 0, 0.6), 7.0, true)
		draw_arc(screen, 22.0, 0.0, TAU, 32, color, 3.0, true)
		if _mark_tex != null:
			var s: float = 32.0
			draw_texture_rect(_mark_tex, Rect2(screen - Vector2(s, s) * 0.5, Vector2(s, s)), false, Color(1, 1, 1, 0.9))


## O fio da borda da coluna tocada até o aro do anel pendurado.
func _draw_tether() -> void:
	var from := Vector2(_target.get_center().x, _target.end.y if _hang > 0 else _target.position.y)
	var reach: Vector2 = from - _center
	if reach.length() <= TUNING.ring_radius:
		return
	var to: Vector2 = _center + reach.normalized() * TUNING.ring_radius
	draw_line(from, to, Color(0, 0, 0, 0.6), TUNING.tether_width + 3.0, true)
	draw_line(from, to, TUNING.target_color, TUNING.tether_width, true)


func _draw_corners(rect: Rect2, color: Color, width: float) -> void:
	var arm: float = minf(rect.size.x, rect.size.y) * 0.3
	var p := rect.position
	var q := rect.end
	for corner in [[p, Vector2(1, 1)], [Vector2(q.x, p.y), Vector2(-1, 1)], [Vector2(p.x, q.y), Vector2(1, -1)], [q, Vector2(-1, -1)]]:
		var o: Vector2 = corner[0]
		var d: Vector2 = corner[1]
		draw_line(o, o + Vector2(arm * d.x, 0.0), color, width)
		draw_line(o, o + Vector2(0.0, arm * d.y), color, width)


## O CÍRCULO DE RITUAL: aro fino na cor do time, tracejado dourado por dentro,
## um losango entre cada par de opções e um fio do centro até cada uma.
## Desenhado uma vez por abertura (ver docs/notas/ui__board_ring__board_ring.md#vista).
class RitualCircle extends Control:
	var tuning
	var radius := 60.0
	var color := Color.WHITE
	## Onde as opções pousam (radianos) — os fios vão até elas e as runas ficam no meio.
	var angles := PackedFloat32Array()
	## Centro do círculo dentro do retângulo (o leque não é simétrico: o preço desce).
	var origin := Vector2.ZERO

	func _draw() -> void:
		var c: Vector2 = origin
		var shade := Color(0, 0, 0, 0.55)
		# Os fios primeiro: ficam por baixo do aro e das placas.
		if tuning.spoke_alpha > 0.0:
			var spoke := Color(color, tuning.spoke_alpha)
			for a in angles:
				draw_line(c, c + Vector2.from_angle(a) * radius, spoke, tuning.spoke_width, true)
		draw_arc(c, radius, 0.0, TAU, 72, shade, tuning.circle_width + 3.0, true)
		draw_arc(c, radius, 0.0, TAU, 72, Color(color, tuning.circle_alpha), tuning.circle_width, true)
		_draw_dashes(c, radius - tuning.dash_inset)
		for a in _rune_angles():
			_draw_rune(c + Vector2.from_angle(a) * radius, a)

	## Tracejado dourado num círculo por dentro do aro.
	func _draw_dashes(c: Vector2, r: float) -> void:
		if r <= 0.0 or tuning.dash_length <= 0.0:
			return
		var step: float = (tuning.dash_length + tuning.dash_gap) / r
		var dash: float = tuning.dash_length / r
		var a := 0.0
		while a < TAU:
			draw_arc(c, r, a, minf(a + dash, TAU), 4, tuning.dash_color, tuning.dash_width, true)
			a += step

	## O meio de cada vão entre duas opções vizinhas (com 1 opção: o lado oposto).
	func _rune_angles() -> PackedFloat32Array:
		var out := PackedFloat32Array()
		if angles.is_empty():
			return out
		var sorted: Array = Array(angles)
		sorted.sort()
		for i in sorted.size():
			var a: float = sorted[i]
			var b: float = sorted[(i + 1) % sorted.size()]
			if i == sorted.size() - 1:
				b += TAU
			out.append((a + b) * 0.5)
		return out

	## Losango apontando pra fora, na cor do time com contorno escuro.
	func _draw_rune(p: Vector2, a: float) -> void:
		var s: float = tuning.rune_size
		var out_dir := Vector2.from_angle(a)
		var side := out_dir.orthogonal()
		var pts := PackedVector2Array([p + out_dir * s * 1.4, p + side * s, p - out_dir * s * 1.4, p - side * s])
		var rim := PackedVector2Array([p + out_dir * (s * 1.4 + 2.0), p + side * (s + 2.0), p - out_dir * (s * 1.4 + 2.0), p - side * (s + 2.0)])
		draw_colored_polygon(rim, Color(0, 0, 0, 0.6))
		draw_colored_polygon(pts, tuning.dash_color.lightened(0.2))

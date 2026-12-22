extends Node2D
## invite_layer.gd — o DESENHO do convite no chão: o anel saindo do herói, o
## clarão da onda nas suas torres/Forja/caldeirão e o brilho que FICA onde o
## ouro paga. Mesmo degrau do grid azul (z 1): embaixo das torres.
## ver docs/notas/ui__board_ring__invite__invite_layer.md#cabecalho
const TUNING = preload("res://tuning/invite_tuning.tres")
const RELIGHT: RelightTuning = preload("res://tuning/relight_tuning.tres")
const VisualTheme = preload("res://scripts/data/visual_theme.gd")

var game: Node2D
## O relógio/estado do convite (invite_wave.gd), que é quem monta esta camada.
var invite = null
## O brilho que fica respira a 20 Hz, não por quadro (regra 2 do CLAUDE.md).
var _refresh := UiRefresh.new()
var _was_drawing := false


func _process(_delta: float) -> void:
	if invite == null:
		return
	invite.tick()
	var waving: bool = invite.on() and invite.running(RELIGHT.tile_flash_seconds)
	var keeping: bool = _keeping()
	if waving or (keeping and _refresh.due()) or (keeping != _was_drawing):
		queue_redraw()
	_was_drawing = keeping or waving


## Todo toque/clique/tecla (antes do HUD engolir) zera o relógio do ocioso.
func _input(event: InputEvent) -> void:
	if invite == null:
		return
	if not event.is_pressed() or event.is_echo():
		return
	if event is InputEventMouseButton or event is InputEventScreenTouch or event is InputEventKey:
		invite.touched()


## Há alguma torre/relíquia que o ouro paga, com a janela aberta?
func _keeping() -> bool:
	return invite.calling() and (not invite.evolvable.is_empty() or not invite.capturable.is_empty())


func _draw() -> void:
	if invite == null or not invite.on():
		return
	var span: float = RELIGHT.tile_flash_seconds
	var waving: bool = invite.running(span)
	if waving:
		_draw_ring()
	var hold: float = _hold_amount() if invite.calling() else 0.0
	for target in invite.targets:
		var rect: Rect2 = target.rect
		var burst := 0.0
		var lit := 1.0
		if waving:
			var delay: float = invite.delay_for(rect.get_center())
			burst = invite.clock.burst(delay, span)
			lit = invite.clock.lit(delay)
		var keep: float = hold if bool(target.keep) else 0.0
		_draw_glow(rect, burst, lit, keep)


## O ANEL que sai do herói e vai sumindo conforme se afasta.
func _draw_ring() -> void:
	var r: float = invite.ring_radius()
	if r <= 0.5 or r >= TUNING.ring_reach:
		return
	var team_color: Color = VisualTheme.RED if game._local_build_team() == "red" else VisualTheme.BLUE
	var color: Color = team_color.lerp(Color.WHITE, TUNING.ring_whiten)
	color.a = TUNING.ring_alpha * (1.0 - r / TUNING.ring_reach)
	draw_arc(invite.origin(), r, 0.0, TAU, clampi(int(r * 0.5), 24, 160), color, TUNING.ring_width)


## Halo + cantinhos (o MESMO desenho do grid azul, em dourado) no chão da peça;
## na passagem da onda, o anel fechando igual ao do tile.
func _draw_glow(rect: Rect2, burst: float, lit: float, keep: float) -> void:
	var amount: float = maxf(burst, keep)
	if amount <= 0.005:
		return
	var color: Color = TUNING.glow_color
	CellHalo.draw_halo(self, rect, color, amount)
	CellHalo.draw_corners(self, rect, color, amount)
	if burst > 0.005:
		var grow: float = rect.size.x * (lerpf(RELIGHT.tile_ring_from, 1.0, lit) - 1.0) * 0.5
		var ring: Color = color
		ring.a = clampf(burst * 0.9, 0.0, 1.0)
		draw_polyline(OnionRing.outline(rect.grow(grow), 3.0), ring, RELIGHT.tile_ring_width)


## Volume do brilho que fica: glow_alpha respirando (relógio de parede).
func _hold_amount() -> float:
	return TUNING.glow_alpha * lerpf(1.0 - TUNING.glow_pulse_depth, 1.0, invite.pulse())

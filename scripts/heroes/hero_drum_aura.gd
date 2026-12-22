extends Node2D
## hero_drum_aura.gd — o CÍRCULO que marca a área do tambor (2026-09-27): um PNG do pacote
## Kenney (troque em hero_skill_tuning.tres -> aura_texture) que segue o herói e pulsa.
## Também spawna as notas musicais (2026-09-28), desenhadas na hora, sem PixelLab.
## Um nó só, criado e apagado por hero_skill_march.gd. ver docs/notas/heroes__hero_skill_march.md#circulo
const TUNING = preload("res://tuning/hero_skill_tuning.tres")
const NoteScript = preload("res://scripts/heroes/hero_drum_note.gd")

var game: Node2D
var team := ""
var _tex: Texture2D = null
var _note_left := 0.0


func setup(match_node: Node2D, side: String) -> void:
	game = match_node
	team = side
	z_index = 1
	var path := str(TUNING.aura_texture)
	if path != "" and ResourceLoader.exists(path):
		_tex = load(path)
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR


func _process(delta: float) -> void:
	if game == null or game.hero_lane_unit == null:
		return
	position = game.hero_lane_unit.world_pos(team)
	queue_redraw()
	_tick_notes(delta)


func _tick_notes(delta: float) -> void:
	var interval := float(TUNING.note_interval_seconds)
	if interval <= 0.0:
		return
	_note_left -= delta
	if _note_left > 0.0:
		return
	_note_left = interval
	var note := NoteScript.new()
	note.setup(TUNING.note_color, float(TUNING.note_head_cells) * float(game.CELL))
	note.position = position
	game.add_child(note)
	note.play(float(TUNING.note_rise_cells) * float(game.CELL), float(TUNING.note_life_seconds))


func _draw() -> void:
	if _tex == null:
		return
	var hz: float = float(TUNING.aura_pulse_hz)
	var pulse: float = 0.5 + 0.5 * sin(float(Time.get_ticks_msec()) / 1000.0 * TAU * hz) if hz > 0.0 else 1.0
	var radius: float = game.hero_skills.drum_radius(team) * float(game.CELL)
	var side: float = radius * 2.0 * lerpf(0.96, 1.04, pulse)
	var color: Color = TUNING.aura_color
	color.a *= lerpf(0.75, 1.0, pulse)
	draw_texture_rect(_tex, Rect2(Vector2(-side, -side) * 0.5, Vector2(side, side)), false, color)

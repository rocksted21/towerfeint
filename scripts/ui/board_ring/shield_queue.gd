extends Control
## shield_queue.gd — ESCUDO AGENDADO (2026-09-28): tocou na torre sua sob ataque
## sem mana, o escudo fica esperando e sobe sozinho quando a mana pagar. Aviso
## em cima da torre: "ESCUDO EM:" + a MESMA barra de mana do painel do herói.
## Só do jogador local. ver docs/notas/ui__board_ring__board_ring.md#escudo-agendado
const TUNING = preload("res://tuning/tower_assault_tuning.tres")
const SideHud = preload("res://scripts/ui/side_resources_hud.gd")
const NameplateText = preload("res://scripts/ui/nameplate_text.gd")
const NONE := Vector2i(-1, -1)
## A mesma cadência do anel aberto conferindo a mana (board_ring.MANA_CHECK_FRAMES).
const CHECK_FRAMES := 5
const BAR_H := 9.0

var game: Node2D
## Quem ergue quando a mana chega (board_ring._raise_shield: host na hora, cliente pede).
var raise: Callable
var _cell := NONE
var _refresh := UiRefresh.new()
var _panel := StyleBoxFlat.new()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_panel.bg_color = SideHud.TUNING.background
	_panel.border_color = SideHud.TUNING.border
	_panel.set_border_width_all(1)
	_panel.set_corner_radius_all(5)


func pending(cell: Vector2i) -> bool:
	return _cell == cell


func queue(cell: Vector2i) -> void:
	_cell = cell
	AudioManager.play_ui("Clique")
	queue_redraw()


func clear() -> void:
	_cell = NONE
	queue_redraw()


func _process(_delta: float) -> void:
	if _cell == NONE:
		return
	if Engine.get_process_frames() % CHECK_FRAMES == 0:
		_check()
	if _cell != NONE and _refresh.due():
		queue_redraw()


## Ataque acabou, torre sumiu ou já tem escudo: desiste. Mana chegou: ergue.
func _check() -> void:
	var team: String = game._local_build_team()
	var foe := "red" if team == "blue" else "blue"
	var health = game.tower_health
	if game.game_over or health == null or game.tower_assault == null \
			or str(game.towers.get(_cell, "")) != team or not health.can_be_hit(_cell) \
			or health.shielded(_cell) or not game.tower_assault.engaged(foe, _cell):
		clear()
		return
	if health.can_shield(team, _cell):
		var cell := _cell
		clear()
		raise.call(cell)


func _draw() -> void:
	if _cell == NONE or not game.towers.has(_cell) or game.hero_mana == null:
		return
	var ts = game.tower_system
	var foot: Vector2 = ts._tower_visual_position(_cell, ts._tower_slot(_cell), ts._tower_level(_cell))
	var at: Vector2 = game.get_global_transform_with_canvas() * (foot + TUNING.queue_offset)
	var size_px: int = SideHud.TUNING.label_size
	var label: String = "ESCUDO EM:" if not Lang.is_english() else "SHIELD IN:"
	var width: float = maxf(SideHud.TUNING.panel_width, NameplateText.measure(label, size_px) + 16.0)
	var box := Rect2(Vector2(roundf(at.x - width * 0.5), roundf(at.y - 44.0)), Vector2(width, 44.0))
	var view: Vector2 = get_viewport_rect().size
	box.position = box.position.clamp(Vector2(8.0, 8.0), Vector2(maxf(view.x - box.size.x - 8.0, 8.0), maxf(view.y - box.size.y - 8.0, 8.0)))
	draw_style_box(_panel, box)
	var text_at := Vector2(roundf(box.get_center().x - NameplateText.measure(label, size_px) * 0.5), box.position.y + 5.0)
	NameplateText.draw(self, label, size_px, text_at + Vector2(1, 2), Color("09080c"))
	NameplateText.draw(self, label, size_px, text_at, SideHud.TUNING.mana_ready_color)
	var mana: float = game.hero_mana.value(game._local_build_team())
	var row := Rect2(box.position.x + 6.0, box.position.y + 27.0, box.size.x - 12.0, BAR_H)
	SideHud.draw_mana_row(self, row, mana, game.hero_mana.max_pips(), mana >= float(TUNING.shield_cost))

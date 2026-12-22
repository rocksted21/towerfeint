extends RefCounted
## hero_prepare_notice.gd — a caixinha AO LADO do herói enquanto o preparo está
## no fogo: "+1 TROPA PROX. TURNO". Só o dono lê (o rival vê o caldeirão e nada
## mais). Fica `notice_seconds` e some em fade. Texto e posição só são
## reescritos quando mudam.
## ver docs/notas/heroes__base__hero_prepare.md#aviso
const TUNING = preload("res://tuning/hero_base_tuning.tres")
const UIKit := preload("res://scripts/ui/kit/ui_kit.gd")
const GameLogo := preload("res://scripts/ui/kit/game_logo.gd")

var game: Node2D
var _panel: PanelContainer = null
var _label: Label = null
var _key: Array = []
## Quando o texto ATUAL apareceu (relógio de parede) e qual era — o prazo conta
## por preparo, não por reposição.
var _shown_ms := -1
var _shown_text := ""


func _init(match_node: Node2D) -> void:
	game = match_node


## Uma vez por quadro, do fim de MatchUIHud._update_ui.
func tick(text: String) -> void:
	if game.hud == null:
		return
	if text == "":
		_shown_text = ""
		if _panel != null and _panel.visible:
			_panel.visible = false
			_key = []
		return
	if text != _shown_text:
		_shown_text = text
		_shown_ms = Time.get_ticks_msec()
	var age: float = float(Time.get_ticks_msec() - _shown_ms) / 1000.0
	var alpha: float = 1.0
	if age > TUNING.notice_seconds:
		alpha = 1.0 - (age - TUNING.notice_seconds) / maxf(TUNING.notice_fade, 0.001)
	if alpha <= 0.0:
		if _panel != null and _panel.visible:
			_panel.visible = false
			_key = []
		return
	if _panel == null:
		_build()
	_panel.modulate.a = alpha
	var team: String = game._local_build_team()
	var hero: Vector2 = game.get_global_transform_with_canvas() * HeroMotion.draw_pos(game, team)
	var key: Array = [text, hero.round()]
	if key == _key:
		return
	_key = key
	_label.text = UIKit.fold_accents(Lang.t(text))
	_panel.size = _panel.get_combined_minimum_size()
	# Pro lado do campo (a base encosta na borda), centrada na altura do herói.
	var x: float = hero.x + TUNING.notice_gap if team == "blue" else hero.x - TUNING.notice_gap - _panel.size.x
	var view: Vector2 = _panel.get_viewport_rect().size
	_panel.position = Vector2(x, hero.y - _panel.size.y * 0.5).clamp(Vector2(8.0, 8.0), view - _panel.size - Vector2(8.0, 8.0))
	_panel.visible = true


func _build() -> void:
	_panel = PanelContainer.new()
	_panel.name = "HeroPrepareNotice"
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.z_index = 12
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.03, 0.02, 0.06, 0.85)
	style.border_color = Color(1.0, 0.78, 0.45, 0.9)
	style.set_border_width_all(2)
	style.set_corner_radius_all(8)
	style.content_margin_left = 12.0
	style.content_margin_right = 12.0
	style.content_margin_top = 6.0
	style.content_margin_bottom = 6.0
	_panel.add_theme_stylebox_override("panel", style)
	_label = Label.new()
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label.add_theme_font_override("font", GameLogo.pixel_font())
	_label.add_theme_font_size_override("font_size", TUNING.notice_font_size)
	_label.add_theme_color_override("font_color", Color(1.0, 0.9, 0.62))
	_label.add_theme_constant_override("outline_size", 5)
	_label.add_theme_color_override("font_outline_color", Color("17151a"))
	_panel.add_child(_label)
	game.hud.add_child(_panel)

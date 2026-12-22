extends RefCounted
## interrupt_on_site.gd — o INTERROMPER em cima da OBRA (2026-09-27, pedido do
## usuário: menos botão no canto, menos clique errado). Aparece sobre a torre que
## o inimigo está construindo ou evoluindo. Toque = o mesmo INTERROMPER de sempre
## (`OrderPlanning._interrupt_now`). Preload, não class_name.
## ver docs/notas/ui__interrupt_on_site.md#cabecalho
const TUNING = preload("res://tuning/hero_skill_tuning.tres")
const RING = preload("res://tuning/board_ring_tuning.tres")
const Option = preload("res://scripts/ui/board_ring/board_ring_option.gd")
const SideHud = preload("res://scripts/ui/side_resources_hud.gd")
const GameLogo = preload("res://scripts/ui/kit/game_logo.gd")
const CardHand = preload("res://scripts/ui/card_hand/card_hand.gd")
## Metade da largura reservada ao texto INTERROMPER (fonte pixel 16), pro botão não
## deixar a palavra sair da tela.
const LABEL_HALF := 92.0

var game: Node2D
var _btn: Button = null
var _refresh := UiRefresh.new()


func _init(match_node: Node2D) -> void:
	game = match_node


static func on() -> bool:
	return bool(TUNING.interrupt_on_site)


## Do BoardRing.tick (uma vez por quadro); o trabalho roda no portão de 20 Hz.
func tick() -> void:
	if not on() or not _refresh.due():
		return
	# Só dorme se o ROMPER virar carta de um dos lados (09-29: voltou a morar aqui).
	if CardHand.owns(game, "interrupt"):
		if _btn != null:
			_btn.visible = false
		return
	var team: String = game._local_build_team()
	var foe := "red" if team == "blue" else "blue"
	var project: Dictionary = game.ritual_system._project(foe)
	var project_type: String = str(project.get("type", ""))
	var interruptible_project: bool = project_type == "tower" or project_type == "upgrade"
	var mana_cost: int = int(game.hero_mana.tuning.interrupt_cost) if game.hero_mana != null else 0
	var has_mana: bool = game.hero_mana == null or not game.hero_mana.tuning.enabled \
		or game.hero_mana.has(team, mana_cost)
	var show: bool = not game.game_over and not project.is_empty() and interruptible_project \
		and game.turn_phase != null and game.turn_phase.can_interrupt() and has_mana
	if not show:
		if _btn != null:
			_btn.visible = false
		return
	if _btn == null:
		_btn = Option.build({"id": "interrupt_site", "icon": str(game.ACTION_ICONS.get("interrupt", "")),
			"enabled": true,
			"accent": ActionButtonAccent.color_for("interrupt")}, RING)
		_btn.mouse_filter = Control.MOUSE_FILTER_STOP
		_btn.pressed.connect(_on_pressed)
		# O NOME ESCRITO em cima do botão, como nos outros (pedido 2026-09-27).
		var word := Label.new()
		word.text = Lang.t("INTERROMPER")
		word.mouse_filter = Control.MOUSE_FILTER_IGNORE
		word.size = Vector2(LABEL_HALF * 2.0, 24.0)
		word.position = Vector2(_btn.size.x * 0.5 - LABEL_HALF, -28.0)
		word.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		word.add_theme_font_override("font", GameLogo.pixel_font())
		word.add_theme_font_size_override("font_size", 16)
		word.add_theme_color_override("font_color", Color(1, 1, 1))
		word.add_theme_color_override("font_outline_color", Color(0.05, 0.03, 0.08, 1))
		word.add_theme_constant_override("outline_size", 6)
		_btn.add_child(word)
		game.hud.add_child(_btn)
	_btn.visible = true
	var top: Vector2 = game.ritual_system._project_footprint_center(project) - Vector2(0.0, float(game.CELL) * (0.5 + float(TUNING.interrupt_lift_cells)))
	var screen: Vector2 = game.get_global_transform_with_canvas() * top
	var view: Vector2 = game.get_viewport_rect().size
	var pos: Vector2 = screen - Vector2(_btn.size.x * 0.5, _btn.size.y)
	var edge: float = maxf(LABEL_HALF - _btn.size.x * 0.5, 4.0)
	_btn.position = Vector2(clampf(pos.x, edge, view.x - _btn.size.x - edge), clampf(pos.y, 32.0, view.y - _btn.size.y - 4.0))
	var busy: Dictionary = game.blue_active if team == "blue" else game.red_active
	_btn.modulate = Color(1, 1, 1, 1.0 if _usable(team, busy) else RING.disabled_alpha)


## Mana pra pagar, sem blefe seu de pé e com o herói livre.
func _usable(team: String, busy: Dictionary) -> bool:
	return busy.is_empty() and game.interrupt_charges != null and game.interrupt_charges.can_spend(team)


## Sem mana: o painel de mana treme (ver docs/notas/ui__side_resources_hud.md#custos).
func _on_pressed() -> void:
	var team: String = game._local_build_team()
	var mana = game.hero_mana
	if mana != null and mana.tuning.enabled and not mana.has(team, int(mana.tuning.interrupt_cost)):
		SideHud.refuse_mana(game, team, int(mana.tuning.interrupt_cost))
		return
	game.order_planning._interrupt_now()

extends RefCounted
## dockless_hud.gd — a TELA SEM DOCK (2026-09-24): as molduras e os botões das
## duas docks somem; ficam a engrenagem, o relógio, os ícones de buff e o
## INTERROMPER, que desce pro canto do polegar. Nada é apagado da cena:
## desligar BoardRingTuning.enabled devolve a dock inteira.
## ver docs/notas/ui__board_ring__dockless_hud.md#cabecalho

const InterruptSite = preload("res://scripts/ui/interrupt_on_site.gd")
const GearTurnPlate = preload("res://scripts/ui/board_ring/gear_turn_plate.gd")
const SideTuning = preload("res://tuning/side_resources_hud_tuning.tres")
## Filhos das docks que continuam na tela.
const KEEP := ["SettingsButton", "ClockStrip", "HeroBuffRow", "Action_Interrupt", "Slot_HeroSkill"]


## Chamada 1x, no fim do MatchUI._make_ui (tudo das docks já existe).
static func apply(game: Node2D, tuning) -> void:
	if game.hud == null:
		return
	for dock_name in ["LeftDock", "RightDock"]:
		var dock := game.hud.get_node_or_null(dock_name) as Control
		if dock == null:
			continue
		for child in dock.get_children():
			var item := child as CanvasItem
			if item != null and not (str(child.name) in KEEP):
				item.visible = false
	_place_interrupt(game, tuning)
	_place_ultimate(game, tuning)
	_place_top_bar(game, tuning)


## Relógio da virada no MEIO do topo e a engrenagem colada à esquerda dele, cada um
## na mesma altura de antes (só anda na horizontal). ver dockless_hud.md#barra-do-topo
static func _place_top_bar(game: Node2D, tuning) -> void:
	if not tuning.top_bar_centered:
		return
	var clock := game.hud.get_node_or_null("RightDock/ClockStrip") as Control
	var gear := game.hud.get_node_or_null("LeftDock/SettingsButton") as Control
	if clock == null:
		return
	var view_x: float = game.get_viewport_rect().size.x
	# CANTOS (09-29): a virada sai do relógio e vai pra placa da engrenagem; o relógio encolhe.
	if tuning.gear_turn_corner:
		_place_corners(game, tuning)
		clock.size.x = float(tuning.clock_width)
	var clock_rect: Rect2 = clock.get_global_rect()
	clock.global_position = Vector2(roundf(view_x * 0.5 - clock_rect.size.x * 0.5), clock_rect.position.y)
	if tuning.gear_turn_corner:
		return
	# ENGRENAGEM no meio do RODAPÉ (2026-09-29, pedido dele).
	if gear != null:
		var gear_rect: Rect2 = gear.get_global_rect()
		var view_y: float = game.get_viewport_rect().size.y
		gear.global_position = Vector2(roundf(view_x * 0.5 - gear_rect.size.x * 0.5), view_y - float(tuning.top_bar_gap) - gear_rect.size.y)


## CANTOS DE CIMA (09-29): placa ENGRENAGEM+VIRADA à esquerda e o 2x à direita, os dois
## centrados na mesma faixa, em cima dos painéis de ouro. ver gear_turn_plate.md
static func _place_corners(game: Node2D, tuning) -> void:
	var plate: Control = GearTurnPlate.build(game, tuning)
	if game.clock_dock != null:
		game.clock_dock.turn_badge = plate
	var speed := game.speed_button as Control
	if speed == null:
		return
	var view_x: float = game.get_viewport_rect().size.x
	var column_x: float = view_x - float(SideTuning.edge_margin) - float(SideTuning.panel_width)
	var x: float = column_x + (float(SideTuning.panel_width) - speed.size.x) * 0.5
	var y: float = float(tuning.corner_top) + float(tuning.corner_height) * 0.5 - speed.size.y * 0.5
	speed.global_position = Vector2(roundf(x), roundf(y))
	# O pulo/pulso do 2x volta pra casa NOVA (ele guardou a antiga ao nascer).
	if game.speed2x_fx != null:
		game.speed2x_fx.fx.rehome()


## O INTERROMPER continua filho da RightDock (meia dúzia de arquivos chega nele
## por lá); só o retângulo muda: preso ao canto de baixo à direita da tela.
static func _place_interrupt(game: Node2D, tuning) -> void:
	var button := game.buttons.get("interrupt") as Button
	if button == null:
		return
	# HERÓI EM CAMPO: o INTERROMPER dorme e sai da tela (ver hero_field.gd).
	if game.hero_field_on():
		button.visible = false
		return
	var parent := button.get_parent() as Control
	var origin: Vector2 = parent.global_position if parent != null else Vector2.ZERO
	var view: Vector2 = game.get_viewport_rect().size
	var rect := Rect2(view - tuning.interrupt_corner_margin - tuning.interrupt_size, tuning.interrupt_size)
	button.offset_left = rect.position.x - origin.x
	button.offset_top = rect.position.y - origin.y
	button.offset_right = rect.end.x - origin.x
	button.offset_bottom = rect.end.y - origin.y


## O ULTIMATE volta a ser botão (2026-09-24), no canto de baixo à ESQUERDA —
## espelho do INTERROMPER, cada polegar com o seu ("do outro lado, pra não clicar
## sem querer"). Filho da LeftDock (as partículas nascem no pai).
static func _place_ultimate(game: Node2D, tuning) -> void:
	var button: Button = game.hero_skill_button
	if button == null:
		return
	var parent := button.get_parent() as Control
	var origin: Vector2 = parent.global_position if parent != null else Vector2.ZERO
	var view: Vector2 = game.get_viewport_rect().size
	var size := Vector2(button.offset_right - button.offset_left, button.offset_bottom - button.offset_top)
	var margin: Vector2 = tuning.ultimate_corner_margin
	var pos := Vector2(margin.x, view.y - margin.y - size.y)
	# INTERROMPER na obra (2026-09-27): o canto direito ficou livre e o ULTIMATE vai pra lá,
	# longe do botão de SKILL (que fica no canto esquerdo) — ver interrupt_on_site.gd.
	if InterruptSite.on():
		pos.x = view.x - margin.x - size.x
	button.offset_left = pos.x - origin.x
	button.offset_top = pos.y - origin.y
	button.offset_right = pos.x + size.x - origin.x
	button.offset_bottom = pos.y + size.y - origin.y


## O relógio da janela: a moldura da TELA inteira, recuada `timer_inset`.
static func timer_rect(game: Node2D, tuning) -> Rect2:
	var view: Vector2 = game.get_viewport_rect().size
	return Rect2(Vector2.ZERO, view).grow(-tuning.timer_inset)

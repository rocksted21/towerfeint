extends Node
## smoke_screenshot.gd — variante do SmokeRun.gd só pra tirar screenshot em
## instantes mais tardios da partida (2026-09-11, prova visual pro usuário
## de que as torres split renderizam certo depois de evoluir). Não é uma
## bancada permanente — mesma lógica do SmokeRun, só troca os instantes do
## print("OK...").
## Uso: "$GODOT" --path . res://tools/palette/smoke_screenshot.tscn -- <azul> <vermelho> <segundos> <out_dir>

var game: Node2D
var _elapsed := 0.0
var _limit := 90.0
var _last_beat := -1
var _shot_at := [10.0, 40.0, 80.0]
var _shot := 0
var _out_dir := "user://"

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	MatchConfig.player_hero = args[0] if args.size() > 0 else "orc"
	MatchConfig.ai_hero = args[1] if args.size() > 1 else "vampire"
	if args.size() > 2:
		_limit = float(args[2])
	if args.size() > 3:
		_out_dir = args[3]
	MatchConfig.online_active = false
	game = load("res://scenes/cena2.tscn").instantiate()
	add_child(game)
	print("SMOKE_SS: %s vs %s por %.0fs" % [MatchConfig.player_hero, MatchConfig.ai_hero, _limit])

func _process(delta: float) -> void:
	Engine.time_scale = 8.0
	if game == null or not is_instance_valid(game):
		_finish("partida sumiu")
		return
	if game.turn_zero_system != null and game.turn_zero_system.holding_time():
		game.turn_zero_system._finish()
	for modal_name in ["blackout_intro_modal", "contest_intro_modal",
			"attribute_cell_intro_modal", "comeback_lane_intro_modal", "event_intro_modal"]:
		var modal = game.get(modal_name)
		if modal != null and is_instance_valid(modal) and modal.visible:
			modal.visible = false
	game.reveal_until_ms = 0
	game.freeze_until_ms = 0
	_elapsed += delta
	var beat: int = int(game.beat)
	if beat != _last_beat:
		_last_beat = beat
		var levels := {}
		for cell in game.towers.keys():
			levels[str(cell)] = game.tower_system._tower_level(cell)
		print("  virada %d  torres=%d niveis=%s" % [beat, game.towers.size(), levels])
	if _shot < _shot_at.size() and _elapsed >= float(_shot_at[_shot]):
		var path := "%ssmoke_ss_%s_%d.png" % [_out_dir, MatchConfig.player_hero, _shot]
		get_viewport().get_texture().get_image().save_png(path)
		print("  screenshot: %s" % path)
		_shot += 1
	if _elapsed >= _limit:
		_finish("tempo")

func _finish(motivo: String) -> void:
	print("SMOKE_SS FIM (%s): %d viradas" % [motivo, _last_beat])
	Engine.time_scale = 1.0
	get_tree().quit()

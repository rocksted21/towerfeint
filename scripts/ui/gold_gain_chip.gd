extends Control
## gold_gain_chip.gd — o selo "(moeda) +N" que sai do lado do painel de OURO.
## Desde 2026-10-01 tem três caras: GANHO +N (dourado, sobe ao sair), GASTO -N e
## FALTAM N (vermelhos, afundam). Seguidos do mesmo tipo somam, cada um dá um pulo.
## Só roda _process com selo na tela.
## ver docs/notas/match__kill_bounty.md#selo e docs/notas/ui__gold_flow_fx.md#selo
const HUD_TUNING = preload("res://tuning/side_resources_hud_tuning.tres")
const FLOW_TUNING = preload("res://tuning/gold_flow_fx_tuning.tres")
const BOUNTY_TUNING = preload("res://tuning/kill_bounty_tuning.tres")
const NameplateText = preload("res://scripts/ui/nameplate_text.gd")
## O mesmo nome que o OURO DE ABATE usa (kill_bounty.gd CHIP_NAME): um selo só na HUD.
const NODE_NAME := "GoldGainChip"
## Selo mais importante no ar segura o menor: um +1 de abate não apaga o -35 da obra.
const KIND_RANK := {"gain": 0, "spend": 1, "need": 2}

var game: Node2D
var tuning
## team -> {amount, kind, age, idle, bump}
var _chips := {}


## O selo da HUD (nasce na primeira vez que alguém pede). null sem HUD.
static func of(match_node: Node2D) -> Control:
	if match_node == null or match_node.hud == null:
		return null
	var chip = match_node.hud.get_node_or_null(NODE_NAME)
	if chip == null:
		chip = new()
		chip.name = NODE_NAME
		chip.setup(match_node, BOUNTY_TUNING)
		match_node.hud.add_child(chip)
	return chip


func setup(match_node: Node2D, tune) -> void:
	game = match_node
	tuning = tune
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	set_process(false)


## `kind`: "gain" (+N), "spend" (-N) ou "need" (FALTAM N).
func add(team: String, amount: int, kind: String = "gain") -> void:
	if amount <= 0:
		return
	var chip: Dictionary = _chips.get(team, {})
	var holding: bool = not chip.is_empty() and float(chip.idle) <= float(tuning.chip_hold_seconds)
	if holding and str(chip.get("kind", "gain")) != kind:
		if int(KIND_RANK.get(str(chip.get("kind", "gain")), 0)) > int(KIND_RANK.get(kind, 0)):
			return
		holding = false
	# Já saindo (ou trocou de tipo): nasce um selo novo em vez de ressuscitar o que apaga.
	if not holding:
		chip = {"amount": 0, "kind": kind, "age": 0.0, "idle": 0.0, "bump": 0.0}
	# FALTAM não soma: é quanto falta AGORA.
	chip.amount = amount if kind == "need" else int(chip.amount) + amount
	chip.idle = 0.0
	chip.bump = 1.0
	_chips[team] = chip
	set_process(true)


func _process(delta: float) -> void:
	var life: float = float(tuning.chip_hold_seconds) + float(tuning.chip_exit_seconds)
	for team in _chips.keys():
		var chip: Dictionary = _chips[team]
		chip.age = float(chip.age) + delta
		chip.idle = float(chip.idle) + delta
		chip.bump = maxf(0.0, float(chip.bump) - delta * 6.0)
		if float(chip.idle) >= life:
			_chips.erase(team)
	if _chips.is_empty():
		set_process(false)
	queue_redraw()


func _draw() -> void:
	var side = game.hud.get_node_or_null("SideResourcesHUD")
	if side == null:
		return
	for team in _chips:
		var panel: Variant = side.gold_rects.get(team)
		if not panel is Rect2:
			continue
		_draw_chip(team, _chips[team], panel)


func _draw_chip(team: String, chip: Dictionary, panel: Rect2) -> void:
	var enter: float = clampf(float(chip.age) / maxf(float(tuning.chip_enter_seconds), 0.01), 0.0, 1.0)
	var out: float = clampf((float(chip.idle) - float(tuning.chip_hold_seconds)) / maxf(float(tuning.chip_exit_seconds), 0.01), 0.0, 1.0)
	# Entrada com passo a mais (back-out); saída sobe e apaga com ease-in.
	var slide: float = 1.0 + 2.2 * pow(enter - 1.0, 3.0) + 1.2 * pow(enter - 1.0, 2.0)
	var alpha: float = minf(enter * 2.0, 1.0) * (1.0 - out * out)
	if alpha <= 0.01:
		return
	var kind: String = str(chip.get("kind", "gain"))
	var text := "+%d" % int(chip.amount)
	var tint: Color = HUD_TUNING.gold_color
	if kind == "spend":
		text = "-%d" % int(chip.amount)
		tint = FLOW_TUNING.spend_color
	elif kind == "need":
		text = Lang.t("FALTAM %d") % int(chip.amount)
		tint = HUD_TUNING.refuse_missing_color
	var fs: int = int(tuning.chip_font_size)
	var coin: float = float(tuning.chip_coin_size)
	var w: float = coin + 4.0 + NameplateText.measure(text, fs)
	var toward_field: float = 1.0 if team == "blue" else -1.0
	# OURO NA PLACA (10-01): o selo sai sempre pra direita da caixinha, na altura dela.
	var on_plate: bool = bool(HUD_TUNING.get("gold_on_plate"))
	if on_plate:
		toward_field = 1.0
	var edge_x: float = panel.end.x if team == "blue" or on_plate else panel.position.x
	var rest_x: float = edge_x + toward_field * float(tuning.chip_gap) + (0.0 if team == "blue" or on_plate else -w)
	# Sai de dentro do painel (−24 px) pro lugar dele.
	var x: float = rest_x - toward_field * 24.0 * (1.0 - slide)
	# Ganho sobe ao sair; gasto e falta afundam.
	var rise: float = float(tuning.chip_exit_rise) * out * (1.0 if kind == "gain" else -1.0)
	var y: float = (panel.get_center().y - coin * 0.5 if on_plate else panel.position.y + 30.0) - rise
	var scale_k: float = 1.0 + (float(tuning.chip_bump_scale) - 1.0) * float(chip.bump) * float(chip.bump)
	var pivot := Vector2(x + w * 0.5, y + coin * 0.5)
	draw_set_transform(pivot, 0.0, Vector2.ONE * scale_k)
	var local := Vector2(x, y) - pivot
	draw_texture_rect(game.COIN_TEXTURE, Rect2(local, Vector2(coin, coin)), false, Color(1, 1, 1, alpha))
	var tp := local + Vector2(coin + 4.0, (coin - float(fs)) * 0.5)
	NameplateText.draw(self, text, fs, tp + Vector2(1, 2), Color(0.035, 0.03, 0.05, alpha))
	NameplateText.draw(self, text, fs, tp, Color(tint.r, tint.g, tint.b, alpha))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

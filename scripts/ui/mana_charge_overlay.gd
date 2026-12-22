extends Control
## mana_charge_overlay.gd — por cima do painel de OURO/MANA: a barra de mana BATE enquanto
## o herói do time enche mana em casa, e cada pip que fecha dá um clarão (mana_charge_fx.gd).
## Nó próprio pra só ELE redesenhar (20 Hz) na batida, não o painel inteiro.
## ver docs/notas/ui__mana_charge_fx.md
const ManaChargeFx = preload("res://scripts/ui/mana_charge_fx.gd")

## O SideResourcesHUD (sem tipo: ele preloada este arquivo).
var hud
var _fx := ManaChargeFx.new()
var _refresh := UiRefresh.new()
## time -> herói em casa enchendo (relido no portão de 20 Hz).
var _charging := {}
var _busy := false


func _process(_delta: float) -> void:
	# Sem a mana no canto (10-01) o brilho mora só no quadro do herói (hero_house_layer).
	if hud == null or hud.game == null or not hud._mana_shown():
		return
	# Batida e clarão também no portão de 20 Hz (REGRA DE OURO 2: HUD não redesenha por quadro).
	if not _refresh.due():
		return
	var mana = hud.game.hero_mana
	var busy := false
	for team in ["blue", "red"]:
		_fx.watch(team, mana.shown_value(team))
		_charging[team] = not hud.game.game_over and mana.resting(team) and not mana.shown_full(team)
		busy = busy or bool(_charging[team]) or _fx.flashing(team)
	if busy or _busy:
		queue_redraw()
	_busy = busy


func _draw() -> void:
	# Sem a mana no canto (10-01) o brilho mora só no quadro do herói (hero_house_layer).
	if hud == null or hud.game == null or not hud._mana_shown():
		return
	var mana = hud.game.hero_mana
	for team in ["blue", "red"]:
		if not hud.gold_rects.has(team):
			continue
		# Treme junto com o painel (sem mana OU sem ouro).
		draw_set_transform(hud.panel_shake(team))
		var row: Rect2 = hud.mana_row_rect(hud.gold_rects[team])
		_fx.draw(self, team, row, mana.shown_value(team), mana.max_pips(), bool(_charging.get(team, false)))
	draw_set_transform(Vector2.ZERO)

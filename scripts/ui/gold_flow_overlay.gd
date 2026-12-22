extends Control
## gold_flow_overlay.gd — por cima do painel de OURO: a moeda e o número (caça-níquel
## que gira quando o ouro muda), o brilho de cada ganho/gasto e o vermelho do "sem ouro".
## Nó próprio pra só ELE redesenhar (20 Hz) na animação, não o painel inteiro.
## ver docs/notas/ui__gold_flow_fx.md

## O SideResourcesHUD (sem tipo: ele preloada este arquivo).
var hud
var _refresh := UiRefresh.new()
var _busy := false
var _was_shaking := false


func _process(_delta: float) -> void:
	if hud == null or hud.game == null:
		return
	# Tremor (sem mana ou sem ouro): acompanha o painel quadro a quadro, como ele.
	var shake: bool = hud.panel_shaking()
	if shake or _was_shaking:
		queue_redraw()
	_was_shaking = shake
	# Brilho e giro no portão de 20 Hz (REGRA DE OURO 2: HUD não redesenha por quadro).
	if not _refresh.due():
		return
	var busy: bool = hud.gold_fx.busy()
	if busy or _busy:
		queue_redraw()
	_busy = busy


func _draw() -> void:
	if hud == null or hud.game == null or not hud.gold_fx.on():
		return
	for team in ["blue", "red"]:
		if not hud.gold_rects.has(team) or not hud._values.has(team):
			continue
		draw_set_transform(hud.panel_shake(team))
		hud.gold_fx.draw(self, team, hud.gold_rects[team], int(hud._values[team].gold))
	draw_set_transform(Vector2.ZERO)

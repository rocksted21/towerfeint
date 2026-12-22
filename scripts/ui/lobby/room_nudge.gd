extends RefCounted
## room_nudge.gd — CUTUCAR na sala de amigo (2026-09-25). Tocar no herói do
## OUTRO balança esse herói nas duas telas; do lado de quem levou o cutucão,
## o botão PRONTO balança junto (e toca UI/Cutucar). Tocar no PRÓPRIO herói
## continua sendo trocar de herói.
## ver docs/notas/ui__lobby__room_nudge.md#cabecalho

## Espera entre dois cutucões meus — sem isto vira metralhadora de som.
const COOLDOWN_MS := 1500
const SHAKE_PX := 10.0
const SHAKE_STEP := 0.05

## Eu cutuquei: manda e balança o herói do outro aqui também.
static func send(ui: Dictionary) -> void:
	if not NetManager.has_remote_peer():
		return
	var now := Time.get_ticks_msec()
	if now - int(ui.get("nudge_at", -COOLDOWN_MS)) < COOLDOWN_MS:
		return
	ui["nudge_at"] = now
	NetManager.send_nudge()
	var theirs: Control = ui.get("p2_portrait" if NetManager.is_host else "p1_portrait")
	if theirs != null:
		shake(theirs.get_node_or_null("Art"))

## Me cutucaram: balança o MEU herói e o meu PRONTO, e toca o som.
static func receive(ui: Dictionary) -> void:
	var mine: Control = ui.get("p1_portrait" if NetManager.is_host else "p2_portrait")
	if mine != null:
		shake(mine.get_node_or_null("Art"))
	var start: Control = ui.get("start")
	if start != null and start.visible:
		shake(start)
	AudioManager.play_ui_local("Cutucar")

## Balança em x e volta pro lugar. Botão dentro de container: o container só
## reposiciona no próximo layout, então o tween de posição aparece normal.
static func shake(node: Control) -> void:
	if node == null:
		return
	var home := node.position
	var tween := node.create_tween()
	for dx in [SHAKE_PX, -SHAKE_PX, SHAKE_PX * 0.6, -SHAKE_PX * 0.6, 0.0]:
		tween.tween_property(node, "position", home + Vector2(dx, 0.0), SHAKE_STEP)

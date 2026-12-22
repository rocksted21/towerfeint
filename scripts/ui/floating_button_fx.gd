extends RefCounted
class_name FloatingButtonFx
## floating_button_fx.gd — a VIDA dos botões que flutuam fora do dock: hop em
## loop quando estão armados, crescer+brilhar no mouse em cima, e um hop maior
## no clique. Nasceu da animação do SPEED2X (2026-09-18) e virou módulo no
## mesmo dia, quando o botão de VENDER pediu a MESMA coisa ("o speed2x tem
## movimento, veja como ele funciona, faça igual pra ficar padrão").
## ver docs/notas/ui__floating_button_fx.md#cabecalho

var game: Node2D
var button: Button

var _pulse_tween: Tween
var _hover_tween: Tween
var _hovering := false
var _pulsing := false
## Um flash em andamento MANDA no botão: o hop em loop pedido no meio dele fica
## guardado aqui e só entra quando o flash termina (senão os dois tweens
## brigavam pela mesma posição, que era o defeito da 1ª versão).
var _flashing := false
var _flash_tween: Tween
var _home_position: Vector2
## A cor de repouso que o DONO do botão decide (apagado, quente, normal). O
## hover multiplica em cima dela em vez de sobrescrever.
var _base_color := Color.WHITE
## O que fazer com o hop assim que o flash acabar.
var _pulse_after_flash := false
## O FORMATO do pulso em loop. Vazio = o pulso leve de sempre; o 2x passa um
## pulo forte quando o adversário está pedindo (ver speed2x_button_tuning.gd).
var _pulse_shape := {}


func _init(match_node: Node2D, btn: Button) -> void:
	game = match_node
	button = btn
	button.pivot_offset = button.size * 0.5
	_home_position = button.position
	button.mouse_entered.connect(_on_hover_enter)
	button.mouse_exited.connect(_on_hover_exit)


## O botão mudou de lugar depois de nascer (2x no canto, 09-29): a casa do pulo vira a nova.
func rehome() -> void:
	if button != null and is_instance_valid(button):
		_home_position = button.position


## Cor de repouso (o dono chama isto do _update_ui). Não pisa no brilho do
## hover enquanto o mouse está em cima.
func set_base_color(color: Color) -> void:
	_base_color = color
	if not _hovering and button != null and is_instance_valid(button):
		button.modulate = color


## O PULSO em loop: uma variação curta de escala e posição que comunica
## "estou disponível" sem competir com a partida. O hop maior fica reservado
## para `flash()` (clique/confirmação).
## `shape` (opcional): {hop, scale, up, down, rest} de um pulo mais forte.
func set_pulsing(on: bool, shape := {}) -> void:
	if on and shape != _pulse_shape:
		_pulse_shape = shape
		if not _flashing:
			_stop_pulse()
	if _flashing:
		_pulse_after_flash = on
		return
	if on == _pulsing and (not on or (_pulse_tween != null and _pulse_tween.is_valid())):
		return
	_pulsing = on
	if not on:
		_stop_pulse()
		return
	if _hover_tween != null and _hover_tween.is_valid():
		_hover_tween.kill()
	button.modulate = _base_color
	_pulse_tween = game.create_tween().set_loops()
	if not _pulse_shape.is_empty():
		_build_strong_pulse(_pulse_tween)
		return
	_pulse_tween.tween_property(button, "position:y", _home_position.y - 3.0, 0.34) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_pulse_tween.parallel().tween_property(button, "scale", Vector2(1.04, 1.04), 0.34) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_pulse_tween.tween_property(button, "position:y", _home_position.y, 0.24) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	_pulse_tween.parallel().tween_property(button, "scale", Vector2(0.98, 0.98), 0.16) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	_pulse_tween.tween_property(button, "scale", Vector2.ONE, 0.08)


## Hop MAIOR de confirmação (clique, ou o parceiro confirmando o 2x). No fim
## devolve pro estado de antes — não vira um terceiro estado permanente.
func flash(hop_px := 12.0, squash := Vector2(1.2, 0.85)) -> void:
	if button == null or not is_instance_valid(button):
		return
	if _flash_tween != null and _flash_tween.is_valid():
		_flash_tween.kill()
	_pulse_after_flash = _pulsing
	_stop_pulse()
	_flashing = true
	var burst := game.create_tween()
	_flash_tween = burst
	burst.tween_property(button, "position:y", _home_position.y - hop_px, 0.1) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	burst.parallel().tween_property(button, "scale", squash, 0.1) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	burst.tween_property(button, "position:y", _home_position.y, 0.16) \
			.set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	burst.parallel().tween_property(button, "scale", Vector2.ONE, 0.16)
	burst.finished.connect(_on_flash_done)


## O pulo forte: sobe esticado, cai quicando, respira parado e repete.
func _build_strong_pulse(tw: Tween) -> void:
	var hop: float = float(_pulse_shape.get("hop", 16.0))
	var peak: float = float(_pulse_shape.get("scale", 1.3))
	var up: float = float(_pulse_shape.get("up", 0.12))
	var down: float = float(_pulse_shape.get("down", 0.2))
	tw.tween_property(button, "position:y", _home_position.y - hop, up) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(button, "scale", Vector2(peak, peak), up) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(button, "position:y", _home_position.y, down) \
			.set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(button, "scale", Vector2.ONE, down)
	tw.tween_interval(maxf(0.01, float(_pulse_shape.get("rest", 0.3))))


func _on_flash_done() -> void:
	_flash_tween = null
	_flashing = false
	if _pulse_after_flash:
		set_pulsing(true)


## Desliga tudo e devolve o botão pro lugar (partida acabada, botão apagado).
func rest() -> void:
	if _flash_tween != null and _flash_tween.is_valid():
		_flash_tween.kill()
	_flash_tween = null
	_flashing = false
	_pulse_after_flash = false
	set_pulsing(false)
	if _hover_tween != null and _hover_tween.is_valid():
		_hover_tween.kill()
	_hover_tween = null
	if button != null and is_instance_valid(button):
		button.scale = Vector2.ONE
		button.position = _home_position


func _stop_pulse() -> void:
	_pulsing = false
	if _pulse_tween != null and _pulse_tween.is_valid():
		_pulse_tween.kill()
	_pulse_tween = null
	if button != null and is_instance_valid(button) and not _hovering:
		button.scale = Vector2.ONE
		button.position = _home_position


## Acende ao passar o mouse: cresce um tico e clareia (o som de UI vem de
## MatchUI._add_ui_hover_sound). Não briga com o hop — quem já está pulsando
## já chama atenção sozinho.
func _on_hover_enter() -> void:
	_hovering = true
	if button.disabled or (_pulse_tween != null and _pulse_tween.is_valid()):
		return
	if _hover_tween != null and _hover_tween.is_valid():
		_hover_tween.kill()
	_hover_tween = game.create_tween()
	_hover_tween.tween_property(button, "scale", Vector2(1.12, 1.12), 0.1) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	button.modulate = _base_color * Color(1.15, 1.15, 1.1)


func _on_hover_exit() -> void:
	_hovering = false
	if _pulse_tween != null and _pulse_tween.is_valid():
		return
	if _hover_tween != null and _hover_tween.is_valid():
		_hover_tween.kill()
	_hover_tween = game.create_tween()
	_hover_tween.tween_property(button, "scale", Vector2.ONE, 0.1)
	button.modulate = _base_color

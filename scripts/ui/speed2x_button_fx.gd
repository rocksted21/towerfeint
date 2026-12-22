extends RefCounted
class_name Speed2xButtonFx
## speed2x_button_fx.gd — QUANDO o botão 2x se mexe (ver
## scripts/match/speed2x_vote.gd). O COMO (hop, hover, flash) virou módulo
## compartilhado em 2026-09-18, quando o botão de VENDER pediu a mesma
## animação: ver scripts/ui/floating_button_fx.gd.
## ver docs/notas/ui__speed2x_button_fx.md#cabecalho

var game: Node2D
var button: Button
var fx: FloatingButtonFx

const TUNING = preload("res://tuning/speed2x_button_tuning.tres")

var _was_active := false
var _was_requested := false
var _was_remote := false
## Trava de clique (relógio de parede): até quando o botão ignora toques.
var _lock_until_ms := 0

func _init(match_node: Node2D, btn: Button) -> void:
	game = match_node
	button = btn
	fx = FloatingButtonFx.new(match_node, btn)


## O dono do clique pergunta antes de agir. Aceito = já arma a trava curta.
func accept_click() -> bool:
	var now := Time.get_ticks_msec()
	if now < _lock_until_ms:
		return false
	_lock_until_ms = now + int(TUNING.click_lock_sec * 1000.0)
	return true


func _lock_for(sec: float) -> void:
	_lock_until_ms = maxi(_lock_until_ms, Time.get_ticks_msec() + int(sec * 1000.0))


func _set_state_color(color: Color) -> void:
	fx.set_base_color(color)
	# FloatingButtonFx preserva o brilho de hover por design. O estado de rede
	# do 2x, porém, precisa aparecer imediatamente também se o cursor estiver
	# sobre o botão quando o snapshot/reset chegar.
	if button != null and is_instance_valid(button):
		button.modulate = color

## `i_want`: o MEU voto. `remote_want`: o voto do adversário.
## `both_active`: os dois votos. `can_use`: aplica 2x só no combate.
## `can_toggle`: o botão pode ser clicado (partida ativa, sem disputa).
func tick(i_want: bool, remote_want: bool, both_active: bool, can_use: bool, can_toggle: bool) -> void:
	if button == null or not is_instance_valid(button):
		return
	button.disabled = not can_toggle
	if not can_use:
		fx.rest()
		# A intenção continua visível e pode ser cancelada durante a janela,
		# embora o multiplicador só seja aplicado no combate.
		var state_color := Color.WHITE
		if both_active:
			state_color = Color("59e88b")
		elif remote_want:
			state_color = Color("ff4d5a")
		elif i_want:
			state_color = Color("ffd36b")
		if not can_toggle:
			state_color.a = 0.35
		_set_state_color(state_color)
		_was_active = both_active
		_was_requested = i_want
		_was_remote = remote_want and not both_active
		return
	# Repouso é realmente parado. Nenhum pulso é iniciado enquanto ninguém
	# pediu o 2x.
	if not i_want and not remote_want and not both_active:
		fx.rest()
		_set_state_color(Color.WHITE)
		_was_active = false
		_was_requested = false
		_was_remote = false
		return
	if both_active:
		_set_state_color(Color("59e88b"))
	elif remote_want:
		# O pedido do adversário aparece no botão deste lado como pendência.
		_set_state_color(Color("ff4d5a"))
	else:
		# Pedido local ainda aguardando a confirmação do adversário.
		_set_state_color(Color("ffd36b"))
	# Um movimento único marca o clique; depois o pulso fica restrito aos
	# estados solicitado/pendente/ativo.
	# PEDIDO NA CARA (2026-09-25): o pedido do adversário chega com um pulo
	# grande e segue pulando forte até eu aceitar (ou ele desistir).
	var remote_pending := remote_want and not both_active
	if both_active and not _was_active:
		_lock_for(TUNING.accepted_lock_sec)
		fx.flash()
	elif remote_pending and not _was_remote:
		fx.flash(TUNING.arrival_hop_px, TUNING.arrival_squash)
	elif i_want and not _was_requested:
		fx.flash()
	if remote_pending:
		fx.set_pulsing(true, {
			"hop": TUNING.request_hop_px, "scale": TUNING.request_peak_scale,
			"up": TUNING.request_up_time, "down": TUNING.request_down_time,
			"rest": TUNING.request_rest_time,
		})
	else:
		fx.set_pulsing(true)
	_was_active = both_active
	_was_requested = i_want
	_was_remote = remote_pending

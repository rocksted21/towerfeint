extends Node2D
## targeting_layer.gd — camada só do "modo de mira": quando o jogador arma uma
## ação da dock (construir, CAPTURAR / PROFANAR / INTERROMPER / FEINT / evoluir),
## escurece o tabuleiro e acende um retículo pulsante em cada célula-alvo
## válida (ver OrderPlanning._valid_action_target_cells /
## MatchRenderer._draw_targeting_overlay).
## ver docs/notas/rendering__targeting_layer.md#cabecalho

var match_node: Node2D = null
## A mira pulsa enquanto uma ação está armada, mas passa a maior parte da
## partida vazia. Antes MatchEffects a redesenhava incondicionalmente em todo
## frame; esta camada agora pede redraw apenas enquanto tem algo potencialmente
## visível e uma última vez ao sair, para limpar os pixels antigos.
var _was_active := false
## As torres-alvo sobem por cima do véu enquanto a mira está armada (ver
## scripts/rendering/targeting_spotlight.gd). Nasce na primeira vez que a mira
## liga — esta camada existe a partida inteira, o holofote só quando serve.
var _spotlight: TargetingSpotlight = null
## Relógio de parede: a lista de alvos só é refeita a cada meio segundo
## ([[feedback_checagem_a_cada_meio_segundo]]), nunca por quadro.
const SPOT_SCAN_MS := 500
var _next_spot_ms: int = 0


func _process(_delta: float) -> void:
	if match_node == null:
		return
	var active: bool = not match_node.selected_action.is_empty() and not match_node.game_over
	if active or _was_active:
		queue_redraw()
	_tick_spotlight(active)
	_was_active = active


## Liga/desliga o holofote das torres-alvo. A troca de ação (desarmou e armou
## outra no mesmo quadro) cai no `not active` do frame seguinte, então o
## `apply` sempre recebe a lista da ação que está armada AGORA.
func _tick_spotlight(active: bool) -> void:
	if not active:
		if _spotlight != null:
			_spotlight.clear()
		_next_spot_ms = 0
		return
	# Ao construir, o fantasma e os grids azuis são os focos do modo. Não subir
	# torres já prontas como alvos (isso continua reservado aos verbos de torre).
	if match_node.selected_action in ["tower", "feint_tower"]:
		if _spotlight != null:
			_spotlight.clear()
		_next_spot_ms = 0
		return
	if _spotlight == null:
		_spotlight = TargetingSpotlight.new(match_node)
	var now: int = Time.get_ticks_msec()
	if not _was_active or now >= _next_spot_ms:
		_next_spot_ms = now + SPOT_SCAN_MS
		_spotlight.apply(match_node._valid_action_target_cells())

func _draw() -> void:
	if match_node == null:
		return
	match_node.renderer._draw_targeting_overlay(self)

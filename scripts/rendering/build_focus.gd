extends Node
class_name BuildFocus
## build_focus.gd — na FASE DE DECISÃO o campo apaga e a ZONA DE CONSTRUÇÃO
## fica sendo a única coisa acesa (2026-09-08).
## ver docs/notas/rendering__build_focus.md#cabecalho

const TUNING: BuildFocusTuning = preload("res://tuning/build_focus_tuning.tres")

var match_node: Node2D = null

## 0 = campo aceso normal, 1 = sombra cheia. É o que a interpolação persegue.
var _amount := 0.0
## Último carimbo do relógio de parede, pra medir o passo com time_scale 0.
var _last_ms := 0
## CanvasItem -> { "orig": Color, "tint": Color }. Vazio = nada escurecido
## agora, e é assim que se sabe que a próxima subida precisa recapturar.
var _targets := {}


func _process(_delta: float) -> void:
	if match_node == null:
		return
	# A lane só recebe sombra durante o planejamento; no combate volta à arte
	# original (combat_lane_tint é neutro).
	if not _effect_allowed():
		if not _targets.is_empty():
			_release()
		return
	var now: int = Time.get_ticks_msec()
	# Primeiro quadro (ou volta de uma pausa longa): o passo seria absurdo.
	# 0.1s de teto é o mesmo cuidado de todo relógio de parede do projeto.
	var step: float = clampf(float(now - _last_ms) / 1000.0, 0.0, 0.1)
	_last_ms = now
	if _targets.is_empty():
		_capture()
	var target: float = 1.0 if _wants_focus() else 0.0
	if not is_equal_approx(_amount, target):
		var seconds: float = TUNING.fade_in_seconds if target > _amount else TUNING.fade_out_seconds
		if seconds <= 0.0:
			_amount = target
		else:
			_amount = move_toward(_amount, target, step / seconds)
	# Reaplica o estado interpolado para acompanhar alterações externas no
	# modulate sem perder a cor original capturada.
	_apply()


## O módulo pode pintar agora? Diferente de _wants_focus, que testa se o turno
## de construção está aberto.
func _effect_allowed() -> bool:
	if not TUNING.enabled or match_node.game_over:
		return false
	# A ABERTURA TEM PREFERÊNCIA: enquanto a sombra do Turno Zero está de pé,
	# ela já está escurecendo estas mesmas camadas. Dois donos do mesmo
	# modulate é como se perde o valor original.
	return match_node.turn_zero_system == null or match_node.turn_zero_system.lane_dim == null


## A janela em que dá pra construir está aberta?
## ver docs/notas/rendering__build_focus.md#wants-focus
func _wants_focus() -> bool:
	return match_node.turn_phase != null and match_node.turn_phase.planning_open()


## Captura as camadas e os tints independentes da lane e das tropas.
func _capture() -> void:
	for layer in TurnZeroLaneDim.collect_lane_layers(match_node):
		_targets[layer] = { "orig": layer.modulate, "base": TUNING.combat_lane_tint, "tint": TUNING.lane_tint }
	for node in [match_node.troop_body_layer, match_node.fallen_troop_layer, match_node.troop_hp_bar_layer]:
		var item := node as CanvasItem
		if item != null:
			_targets[item] = { "orig": item.modulate, "base": TUNING.combat_troop_tint, "tint": TUNING.troop_tint }


func _apply() -> void:
	for item: CanvasItem in _targets.keys():
		if not is_instance_valid(item):
			continue
		var orig: Color = _targets[item]["orig"]
		var base: Color = orig * _targets[item]["base"]
		var tint: Color = orig * _targets[item]["tint"]
		item.modulate = base.lerp(tint, _amount)


func _release() -> void:
	for item: CanvasItem in _targets.keys():
		if is_instance_valid(item):
			item.modulate = _targets[item]["orig"]
	_targets.clear()

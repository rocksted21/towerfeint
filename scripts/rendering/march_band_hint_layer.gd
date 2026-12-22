extends Node2D
## march_band_hint_layer.gd — CAMADA da dica de faixa (2026-10-01): a tropinha
## correndo + setinha (ver march_band_troop_hint.gd) e o chão da lane aceso
## (ver march_band_lane_glow.gd). Desenhada no _draw do jogo ela ficava EMBAIXO
## da arte do chão; aqui fica por cima, junto do grid azul.
## A setinha redesenha só com dica na tela, na cadência do UiRefresh; o corpo
## da tropa e o chão andam todo quadro (são nó e uniforme, não desenho).
const TroopHint = preload("res://scripts/rendering/march_band_troop_hint.gd")
const LaneGlow = preload("res://scripts/rendering/march_band_lane_glow.gd")

var match_node: Node2D = null
var _was_active := false
var _refresh := UiRefresh.new()
var _glow = LaneGlow.new()


func _process(_delta: float) -> void:
	if match_node == null:
		return
	var cell: Vector2i = TroopHint.active_cell(match_node)
	var active: bool = cell.x >= 0 and TroopHint.TUNING.troop_arrow_enabled
	if active:
		TroopHint.place_troop(match_node, cell)
	_glow.tick(match_node, cell)
	if active != _was_active or (active and _refresh.due()):
		queue_redraw()
	_was_active = active


func _draw() -> void:
	if match_node == null or not _was_active:
		return
	TroopHint.draw(match_node, self)

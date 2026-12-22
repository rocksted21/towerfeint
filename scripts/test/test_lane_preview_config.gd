extends Node
## test_lane_preview_config.gd — script de apoio só da cena de teste visual
## scenes/cena_test_4lanes.tscn.
## ver docs/notas/test__test_lane_preview_config.md#cabecalho
func _enter_tree() -> void:
	var match_node := get_parent()
	if match_node:
		match_node.wide_central_lane = true


func _ready() -> void:
	call_deferred("_trigger_comeback_lane_now")


func _trigger_comeback_lane_now() -> void:
	var match_node := get_parent()
	if match_node and match_node.get("comeback_lane_system"):
		match_node.comeback_lane_system._open()

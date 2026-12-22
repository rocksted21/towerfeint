extends RefCounted
class_name DockCombatBare
## dock_combat_bare.gd — no COMBATE os botões apagados da dock perdem o PREÇO
## (2026-09-23): o ícone escuro e o nome ficam no mesmo lugar, o número some.
## Liga/desliga em relight_tuning.tres (locked_hide_price).
## ver docs/notas/ui__dock_combat_bare.md#cabecalho
const TUNING: RelightTuning = preload("res://tuning/relight_tuning.tres")
## Os nós do preço nos dois docks: o chip escuro e o número (ActionCost na
## direita, CostLabel na esquerda).
const PRICE_NODES := ["CostChip", "ActionCost", "CostLabel"]
## Guarda a visibilidade de antes, pra devolver exatamente o que era (o
## EVOLUIR/ENVIAR nunca mostram preço e continuam sem).
const META := "_combat_bare_prev"
## Estado atual do botão: sai cedo quando nada mudou (o dock redesenha a 20 Hz).
const STATE_META := "_combat_bare_on"


static func apply(button: Button, bare: bool) -> void:
	if button == null or not is_instance_valid(button):
		return
	bare = bare and TUNING.locked_hide_price
	if bool(button.get_meta(STATE_META, false)) == bare:
		return
	button.set_meta(STATE_META, bare)
	for node_name in PRICE_NODES:
		var child := button.get_node_or_null(node_name) as CanvasItem
		if child == null:
			continue
		if bare:
			if not child.has_meta(META):
				child.set_meta(META, child.visible)
			child.visible = false
		elif child.has_meta(META):
			child.visible = bool(child.get_meta(META))
			child.remove_meta(META)

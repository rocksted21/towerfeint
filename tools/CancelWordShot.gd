extends Node2D
## FOTO DO RÓTULO "CANCELADO" (2026-09-11) — chama CancelScene._draw_word
## direto, nos três momentos do tranco de entrada, pra comparar o desenho
## antes e depois da troca de corpo-de-fonte por zoom.
##
##     "$GODOT" --path . res://tools/CancelWordShot.tscn -- <antes|depois>
##
## `callv` porque a assinatura muda entre as duas versões (a nova tem `zoom`).

var _tag := "depois"
var _frames := 0


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	_tag = args[0] if args.size() > 0 else "depois"
	get_window().size = Vector2i(720, 260)
	RenderingServer.set_default_clear_color(Color(0.10, 0.08, 0.14))


func _process(_delta: float) -> void:
	_frames += 1
	queue_redraw()
	if _frames == 12:
		get_viewport().get_texture().get_image().save_png("user://palavra_%s.png" % _tag)
		get_tree().quit()


func _draw() -> void:
	var color := Color("ff5a4a")
	# Os três instantes do tranco: nasce em 14, assenta em 10.
	var momentos := [[14, 1.4], [12, 1.2], [10, 1.0]]
	for i in momentos.size():
		var corpo: int = momentos[i][0]
		var zoom: float = momentos[i][1]
		var at := Vector2(360.0, 70.0 + float(i) * 62.0)
		var args: Array = [self, at, "CANCELADO", color, 1.0, corpo]
		if _tag == "depois":
			args = [self, at, "CANCELADO", color, 1.0, 10, zoom]
		Callable(CancelScene, "_draw_word").callv(args)

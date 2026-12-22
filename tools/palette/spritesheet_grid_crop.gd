extends Node
## spritesheet_grid_crop.gd — recorta um grid de frames iguais (spritesheet
## de animação) de uma vez só, um processo do Godot só (2026-09-11,
## otimização de memória: AnimatedSprite2D com AtlasTexture sobre atlas
## grande vira SpriteFrames com Texture2D standalone por frame). Headless.
##
## Uso: "$GODOT" --headless --path . res://tools/palette/spritesheet_grid_crop.tscn -- \
##      <textura res://...> <frame_w> <frame_h> <count> <out_prefix> [y_offset]
## Recorta frames de (0,y_offset) em diante, andando em x (uma linha só, como
## os atlas Cultist_* deste projeto: N quadros de frame_w x frame_h lado a
## lado). y_offset opcional (default 0) pra recortar uma linha que não seja a
## primeira (ex.: side_idle/side_pray, que ficam numa segunda fileira).

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var tex_path: String = args[0]
	var fw := int(args[1])
	var fh := int(args[2])
	var count := int(args[3])
	var out_prefix: String = args[4]
	var y_offset := int(args[5]) if args.size() > 5 else 0

	var tex: Texture2D = load(tex_path)
	var img := tex.get_image()
	if img.is_compressed():
		img.decompress()

	DirAccess.make_dir_recursive_absolute(out_prefix.get_base_dir())
	for i in range(count):
		var region := Rect2i(i * fw, y_offset, fw, fh)
		var cropped := img.get_region(region)
		cropped.save_png("%s%03d.png" % [out_prefix, i])
	print("OK %d frames -> %s*.png" % [count, out_prefix])
	get_tree().quit(0)

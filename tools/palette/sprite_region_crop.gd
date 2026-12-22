extends Node
## sprite_region_crop.gd — recorta a região de um Sprite2D (region_enabled +
## region_rect) num PNG standalone (2026-09-11, otimização de memória das
## torres, passo 5: não usar Region/AtlasTexture, recortar de verdade).
## Headless, CPU-side (Image.get_region), não precisa de janela.
##
## Uso: "$GODOT" --headless --path . res://tools/palette/sprite_region_crop.tscn -- \
##      <textura.png ou res://...> <x> <y> <w> <h> <saida.png>
## x/y/w/h fracionários são arredondados (region_rect às vezes vem com
## medida quebrada da ferramenta que gerou o atlas original).

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var tex_path: String = args[0]
	var x := int(round(float(args[1])))
	var y := int(round(float(args[2])))
	var w := int(round(float(args[3])))
	var h := int(round(float(args[4])))
	var out_path: String = args[5]

	var img: Image
	if tex_path.begins_with("res://"):
		var tex: Texture2D = load(tex_path)
		img = tex.get_image()
	else:
		img = Image.load_from_file(tex_path)
	if img.is_compressed():
		img.decompress()

	var region := Rect2i(x, y, w, h)
	var cropped := img.get_region(region)
	DirAccess.make_dir_recursive_absolute(out_path.get_base_dir())
	cropped.save_png(out_path)
	print("OK %s <- %s @ %s" % [out_path, tex_path, region])
	get_tree().quit(0)

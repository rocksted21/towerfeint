extends SceneTree

## Recorta a folha 3×2 em seis emblemas 64×64. O fundo verde é só uma chave
## de recorte; não faz parte da arte.
const ATLAS_PATH := "res://ui/icones/faixas/tier-badges-v2-atlas.png"
const ART_NAMES := ["pedra-v2", "bronze-v2", "ferro-v2", "ouro-v2", "rubi-v2", "mestre-v2"]
const CELL_SIZE := 512
const CELL_INSET := 0
const CELL_CROP_SIZE := CELL_SIZE - CELL_INSET * 2
const OUTPUT_SIZE := 64

func _initialize() -> void:
	var atlas := Image.load_from_file(ProjectSettings.globalize_path(ATLAS_PATH))
	if atlas.is_empty() or atlas.get_width() != CELL_SIZE * 3 or atlas.get_height() != CELL_SIZE * 2:
		push_error("A folha dos emblemas deve medir 1536×1024: %s" % ATLAS_PATH)
		quit(1)
		return
	atlas.convert(Image.FORMAT_RGBA8)

	for index in range(ART_NAMES.size()):
		var coluna := index % 3
		var linha := int(index / 3)
		var retangulo := Rect2i(
			coluna * CELL_SIZE + CELL_INSET,
			linha * CELL_SIZE + CELL_INSET,
			CELL_CROP_SIZE,
			CELL_CROP_SIZE
		)
		var emblema := atlas.get_region(retangulo)
		_remover_chave_verde(emblema)
		emblema.resize(OUTPUT_SIZE, OUTPUT_SIZE, Image.INTERPOLATE_NEAREST)

		var caminho := "res://ui/icones/faixas/%s.png" % ART_NAMES[index]
		var erro := emblema.save_png(ProjectSettings.globalize_path(caminho))
		if erro != OK:
			push_error("Falha salvando %s: %s" % [caminho, erro])
		else:
			print("Emblema salvo: ", caminho)
	quit()

func _remover_chave_verde(imagem: Image) -> void:
	for y in range(imagem.get_height()):
		for x in range(imagem.get_width()):
			var cor := imagem.get_pixel(x, y)
			if (
				cor.g > 50.0 / 255.0
				and cor.g - cor.r > 25.0 / 255.0
				and cor.g - cor.b > 25.0 / 255.0
			):
				imagem.set_pixel(x, y, Color(0.0, 0.0, 0.0, 0.0))

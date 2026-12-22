extends RefCounted
class_name OptionIcon
## option_icon.gd — tinta de arte do pack feita na CPU, uma vez, com cache.
##
## Por que não o shader de tinta do kit (UIKit.tint_material): nesta janela ele
## simplesmente NÃO pinta (medido 2026-09-09 com print + screenshot — o
## material está no nó, com os parâmetros certos, e a arte sai no vermelho cru
## do pack). Trocar a cor na imagem não depende de material nenhum e vale pra
## `add_theme_icon_override`, que nem aceita material.

static var _cache := {}

static func release_cache() -> void:
	_cache.clear()

## A luminância do pixel vira a rampa: o desenho original (miolo claro, borda
## escura) sobrevive, só troca de família de cor. `boost` clareia o resultado.
static func tinted(path: String, tint: Color, height: float = 0.0, boost: float = 1.25) -> ImageTexture:
	var key := "%s|%s|%d|%.2f" % [path, tint.to_html(false), int(height), boost]
	if _cache.has(key):
		return _cache[key]
	var image := (load(path) as Texture2D).get_image()
	image.convert(Image.FORMAT_RGBA8)
	# Corta a borda transparente da arte — ver o uso no polegar do slider.
	image = image.get_region(image.get_used_rect())
	if height > 0.0:
		var scale := height / float(image.get_height())
		image.resize(maxi(int(image.get_width() * scale), 1), int(height), Image.INTERPOLATE_LANCZOS)
	for y in image.get_height():
		for x in image.get_width():
			var px := image.get_pixel(x, y)
			if px.a <= 0.0:
				continue
			var lum: float = (px.r + px.g + px.b) / 3.0 * boost
			image.set_pixel(x, y, Color(tint.r * lum, tint.g * lum, tint.b * lum, px.a))
	var texture := ImageTexture.create_from_image(image)
	_cache[key] = texture
	return texture

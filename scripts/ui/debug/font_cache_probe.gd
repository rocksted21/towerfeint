extends RefCounted
class_name FontCacheProbe
## font_cache_probe.gd — quanto a FONTE já rasterizou (2026-09-11).
## ver docs/notas/ui__debug__font_cache_probe.md#cabecalho

## Último total de páginas medido. Medir os bytes obriga a COPIAR cada atlas
## (get_texture_image devolve uma Image nova), então a conta pesada só roda
## quando o número de páginas muda — que é exatamente o instante que interessa.
static var _last_pages := -1
static var _last_mb := 0.0
static var _last_measure_ms := -100000

## Piso entre duas medições de bytes. Sem ele, um corpo de fonte novo por
## quadro faria a própria sonda copiar todos os atlas 60 vezes por segundo.
const MEASURE_COOLDOWN_MS := 2000


## {"sizes": corpos rasterizados, "pages": atlas abertos, "mb": bytes deles}.
## `sizes` é o número que denuncia corpo de fonte animado: uma fonte parada
## fica em meia dúzia; uma que anima tamanho sobe um por quadro e não desce.
static func report(font: FontFile) -> Dictionary:
	if font == null:
		return {"sizes": 0, "pages": 0, "mb": 0.0}
	var sizes := 0
	var pages := 0
	for cache_index in font.get_cache_count():
		for size: Vector2i in font.get_size_cache_list(cache_index):
			sizes += 1
			pages += font.get_texture_count(cache_index, size)
	var now := Time.get_ticks_msec()
	if pages != _last_pages and now - _last_measure_ms >= MEASURE_COOLDOWN_MS:
		_last_pages = pages
		_last_measure_ms = now
		_last_mb = _measure_mb(font)
	return {"sizes": sizes, "pages": pages, "mb": _last_mb}


static func _measure_mb(font: FontFile) -> float:
	var total := 0
	for cache_index in font.get_cache_count():
		for size: Vector2i in font.get_size_cache_list(cache_index):
			for texture_index in font.get_texture_count(cache_index, size):
				var image := font.get_texture_image(cache_index, size, texture_index)
				if image != null:
					total += image.get_data().size()
	return float(total) / 1048576.0

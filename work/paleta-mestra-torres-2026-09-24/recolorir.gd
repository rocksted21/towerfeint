extends SceneTree

const RAMP := {
	"noite": [0, 2],
	"azul": [1, 2],
	"vermelho": [2, 3],
	"dourado": [1, 2, 4],
	"madeira": [0, 2, 4],
	"pedra": [1, 2, 4],
	"pele": [1, 2, 4],
}

var targets: Dictionary = {}
var remap: Dictionary = {}
var ramp_counts: Dictionary = {}
var swatch_count := 0

func _init() -> void:
	var here: String = ProjectSettings.globalize_path(get_script().resource_path).get_base_dir()
	var project_dir := here.get_base_dir().get_base_dir()
	_load_approved_swatches()
	for ramp_colors: Array in targets.values():
		swatch_count += ramp_colors.size()
	for level in 3:
		var path := project_dir.path_join("tilesets/torres_recorte/Torre_Religiosos_Alcance_Nivel%d/base_pixelada/base.png" % (level + 1))
		var image := Image.load_from_file(path)
		image.convert(Image.FORMAT_RGBA8)
		var dimensions := image.get_size()
		remap.clear()
		ramp_counts.clear()
		for y in image.get_height():
			for x in image.get_width():
				var source: Color = image.get_pixel(x, y)
				if source.a == 0.0:
					continue
				var key: int = source.to_rgba32()
				if not remap.has(key):
					var ramp := _classify(source)
					var swatches: Array = targets[ramp]
					remap[key] = _nearest(source, swatches)
					ramp_counts[ramp] = int(ramp_counts.get(ramp, 0)) + 1
		for y in image.get_height():
			for x in image.get_width():
				var source: Color = image.get_pixel(x, y)
				if source.a > 0.0:
					var result: Color = remap[source.to_rgba32()]
					result.a = source.a
					image.set_pixel(x, y, result)
		assert(image.get_size() == dimensions)
		assert(image.save_png(path) == OK)
		print("N", level + 1, " ", dimensions, "; cores-alvo=", swatch_count, "; cores de origem=", remap.size(), "; rampas=", ramp_counts)
	quit()


func _load_approved_swatches() -> void:
	# Amostragem direta das cores nomeadas em arcane_feint_master.gpl.
	targets = {
		"noite": [Color("#08060f"), Color("#1e1730")],
		"azul": [Color("#256b91"), Color("#54c9ff")],
		"vermelho": [Color("#ff6579"), Color("#ff9aa7")],
		"dourado": [Color("#9c642b"), Color("#ffd36b"), Color("#fff4d1")],
		"madeira": [Color("#291a18"), Color("#89563a"), Color("#e5ba7d")],
		"pedra": [Color("#4d5363"), Color("#81889b"), Color("#edf1f5")],
		"pele": [Color("#96554c"), Color("#d48b6e"), Color("#ffe1c1")],
	}


func _classify(color: Color) -> String:
	var hue := color.h
	var saturation := color.s
	var value := color.v
	if saturation < 0.15:
		if value < 0.16:
			return "noite"
		return "pedra"
	if hue >= 0.52 and hue < 0.77:
		return "azul"
	if hue >= 0.94 and saturation > 0.4:
		return "vermelho"
	if hue < 0.018:
		if value > 0.75 and saturation > 0.82:
			return "vermelho"
		if value > 0.62:
			return "pele"
		return "madeira"
	if hue < 0.075:
		if value > 0.68 and saturation < 0.66:
			return "pele"
		return "madeira"
	if hue < 0.105:
		if value > 0.58:
			return "dourado"
		return "madeira"
	if saturation >= 0.28 and hue >= 0.115 and hue < 0.19:
		return "dourado"
	if hue >= 0.19 and hue < 0.42:
		return "madeira"
	return "madeira"


func _nearest(source: Color, swatches: Array) -> Color:
	var best: Color = swatches[0]
	var best_distance := INF
	for candidate: Color in swatches:
		var distance := Vector3(source.r, source.g, source.b).distance_squared_to(Vector3(candidate.r, candidate.g, candidate.b))
		if distance < best_distance:
			best_distance = distance
			best = candidate
	return best
